import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/core/utils/external_link.dart';
import 'package:seed_app/core/utils/helpers.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/challenge/challenge.dart';
import 'package:seed_app/features/eco_dex/presentation/widgets/eco_dex_next_up_section.dart';
import 'package:seed_app/features/eco_fact/presentation/widgets/mail_icon_button.dart';
import 'package:seed_app/features/garden/garden.dart';
import 'package:seed_app/features/home/presentation/providers/home_providers.dart';
import 'package:seed_app/features/home/presentation/widgets/mascot_sign.dart';
import 'package:seed_app/features/home/presentation/widgets/refused_actions_banner.dart';
import 'package:seed_app/features/home/presentation/widgets/sync_icon_button.dart';
import 'package:seed_app/features/mascot/mascot.dart';
import 'package:seed_app/features/profile/presentation/providers/profile_providers.dart';
import 'package:seed_app/features/sdg/presentation/providers/sdg_providers.dart';
import 'package:seed_app/features/sdg/presentation/widgets/sdg_carousel.dart';
import 'package:seed_app/features/settings/settings.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';
import 'package:seed_app/shared/providers/day_change_provider.dart';
import 'package:seed_app/shared/services/streak_service.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';
import 'package:seed_app/shared/widgets/level_progress_bar.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';
import 'package:seed_app/shared/widgets/stage_badge.dart';

const _mascotSize = 160.0;

/// The main home screen of the Seed app
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final hasMascot = ref.watch(hasMascotProvider);
    final mascotsLoaded = ref.watch(
      allMascotsProvider.select((mascots) => mascots.hasValue),
    );
    final level = ref.watch(currentUserProvider.select((u) => u.value?.level));

    return WalkthroughTrigger(
      item: WalkthroughItem.intro,
      child: Scaffold(
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              // App bar
              SliverAppBar(
                floating: true,
                title: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.eco, color: theme.colorScheme.primary),
                    const SizedBox(width: spacingSm),
                    Text(l10n.appTitle),
                  ],
                ),
                centerTitle: true,
                actions: const [
                  SyncIconButton(),
                  MailIconButton(),
                  SettingsIconButton(),
                ],
              ),

              const PinnedHeaderSliver(child: RefusedActionsBanner()),

              // Main content
              SliverPadding(
                padding: const EdgeInsets.all(spacingXxl),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Mascot section or selection prompt
                    if (hasMascot)
                      _buildMascotSection(context, ref)
                    else if (mascotsLoaded)
                      _buildMascotSelectionPrompt(context, ref, l10n),
                    const SizedBox(height: spacingMd),

                    if (level != null) ...[
                      LevelProgressBar(
                        progress: ref.watch(levelProgressProvider),
                        currentLevel: level,
                        height: 8,
                      ),
                      const SizedBox(height: spacingMd),
                    ],

                    const DryPlantsCard(),
                    const WalkthroughShimmer(
                      item: WalkthroughItem.dailyChallenge,
                      child: DailyChallengeCard(),
                    ),
                    const SizedBox(height: spacingMd),
                    const WalkthroughRemainingCard(),
                    const MultiDayChallengeCard(),
                    const SizedBox(height: spacingMd),
                    const EcoDexNextUpSection(maxItems: 1),
                    const SizedBox(height: spacingXxl),

                    // SDG Section header
                    Text(
                      l10n.homeExploreGoals,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: spacingSm),
                    PhraseText(
                      l10n.homeExploreGoalsSubtitle,
                      minLineWidth: phraseNarrowestScreenWidth - 2 * spacingXxl,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ]),
                ),
              ),

              // SDG Carousel (infinite scroll)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: SdgCarousel.heightFor(
                    MediaQuery.textScalerOf(context),
                  ),
                  child: WalkthroughShimmer(
                    item: WalkthroughItem.sdg,
                    child: SdgCarousel(
                      goals: ref.watch(sdgGoalsDataProvider).value?.goals ?? [],
                      locale: Localizations.localeOf(context).languageCode,
                      resetSignal: ref.watch(homeVisitSignalProvider),
                      onGoalTap: (goal) {
                        context.push(appRoutes.sdgDetail(goal.number));
                      },
                    ),
                  ),
                ),
              ),

              // Learn more at UN.org
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: spacingXxl,
                  vertical: spacingLg,
                ),
                sliver: SliverToBoxAdapter(child: _buildLearnMoreLink(context)),
              ),

              // Bottom padding
              const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMascotSection(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;

    final (mascotName, mascotLevel) = ref.watch(
      activeMascotProvider.select(
        (m) => (m.value?.name ?? '', m.value?.mascotLevel ?? 1),
      ),
    );
    final (streak, lastActionDate, lastOffset, lastDay, points) = ref.watch(
      currentUserProvider.select((async) {
        final user = async.value;
        return (
          user?.currentStreak ?? 0,
          user?.lastActionDate,
          user?.lastActionUtcOffsetMinutes,
          user?.lastActionDay ?? '',
          user?.points ?? 0,
        );
      }),
    );
    final stageName = ref.watch(stageLocalizedNameProvider(locale));
    // Rebuilds at midnight, so a streak broken overnight reads 0.
    ref.watch(dayChangeProvider);
    final introPending = ref.watch(
      walkthroughPendingProvider(WalkthroughItem.intro),
    );

    return MascotHousing(
      child: MascotGreetingBubble(
        size: _mascotSize,
        details: Padding(
          padding: const EdgeInsets.only(top: spacingMd),
          child: Column(
            children: [
              // Mascot name
              Text(
                mascotName,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),

              const SizedBox(height: spacingXs),

              // Evolution stage badge
              StageBadge(
                label: stageName == null
                    ? l10n.levelLabel(mascotLevel)
                    : l10n.stageWithLevel(stageName, mascotLevel),
                background: colorScheme.primary.withValues(
                  alpha: opacitySubtle,
                ),
                foreground: colorScheme.primary,
              ),

              const SizedBox(height: spacingLg),

              // Quick stats row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildQuickStat(
                    context,
                    Icons.local_fire_department,
                    // displayedStreak shows 0 once a missed day has
                    // already broken the streak (the stored value is
                    // only corrected at the next log).
                    '${displayedStreak(storedStreak: streak, lastActionDate: lastActionDate, lastActionUtcOffsetMinutes: lastOffset, lastActionDay: lastDay, now: ref.watch(clockProvider)())}',
                    l10n.profileCurrentStreak,
                    readableTextColor(
                      AppColors.streak,
                      theme.brightness,
                      large: true,
                    ),
                  ),
                  _buildQuickStat(
                    context,
                    Icons.star_outline,
                    formatDecimal(points, locale, maxDigits: 0),
                    l10n.homePoints,
                    colorScheme.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
        child: switch (ref.watch(mascotAsleepProvider)) {
          null => const SizedBox.square(dimension: _mascotSize),
          true => MascotSign(
            size: _mascotSize,
            back:
                ref.watch(dailyGreetingDueProvider) &&
                ref.watch(returningAfterBreakProvider),
            onTap: () => context.push(appRoutes.garden),
          ),
          false => Semantics(
            container: true,
            button: true,
            label: l10n.mascotLinkTitle,
            child: GestureDetector(
              onTap: () => context.push(appRoutes.mascot),
              // A celebration covers the hero, so its ticker stops.
              child: ValueListenableBuilder<int>(
                valueListenable: celebrationsPending(context),
                builder: (context, pending, child) =>
                    TickerMode(enabled: pending == 0, child: child!),
                child: MascotDisplay(
                  size: _mascotSize,
                  idles: true,
                  drowsy:
                      ref.watch(isBedTimeProvider) &&
                      ref.watch(mascotKeptUpProvider) == false,
                  greets: !introPending,
                ),
              ),
            ),
          ),
        },
      ),
    );
  }

  Widget _buildQuickStat(
    BuildContext context,
    IconData icon,
    String value,
    String label,
    Color iconColor,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: iconColor),
            const SizedBox(width: spacingSm),
            Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onPrimaryContainer,
              ),
            ),
          ],
        ),
        const SizedBox(height: spacingXxs),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: colorScheme.onPrimaryContainer.withValues(
              alpha: opacityStrong,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMascotSelectionPrompt(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final firstStage = ref
        .watch(mascotSpeciesDataProvider)
        .value
        ?.first
        .evolutionStages
        .first;

    return Container(
      padding: const EdgeInsets.all(spacingXxl),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colorScheme.primaryContainer,
            colorScheme.secondaryContainer,
          ],
        ),
        borderRadius: borderRadiusXxl,
      ),
      child: Column(
        children: [
          // Preview mascot
          MascotAvatar(
            assetPath:
                firstStage?.assetPath ?? 'assets/images/mascot/seed_stage1.svg',
          ),

          const SizedBox(height: spacingLg),

          Text(
            l10n.mascotSelectionTitle,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: colorScheme.onPrimaryContainer,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: spacingSm),

          PhraseText(
            l10n.mascotSelectionSubtitle,
            minLineWidth: phraseNarrowestScreenWidth - 4 * spacingXxl,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onPrimaryContainer.withValues(
                alpha: opacityHeavy,
              ),
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: spacingLg),

          FilledButton.icon(
            onPressed: () => context.push(appRoutes.mascotSelection),
            icon: const Icon(Icons.pets),
            label: Text(l10n.mascotSelectionConfirm),
          ),
        ],
      ),
    );
  }

  Widget _buildLearnMoreLink(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: TextButton(
        onPressed: () => openExternalUrl(context, AppConstants.sdgGoalsUrl),
        child: Text(
          '${AppLocalizations.of(context).homeLearnMore} $externalLinkChar',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
