import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/gardener.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gesture.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gestures.dart'
    show hum, sleep;
import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart';

/// Seconds that a bed's change takes to spring into place.
const double plantPopSeconds = 0.7;
const double sparkleSeconds = 1.5;
const double rainSeconds = 3;

/// The [pending] beds wait for the mascot to cover their seed.
typedef GardenPicture = ({
  Garden garden,
  Map<GardenTile, PlantHealth> health,
  Set<GardenTile> pending,
});

/// The live picture of the garden: the mascot's motion, and the plants as
/// far as the mascot has come with its tasks.
class GardenAnimator extends ChangeNotifier {
  GardenAnimator({math.Random? random}) : _random = random ?? math.Random() {
    gardener = Gardener(random: _random);
  }

  static const double _maxFrameSeconds = 0.1;
  static const double _blendSeconds = 0.22;
  static const Duration _smileHold = Duration(milliseconds: 1200);
  static const double _handOverSeconds = 0.25;
  static const double _spinsPerSecond = 4;
  static const double _maxCadence = 2;
  static const double _mouthSlide = 0.52;
  static const Offset _mouthGaze = Offset(0.6, 0.3);
  static const double _maxStride = 2.4;

  /// How often a stop or a stroll comes with a gesture.
  static const double _gestureChance = 0.45;

  static const Map<MascotGesture, int> _restGestures = {
    MascotGesture.lookAround: 3,
    MascotGesture.hum: 2,
    MascotGesture.smile: 1,
    MascotGesture.giggle: 2,
    MascotGesture.rustle: 3,
    MascotGesture.fishDart: 3,
    MascotGesture.sporePuff: 3,
  };
  static final Map<MascotGesture, int> _drowsyGestures = {
    ..._restGestures,
    MascotGesture.yawn: 20,
  };
  static const Map<MascotGesture, int> _fullGrownGestures = {
    MascotGesture.proud: 1,
    MascotGesture.sparkle: 1,
    MascotGesture.smile: 1,
  };

  /// One for each species, once it is old enough.
  static const List<MascotGesture> _returnGestures = [
    MascotGesture.perch,
    MascotGesture.kiss,
    MascotGesture.hatTip,
  ];

  /// Seconds into the sleep at which the "Zzz" shows.
  static const double _asleepSeconds = 3.6;

  /// The arms of a sleeper lie close to its body.
  static const double _tuckedArm = -1.3;

  /// Seconds of the hop into the hammock or out of it.
  static const double _hopSeconds = 0.5;

  final math.Random _random;
  late final Gardener gardener;

  final ValueNotifier<GardenPicture> picture = ValueNotifier((
    garden: const {},
    health: const {},
    pending: const {},
  ));
  final Set<GardenTile> _unplanted = {};

  /// The plants before each water that the mascot still brings to a bed.
  final Map<GardenTile, List<GardenPlant>> _ungrown = {};
  final Map<GardenTile, ({double at, bool sparkles})> _changes = {};
  Garden _stored = const {};
  GardenTile? _magicBed;
  GardenDay _today = (date: '', lastAction: '');
  bool _reduceMotion = false;

  /// The species of the mascot. Without one it makes no gestures.
  String? speciesId;

  /// It is bed time, so a mascot that is up yawns a lot.
  bool drowsy = false;

  /// How far the mascot is into its hammock, from 0 to 1.
  double inHammock = 0;

  /// The bed under a magic drop, if any.
  GardenTile? get magicBed => _magicBed;

  /// Seconds of motion so far.
  double seconds = 0;

  /// How far the walk has come, in seconds of a stroll at the slowest speed.
  double walkSeconds = 0;

  /// Without motion a plant shows itself at rest.
  bool get reduceMotion => _reduceMotion;

  /// Length of a step against one at the slowest speed. Faster legs share
  /// the hurry, so it grows less than the speed.
  double stride = 1;

  /// The drawn size of the mascot, as a share of its full size.
  double growth = 1;

  /// 1 faces right and -1 left.
  double turn = 1;

  /// The side of a tool in the hand. It follows [turn], but crosses over
  /// behind the body when the mirror swaps on the back.
  double _toolSide = 1;
  bool _away = false;

  /// 0 shows the front, 1 the back and 2 the front again after a full turn;
  /// in between, the mascot is turning.
  double _spin = 0;

  /// A full turn is under way, so that a tool changes sides out of sight.
  bool _spinsRound = false;
  bool _heldTool = false;

  /// How far the face has turned to a bed on the right, or below 0 the left.
  double _toBed = 0;

  MascotPose pose = const MascotPose();
  MascotPose _blendFrom = const MascotPose();
  double _blendAt = -_blendSeconds;
  GardenerActivity _activity = GardenerActivity.rest;
  double _blinkAt = blinkMinGapSeconds;
  MascotGesture? _gesture;
  @visibleForTesting
  MascotGesture? get gesture => _gesture;
  double _gestureAt = 0;
  MascotGesture? _lastGesture;
  double? _rainAt;
  bool _owesWelcome = false;
  Timer? _smile;

  void setReduceMotion({required bool enabled}) {
    _reduceMotion = enabled;
    _smile?.cancel();
    if (enabled) _settle();
  }

  /// Sends the mascot to bed after a walk, or wakes it with a yawn and a
  /// wave. [atOnce] and without motion it is there already.
  void setNight({required bool enabled, bool atOnce = false}) {
    final wakes = gardener.night && !enabled;
    gardener.night = enabled;
    if (atOnce || _reduceMotion) return _settle();
    if (!wakes) return;
    if (_activity == GardenerActivity.sleep) {
      _startBlend();
      _play(MascotGesture.yawn);
    } else {
      greet();
    }
  }

  /// The garden as stored, which may be ahead of the picture. Every bed of
  /// [garden] lies in [world].
  void sync(
    Garden garden, {
    required GardenWorld world,
    required GardenDay today,
    GardenTile? magicBed,
  }) {
    gardener.world = world;
    _magicBed = magicBed;
    _today = today;
    _stored = garden;
    _refresh();
  }

  void plant(GardenTile bed) {
    assert(!_unplanted.contains(bed), 'the bed waits for the mascot');
    _unplanted.add(bed);
    _do(GardenerActivity.plant, bed, () {
      _unplanted.remove(bed);
      return null;
    });
  }

  /// The plant is wet at once. It grows when the mascot comes.
  void water(GardenTile bed) => _growLater(bed, _stored[bed]!);

  void _growLater(GardenTile bed, GardenPlant before) {
    final waiting = (_ungrown[bed] ??= [])..add(before);
    _do(GardenerActivity.water, bed, () {
      if (waiting.length == 1) _ungrown.remove(bed);
      return waiting.removeAt(0);
    });
  }

  /// The plant springs up in its new bed at once, and the mascot brings the
  /// water that it still waits for.
  void move(GardenTile from, GardenTile to) {
    _changes[to] = (at: seconds, sparkles: false);
    if (_ungrown.remove(from) case final waiting?) {
      gardener.dropTasks(from);
      for (final before in waiting) {
        _growLater(to, before);
      }
    }
    if (_reduceMotion) _settle();
  }

  /// The mascot walks to [bed] for a look, and changes nothing there.
  /// [onStart] runs once it has the time to go.
  void visit(GardenTile bed, {void Function()? onStart}) {
    gardener.addTask(
      GardenerTask(GardenerActivity.admire, bed, onStart: onStart),
    );
    if (!_reduceMotion) return;
    _settle();
    onStart?.call();
  }

  /// Shows rain for [rainSeconds], without a visit of the mascot.
  void rain() {
    if (!_reduceMotion) _rainAt = seconds;
  }

  /// Progress 0..1 of the rain, or null when it is dry.
  double? get raining {
    final rainAt = _rainAt;
    if (rainAt == null) return null;
    final t = (seconds - rainAt) / rainSeconds;
    return t >= 1 ? null : t;
  }

  /// A wave, or without motion a smile for a moment, from a mascot that is
  /// out of bed.
  void greet() {
    if (_activity == GardenerActivity.sleep) return;
    if (_reduceMotion) return _smileAtRest();
    if (_gesture == MascotGesture.wave) return;
    if (_gesture != null) _startBlend();
    _play(MascotGesture.wave);
  }

  /// Greets a user who was away, at the next stop. A task comes first, and
  /// without motion the words on the panel do it alone.
  void welcomeBack() => _owesWelcome = !_reduceMotion;

  void _payWelcome() {
    if (!_owesWelcome) return;
    if (gardener.task != null) {
      _owesWelcome = false;
      return;
    }
    if (_activity == GardenerActivity.walk) return;
    _owesWelcome = false;
    if (_activity == GardenerActivity.sleep) return;
    final id = speciesId;
    final gesture = _returnGestures.firstWhere(
      (gesture) => id != null && gesture.fits(id, gardener.mascotStage),
      orElse: () => MascotGesture.wave,
    );
    _startBlend();
    _play(gesture);
    gardener.restAtLeast(gardener.seconds + gesture.seconds);
  }

  void _smileAtRest() {
    pose = pose.copyWith(smile: 1);
    notifyListeners();
    _smile?.cancel();
    _smile = Timer(_smileHold, _settle);
  }

  void _play(MascotGesture gesture) {
    _gesture = gesture;
    _gestureAt = seconds;
  }

  void _startBlend() {
    _blendFrom = pose;
    _blendAt = seconds;
  }

  double get _gestureSecondsLeft => _gestureAt + _gesture!.seconds - seconds;

  /// Ends what the last activity brought, and maybe begins a gesture.
  void _changeActivity() {
    final wokeUp =
        _activity == GardenerActivity.sleep &&
        !gardener.night &&
        gardener.task == null;
    _activity = gardener.activity;
    _startBlend();
    walkSeconds = 0;
    final rests =
        _activity == GardenerActivity.rest ||
        _activity == GardenerActivity.admire;
    if (_gesture == MascotGesture.hum && rests && gardener.task == null) {
      return gardener.restAtLeast(_gestureSecondsLeft);
    }
    if (_gesture != MascotGesture.wave || _activity == GardenerActivity.sleep) {
      _gesture = null;
    }
    if (wokeUp) return _play(MascotGesture.wave);
    final gesture = _pickGesture();
    if (gesture == null) return;
    _lastGesture = gesture;
    _play(gesture);
    if (rests) gardener.restAtLeast(gesture.seconds);
  }

  MascotGesture? _pickGesture() {
    final speciesId = this.speciesId;
    if (speciesId == null || _gesture != null) return null;
    if (gardener.night || gardener.task != null) return null;
    final weights = {
      ...switch (_activity) {
        GardenerActivity.rest => drowsy ? _drowsyGestures : _restGestures,
        GardenerActivity.walk when !drowsy => const {MascotGesture.hum: 1},
        GardenerActivity.admire
            when picture.value.health[gardener.focus]?.fullGrown ?? false =>
          _fullGrownGestures,
        _ => const <MascotGesture, int>{},
      },
    }..remove(_lastGesture);
    final stage = gardener.mascotStage;
    if (!weights.keys.any((gesture) => gesture.fits(speciesId, stage)) ||
        _random.nextDouble() >= _gestureChance) {
      return null;
    }
    return pickGesture(
      weights,
      speciesId: speciesId,
      stage: stage,
      random: _random,
    );
  }

  /// [onReveal] gives the plant as it looked before, if there was one.
  void _do(
    GardenerActivity activity,
    GardenTile bed,
    GardenPlant? Function() onReveal,
  ) {
    gardener.addTask(
      GardenerTask(activity, bed, onReveal: () => _reveal(bed, onReveal())),
    );
    _refresh();
    if (_reduceMotion) _settle();
  }

  void _settle() {
    _smile?.cancel();
    gardener
      ..finishTasks()
      ..settleNight();
    _activity = gardener.activity;
    _changes.clear();
    _rainAt = null;
    _owesWelcome = false;
    _gesture = null;
    _blendAt = -_blendSeconds;
    turn = gardener.facingLeft ? -1 : 1;
    _away = false;
    _spin = 0;
    _spinsRound = false;
    _toBed = 0;
    _toolSide = turn;
    pose = MascotPose(mirrored: turn < 0);
    inHammock = _hammockGoal;
    if (_activity == GardenerActivity.sleep) {
      gardener.seconds = math.max(gardener.seconds, _asleepSeconds);
      pose = _sleepFaceUp(pose, gardener.seconds);
    }
    notifyListeners();
  }

  void _reveal(GardenTile bed, GardenPlant? before) {
    _refresh();
    final after = picture.value.health[bed];
    if (after == null) return;
    final was = before?.healthOn(_today);
    _changes[bed] = (
      at: seconds,
      sparkles:
          was != null &&
          (after.fullGrown || after.stage > was.stage || was.dormant),
    );
  }

  void _refresh() {
    final garden = _stored;
    gardener
      ..planted = garden.keys.toSet()
      ..thirsty = {
        for (final MapEntry(key: bed, value: plant) in garden.entries)
          if (bed == _magicBed || plant.thirstyOn(_today)) bed,
      };
    picture.value = (
      garden: garden,
      health: {
        for (final MapEntry(key: bed, value: plant) in garden.entries)
          bed: (_ungrown[bed]?.first ?? plant).healthOn(_today),
      },
      pending: {..._unplanted},
    );
    notifyListeners();
  }

  /// Size factor of the plant in [bed], which springs up on a change.
  double popOf(GardenTile bed) {
    final change = _changes[bed];
    if (change == null) return 1;
    final t = (seconds - change.at) / plantPopSeconds;
    return t >= 1 ? 1 : 0.35 + 0.65 * Curves.elasticOut.transform(t);
  }

  /// Progress 0..1 of the sparkle over [bed], or null. A plant sparkles
  /// when it grows or wakes, and at every watering once it is full grown.
  double? sparkleOf(GardenTile bed) {
    final change = _changes[bed];
    if (change == null || !change.sparkles) return null;
    final t = (seconds - change.at) / sparkleSeconds;
    return t >= 1 ? null : t;
  }

  /// Progress 0..1 through the task under way, or null.
  double? get taskProgress {
    final timing = taskTimings[gardener.activity];
    return timing == null ? null : gardener.seconds / timing.seconds;
  }

  static MascotPose _sleepFaceUp(MascotPose pose, double seconds) => sleep(
    pose,
    seconds,
  ).copyWith(gaze: const Offset(-0.5, -1), armL: _tuckedArm, armR: _tuckedArm);

  double get _hammockGoal =>
      gardener.activity == GardenerActivity.sleep ? 1 : 0;

  /// The yawn of a mascot that wakes up comes before it gets out.
  bool get _wakes =>
      _activity == GardenerActivity.sleep &&
      !gardener.night &&
      _gesture == MascotGesture.yawn;

  void tick(double frameSeconds) {
    if (_reduceMotion) return;
    final dt = math.min(frameSeconds, _maxFrameSeconds);
    seconds += dt;
    final atWork = taskTimings.containsKey(gardener.activity);
    if (!_wakes && (!_spinsRound || !atWork)) gardener.update(dt);
    final hop = dt / _hopSeconds;
    inHammock += (_hammockGoal - inHammock).clamp(-hop, hop);
    _turn(dt);
    _faceBed(dt);
    final step = dt / _handOverSeconds * 2;
    _toolSide += (turn - _toolSide).clamp(-step, step);
    if (gardener.activity != _activity) {
      _changeActivity();
    } else {
      if (gardener.task != null && gesture == MascotGesture.hum) {
        _startBlend();
        _gesture = null;
      }
      if (gardener.activity == GardenerActivity.walk) _walk(dt);
    }
    _payWelcome();
    final blend = (seconds - _blendAt) / _blendSeconds;
    final next = _poseNow();
    pose = blend >= 1 ? next : MascotPose.lerp(_blendFrom, next, blend);
    notifyListeners();
  }

  /// A faster or smaller mascot takes both longer and quicker steps.
  void _walk(double dt) {
    final hurry = gardener.speed / gardenerTilesPerSecond.first / growth;
    final cadence = math.min(math.sqrt(hurry), _maxCadence);
    walkSeconds += dt * cadence;
    stride = math.min(hurry / cadence, _maxStride);
  }

  bool get _holdsTool => switch (gardener.task?.activity) {
    GardenerActivity.plant || GardenerActivity.water => true,
    _ => false,
  };

  // Front and back, and the mirror, swap only when the face is edge on.
  void _turn(double dt) {
    final facing = gardener.facingLeft ? -1.0 : 1.0;
    final toBack = gardener.facingAway && _gesture != MascotGesture.wave;
    final holds = _heldTool && _holdsTool;
    _heldTool = _holdsTool;
    if (_spin == 0 && !toBack) _spinsRound = holds && turn != facing;
    final target = toBack
        ? 1.0
        : _spinsRound
        ? 2.0
        : 0.0;
    final step = dt * _spinsPerSecond;
    final next = _spin + (target - _spin).clamp(-step, step);
    final edgeOn = [
      0.5,
      1.5,
    ].any((edge) => (_spin - edge) * (next - edge) <= 0);
    _spin = next;
    _away = _spin > 0.5 && _spin < 1.5;
    if (edgeOn || (_spin == target && !_spinsRound)) turn = facing;
    if (edgeOn || !holds) _toolSide = turn;
    if (_spin != target) return;
    if (_spin == 2) _spin = 0;
    _spinsRound = false;
  }

  /// 1 with the tool in its hand, and -1 as the mirror has just swapped.
  double get toolShift => _toolSide * turn;

  void _faceBed(double dt) {
    final target = switch (gardener.task?.activity) {
      GardenerActivity.plant || GardenerActivity.water => turn,
      _ => 0.0,
    };
    final step = dt / _blendSeconds;
    _toBed += (target - _toBed).clamp(-step, step);
  }

  /// [pose] with the face turned to the bed, for a tool in the mouth.
  MascotPose get mouthPose {
    if (pose.away) return pose;
    final toBed = _toBed * turn;
    return pose.copyWith(
      slide: pose.slide + toBed * _mouthSlide * (1 - pose.slide.abs()),
      gaze: Offset.lerp(
        pose.gaze,
        _mouthGaze.scale(toBed.sign, 1),
        toBed.abs(),
      ),
    );
  }

  MascotPose _poseNow() {
    if (seconds - _blinkAt >= blinkSeconds) {
      final gap = blinkMaxGapSeconds - blinkMinGapSeconds;
      _blinkAt = seconds + blinkMinGapSeconds + _random.nextDouble() * gap;
    }
    final rest = MascotPose(
      eyeOpen: blinkEyeOpen(seconds - _blinkAt),
      swim: seconds,
      away: _away,
      slide: _spin % 1 == 0
          ? 0
          : math.sin(_spin * math.pi) * (_away ? -turn : turn),
      mirrored: turn < 0,
    );
    final into = gardener.seconds;
    // Mirrored, the walk is one step on, so a corner does not swap the feet.
    final mirrorStep = turn < 0 ? 1 / strollStepsPerSecond : 0;
    final next = switch (gardener.activity) {
      GardenerActivity.walk => stroll(rest, walkSeconds + mirrorStep),
      GardenerActivity.admire => breathe(
        rest.copyWith(smile: 1, gaze: const Offset(0.7, 0.1)),
        seconds,
      ),
      GardenerActivity.plant => sow(rest, taskProgress!),
      GardenerActivity.water => pour(rest, taskProgress!),
      GardenerActivity.cheer => cheer(rest, into),
      GardenerActivity.rest => breathe(rest, seconds),
      GardenerActivity.sleep when gardener.night => _sleepFaceUp(rest, into),
      GardenerActivity.sleep => breathe(rest, seconds),
    };
    final gesture = _gesture;
    if (gesture == null) return next;
    final progress = (seconds - _gestureAt) / gesture.seconds;
    if (progress >= 1) {
      _gesture = null;
      return next;
    }
    if (gardener.task != null) return next.copyWith(smile: 1);
    if (gesture == MascotGesture.hum &&
        gardener.activity == GardenerActivity.walk) {
      final MascotPose(:glad, :tune) = hum(next, progress);
      return next.copyWith(glad: glad, tune: tune);
    }
    return gesture.move(next, progress);
  }

  @override
  void dispose() {
    _smile?.cancel();
    picture.dispose();
    super.dispose();
  }
}
