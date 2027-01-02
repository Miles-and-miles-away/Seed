import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_image.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';
import 'package:seed_app/shared/widgets/confetti_painter.dart';

/// Dialog shown when the user reaches a weekly streak milestone.
///
/// Features:
/// - Celebration animation with confetti
/// - Mascot display
/// - Week count and days display
/// - Encouraging message
class StreakMilestoneDialog extends ConsumerStatefulWidget {
  const StreakMilestoneDialog({
    required this.weekNumber,
    required this.totalDays,
    required this.onDismiss,
    super.key,
  });

  /// The milestone week number achieved (1, 2, 3, etc.).
  final int weekNumber;

  /// The total streak days.
  final int totalDays;

  /// Callback when the dialog is dismissed.
  final VoidCallback onDismiss;

  @override
  ConsumerState<StreakMilestoneDialog> createState() =>
      _StreakMilestoneDialogState();
}

class _StreakMilestoneDialogState extends ConsumerState<StreakMilestoneDialog>
    with CelebrationEntrance {
  @override
  Duration get buttonDelay => durationCelebration;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final assetPath = ref.watch(activeMascotAssetPathProvider);

    return CelebrationOverlay(
      children: [
        TimedConfettiLayer(colors: themedConfettiColors(colorScheme)),

        // Main content
        if (showContent)
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(spacingXxxl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Title
                    CelebrationTitle(l10n.streakMilestoneTitle, delay: 100.ms),

                    const SizedBox(height: spacingXxxl),

                    // Mascot with glow
                    if (assetPath != null)
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          // Glow effect
                          Container(
                                width: 160,
                                height: 160,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.gold.withValues(
                                        alpha: opacityMedium,
                                      ),
                                      blurRadius: 40,
                                      spreadRadius: 10,
                                    ),
                                  ],
                                ),
                              )
                              .animate()
                              .fadeIn(delay: 300.ms, duration: 500.ms)
                              .scale(
                                begin: const Offset(0.5, 0.5),
                                end: const Offset(1, 1),
                              ),

                          MascotImage(
                                assetPath: assetPath,
                                width: 140,
                                height: 140,
                                routine: cheer,
                              )
                              .animate()
                              .fadeIn(delay: 400.ms, duration: durationFast)
                              .scale(
                                begin: const Offset(0.3, 0.3),
                                end: const Offset(1, 1),
                                curve: Curves.elasticOut,
                                duration: 800.ms,
                              ),
                        ],
                      ),

                    const SizedBox(height: spacingXxxl),

                    CelebrationBadge(
                      icon: Icons.local_fire_department,
                      iconSize: 28,
                      label: l10n.streakMilestoneWeeks(widget.weekNumber),
                      style: theme.textTheme.titleLarge,
                      delay: 700.ms,
                    ),

                    const SizedBox(height: spacingLg),

                    // Days count
                    Text(
                      l10n.streakMilestoneDays(widget.totalDays),
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: Colors.white70,
                      ),
                      textAlign: TextAlign.center,
                    ).animate().fadeIn(delay: 900.ms, duration: 400.ms),

                    const SizedBox(height: spacingSm),

                    // Encouraging message
                    Text(
                      l10n.streakMilestoneKeepGoing,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ).animate().fadeIn(delay: 1000.ms, duration: 400.ms),

                    const SizedBox(height: spacingXxxl),

                    // Continue button
                    if (showButton)
                      CelebrationButton(
                        label: l10n.streakMilestoneContinue,
                        onPressed: widget.onDismiss,
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Shows the streak milestone celebration, then records the week as
/// seen however the overlay closed. The write is not awaited: offline it
/// only completes on server ack.
Future<void> showStreakMilestoneCelebration(
  BuildContext context,
  WidgetRef ref, {
  required int weekNumber,
  required int totalDays,
}) async {
  final settings = ref.read(settingsProvider.notifier);
  await showCelebrationOverlay(
    context,
    (onDismiss) => StreakMilestoneDialog(
      weekNumber: weekNumber,
      totalDays: totalDays,
      onDismiss: onDismiss,
    ),
  );
  unawaited(settings.markMilestoneSeen(weekNumber));
}
