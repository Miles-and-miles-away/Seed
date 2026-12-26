import 'package:flutter/material.dart' hide Durations;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/app_logger.dart';
import 'package:seed_app/features/eco_dex/data/models/eco_dex_entry_model.dart';
import 'package:seed_app/features/eco_dex/presentation/providers/eco_dex_providers.dart';
import 'package:seed_app/features/eco_dex/presentation/widgets/eco_dex_entry_image.dart';
import 'package:seed_app/features/mascot/mascot.dart';
import 'package:seed_app/features/progress/presentation/screens/progress_screen.dart';
import 'package:seed_app/shared/widgets/balanced_text.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';
import 'package:seed_app/shared/widgets/confetti_painter.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

const _mascotSize = 120.0;

/// Full-screen celebration shown when the user discovers an Eco-Dex
/// entry. The fact itself is the reward, so it takes center stage.
/// Dismissed only via the acknowledge button -- no auto-dismiss timer
/// so a user who looks away will not silently lose the moment.
///
/// Use [showEcoDexCelebrations] (below) rather than instantiating
/// this widget directly; that helper handles the sequential queue
/// and "+N more" hint.
class EcoDexCelebrationScreen extends ConsumerWidget {
  const EcoDexCelebrationScreen({
    required this.entry,
    required this.onDismiss,
    super.key,
    this.remainingInQueue = 0,
    this.onSeeAll,
  });

  final EcoDexEntry entry;
  final VoidCallback onDismiss;

  /// How many more celebrations are queued behind this one. Drives
  /// the "+N more" hint so the user knows what they are about to see.
  final int remainingInQueue;

  /// Leaves the queue for the Eco-Dex. Offered while more entries wait.
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mascot = ref.watch(activeMascotAssetPathProvider);
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;

    return CelebrationOverlay(
      children: [
        const TimedConfettiLayer(),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: spacingXxl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CelebrationTitle(l10n.ecoDexDiscoveryTitle),
                  const SizedBox(height: spacingSm),
                  // The unlock condition sits directly under the title:
                  // it is the answer to "what did I just do?".
                  BalancedText(
                    entry.hint(locale),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white.withValues(alpha: opacityHeavy),
                    ),
                    textAlign: TextAlign.center,
                  ).animate().fadeIn(delay: 200.ms, duration: 400.ms),
                  const SizedBox(height: spacingXxl),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                            width: 140,
                            height: 140,
                            padding: const EdgeInsets.all(spacingLg),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: ClipOval(
                              child: EcoDexEntryImage(
                                iconName: entry.iconName,
                                size: 96,
                              ),
                            ),
                          )
                          .animate()
                          .fadeIn(duration: durationFast)
                          .scale(
                            begin: const Offset(0.3, 0.3),
                            end: const Offset(1, 1),
                            curve: Curves.elasticOut,
                            duration: 800.ms,
                          ),
                      if (mascot != null)
                        MascotImage(
                          assetPath: mascot,
                          width: _mascotSize,
                          height: _mascotSize,
                          hero: true,
                          play: const [MascotGesture.sparkle],
                        ).animate().fadeIn(duration: durationFast),
                    ],
                  ),
                  const SizedBox(height: spacingXxl),
                  Text(
                    l10n.ecoDexEntryTitle(entry.name(locale)),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ).animate().fadeIn(delay: 200.ms, duration: 400.ms),
                  const SizedBox(height: spacingMd),
                  PhraseText(
                    entry.fact(locale),
                    minLineWidth: phraseNarrowestScreenWidth - 2 * spacingXxl,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: Colors.white.withValues(alpha: opacityHeavy),
                    ),
                    textAlign: TextAlign.center,
                  ).animate().fadeIn(delay: 300.ms, duration: 400.ms),
                  const SizedBox(height: spacingHuge),
                  CelebrationButton(
                    label: l10n.ecoDexDiscoveryAcknowledge,
                    onPressed: onDismiss,
                    delay: 800.ms,
                  ),
                  if (remainingInQueue > 0) ...[
                    const SizedBox(height: spacingMd),
                    Text(
                      l10n.ecoDexDiscoveryMoreQueued(remainingInQueue),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: opacityMedium),
                      ),
                    ).animate().fadeIn(delay: 900.ms, duration: 400.ms),
                    if (onSeeAll != null)
                      TextButton(
                        onPressed: onSeeAll,
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                        ),
                        child: Text(l10n.factGamesGoToEcoDex),
                      ).animate().fadeIn(delay: 900.ms, duration: 400.ms),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Shows each entry in [entries] sequentially. Each celebration is
/// acknowledged via its button before the next is shown, unless the user
/// leaves for the Eco-Dex. Returns once the queue is empty.
Future<void> showEcoDexCelebrations(
  BuildContext context, {
  required List<EcoDexEntry> entries,
}) async {
  if (entries.isEmpty) return;

  for (var i = 0; i < entries.length; i++) {
    if (!context.mounted) return;
    final remaining = entries.length - i - 1;
    var seeAll = false;
    await showCelebrationOverlay(
      context,
      (onDismiss) => EcoDexCelebrationScreen(
        entry: entries[i],
        remainingInQueue: remaining,
        onDismiss: onDismiss,
        onSeeAll: () {
          seeAll = true;
          onDismiss();
        },
      ),
    );
    if (!seeAll) continue;
    if (!context.mounted) return;
    // Leaving would drop the celebrations of other callers.
    await celebrationsDone(context);
    if (!context.mounted) return;
    context.go('${appRoutes.progress}?tab=$progressTabEcoDex');
    return;
  }
}

/// Records newly unlocked Eco-Dex entries, celebrates the ones no other
/// caller has claimed, and returns every unlocked id. See
/// [EcoDexDiscoveryNotifier.discoverNewEntries] for [minActionsCount].
Future<List<String>> discoverAndCelebrateEcoDex(
  BuildContext context,
  WidgetRef ref, {
  int? minActionsCount,
}) async {
  try {
    final (:unlocked, :claimed) = await ref
        .read(ecoDexDiscoveryProvider.notifier)
        .discoverNewEntries(minActionsCount: minActionsCount);
    if (claimed.isEmpty || !context.mounted) return unlocked;
    final ecoDex = await ref.read(ecoDexDataProvider.future);
    final byId = {for (final e in ecoDex.entries) e.id: e};
    final entries = claimed.map((id) => byId[id]).whereType<EcoDexEntry>();
    if (!context.mounted) return unlocked;
    await showEcoDexCelebrations(context, entries: entries.toList());
    return unlocked;
  } on Object catch (error, stack) {
    // A failed discovery must not stop the log flow behind it.
    appLogger.error(
      'Eco-Dex discovery failed',
      error: error,
      stackTrace: stack,
    );
    return const [];
  }
}
