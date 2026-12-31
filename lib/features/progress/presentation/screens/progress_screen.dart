import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/eco_dex/presentation/screens/eco_dex_screen.dart';
import 'package:seed_app/features/sdg/presentation/providers/sdg_providers.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';
import 'package:seed_app/shared/widgets/widgets.dart';
import '../providers/progress_providers.dart';
import '../widgets/daily_target_picker.dart';
import '../widgets/impact_dashboard.dart';
import '../widgets/progress_calendar.dart';
import '../widgets/rainbow_sun_widget.dart';
import '../widgets/slow_load.dart';

/// Values accepted by the `tab` query parameter on the progress
/// route, e.g. `/progress?tab=ecodex`. Used for deep links from
/// other screens (the profile Eco-Dex preview).
const String progressTabCalendar = 'calendar';
const String progressTabImpact = 'impact';
const String progressTabEcoDex = 'ecodex';

/// Main progress screen showing the Rainbow Sun and calendar view.
class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key, this.initialTab});

  /// Optional `tab` query parameter value selecting the initial
  /// segment (see `progressTab*` constants). Unknown values fall
  /// back to the calendar segment.
  final String? initialTab;

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

/// Closes once the target reaches the user document. The local write is
/// enough for that, so it also closes offline.
class _DailyTargetPage extends ConsumerWidget {
  const _DailyTargetPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(needsDailyTargetSetupProvider, (_, needsSetup) {
      if (!needsSetup) Navigator.of(context).pop();
    });
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(child: DailyTargetPicker(onComplete: () {})),
    );
  }
}

/// Segments for the progress screen tab bar.
enum _ProgressSegment { calendar, impact, ecoDex }

_ProgressSegment? _segmentFromTab(String? tab) => switch (tab) {
  progressTabCalendar => _ProgressSegment.calendar,
  progressTabImpact => _ProgressSegment.impact,
  progressTabEcoDex => _ProgressSegment.ecoDex,
  _ => null,
};

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  _ProgressSegment _segment = _ProgressSegment.calendar;

  @override
  void initState() {
    super.initState();
    _segment = _segmentFromTab(widget.initialTab) ?? _segment;
  }

  @override
  void didUpdateWidget(covariant ProgressScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Re-navigation to /progress with a different tab param reuses
    // this state object, so initState alone would miss the change.
    if (widget.initialTab != oldWidget.initialTab) {
      final segment = _segmentFromTab(widget.initialTab);
      if (segment != null && segment != _segment) {
        setState(() => _segment = segment);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return WalkthroughTrigger(
      item: WalkthroughItem.progress,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.progressTitle),
          centerTitle: true,
          actions: [
            if (kDebugMode)
              IconButton(
                icon: const Icon(Icons.history),
                tooltip: l10n.actionHistoryTitle,
                onPressed: () => context.push(appRoutes.actionHistory),
              ),
          ],
        ),
        body: Column(
          children: [
            // Segmented control
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: spacingLg,
                vertical: spacingSm,
              ),
              child: ScaledSegmentedButton<_ProgressSegment>(
                segments: [
                  (_ProgressSegment.calendar, l10n.progressCalendarTab),
                  (_ProgressSegment.impact, l10n.impactTab),
                  (_ProgressSegment.ecoDex, l10n.ecoDexTab),
                ],
                selected: _segment,
                onSelected: (segment) => setState(() => _segment = segment),
              ),
            ),

            // Content
            Expanded(
              child: switch (_segment) {
                _ProgressSegment.calendar => _CalendarView(
                  theme: theme,
                  l10n: l10n,
                ),
                _ProgressSegment.impact => const ImpactDashboard(),
                _ProgressSegment.ecoDex => const EcoDexScreen(),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CalendarView extends ConsumerWidget {
  const _CalendarView({required this.theme, required this.l10n});

  final ThemeData theme;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todaySummaryAsync = ref.watch(todaySummaryProvider);
    final goalCount = todaySummaryAsync.value?.goalCount ?? 0;
    final goalTarget = ref.watch(effectiveDailyGoalTargetProvider);
    final needsSetup = ref.watch(needsDailyTargetSetupProvider);
    final sdgColors = ref
        .watch(sdgGoalsDataProvider)
        .value
        ?.goals
        .map((g) => g.color)
        .toList();

    return SingleChildScrollView(
      child: Column(
        children: [
          // Rainbow Sun section
          SizedBox(
            height: 280,
            child: todaySummaryAsync.when(
              data: (summary) {
                if (goalCount == 0) {
                  return const EmptyRainbowSun(mascotPeeks: true);
                }
                if (sdgColors == null) return const SizedBox.shrink();

                return RainbowSunWidget(
                  goalCount: goalCount,
                  goalTarget: goalTarget,
                  completedSdgs: summary?.completedSdgs ?? const [],
                  sdgColors: sdgColors,
                );
              },
              loading: () => SlowLoad(
                builder: (_, {required slow}) => slow
                    ? const Center(child: CircularProgressIndicator())
                    : const SizedBox.shrink(),
              ),
              error: (_, _) => Center(
                child: ErrorDisplay(
                  onRetry: () => ref.invalidate(serverMonthSummariesProvider),
                ),
              ),
            ),
          ),

          // Today's stats
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: spacingXxl),
            child: _KeepsPlace(
              visible: todaySummaryAsync.hasValue,
              child: Column(
                children: [
                  _buildTodayStats(theme, l10n, goalCount, goalTarget),
                  if (needsSetup)
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        _KeepsPlace(
                          visible: goalCount == 0,
                          child: TextButton(
                            onPressed: () => context.push(appRoutes.actionLog),
                            child: Text(
                              l10n.actionLogTitle,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                        _KeepsPlace(
                          visible: goalCount > 0,
                          child: TextButton(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                fullscreenDialog: true,
                                builder: (_) => const _DailyTargetPage(),
                              ),
                            ),
                            child: Text(
                              l10n.progressSetDailyGoal,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: spacingMd),

          // Calendar section
          Container(
            margin: const EdgeInsets.symmetric(horizontal: spacingLg),
            padding: const EdgeInsets.all(spacingLg),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: borderRadiusLg,
            ),
            child: const ProgressCalendar(),
          ),

          const SizedBox(height: spacingXxl),
        ],
      ),
    );
  }

  Widget _buildTodayStats(
    ThemeData theme,
    AppLocalizations l10n,
    int goalCount,
    int goalTarget,
  ) {
    final colorScheme = theme.colorScheme;
    final isGoalMet = goalCount >= goalTarget;

    return Column(
      children: [
        RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            style: theme.textTheme.headlineSmall,
            children: [
              TextSpan(
                text: '$goalCount',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isGoalMet
                      ? colorScheme.primary
                      : colorScheme.onSurface,
                ),
              ),
              TextSpan(
                text: ' / $goalTarget ',
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
              TextSpan(
                text: l10n.progressGoalsToday,
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        const SizedBox(height: spacingSm),
        _KeepsPlace(
          visible: isGoalMet,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: spacingLg,
              vertical: spacingSm,
            ),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: borderRadiusXl,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.celebration, size: 20, color: colorScheme.primary),
                const SizedBox(width: spacingSm),
                Flexible(
                  child: Text(
                    l10n.progressGoalReached,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Takes the same place whether [child] shows or not, so that nothing
/// below it moves.
class _KeepsPlace extends StatelessWidget {
  const _KeepsPlace({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) => Visibility(
    visible: visible,
    maintainState: true,
    maintainAnimation: true,
    maintainSize: true,
    child: child,
  );
}
