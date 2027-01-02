import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/core/utils/reduce_motion.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/shared/providers/analytics_providers.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';

import '../providers/walkthrough_providers.dart';
import '../walkthrough_items.dart';
import 'walkthrough_overlay.dart';

const _shineRest = Duration(seconds: 2);
const _shineCount = 20;
const _glowBlur = 12.0;

/// Makes [child] glow gold while a new user still has to find [item]. A tap
/// then explains it. The glow must keep the state of [child], so that has a
/// global key.
class WalkthroughFind extends ConsumerWidget {
  const WalkthroughFind({required this.item, required this.child, super.key});

  final WalkthroughItem item;
  final Widget child;

  Future<void> _explain(BuildContext context, WidgetRef ref) async {
    if (celebrationsPending(context).value > 0) return;
    var closed = false;
    await showCelebrationOverlay(
      context,
      (onDismiss) => WalkthroughOverlay(
        item: item,
        onClose: ({required completed}) {
          closed = true;
          onDismiss();
        },
      ),
      haptic: false,
    );
    // A sign-out can take the card away.
    if (!closed || !context.mounted) return;
    final left = ref.read(walkthroughHuntProvider);
    if (left == null) return;
    final isLast = left.every((other) => other == item);
    final analytics = ref.read(analyticsServiceProvider);
    unawaited(analytics.logWalkthroughItemFound(item: item.name));
    if (isLast) unawaited(analytics.logWalkthroughCompleted());
    // One write, so the end is never lost between two.
    unawaited(
      ref.read(settingsProvider.notifier).markWalkthroughFound([
        item.name,
        if (isLast) ...[
          WalkthroughItem.tour.name,
          for (final feature in WalkthroughItem.features) feature.name,
        ],
      ]),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glows = ref.watch(
      walkthroughHuntProvider.select((left) => left?.contains(item) ?? false),
    );
    if (!glows) return child;
    final gold = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadiusLg,
        boxShadow: [
          BoxShadow(
            color: AppColors.gold.withValues(alpha: opacityModerate),
            blurRadius: _glowBlur,
          ),
        ],
      ),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.gold, width: ringWidth),
          borderRadius: borderRadiusLg,
        ),
        child: AbsorbPointer(child: child),
      ),
    );
    return Semantics(
      button: true,
      label: item.steps(AppLocalizations.of(context), mascotName: '')[0].title,
      excludeSemantics: true,
      onTap: () => _explain(context, ref),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _explain(context, ref),
        child: reduceMotionOf(context)
            ? gold
            : gold
                  .animate(onPlay: (shine) => shine.repeat(count: _shineCount))
                  .shimmer(
                    delay: _shineRest,
                    duration: durationCelebration,
                    color: Colors.white.withValues(alpha: opacityModerate),
                  ),
      ),
    );
  }
}

/// How many are found, and the way out of the hunt.
class WalkthroughProgress extends ConsumerWidget {
  const WalkthroughProgress({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final left = ref.watch(walkthroughHuntProvider)?.length ?? 0;
    if (left == 0) return const SizedBox.shrink();
    final total = WalkthroughItem.finds.length;
    return Row(
      children: [
        for (var i = 0; i < total; i++)
          Icon(
            i < total - left ? Icons.star : Icons.star_outline,
            color: theme.colorScheme.primary,
            size: spacingXl,
          ),
        const SizedBox(width: spacingSm),
        Expanded(
          child: Text(
            l10n.walkthroughProgress(total - left, total),
            style: theme.textTheme.bodyMedium,
          ),
        ),
        TextButton(
          onPressed: () => unawaited(skipWalkthrough(ref)),
          child: Text(l10n.buttonSkip),
        ),
      ],
    );
  }
}
