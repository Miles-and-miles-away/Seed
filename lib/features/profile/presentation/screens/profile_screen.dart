import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/core/theme/text_styles.dart';
import 'package:seed_app/core/utils/helpers.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/eco_dex/presentation/widgets/profile_eco_dex_section.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/settings/settings.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';
import 'package:seed_app/shared/providers/day_change_provider.dart';
import 'package:seed_app/shared/services/streak_service.dart';
import 'package:seed_app/shared/widgets/stage_badge.dart';
import 'package:seed_app/shared/widgets/widgets.dart';
import '../providers/profile_providers.dart';
import '../widgets/my_goal_card.dart';

const _listIconSize = 24.0;

/// Mascot row title width at 320pt: page padding, the tile's 16 and 24
/// padding, and the leading and trailing icons with their gaps.
const _mascotLinkMinLineWidth =
    phraseNarrowestScreenWidth -
    3 * spacingLg -
    spacingXxl -
    2 * (_listIconSize + spacingLg);

/// User profile screen displaying stats, level progress, and discoveries.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final colorScheme = theme.colorScheme;

    final userAsync = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.profileTitle),
        actions: const [SettingsIconButton()],
      ),
      body: userAsync.when(
        data: (user) {
          if (user == null) return const _ProfileSkeleton();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(spacingLg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // User header
                _buildUserHeader(context, theme, colorScheme, user, l10n),

                const SizedBox(height: spacingXxl),

                // Level progress
                _buildLevelSection(ref, theme, colorScheme, user, l10n),

                const SizedBox(height: spacingXxl),
                const MyGoalCard(),

                if (ref.watch(hasMascotProvider)) ...[
                  const SizedBox(height: spacingXxl),
                  _buildMascotLink(context, ref, theme, l10n),
                ],

                const SizedBox(height: spacingXxl),

                // Statistics section
                _buildStatsSection(ref, theme, colorScheme, user, l10n),

                const SizedBox(height: spacingXxl),

                const ProfileEcoDexSection(),

                const SizedBox(height: spacingXxl),

                // Sign out button
                OutlinedButton.icon(
                  onPressed: () => _confirmSignOut(context, ref, l10n),
                  icon: const Icon(Icons.logout),
                  label: Text(l10n.authLogout),
                ),
              ],
            ),
          );
        },
        loading: () => const _ProfileSkeleton(),
        error: (_, _) => Center(
          child: ErrorDisplay(
            onRetry: () => ref.invalidate(currentUserProvider),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmSignOut(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      message: l10n.authLogoutConfirm,
      confirmLabel: l10n.authLogout,
    );
    if (!context.mounted) return;
    if (confirmed) await ref.read(authProvider.notifier).signOut();
  }

  Widget _buildUserHeader(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme,
    AppUserModel user,
    AppLocalizations l10n,
  ) {
    final displayName = user.displayName ?? user.email.split('@').first;
    final locale = Localizations.localeOf(context).toString();

    return Container(
      padding: const EdgeInsets.all(spacingXl),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer,
        borderRadius: borderRadiusXl,
      ),
      child: Row(
        children: [
          // Avatar
          CircleAvatar(
            radius: 40,
            backgroundColor: colorScheme.primary,
            backgroundImage: user.photoUrl != null
                ? CachedNetworkImageProvider(user.photoUrl!)
                : null,
            child: user.photoUrl == null
                ? Text(
                    displayName.isEmpty ? '?' : displayName[0].toUpperCase(),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: colorScheme.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: spacingLg),
          // User info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: spacingXs),
                Text(
                  user.email,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onPrimaryContainer.withValues(
                      alpha: opacityStrong,
                    ),
                  ),
                ),
                if (user.createdAt != null) ...[
                  const SizedBox(height: spacingSm),
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 14,
                        color: colorScheme.onPrimaryContainer.withValues(
                          alpha: opacityStrong,
                        ),
                      ),
                      const SizedBox(width: spacingSm),
                      Expanded(
                        child: Text(
                          l10n.profileMemberSinceDate(
                            DateFormat.yMMMd(locale).format(user.createdAt!),
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onPrimaryContainer.withValues(
                              alpha: opacityStrong,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLevelSection(
    WidgetRef ref,
    ThemeData theme,
    ColorScheme colorScheme,
    AppUserModel user,
    AppLocalizations l10n,
  ) {
    final levelProgress = ref.watch(levelProgressProvider);
    final pointsToNext = ref.watch(pointsToNextLevelProvider);
    final evolutionStage = ref.watch(evolutionStageProvider);

    return Container(
      padding: const EdgeInsets.all(spacingXl),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: borderRadiusXl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Level and points header
          // The stage badge drops to its own line when the row is tight.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: spacingSm,
            runSpacing: spacingSm,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.levelLabel(user.level),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: spacingXs),
                  Text(
                    l10n.pointsLabel(user.points),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              StageBadge(
                label: l10n.profileEvolutionStage(evolutionStage),
                background: colorScheme.tertiaryContainer,
                foreground: colorScheme.onTertiaryContainer,
                iconColor: colorScheme.tertiary,
              ),
            ],
          ),

          const SizedBox(height: spacingXl),

          // Level progress bar
          LevelProgressBar(progress: levelProgress, currentLevel: user.level),

          const SizedBox(height: spacingSm),

          // Points to next level
          Text(
            l10n.profileNextLevel(pointsToNext),
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildMascotLink(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
  ) {
    final mascot = ref.watch(activeMascotProvider).value;
    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: borderRadiusXl),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Icon(Icons.pets, color: theme.colorScheme.primary),
        title: PhraseText(
          l10n.mascotLinkTitle,
          minLineWidth: _mascotLinkMinLineWidth,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: mascot == null ? null : Text(mascot.name),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push(appRoutes.mascot),
      ),
    );
  }

  Widget _buildStatsSection(
    WidgetRef ref,
    ThemeData theme,
    ColorScheme colorScheme,
    AppUserModel user,
    AppLocalizations l10n,
  ) {
    final totalCo2 = ref.watch(totalCo2SavedProvider);
    final totalActions = ref.watch(totalActionsCountProvider);
    final daysSinceJoined = ref.watch(daysSinceJoinedProvider);
    // Rebuilds at midnight, so a streak broken overnight reads 0.
    ref.watch(dayChangeProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.profileStats.toUpperCase(), style: theme.overline),
        const SizedBox(height: spacingMd),

        // First row: Current streak & Longest streak
        Row(
          children: [
            Expanded(
              child: StatCard(
                icon: Icons.local_fire_department,
                // displayedStreak shows 0 once a missed day has already
                // broken the streak (the stored value is only corrected
                // at the next log).
                value:
                    '${displayedStreak(storedStreak: user.currentStreak, lastActionDate: user.lastActionDate, lastActionUtcOffsetMinutes: user.lastActionUtcOffsetMinutes, lastActionDay: user.lastActionDay, now: ref.watch(clockProvider)())}',
                label: l10n.profileCurrentStreak,
                iconColor: readableTextColor(
                  AppColors.streak,
                  theme.brightness,
                  large: true,
                ),
              ),
            ),
            const SizedBox(width: spacingMd),
            Expanded(
              child: StatCard(
                icon: Icons.emoji_events,
                value: '${user.longestStreak}',
                label: l10n.profileLongestStreak,
                iconColor: readableTextColor(AppColors.gold, theme.brightness),
              ),
            ),
          ],
        ),

        const SizedBox(height: spacingMd),

        // Second row: Total CO2 & Total actions
        Row(
          children: [
            Expanded(
              child: StatCard(
                icon: Icons.eco,
                value: formatCO2Compact(totalCo2, l10n.localeName),
                label: l10n.profileTotalCO2,
                iconColor: colorScheme.primary,
              ),
            ),
            const SizedBox(width: spacingMd),
            Expanded(
              child: StatCard(
                icon: Icons.check_circle,
                value: '$totalActions',
                label: l10n.profileTotalActions,
                iconColor: colorScheme.secondary,
              ),
            ),
          ],
        ),

        const SizedBox(height: spacingMd),

        // Days active (single card)
        StatCard(
          icon: Icons.calendar_month,
          value: l10n.profileDaysActive(daysSinceJoined),
          label: l10n.profileMemberSince,
          iconColor: colorScheme.tertiary,
        ),
      ],
    );
  }
}

/// Approximates the header, level card, goal and mascot rows, and stat cards.
class _ProfileSkeleton extends StatelessWidget {
  const _ProfileSkeleton();

  static const double _headerHeight = 120;
  static const double _levelHeight = 181;
  static const double _goalRowHeight = 80;
  static const double _mascotRowHeight = 72;
  static const double _statCardHeight = 121;
  static const _statCardCount = 5;

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      physics: NeverScrollableScrollPhysics(),
      padding: EdgeInsets.all(spacingLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SkeletonLine(width: double.infinity, height: _headerHeight),
          SizedBox(height: spacingXxl),
          SkeletonLine(width: double.infinity, height: _levelHeight),
          SizedBox(height: spacingXxl),
          SkeletonLine(width: double.infinity, height: _goalRowHeight),
          SizedBox(height: spacingXxl),
          SkeletonLine(width: double.infinity, height: _mascotRowHeight),
          SizedBox(height: spacingXxl),
          SkeletonGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisExtent: _statCardHeight,
              mainAxisSpacing: spacingMd,
              crossAxisSpacing: spacingMd,
            ),
            itemCount: _statCardCount,
          ),
        ],
      ),
    );
  }
}
