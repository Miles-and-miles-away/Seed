import 'dart:async';

import 'package:flutter/material.dart' hide Durations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/app/app_bottom_nav.dart';
import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/app_logger.dart';
import 'package:seed_app/core/utils/helpers.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/domain/enums/action_category.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/mascot/mascot.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';
import 'package:seed_app/shared/widgets/widgets.dart';
import '../providers/actions_providers.dart';
import '../utils/handle_action_tap.dart';
import '../widgets/action_card.dart';
import '../widgets/action_category_tabs.dart';
import '../widgets/action_sort_dropdown.dart';
import '../widgets/sdg_filter_chips.dart';

const _skeletonTileCount = 8;
const _recentSkeletonCount = 4;
const _gridPadding = EdgeInsets.fromLTRB(
  spacingLg,
  spacingSm,
  spacingLg,
  spacingLg,
);

/// Screen for browsing and logging eco-friendly actions.
class ActionLogScreen extends ConsumerStatefulWidget {
  const ActionLogScreen({
    super.key,
    this.initialCategory,
    this.initialSdg,
    this.initialActionId,
    this.logInitialAction = false,
  });

  /// Category name to pre-select on open (e.g. from the daily challenge
  /// card). Null or unrecognized values show all categories.
  final String? initialCategory;

  /// SDG number to pre-select on open (from "View all actions" on an SDG).
  final int? initialSdg;

  /// Action to show first for this visit (the daily challenge's).
  final String? initialActionId;

  /// Opens [initialActionId]'s log dialog too (from an action reminder).
  final bool logInitialAction;

  /// Accent bar, padding, icon and gaps: the part of a tile that does
  /// not move with the text scale.
  ///
  /// Split measured off the rendered grid: the tallest tile draws about
  /// 170pt at scale 1.0 and 251pt at scale 2.0, and the constants carry
  /// a few points of slack over both. A test pins that nothing
  /// overflows at either.
  static const _tileChromeHeight = 98.0;

  /// Title, badge and SDG row at the default text scale.
  static const _tileTextHeight = 82.0;

  /// The title's font size: nonlinear platform scalers grow small type
  /// more than a raw 82pt block, so the text block scales like the title.
  static const _tileTextFontSize = 14.0;

  /// Height of one action tile at [scaler]. Public so a test can put a
  /// tile in exactly the box the grid gives it.
  static double tileHeightFor(TextScaler scaler) => scaledTextHeight(
    scaler,
    chrome: _tileChromeHeight,
    text: _tileTextHeight,
    textSize: _tileTextFontSize,
  );

  @override
  ConsumerState<ActionLogScreen> createState() => _ActionLogScreenState();
}

class _ActionLogScreenState extends ConsumerState<ActionLogScreen> {
  final _searchController = TextEditingController();
  final _showClear = ValueNotifier(false);
  bool _incomingFilter = false;
  bool _recentOpen = false;
  bool _recentRead = false;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    final initialCategory = ActionCategory.fromString(widget.initialCategory);
    final initialSdg = widget.initialSdg;
    final initialActionId = widget.initialActionId;
    if (initialCategory != null ||
        initialSdg != null ||
        initialActionId != null) {
      _incomingFilter = true;
      // Provider mutations are disallowed during initState, so apply the
      // incoming filter on the first frame (during the route transition).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() => _incomingFilter = false);
        if (initialCategory != null) {
          ref.read(selectedCategoryProvider.notifier).select(initialCategory);
        }
        if (initialSdg != null) {
          ref.read(selectedSdgFilterProvider.notifier).select(initialSdg);
        }
        if (initialActionId == null) return;
        // A pin rings the tile as the daily challenge; a reminder is not.
        if (widget.logInitialAction) {
          unawaited(_logAction(initialActionId));
        } else {
          ref.read(pinnedActionIdProvider.notifier).pin(initialActionId);
        }
      });
    }
  }

  Future<void> _logAction(String actionId) async {
    final List<ActionModel> library;
    try {
      library = await ref.read(actionLibraryProvider.future);
    } on Object catch (e) {
      // The screen shows the library error itself.
      appLogger.warning('Reminder log skipped: $e');
      return;
    }
    final action = library.where((a) => a.id == actionId).firstOrNull;
    if (action == null || !mounted) return;
    await handleActionTap(
      context,
      ref,
      action: action,
      languageCode: ref.read(userLanguageCodeProvider),
    );
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController
      ..removeListener(_onSearchChanged)
      ..dispose();
    _showClear.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    _debounceTimer?.cancel();
    ref.read(actionSearchQueryProvider.notifier).clear();
  }

  void _clearFilters() {
    ref.read(selectedCategoryProvider.notifier).select(null);
    ref.read(selectedSdgFilterProvider.notifier).clear();
    ref.read(pinnedActionIdProvider.notifier).clear();
    _clearSearch();
  }

  void _onSearchChanged() {
    _showClear.value = _searchController.text.isNotEmpty;

    _debounceTimer?.cancel();
    _debounceTimer = Timer(durationNormal, () {
      ref
          .read(actionSearchQueryProvider.notifier)
          .setQuery(_searchController.text);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final filteredActionsAsync = ref.watch(filteredActionsProvider);
    final languageCode = ref.watch(userLanguageCodeProvider);
    final selectedSdg = ref.watch(selectedSdgFilterProvider);
    final searchQuery = ref.watch(actionSearchQueryProvider);
    final hasFilter =
        _incomingFilter ||
        selectedCategory != null ||
        selectedSdg != null ||
        searchQuery.isNotEmpty ||
        ref.watch(pinnedActionIdProvider) != null;
    // Watched from the first opening on, so reopening reads nothing.
    final recent = _recentRead ? ref.watch(recentActionsProvider) : null;
    final hasLogged = ref.watch(
      currentUserProvider.select(
        (user) => (user.value?.totalActionsCount ?? 0) > 0,
      ),
    );

    return WalkthroughTrigger(
      item: WalkthroughItem.logAction,
      // Arriving from the daily challenge card ticks that item only.
      enabled: widget.initialCategory == null,
      child: Scaffold(
        appBar: AppBar(
          title: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(l10n.actionLogTitle),
          ),
          // Action log is a primary destination reached via the bottom-nav
          // Action button; navigation is via the tabs, so suppress the
          // implicit back arrow to avoid a redundant second exit.
          automaticallyImplyLeading: false,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(56),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                spacingLg,
                0,
                spacingLg,
                spacingSm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: ValueListenableBuilder<bool>(
                      valueListenable: _showClear,
                      builder: (context, show, _) => TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: l10n.actionSearchHint,
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: show
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  tooltip: MaterialLocalizations.of(
                                    context,
                                  ).clearButtonTooltip,
                                  onPressed: _clearSearch,
                                )
                              : null,
                          filled: true,
                          fillColor: theme.colorScheme.surfaceContainerHighest,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(28),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: spacingLg,
                            vertical: spacingMd,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: spacingSm),
                  const ActionSortDropdown(),
                ],
              ),
            ),
          ),
        ),
        body: Column(
          children: [
            // Category tabs
            const SizedBox(height: spacingSm),
            ActionCategoryTabs(
              selectedCategory: selectedCategory,
              onCategorySelected: (category) {
                ref.read(selectedCategoryProvider.notifier).select(category);
              },
            ),
            const SizedBox(height: spacingSm),
            Expanded(
              child: NestedScrollView(
                headerSliverBuilder: (context, _) => [
                  const SliverToBoxAdapter(child: SdgFilterChips()),
                  if (hasFilter)
                    SliverToBoxAdapter(
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton(
                          onPressed: _clearFilters,
                          child: Text(l10n.clearFilters),
                        ),
                      ),
                    ),
                  if (hasLogged && !hasFilter) ...[
                    SliverToBoxAdapter(child: _recentHeader(l10n)),
                    if (_recentOpen && recent != null)
                      _recentGrid(recent, languageCode),
                    _sectionHeader(l10n.actionLogAllActions),
                  ],
                ],
                body: filteredActionsAsync.when(
                  data: (actions) => _buildActionsGrid(actions, languageCode),
                  loading: () => SkeletonGrid(
                    padding: _gridPadding,
                    gridDelegate: _gridDelegate(),
                    itemCount: _skeletonTileCount,
                  ),
                  error: (error, _) => Center(
                    child: ErrorDisplay(
                      onRetry: () => ref.invalidate(actionLibraryProvider),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: AppBottomNav(
          // No shell tab is active while the Action log is open; the centre
          // Action button highlights to mark the current screen instead.
          currentIndex: null,
          isActionSelected: true,
          onTabSelected: _goToTab,
          onActionPressed: () {},
        ),
      ),
    );
  }

  /// Switches to a main shell tab, replacing the pushed Action log so the
  /// chosen area opens with its own bottom navigation intact.
  void _goToTab(int index) {
    final route = switch (index) {
      0 => appRoutes.home,
      1 => appRoutes.progress,
      2 => appRoutes.explore,
      _ => appRoutes.profile,
    };
    context.go(route);
  }

  Widget _sectionHeader(String title) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: spacingLg),
    sliver: SliverToBoxAdapter(
      child: Semantics(header: true, child: _sectionTitle(title)),
    ),
  );

  Widget _sectionTitle(String title) => Text(
    title,
    style: Theme.of(
      context,
    ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
  );

  /// The section title that opens and closes the recent actions.
  Widget _recentHeader(AppLocalizations l10n) => Semantics(
    header: true,
    button: true,
    expanded: _recentOpen,
    child: InkWell(
      onTap: () => setState(() {
        _recentOpen = !_recentOpen;
        _recentRead = true;
      }),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: spacingLg,
          vertical: spacingMd,
        ),
        child: Row(
          children: [
            Expanded(child: _sectionTitle(l10n.homeRecentActions)),
            AnimatedRotation(
              turns: _recentOpen ? 0.5 : 0,
              duration: durationNormal,
              child: Icon(
                Icons.expand_more,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _recentGrid(
    AsyncValue<List<ActionModel>> recent,
    String languageCode,
  ) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(spacingLg, 0, spacingLg, spacingMd),
    sliver: recent.when(
      data: (actions) => actions.isEmpty
          ? SliverToBoxAdapter(
              child: Text(AppLocalizations.of(context).noActionsFound),
            )
          : SliverGrid.list(
              gridDelegate: _gridDelegate(),
              children: [
                for (final action in actions)
                  _buildActionCard(action, languageCode),
              ],
            ),
      loading: () => SliverToBoxAdapter(
        child: SkeletonGrid(
          gridDelegate: _gridDelegate(),
          itemCount: _recentSkeletonCount,
        ),
      ),
      error: (_, _) => SliverToBoxAdapter(
        child: ErrorDisplay(
          onRetry: () => ref.invalidate(
            ref.read(actionLibraryProvider).hasError
                ? actionLibraryProvider
                : recentActionsProvider,
          ),
        ),
      ),
    ),
  );

  SliverGridDelegate _gridDelegate() {
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: actionGridColumns,
      crossAxisSpacing: spacingMd,
      mainAxisSpacing: spacingMd,
      // Height from the content, not from a fraction of the cell
      // width: at 0.9 the cell ran ~20pt taller than the tallest tile
      // draws, which read as dead space above and below. Only the
      // text block grows with the user's text scale, so only that
      // part is scaled.
      mainAxisExtent: ActionLogScreen.tileHeightFor(
        MediaQuery.textScalerOf(context),
      ),
    );
  }

  Widget _buildActionsGrid(
    List<ActionModel> filteredActions,
    String languageCode,
  ) {
    final l10n = AppLocalizations.of(context);

    if (filteredActions.isEmpty) {
      return MascotEmptyState(
        icon: Icons.search_off,
        message: l10n.noActionsFound,
      );
    }

    final entry = _buildCalculatorEntry(l10n);
    final pinned = ref.watch(pinnedActionIdProvider);
    // The challenge's own action leads; the calculator entry follows it.
    final entryIndex = filteredActions.first.id == pinned ? 1 : 0;
    return GridView.builder(
      padding: _gridPadding,
      gridDelegate: _gridDelegate(),
      itemCount: filteredActions.length + (entry == null ? 0 : 1),
      itemBuilder: (context, index) {
        if (entry != null && index == entryIndex) return entry;
        final action =
            filteredActions[entry == null || index < entryIndex
                ? index
                : index - 1];
        return _buildActionCard(
          action,
          languageCode,
          highlighted: action.id == pinned,
        );
      },
    );
  }

  Widget _buildActionCard(
    ActionModel action,
    String languageCode, {
    bool highlighted = false,
  }) => ActionCard(
    action: action,
    languageCode: languageCode,
    highlighted: highlighted,
    onTap: () => handleActionTap(
      context,
      ref,
      action: action,
      languageCode: languageCode,
    ),
  );

  /// Custom-action entry for the transport (Phase 8.6) and food (Phase
  /// 8.12) calculators, shown as the first tile of their own category so
  /// it reads as just another action rather than a banner. Both bank the
  /// choice they produce, hence the custom-action badge.
  ///
  /// Energy has no tile here: its calculator banks nothing (decision
  /// 8.18), and a tile in a grid of loggable actions promises a log it
  /// cannot deliver. It lives on the Explore tab with the two energy
  /// teaching surfaces.
  Widget? _buildCalculatorEntry(AppLocalizations l10n) {
    final category = ref.watch(selectedCategoryProvider);
    final (String title, String route) = switch (category) {
      ActionCategory.transport => (
        l10n.transportActionsEntryTitle,
        appRoutes.transportCalculator,
      ),
      ActionCategory.food => (
        l10n.foodActionsEntryTitle,
        appRoutes.foodCalculator,
      ),
      _ => ('', ''),
    };
    if (title.isEmpty) return null;

    return ActionTile(
      accentColor: category!.color,
      contentColor: category.color,
      icon: Icons.compare_arrows,
      title: title,
      badgeLabel: l10n.customActionBadge,
      onTap: () => context.push(route),
    );
  }
}
