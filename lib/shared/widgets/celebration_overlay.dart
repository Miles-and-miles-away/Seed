import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Durations;
import 'package:flutter_animate/flutter_animate.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/core/utils/haptics.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

/// Full-screen scaffold shared by every celebration overlay: a transparent
/// [Material], a dark fade-in backdrop, and a [Stack] for the caller's
/// animated layers. The backdrop sits in its own [RepaintBoundary] so the
/// fade does not invalidate the animated content above it (Impeller).
class CelebrationOverlay extends StatelessWidget {
  const CelebrationOverlay({
    required this.children,
    this.clearRect,
    this.clearRadius,
    super.key,
  });

  /// Layers stacked above the backdrop, in paint order.
  final List<Widget> children;

  /// Screen rect the backdrop leaves clear, full width, so the surface
  /// being explained stays visible. Null covers everything.
  final Rect? clearRect;

  /// Leaves only [clearRect] itself clear, with these corners.
  final BorderRadius? clearRadius;

  @override
  Widget build(BuildContext context) {
    final backdrop = RepaintBoundary(
      child: Container(
        color: Colors.black.withValues(alpha: opacityNearOpaque),
      ).animate().fadeIn(duration: durationNormal),
    );
    final clear = clearRect;
    final radius = clearRadius;
    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          if (clear == null)
            backdrop
          else if (radius != null)
            ClipPath(clipper: _Around(radius.toRRect(clear)), child: backdrop)
          else ...[
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: clear.top,
              child: backdrop,
            ),
            Positioned(
              top: clear.bottom,
              left: 0,
              right: 0,
              bottom: 0,
              child: backdrop,
            ),
          ],
          ...children,
        ],
      ),
    );
  }
}

class _Around extends CustomClipper<Path> {
  const _Around(this.hole);

  final RRect hole;

  @override
  Path getClip(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addRRect(hole);

  @override
  bool shouldReclip(_Around old) => old.hole != hole;
}

/// Bold white headline that fades in and drops into place after [delay].
/// Its text scale is limited, so that a long word fits a narrow screen.
class CelebrationTitle extends StatelessWidget {
  const CelebrationTitle(this.text, {this.delay = Duration.zero, super.key});

  static const double _maxTextScale = 1.2;
  static const double _minLineWidth =
      phraseNarrowestScreenWidth - 2 * spacingXxl;

  final String text;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    return PhraseText(
          text,
          minLineWidth: _minLineWidth,
          textScaler: MediaQuery.textScalerOf(
            context,
          ).clamp(maxScaleFactor: _maxTextScale),
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        )
        .animate()
        .fadeIn(delay: delay, duration: 400.ms)
        .slideY(begin: -0.2, end: 0);
  }
}

/// Large pill-shaped dismiss button that fades in and rises into place
/// once [delay] has elapsed.
class CelebrationButton extends StatelessWidget {
  const CelebrationButton({
    required this.label,
    required this.onPressed,
    this.delay = Duration.zero,
    super.key,
  });

  final String label;
  final VoidCallback onPressed;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(
          horizontal: spacingHuge,
          vertical: spacingLg,
        ),
        shape: RoundedRectangleBorder(borderRadius: borderRadiusLg),
      ),
      child: Text(label, textAlign: TextAlign.center),
    ).animate(delay: delay).fadeIn(duration: 400.ms).slideY(begin: 0.3, end: 0);
  }
}

/// Gold pill with an [icon] and a [label] that pops into place after
/// [delay]. [style] sets the label's size.
class CelebrationBadge extends StatelessWidget {
  const CelebrationBadge({
    required this.icon,
    required this.iconSize,
    required this.label,
    required this.style,
    required this.delay,
    super.key,
  });

  final IconData icon;
  final double iconSize;
  final String label;
  final TextStyle? style;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    final ink = inkOnFill(AppColors.gold);
    return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: spacingXxl,
            vertical: spacingMd,
          ),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.gold, AppColors.celebrationOrange],
            ),
            borderRadius: borderRadiusXxl,
            boxShadow: [
              BoxShadow(
                color: AppColors.gold.withValues(alpha: opacityMedium),
                blurRadius: 16,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: ink, size: iconSize),
              const SizedBox(width: spacingSm),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: style?.copyWith(
                    color: ink,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        )
        .animate()
        .fadeIn(delay: delay, duration: durationFast)
        .scale(
          begin: const Offset(0.5, 0.5),
          end: const Offset(1, 1),
          curve: Curves.elasticOut,
        );
  }
}

/// Reveals a celebration in two steps: its content after a short pause,
/// then its dismiss button after [buttonDelay].
mixin CelebrationEntrance<T extends StatefulWidget> on State<T> {
  bool showContent = false;
  bool showButton = false;

  Duration get buttonDelay => durationShowcase;

  @override
  void initState() {
    super.initState();
    unawaited(_reveal());
  }

  Future<void> _reveal() async {
    await Future<void>.delayed(durationNormal);
    if (mounted) setState(() => showContent = true);
    await Future<void>.delayed(buttonDelay);
    if (mounted) setState(() => showButton = true);
  }
}

/// Full-size column for a celebration body. Free space is split evenly
/// between [children], as equal [Spacer]s would (a `SizedBox.shrink()`
/// adds one more share), and the body scrolls instead of overflowing
/// when large text does not fit.
class CelebrationScrollBody extends StatelessWidget {
  const CelebrationScrollBody({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: constraints.maxWidth,
            minHeight: constraints.maxHeight,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: children,
          ),
        ),
      ),
    );
  }
}

final _celebrationQueues = Expando<Future<void>>();
final _celebrationCounts = Expando<ValueNotifier<int>>();

ValueNotifier<int> _countOn(NavigatorState navigator) =>
    _celebrationCounts[navigator] ??= ValueNotifier(0);

/// Presents [builder]'s widget as a full-screen celebration: transparent
/// barrier, no transition, dismiss wired to pop. The shared launcher every
/// `show*Celebration` helper delegates to. The dismiss callback pops once:
/// a rapid double tap must not pop the dialog and then the route beneath.
///
/// Celebrations on one root navigator show one at a time, in call order.
/// The future completes when this one closes, or at once when [context]
/// is gone by its turn. [haptic] is off for overlays that only explain.
Future<void> showCelebrationOverlay(
  BuildContext context,
  Widget Function(VoidCallback onDismiss) builder, {
  bool haptic = true,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final previous = _celebrationQueues[navigator] ?? Future<void>.value();
  final count = _countOn(navigator)..value += 1;
  final shown = previous.then((_) {
    if (!context.mounted) return null;
    var dismissed = false;
    if (haptic) hapticMedium();
    return showGeneralDialog<void>(
      context: context,
      barrierColor: Colors.transparent,
      transitionDuration: Duration.zero,
      pageBuilder: (context, _, _) => builder(() {
        if (dismissed) return;
        dismissed = true;
        Navigator.of(context).pop();
      }),
    );
  });
  _celebrationQueues[navigator] = shown
      .catchError((Object _) {})
      .whenComplete(() => count.value--);
  return shown;
}

/// How many celebrations are showing or queued on [context]'s root
/// navigator. Lesser reactions stand aside while it is above zero.
ValueListenable<int> celebrationsPending(BuildContext context) =>
    _countOn(Navigator.of(context, rootNavigator: true));

/// Completes once no celebration is showing or queued on [context]'s root
/// navigator, those queued during the wait included.
Future<void> celebrationsDone(BuildContext context) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  Future<void>? awaited;
  while (awaited != _celebrationQueues[navigator]) {
    awaited = _celebrationQueues[navigator];
    await awaited;
  }
}
