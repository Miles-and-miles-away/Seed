import 'dart:async';

import 'package:flutter/material.dart' hide Durations;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart';
import 'package:seed_app/features/mascot/presentation/drawn/reveal_effects.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';
import 'package:seed_app/shared/widgets/confetti_painter.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';
import '../providers/mascot_providers.dart';
import 'mascot_image.dart';

/// Full-screen celebration overlay shown when the mascot evolves to a new stage.
///
/// Features:
/// - Dramatic entrance animation
/// - Confetti/sparkle particle effects
/// - Smoke that hides the old stage and clears on the new one
/// - Stage name reveal
/// - Dismiss button
class EvolutionCelebration extends ConsumerStatefulWidget {
  const EvolutionCelebration({required this.onDismiss, super.key});

  /// Callback when the celebration is dismissed.
  final VoidCallback onDismiss;

  @override
  ConsumerState<EvolutionCelebration> createState() =>
      _EvolutionCelebrationState();
}

class _EvolutionCelebrationState extends ConsumerState<EvolutionCelebration>
    with CelebrationEntrance {
  static const double _mascotSize = 160;
  static final Duration _glowDelay = Duration(
    milliseconds: (smokeSwapSeconds * 1000).round(),
  );

  /// What the mascot can do from [stage] on, or null for nothing new.
  static String? _learned(
    AppLocalizations l10n,
    String name,
    String? speciesId,
    int stage,
  ) => switch ((speciesId, stage)) {
    ('fungi', 2) => l10n.evolutionLearnedSpores(name),
    (_, 2) => l10n.evolutionLearnedGiggle(name),
    ('coral', 3) => l10n.evolutionLearnedFish(name),
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;

    final assetPath = ref.watch(activeMascotAssetPathProvider);
    final stageName = ref.watch(stageLocalizedNameProvider(locale));
    final species = ref.watch(activeSpeciesProvider);
    final currentStage = ref.watch(activeMascotStageProvider);
    final mascotName = ref.watch(
      activeMascotProvider.select((a) => a.value?.name),
    );

    final learned = _learned(l10n, mascotName ?? '', species?.id, currentStage);

    // Get the previous stage asset path
    String? previousAssetPath;
    if (species != null && currentStage > 1) {
      final previousStageIndex = currentStage - 2; // 0-indexed
      if (previousStageIndex < species.evolutionStages.length) {
        previousAssetPath =
            species.evolutionStages[previousStageIndex].assetPath;
      }
    }

    final newStage = assetPath == null
        ? null
        : MascotImage(
            assetPath: assetPath,
            width: _mascotSize,
            height: _mascotSize,
            routine: evolve,
          );

    return CelebrationOverlay(
      children: [
        TimedConfettiLayer(colors: themedConfettiColors(colorScheme)),

        // Main content
        if (showContent)
          SafeArea(
            child: CelebrationScrollBody(
              children: [
                const SizedBox.shrink(),

                Column(
                  children: [
                    CelebrationTitle(l10n.evolutionTitle, delay: 100.ms),

                    const SizedBox(height: spacingSm),

                    // Mascot name
                    Text(
                      mascotName ?? '',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ).animate().fadeIn(delay: 200.ms, duration: 400.ms),
                  ],
                ),

                // Smoke hides the previous stage, then clears on the new one
                if (newStage != null)
                  SizedBox(
                    height: 200,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                              width: 180,
                              height: 180,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.gold.withValues(
                                      alpha: opacityHalf,
                                    ),
                                    blurRadius: 60,
                                    spreadRadius: 20,
                                  ),
                                ],
                              ),
                            )
                            .animate()
                            .fadeIn(delay: _glowDelay, duration: 600.ms)
                            .scale(
                              begin: const Offset(0.5, 0.5),
                              end: const Offset(1, 1),
                            ),
                        if (previousAssetPath == null)
                          newStage
                        else
                          EvolutionSmoke(
                            size: _mascotSize,
                            before: MascotImage(
                              assetPath: previousAssetPath,
                              width: _mascotSize,
                              height: _mascotSize,
                            ),
                            after: newStage,
                          ),
                      ],
                    ),
                  ),

                Column(
                  children: [
                    CelebrationBadge(
                      icon: Icons.star,
                      iconSize: 24,
                      label: stageName ?? l10n.stageFallback(currentStage),
                      style: theme.textTheme.titleMedium,
                      delay: 1000.ms,
                    ),

                    const SizedBox(height: spacingLg),

                    // Subtitle
                    PhraseText(
                      l10n.evolutionSubtitle,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: Colors.white70,
                      ),
                      textAlign: TextAlign.center,
                    ).animate().fadeIn(delay: 1100.ms, duration: 400.ms),

                    if (learned != null) ...[
                      const SizedBox(height: spacingSm),
                      PhraseText(
                        learned,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ).animate().fadeIn(delay: 1600.ms, duration: 400.ms),
                    ],
                  ],
                ),

                const SizedBox.shrink(),

                Column(
                  children: [
                    // Continue button
                    if (showButton)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: spacingHuge,
                        ),
                        child: CelebrationButton(
                          label: l10n.evolutionContinue,
                          onPressed: widget.onDismiss,
                        ),
                      ),

                    const SizedBox(height: spacingHuge),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Shows the evolution celebration, then marks the stage seen however
/// the overlay closed. The transaction is not awaited: offline it fails
/// and the celebration simply returns on the next launch.
Future<void> showEvolutionCelebration(BuildContext context, WidgetRef ref) {
  final mascots = ref.read(mascotProvider.notifier);
  return showCelebrationOverlay(
    context,
    (onDismiss) => EvolutionCelebration(onDismiss: onDismiss),
    onClosed: () => unawaited(mascots.markEvolutionSeen()),
  );
}
