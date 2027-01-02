import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/core/utils/reduce_motion.dart';
import 'package:seed_app/features/mascot/presentation/drawn/coral_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/fungi_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gesture.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gestures.dart'
    show nuzzle, sleep;
import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart';
import 'package:seed_app/features/mascot/presentation/drawn/sprout_painter.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_image.dart';

/// Species ids that have a code-drawn painter.
const List<String> drawnSpeciesIds = ['seed', 'coral', 'fungi'];

DrawnMascotPainter drawnMascotPainter(
  String speciesId,
  int stage, [
  MascotPose pose = const MascotPose(),
  bool grounded = true,
]) {
  return switch (speciesId) {
    'coral' => CoralPainter(stage: stage, pose: pose, grounded: grounded),
    'fungi' => FungiPainter(stage: stage, pose: pose, grounded: grounded),
    _ => SproutPainter(stage: stage, pose: pose, grounded: grounded),
  };
}

/// One code-drawn mascot.
///
/// With [animate] it is the hero: it breathes, blinks, follows the
/// pointer and smiles on [mascotSmileTriggerProvider]. With [wavesOnTap]
/// it also answers taps with a gesture and leans into a finger that holds
/// it. With [idles] it moves by itself now and then. With [drowsy] it does so
/// too, but yawns a lot and naps when nobody touches the screen.
/// With [hopOnLoad] it hops once when it first appears, and with [routine]
/// it moves to that routine in place of breathing. Under reduce motion the
/// hop, the gestures and the routine become a smile, and it stays awake.
/// Without [animate] the widget paints one static frame and owns no ticker.
class DrawnMascot extends ConsumerStatefulWidget {
  const DrawnMascot({
    required this.speciesId,
    required this.stage,
    required this.size,
    this.animate = true,
    this.wavesOnTap = false,
    this.hopOnLoad = false,
    this.idles = false,
    this.drowsy = false,
    this.grounded = true,
    this.play,
    this.routine,
    super.key,
  });

  final String speciesId;
  final int stage;
  final double size;
  final bool animate;

  /// Off by default so that a tap reaches an ancestor, such as a card.
  final bool wavesOnTap;
  final bool hopOnLoad;
  final bool idles;
  final bool drowsy;

  /// See [DrawnMascotPainter.grounded].
  final bool grounded;

  /// Gestures to play in turn, or a smile if the mascot can do none of
  /// them. Each new list plays once.
  final List<MascotGesture>? play;
  final MascotRoutine? routine;

  @override
  ConsumerState<DrawnMascot> createState() => _DrawnMascotState();
}

class _DrawnMascotState extends ConsumerState<DrawnMascot>
    with SingleTickerProviderStateMixin {
  static const double _followRate = 9;
  static const double _smileHoldSeconds = 1.2;
  static const double _gazeJump = 1.1;
  static const double _maxFrameSeconds = 0.1;
  static const double _awayFrameSeconds = 1;
  static const double _quickTapSeconds = 1;
  static const int _tickleTaps = 3;
  static const double _loopFadeSeconds = 0.4;
  static const double _awakeSeconds = 60;
  static const int _idlesPerVisit = 3;
  static const double _firstIdleSeconds = 8;
  static const double _firstIdleSpread = 7;
  static const double _nextIdleSeconds = 20;
  static const double _nextIdleSpread = 20;
  static const Map<MascotGesture, int> _tapGestures = {
    MascotGesture.wave: 9,
    MascotGesture.nod: 6,
    MascotGesture.nuzzle: 6,
    MascotGesture.lookAround: 4,
    MascotGesture.hum: 6,
    MascotGesture.rustle: 10,
    MascotGesture.fishDart: 10,
    MascotGesture.sporePuff: 10,
    MascotGesture.wink: 4,
  };
  static const Map<MascotGesture, int> _idleGestures = {
    MascotGesture.lookAround: 60,
    MascotGesture.hum: 10,
    MascotGesture.wink: 10,
    MascotGesture.pointWink: 10,
    MascotGesture.rustle: 5,
    MascotGesture.fishDart: 5,
    MascotGesture.sporePuff: 5,
  };
  static const Map<MascotGesture, int> _drowsyGestures = {
    MascotGesture.yawn: 150,
    ..._idleGestures,
  };

  final _pose = ValueNotifier(const MascotPose());
  final _random = math.Random();
  Ticker? _ticker;
  Duration _lastTick = Duration.zero;
  double _seconds = 0;
  Offset _gazeTarget = Offset.zero;
  Offset _gaze = Offset.zero;
  double _smile = 0;
  double _smileUntil = 0;
  bool _smileHeld = false;
  double _blinkAt = blinkMinGapSeconds;
  double _routineAt = 0;
  final List<MascotGesture> _queue = [];
  MascotGesture? _gesture;
  MascotGesture? _lastGesture;
  double _gestureAt = 0;
  bool _tappedThisVisit = false;
  int _quickTaps = 0;
  double _tapAt = 0;
  MascotRoutine? _loop;
  double _loopAt = 0;
  double _loopAmount = 0;
  bool _loopHeld = false;
  bool _held = false;
  int? _finger;

  /// The finger on the mascot, which [_finger] need not be.
  int? _touch;
  double _awakeUntil = _awakeSeconds;
  int _idlesLeft = _idlesPerVisit;
  double _idleAt = _firstIdleSeconds;
  late bool _hopping = widget.hopOnLoad;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    if (!widget.animate) return;
    if (widget.play case final play?) _enqueue(play);
    _ticker = createTicker(_onTick)..start();
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onGlobalPointer);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = reduceMotionOf(context);
    if (!_reduceMotion) return;
    // Local, so that other visible mascots do not smile too.
    if (_hopping || _gesture != null || _queue.isNotEmpty) _smileInstead();
    _hopping = false;
    _gesture = null;
    _loop = null;
  }

  @override
  void didUpdateWidget(DrawnMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    assert(widget.animate == oldWidget.animate, 'animate is fixed at mount');
    if (widget.routine != oldWidget.routine) _routineAt = _seconds;
    final play = widget.play;
    if (play != null && !identical(play, oldWidget.play)) _enqueue(play);
  }

  void _smileInstead() {
    _queue.clear();
    _smileUntil = _seconds + _smileHoldSeconds;
  }

  void _enqueue(List<MascotGesture> gestures) {
    final fitting = gestures.where(
      (gesture) => gesture.fits(widget.speciesId, widget.stage),
    );
    if (_reduceMotion || fitting.isEmpty) return _smileInstead();
    _queue.addAll(fitting);
  }

  MascotGesture _pick(Map<MascotGesture, int> weights) => pickGesture(
    weights,
    speciesId: widget.speciesId,
    stage: widget.stage,
    random: _random,
    last: _lastGesture,
  );

  void _onTap() {
    _awakeUntil = _seconds + _awakeSeconds;
    _quickTaps = _seconds - _tapAt < _quickTapSeconds ? _quickTaps + 1 : 1;
    _tapAt = _seconds;
    if (_quickTaps == _tickleTaps) {
      final giggles = MascotGesture.giggle.fits(widget.speciesId, widget.stage);
      _enqueue([if (giggles) MascotGesture.giggle else MascotGesture.sparkle]);
    } else if (_gesture == null && _queue.isEmpty) {
      _enqueue([
        if (_tappedThisVisit) _pick(_tapGestures) else MascotGesture.wave,
      ]);
    }
    _tappedThisVisit = true;
  }

  void _onHold() {
    if (_reduceMotion) return _smileInstead();
    _held = true;
    _awakeUntil = _seconds + _awakeSeconds;
  }

  void _onRelease() {
    // A screen reader holds and lets go at once, before the nuzzle begins.
    final missed = _held && _loop != _nuzzleFinger;
    if (missed && _gesture == null && _queue.isEmpty) {
      _enqueue(const [MascotGesture.nuzzle]);
    }
    _held = false;
    if (!_asleep) _loopHeld = false;
  }

  void _onTouchEnd(PointerEvent event) {
    if (_touch != null && event.pointer != _touch) return;
    _touch = null;
    _onRelease();
  }

  // The finger is on the mascot, so its gaze alone is too small to lean to.
  static MascotPose _nuzzleFinger(MascotPose pose, double seconds) => nuzzle(
    pose.copyWith(
      gaze: Offset((pose.gaze.dx * mascotGazeReach).clamp(-1.0, 1.0), 0),
    ),
    seconds,
  );

  void _beginLoop(MascotRoutine loop, double at) {
    _loop = loop;
    _loopAt = at;
    _loopAmount = 1;
    _loopHeld = true;
  }

  bool get _asleep => _loop == sleep && _loopHeld;

  bool get _free =>
      _gesture == null &&
      _queue.isEmpty &&
      _loop == null &&
      !_hopping &&
      widget.routine == null;

  void _start(MascotGesture gesture) {
    _gesture = gesture;
    _lastGesture = gesture;
    _gestureAt = _seconds;
    _idleAt =
        _seconds + _nextIdleSeconds + _random.nextDouble() * _nextIdleSpread;
  }

  void _beginVisit() {
    _tappedThisVisit = false;
    _finger = null;
    _touch = null;
    _awakeUntil = _seconds + _awakeSeconds;
    _idlesLeft = _idlesPerVisit;
    _idleAt =
        _seconds + _firstIdleSeconds + _random.nextDouble() * _firstIdleSpread;
  }

  void _updateSleep() {
    if (_queue.isNotEmpty) _awakeUntil = _seconds + _awakeSeconds;
    final tired = widget.drowsy && _seconds >= _awakeUntil;
    if (_asleep && !tired) _loopHeld = false;
    if (tired && _free) _beginLoop(sleep, _seconds);
  }

  void _updateGestures() {
    _updateSleep();
    // The nuzzle starts upright, so a sleeper gets up first.
    if (_held && _loop == null) _beginLoop(_nuzzleFinger, _seconds);
    if (_gesture == null && _loop == null && _queue.isNotEmpty) {
      _start(_queue.removeAt(0));
    }
    if ((widget.idles || widget.drowsy) &&
        _free &&
        _idlesLeft > 0 &&
        _seconds >= _idleAt &&
        _gazeTarget == Offset.zero) {
      _idlesLeft--;
      _start(_pick(widget.drowsy ? _drowsyGestures : _idleGestures));
    }
  }

  MascotPose _withLoop(MascotPose pose, double dt) {
    final loop = _loop;
    if (loop == null) return pose;
    if (!_loopHeld) _loopAmount -= dt / _loopFadeSeconds;
    if (_loopAmount <= 0) {
      _loop = null;
      return pose;
    }
    return MascotPose.lerp(pose, loop(pose, _seconds - _loopAt), _loopAmount);
  }

  MascotPose _withGesture(MascotPose pose) {
    final gesture = _gesture;
    if (gesture == null) return pose;
    final progress = (_seconds - _gestureAt) / gesture.seconds;
    if (progress < 1) return gesture.move(pose, progress);
    _gesture = null;
    return pose;
  }

  @override
  void dispose() {
    if (widget.animate) {
      GestureBinding.instance.pointerRouter.removeGlobalRoute(_onGlobalPointer);
    }
    _ticker?.dispose();
    _pose.dispose();
    super.dispose();
  }

  bool get _blinking => _seconds >= _blinkAt;

  void _onGlobalPointer(PointerEvent event) {
    if (!mounted) return;
    if (event is PointerDownEvent && _asleep && !_ticker!.muted) {
      if (_random.nextBool()) {
        _enqueue(const [MascotGesture.yawn]);
      } else if (_gesture == null && _queue.isEmpty) {
        _start(MascotGesture.sleepyEyes);
      }
    }
    if (!_asleep) _awakeUntil = _seconds + _awakeSeconds;
    // The first finger leads, so a second one does not take the gaze.
    if (event is PointerDownEvent) _finger ??= event.pointer;
    if (_finger != null && event.pointer != _finger) return;
    if (event is PointerUpEvent || event is PointerCancelEvent) _finger = null;
    var target = Offset.zero;
    if (event is PointerDownEvent ||
        event is PointerMoveEvent ||
        event is PointerHoverEvent) {
      final box = context.findRenderObject() as RenderBox?;
      if (box == null || !box.attached || !box.hasSize) return;
      target =
          mascotGazeTarget(
            event.position,
            box.localToGlobal(box.size.center(Offset.zero)),
            box.size * mascotGazeReach,
          ) /
          mascotLookRange;
    } else if (event is! PointerUpEvent && event is! PointerCancelEvent) {
      return;
    }
    // A blink covers a large jump of the eyes.
    if ((target - _gazeTarget).distance > _gazeJump && !_blinking) {
      _blinkAt = _seconds;
    }
    _gazeTarget = target;
  }

  void _onTick(Duration elapsed) {
    final frame = (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    final dt = math.min(frame, _maxFrameSeconds);
    _seconds += dt;
    if (frame > _awayFrameSeconds) _beginVisit();

    final follow = 1 - math.exp(-dt * _followRate);
    _gaze = Offset.lerp(_gaze, _gazeTarget, follow)!;
    final routine = widget.routine;
    final smiling =
        _smileHeld ||
        _seconds < _smileUntil ||
        (_reduceMotion && routine != null);
    _smile += ((smiling ? 1 : 0) - _smile) * follow;
    if (_seconds - _blinkAt >= blinkSeconds) {
      final gap = blinkMaxGapSeconds - blinkMinGapSeconds;
      _blinkAt = _seconds + blinkMinGapSeconds + _random.nextDouble() * gap;
    }

    var pose = MascotPose(
      gaze: _gaze,
      smile: _smile,
      eyeOpen: blinkEyeOpen(_seconds - _blinkAt),
      swim: _reduceMotion ? 0 : _seconds,
    );
    if (!_reduceMotion) {
      _updateGestures();
      pose = routine == null
          ? breathe(pose, _seconds)
          : routine(pose, _seconds - _routineAt);
      pose = _withGesture(_withLoop(pose, dt));
      if (_hopping) {
        // Wall time, so a long frame keeps the hop in step with its lift.
        final progress = elapsed.inMicroseconds / 1e6 / hopSeconds;
        if (progress < 1) {
          pose = hop(pose, progress);
        } else {
          _hopping = false;
        }
      }
    }
    _pose.value = pose;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.animate) {
      // An offstage mascot must not queue a smile and replay it on return.
      ref.listen(mascotSmileTriggerProvider, (_, shouldSmile) {
        if (!context.mounted) return;
        _smileHeld = shouldSmile && TickerMode.valuesOf(context).enabled;
        if (_smileHeld) _smileUntil = _seconds + _smileHoldSeconds;
      });
    }
    final mascot = RepaintBoundary(
      child: ValueListenableBuilder(
        valueListenable: _pose,
        builder: (_, pose, _) => CustomPaint(
          size: Size.square(widget.size),
          painter: drawnMascotPainter(
            widget.speciesId,
            widget.stage,
            pose,
            widget.grounded,
          ),
        ),
      ),
    );
    if (!widget.animate || !widget.wavesOnTap) return mascot;
    return Listener(
      onPointerDown: (event) => _touch ??= event.pointer,
      onPointerUp: _onTouchEnd,
      onPointerCancel: _onTouchEnd,
      child: GestureDetector(
        onTap: _onTap,
        onLongPress: _onHold,
        onLongPressUp: _onRelease,
        child: mascot,
      ),
    );
  }
}
