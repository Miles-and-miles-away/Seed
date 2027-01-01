import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/reduce_motion.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gesture.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gestures.dart'
    show growthCurve;
import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_display.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_speech_bubble.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';
import 'package:seed_app/shared/widgets/confetti_painter.dart';

const _mascotSize = 160.0;
const _jumpMascotSize = 200.0;
const _stay = Duration(seconds: 3);
const _gestureRest = Duration(milliseconds: 400);

// A jump at 60 fps: 46 frames of crouch, 12 up, 12 down.
const mascotHopDuration = Duration(microseconds: 70 * 1000000 ~/ 60);
final mascotHopLift = TweenSequence<double>([
  TweenSequenceItem(tween: ConstantTween(0), weight: 46),
  TweenSequenceItem(
    tween: Tween<double>(
      begin: 0,
      end: 1,
    ).chain(CurveTween(curve: const Cubic(0.25, 0.1, 0.25, 1))),
    weight: 12,
  ),
  TweenSequenceItem(
    tween: Tween<double>(
      begin: 1,
      end: 0,
    ).chain(CurveTween(curve: const Cubic(0.42, 0, 1, 1))),
    weight: 12,
  ),
]);

/// The mascot rising from the bottom edge to cheer, then sinking back.
/// Plays once when built and lies over the screen without taking taps.
///
/// The default is the game win: confetti and a smile; key it to the round
/// so a new round can play it again. With a [gesture] it plays that and
/// brings no confetti. [show] puts the jump cheer over any screen: no
/// confetti, a larger mascot that rises to the bottom third of the free
/// space and jumps to its middle once loaded. With a streak it dances
/// there instead and says the streak in a speech bubble.
class MascotCheer extends ConsumerStatefulWidget {
  const MascotCheer({this.gesture, super.key})
    : _onDone = null,
      _bottomClearance = 0,
      _streakDays = null,
      _text = null,
      growFrom = null,
      _hatched = false;

  const MascotCheer._jump({
    required VoidCallback onDone,
    required double bottomClearance,
    required int? streakDays,
    required bool hatched,
    required this.gesture,
    required String? text,
    required this.growFrom,
  }) : _onDone = onDone,
       _bottomClearance = bottomClearance,
       _streakDays = streakDays,
       _hatched = hatched,
       _text = text;

  final MascotGesture? gesture;

  /// The old size as a share of the new one, for a mascot that grows.
  final double? growFrom;
  final VoidCallback? _onDone;
  final double _bottomClearance;
  final int? _streakDays;
  final String? _text;
  final bool _hatched;

  bool get _isJump => _onDone != null;

  static bool _showing = false;

  /// Shows the jump cheer in the root overlay, [bottomClearance] above the
  /// bottom safe area (the bottom nav's height on screens that have it).
  /// With [streakDays] the mascot dances and says the streak instead, and
  /// the days left for an egg unless this log [hatched] it. With [gesture]
  /// it plays that and says [text]. With [growFrom], its old size as a share
  /// of its new one, it grows before the gesture. The result completes when
  /// the mascot is gone.
  ///
  /// Returns null and shows nothing while one is showing, while a
  /// celebration is pending, showing or queued, or without a mascot asset.
  static Future<void>? show(
    BuildContext context, {
    double bottomClearance = 0,
    int? streakDays,
    bool hatched = false,
    MascotGesture? gesture,
    String? text,
    double? growFrom,
  }) {
    if (_showing) return null;
    final container = ProviderScope.containerOf(context, listen: false);
    if (container.read(activeMascotAssetPathProvider) == null ||
        container.read(mascotCelebrationPendingProvider) ||
        celebrationsPending(context).value > 0) {
      return null;
    }
    _showing = true;
    late final OverlayEntry entry;
    final done = Completer<void>();
    void finish() {
      if (done.isCompleted) return;
      done.complete();
      _showing = false;
      entry
        ..remove()
        ..dispose();
    }

    entry = OverlayEntry(
      builder: (_) => MascotCheer._jump(
        onDone: finish,
        bottomClearance: bottomClearance,
        streakDays: streakDays,
        hatched: hatched,
        gesture: gesture,
        text: text,
        growFrom: growFrom,
      ),
    );
    Overlay.of(context, rootOverlay: true).insert(entry);
    return done.future;
  }

  @override
  ConsumerState<MascotCheer> createState() => _MascotCheerState();
}

class _MascotCheerState extends ConsumerState<MascotCheer>
    with TickerProviderStateMixin {
  AnimationController? _rise;
  late final CurvedAnimation _curve;
  late final _hop = AnimationController(
    vsync: this,
    duration: mascotHopDuration,
  );
  late final _growth = AnimationController(
    vsync: this,
    duration: MascotGesture.grow.duration,
  );
  late final double? _growFrom = _reduceMotion ? null : widget.growFrom;
  late final _size = _growth.drive(
    Tween<double>(
      begin: _growFrom ?? 1,
      end: 1,
    ).chain(CurveTween(curve: growthCurve)),
  );
  late bool _reduceMotion;
  bool _speaking = false;
  bool _gone = false;
  List<MascotGesture>? _play;
  Timer? _stayTimer;
  ValueListenable<int>? _celebrations;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_rise != null) return;
    _reduceMotion = reduceMotionOf(context);
    if (widget._isJump) {
      _celebrations = celebrationsPending(context)..addListener(_standAside);
    }
    final rise = _rise = AnimationController(
      vsync: this,
      duration: _reduceMotion ? Duration.zero : durationSlower,
    );
    _curve = CurvedAnimation(
      parent: rise,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeIn,
    );
    rise.forward().then((_) => _cheer());
  }

  // A celebration queued after the cheer started takes the stage.
  void _standAside() {
    if (_celebrations!.value > 0) widget._onDone?.call();
  }

  void _cheer() {
    if (!mounted) return;
    final gesture = widget.gesture;
    if (!widget._isJump && gesture == null) {
      ref
          .read(mascotSmileTriggerProvider.notifier)
          .triggerSmile(hold: durationCelebration);
    }
    final grows = _growFrom != null;
    setState(() {
      _speaking = !grows;
      if (gesture != null) _play = [if (grows) MascotGesture.grow, gesture];
    });
    // The words make the mascot hop aside, so they wait for the growth.
    if (grows) {
      _growth.forward().then((_) {
        if (mounted) setState(() => _speaking = true);
      });
    }
    final stay =
        (gesture == null ? _stay : gesture.duration + _gestureRest) +
        (grows ? MascotGesture.grow.duration : Duration.zero);
    _stayTimer = Timer(stay, () {
      if (!mounted) return;
      setState(() => _speaking = false);
      _rise!.reverse().then((_) {
        if (mounted) setState(() => _gone = true);
        widget._onDone?.call();
      });
    });
  }

  @override
  void dispose() {
    _stayTimer?.cancel();
    _celebrations?.removeListener(_standAside);
    _curve.dispose();
    _hop.dispose();
    _growth.dispose();
    _rise!.dispose();
    widget._onDone?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final asset = ref.watch(activeMascotAssetPathProvider);
    final jump = widget._isJump;
    final streakDays = widget._streakDays;
    final words = streakDays == null
        ? widget._text
        : _streakWords(AppLocalizations.of(context), streakDays);
    // A celebration that lands after the cheer started takes the stage.
    if (jump && ref.watch(mascotCelebrationPendingProvider)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget._onDone?.call();
      });
      return const SizedBox.shrink();
    }
    final display = MascotDisplay(
      size: jump ? _jumpMascotSize : _mascotSize,
      showGlow: false,
      jumpOnLoad: jump && streakDays == null && widget.gesture == null,
      onJump: _hop.forward,
      play: _play,
      routine: streakDays == null || widget.gesture != null ? null : dance,
    );
    final mascot = ScaleTransition(
      scale: _size,
      alignment: mascotFeet,
      child: display,
    );
    return IgnorePointer(
      child: Stack(
        children: [
          if (!_reduceMotion && !jump && widget.gesture == null)
            const Positioned.fill(child: TimedConfettiLayer()),
          if (asset != null && !_gone)
            if (jump)
              _centred(_withWords(mascot, asset, words), _curve)
            else
              Align(
                alignment: Alignment.bottomCenter,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0, 1),
                    end: Offset.zero,
                  ).animate(_curve),
                  child: mascot,
                ),
              ),
        ],
      ),
    );
  }

  String _streakWords(AppLocalizations l10n, int streakDays) => withEggDays(
    l10n,
    l10n.mascotCheerStreak(streakDays),
    widget._hatched ? null : ref.watch(eggDaysLeftProvider),
  );

  Widget _withWords(Widget mascot, String asset, String? words) {
    if (words == null) return mascot;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: spacingLg),
      child: MascotWithBubble(
        assetPath: asset,
        size: _jumpMascotSize,
        growth: ref.watch(activeMascotGrowthProvider),
        mascot: mascot,
        bubble: _speaking
            ? (tail) => SpeechBubble(text: words, tail: tail)
            : null,
      ),
    );
  }

  /// Rises from below the screen to the bottom third of the space left by
  /// the keyboard or the bottom nav, and hops to its middle with the jump.
  Widget _centred(Widget mascot, Animation<double> rise) {
    final bottomInset = math.max(
      MediaQuery.viewInsetsOf(context).bottom,
      MediaQuery.viewPaddingOf(context).bottom + widget._bottomClearance,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: LayoutBuilder(
        builder: (context, box) {
          final lift = box.maxHeight / 6;
          final drop = box.maxHeight / 3 + _jumpMascotSize / 2 + bottomInset;
          return Center(
            child: AnimatedBuilder(
              animation: Listenable.merge([rise, _hop]),
              builder: (_, child) => Transform.translate(
                offset: Offset(
                  0,
                  lift * (1 - mascotHopLift.evaluate(_hop)) +
                      drop * (1 - rise.value),
                ),
                child: child,
              ),
              child: mascot,
            ),
          );
        },
      ),
    );
  }
}
