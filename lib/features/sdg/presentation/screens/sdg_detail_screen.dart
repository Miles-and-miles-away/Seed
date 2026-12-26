import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/features/sdg/data/sdg_data.dart';
import 'package:seed_app/features/sdg/presentation/providers/sdg_providers.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';
import 'package:seed_app/shared/services/analytics_service.dart';
import 'package:seed_app/shared/widgets/error_display.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

import '../widgets/sdg_actions_grid.dart';
import '../widgets/sdg_impact_card.dart';
import '../widgets/sdg_progress_chart_viewer.dart';
import '../widgets/sdg_resources_list.dart';
import '../widgets/sdg_targets_section.dart';

/// Detail screen showing information about a specific SDG.
class SdgDetailScreen extends ConsumerStatefulWidget {
  const SdgDetailScreen({required this.goalNumber, super.key});

  final int goalNumber;

  @override
  ConsumerState<SdgDetailScreen> createState() => _SdgDetailScreenState();
}

class _SdgDetailScreenState extends ConsumerState<SdgDetailScreen> {
  @override
  void initState() {
    super.initState();
    AnalyticsService.instance.logSdgViewed(sdgNumber: widget.goalNumber);
  }

  @override
  Widget build(BuildContext context) {
    final sdgAsync = ref.watch(sdgGoalsDataProvider);
    final sdgData = sdgAsync.value;
    if (sdgData == null) {
      return Scaffold(
        body: Center(
          child: sdgAsync.hasError
              ? ErrorDisplay(
                  onRetry: () => ref.invalidate(sdgGoalsDataProvider),
                )
              : const CircularProgressIndicator(),
        ),
      );
    }
    final goal = sdgData.goalMap[widget.goalNumber] ?? sdgData.goals.first;
    final languageCode = ref.watch(currentLanguageProvider);

    return WalkthroughTrigger(
      item: WalkthroughItem.sdg,
      child: Scaffold(
        body: CustomScrollView(
          slivers: [
            _buildAppBar(goal, languageCode),
            SliverPadding(
              padding: const EdgeInsets.all(spacingXxl),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _buildGoalBadge(context, goal),
                  const SizedBox(height: spacingLg),
                  PhraseText(
                    goal.title(languageCode),
                    minLineWidth: phraseNarrowestScreenWidth - 2 * spacingXxl,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: spacingXxl),
                  SdgTargetsSection(goal: goal, locale: languageCode),
                  const SizedBox(height: spacingXxl),
                  // World state frames personal state, so it comes first.
                  SdgProgressChartViewer(goal: goal, locale: languageCode),
                  const SizedBox(height: spacingXxl),
                  if (goal.isLearnOnly)
                    ..._buildLearnOnlyContent(context, goal, languageCode)
                  else
                    ..._buildDirectContent(goal, languageCode),
                  const SizedBox(height: spacingXxxl),
                  _buildGoalNavigation(context, goal),
                  const SizedBox(height: spacingHuge),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Content for SDGs with direct trackable actions.
  List<Widget> _buildDirectContent(SdgGoal goal, String languageCode) {
    return [
      SdgImpactCard(goalNumber: goal.number, goalColor: goal.color),
      const SizedBox(height: spacingXxl),
      SdgActionsGrid(
        goalNumber: goal.number,
        goalColor: goal.color,
        languageCode: languageCode,
      ),
      const SizedBox(height: spacingXxl),
      SdgResourcesList(
        goalNumber: goal.number,
        goalColor: goal.color,
        languageCode: languageCode,
      ),
    ];
  }

  /// Content for learn-only SDGs.
  List<Widget> _buildLearnOnlyContent(
    BuildContext context,
    SdgGoal goal,
    String languageCode,
  ) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return [
      Container(
        padding: const EdgeInsets.all(spacingXl),
        decoration: BoxDecoration(
          color: goal.color.withValues(alpha: opacityVeryFaint),
          borderRadius: borderRadiusLg,
          border: Border.all(color: goal.color.withValues(alpha: opacityLight)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.menu_book, color: goal.color, size: 24),
            const SizedBox(width: spacingMd),
            Expanded(
              child: Text(
                l10n.sdgLearnOnlyExplanation,
                style: theme.textTheme.bodyMedium?.copyWith(
                  height: 1.6,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: spacingXxl),
      SdgResourcesList(
        goalNumber: goal.number,
        goalColor: goal.color,
        languageCode: languageCode,
        headerText: l10n.sdgWaysToContribute,
      ),
    ];
  }

  Widget _buildAppBar(SdgGoal goal, String languageCode) {
    return SliverAppBar(
      expandedHeight: 200,
      pinned: true,
      backgroundColor: goal.color,
      foregroundColor: inkOnFill(goal.color),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                goal.color,
                goal.color.withValues(alpha: opacityHeavy),
              ],
            ),
          ),
          child: Center(
            child: Hero(
              tag: 'sdg_icon_${goal.number}',
              child: Image.asset(
                goal.iconAsset(languageCode),
                width: 120,
                height: 120,
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGoalBadge(BuildContext context, SdgGoal goal) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: spacingMd,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: goal.color,
            borderRadius: borderRadiusXl,
          ),
          child: Text(
            AppLocalizations.of(context).sdgGoalNumber(goal.number),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: inkOnFill(goal.color),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: spacingSm),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: spacingMd,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: borderRadiusXl,
          ),
          child: Text(
            AppLocalizations.of(context).sdgBadge,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
      ],
    );
  }

  Widget _buildGoalNavigation(BuildContext context, SdgGoal goal) {
    final prevNumber = goal.number == AppConstants.sdgMinGoal
        ? AppConstants.sdgMaxGoal
        : goal.number - 1;
    final nextNumber = goal.number == AppConstants.sdgMaxGoal
        ? AppConstants.sdgMinGoal
        : goal.number + 1;
    final sdgData = ref.watch(sdgGoalsDataProvider).value!;
    final prevGoal = sdgData.goalMap[prevNumber] ?? sdgData.goals.first;
    final nextGoal = sdgData.goalMap[nextNumber] ?? sdgData.goals.first;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _GoalNavButton(
          goal: prevGoal,
          isPrevious: true,
          onTap: () =>
              context.pushReplacement(appRoutes.sdgDetail(prevGoal.number)),
        ),
        _GoalNavButton(
          goal: nextGoal,
          isPrevious: false,
          onTap: () =>
              context.pushReplacement(appRoutes.sdgDetail(nextGoal.number)),
        ),
      ],
    );
  }
}

class _GoalNavButton extends StatelessWidget {
  const _GoalNavButton({
    required this.goal,
    required this.isPrevious,
    required this.onTap,
  });

  final SdgGoal goal;
  final bool isPrevious;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    return Material(
      color: goal.color.withValues(alpha: opacityFaint),
      borderRadius: borderRadiusMd,
      child: InkWell(
        onTap: onTap,
        borderRadius: borderRadiusMd,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: spacingMd,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isPrevious)
                Icon(Icons.arrow_circle_left_rounded, color: color, size: 22),
              if (isPrevious) const SizedBox(width: 6),
              Text(
                '${goal.number}',
                semanticsLabel: AppLocalizations.of(context).sdgGoalNumberTitle(
                  goal.number,
                  goal.shortTitle(Localizations.localeOf(context).languageCode),
                ),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (!isPrevious) const SizedBox(width: 6),
              if (!isPrevious)
                Icon(Icons.arrow_circle_right_rounded, color: color, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}
