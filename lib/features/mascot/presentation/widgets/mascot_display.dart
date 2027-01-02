import 'dart:math' as math;

import 'package:flutter/material.dart' hide Durations;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/utils/reduce_motion.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gesture.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';

import '../providers/mascot_providers.dart';
import 'mascot_image.dart';

/// The furthest a figure may sit below the glow centre, as a fraction of
/// the mascot box. A lower stage is lifted to this line.
const double mascotMaxCentreDrop = 0.15;

const int _morningEndHour = 9;

const double _ground =
    DrawnMascotPainter.groundY / DrawnMascotPainter.designSize;

/// Where the feet stand in the mascot box, for a change of size.
const Alignment mascotFeet = Alignment(0, 2 * _ground - 1);

/// The upward shift, as a fraction of the mascot box, that keeps the
/// figure at [assetPath], at its [growth], within [mascotMaxCentreDrop] of
/// the centre.
double mascotCentreLift(String assetPath, {double growth = 1}) {
  final drawn = drawnMascotStage(assetPath);
  if (drawn == null) return 0;
  final centre = drawnMascotCentres[drawn.speciesId]?[drawn.stage - 1];
  if (centre == null) return 0;
  final grown = _ground - (_ground - centre) * growth;
  return math.max(0, grown - 0.5 - mascotMaxCentreDrop);
}

/// Displays the user's mascot as the hero: idle motion, pointer gaze and
/// the smile from [mascotSmileTriggerProvider].
class MascotDisplay extends ConsumerStatefulWidget {
  const MascotDisplay({
    this.size = 200,
    this.wavesOnTap = false,
    this.showGlow = true,
    this.jumpOnLoad = false,
    this.onJump,
    this.greets = false,
    this.idles = false,
    this.drowsy = false,
    this.play,
    this.routine,
    super.key,
  });

  /// The size (width and height) of the mascot display.
  final double size;

  /// See [MascotImage.wavesOnTap].
  final bool wavesOnTap;

  /// Whether to show a glow effect behind the mascot.
  final bool showGlow;

  /// Whether this mascot jumps once as soon as it has loaded (a smile
  /// under reduce motion).
  final bool jumpOnLoad;

  /// Called when the load-time jump is triggered (not under reduce motion).
  final VoidCallback? onJump;

  /// Whether this mascot waves the daily greeting when it is due (a smile
  /// under reduce motion). [MascotGreetingBubble] shows the words.
  final bool greets;

  /// See [MascotImage.idles].
  final bool idles;

  /// See [MascotImage.drowsy].
  final bool drowsy;

  /// See [MascotImage.play]. The daily greeting takes its place.
  final List<MascotGesture>? play;

  /// See [MascotImage.routine].
  final MascotRoutine? routine;

  @override
  ConsumerState<MascotDisplay> createState() => _MascotDisplayState();
}

class _MascotDisplayState extends ConsumerState<MascotDisplay> {
  bool _drawn = false;
  bool _ready = false;
  List<MascotGesture>? _greeting;

  void _onReady() {
    if (!mounted) return;
    if (widget.jumpOnLoad && !reduceMotionOf(context)) widget.onJump?.call();
    _maybeGreet();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Also reruns when TickerMode flips, i.e. Home is uncovered again.
    if (widget.greets && TickerMode.valuesOf(context).enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeGreet());
    }
  }

  @override
  void didUpdateWidget(MascotDisplay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.greets && !oldWidget.greets) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeGreet());
    }
  }

  // Post-frame only: marking the greeting writes provider state.
  void _maybeGreet() {
    if (!widget.greets || !mounted || !_ready) return;
    if (!TickerMode.valuesOf(context).enabled) return;
    if (celebrationsPending(context).value > 0) return;
    if (!ref.read(dailyGreetingDueProvider)) return;
    final early = ref.read(clockProvider)().hour < _morningEndHour;
    final returning = ref.read(returningAfterBreakProvider);
    ref.read(dailyGreetedProvider.notifier).markGreeted();
    setState(
      () => _greeting = [
        if (early) MascotGesture.yawn,
        MascotGesture.wave,
        if (returning) MascotGesture.nuzzle,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final assetPath = ref.watch(activeMascotAssetPathProvider);

    // The user document can arrive after the mascot has loaded.
    if (widget.greets) {
      ref.listen(dailyGreetingDueProvider, (_, due) {
        if (!due) return;
        WidgetsBinding.instance.addPostFrameCallback((_) => _maybeGreet());
      });
    }

    if (assetPath == null) {
      return SizedBox(
        width: widget.size,
        height: widget.size,
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    _drawn = drawnMascotStage(assetPath) != null;
    if (!_ready) {
      _ready = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _onReady());
    }

    final reduceMotion = reduceMotionOf(context);
    final glow = Container(
      width: widget.size * 0.9,
      height: widget.size * 0.9,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        // Soft white feathering behind the mascot
        boxShadow: [
          BoxShadow(
            color: Colors.white.withValues(alpha: opacityModerate),
            blurRadius: 40,
            spreadRadius: 10,
          ),
        ],
      ),
    );

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Glow effect (wrapped in RepaintBoundary for Impeller compatibility)
          if (widget.showGlow)
            RepaintBoundary(
              child: reduceMotion
                  ? glow
                  : Animate(
                      onPlay: (controller) => controller.repeat(reverse: true),
                      effects: [
                        ScaleEffect(
                          begin: const Offset(0.95, 0.95),
                          end: const Offset(1.05, 1.05),
                          duration: durationGlowLoop,
                          curve: Curves.easeInOut,
                        ),
                      ],
                      child: RepaintBoundary(child: glow),
                    ),
            ),
          _buildAnimatedMascot(assetPath, reduceMotion),
        ],
      ),
    );
  }

  Widget _buildAnimatedMascot(String assetPath, bool reduceMotion) {
    Widget mascot = MascotImage(
      assetPath: assetPath,
      width: widget.size * 0.96,
      height: widget.size * 0.96,
      hero: true,
      wavesOnTap: widget.wavesOnTap,
      hopOnLoad: widget.jumpOnLoad,
      idles: widget.idles,
      drowsy: widget.drowsy,
      play: _greeting ?? widget.play,
      routine: widget.routine,
    );

    // Code-drawn mascots have their own idle motion; floating the widget
    // too would double the movement.
    if (!reduceMotion && !_drawn) {
      mascot = Animate(
        onPlay: (controller) => controller.repeat(reverse: true),
        effects: [
          MoveEffect(
            begin: Offset.zero,
            end: const Offset(0, -8),
            duration: 1500.ms,
            curve: Curves.easeInOut,
          ),
        ],
        child: mascot,
      );
    }

    final growth = ref.watch(activeMascotGrowthProvider);
    mascot = AnimatedScale(
      scale: growth,
      alignment: mascotFeet,
      duration: reduceMotion ? Duration.zero : durationSlow,
      curve: Curves.easeInOut,
      child: mascot,
    );

    if (!widget.showGlow) return mascot;
    return AnimatedSlide(
      offset: Offset(0, -mascotCentreLift(assetPath, growth: growth)),
      duration: reduceMotion ? Duration.zero : durationSlow,
      curve: Curves.easeInOut,
      child: mascot,
    );
  }
}

/// A small-size mascot avatar (e.g., selection screen, mascot collection).
class MascotAvatar extends StatelessWidget {
  const MascotAvatar({
    required this.assetPath,
    this.size = 120,
    this.animate = true,
    super.key,
  });

  final String assetPath;

  final double size;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    Widget mascot = MascotImage(
      assetPath: assetPath,
      width: size,
      height: size,
    );

    // Only SVG mascots need the float (see MascotDisplay).
    if (animate && assetPath.endsWith('.svg')) {
      mascot = Animate(
        onPlay: (controller) => controller.repeat(reverse: true),
        effects: [
          MoveEffect(
            begin: Offset.zero,
            end: const Offset(0, -5),
            duration: 1200.ms,
            curve: Curves.easeInOut,
          ),
        ],
        child: mascot,
      );
    }

    return SizedBox(width: size, height: size, child: mascot);
  }
}
