import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/gardener.dart';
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
  static const double _spinsPerSecond = 4;
  static const double _maxCadence = 2;
  static const double _maxStride = 2.4;

  final math.Random _random;
  late final Gardener gardener;

  final ValueNotifier<GardenPicture> picture = ValueNotifier((
    garden: const {},
    health: const {},
    pending: const {},
  ));
  final Set<GardenTile> _unplanted = {};

  /// Watered plants that grow only when the mascot comes.
  final Map<GardenTile, GardenPlant> _ungrown = {};
  final Map<GardenTile, ({double at, bool sparkles})> _changes = {};
  Garden _stored = const {};
  GardenDay _today = (date: '', lastAction: '');
  bool _reduceMotion = false;

  /// Seconds of motion so far.
  double seconds = 0;

  /// How far the walk has come, in seconds of a stroll at the slowest speed.
  double walkSeconds = 0;

  /// Without motion a plant shows itself at rest.
  bool get reduceMotion => _reduceMotion;

  /// Length of a step against one at the slowest speed. Faster legs share
  /// the hurry, so it grows less than the speed.
  double stride = 1;

  /// 1 faces right and -1 left.
  double turn = 1;
  bool _away = false;

  /// 0 shows the front and 1 the back; in between, the mascot is turning.
  double _spin = 0;

  MascotPose pose = const MascotPose();
  MascotPose _blendFrom = const MascotPose();
  double _blendAt = -_blendSeconds;
  GardenerActivity _activity = GardenerActivity.rest;
  double _blinkAt = blinkMinGapSeconds;
  double? _waveAt;
  double? _rainAt;

  void setReduceMotion({required bool enabled}) {
    _reduceMotion = enabled;
    if (enabled) _settle();
  }

  /// The garden as stored, which may be ahead of the picture. Every bed of
  /// [garden] lies in [world].
  void sync(
    Garden garden, {
    required GardenWorld world,
    required GardenDay today,
  }) {
    gardener.world = world;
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
    _ungrown[bed] = before;
    _do(GardenerActivity.water, bed, () => _ungrown.remove(bed));
  }

  /// The plant springs up in its new bed at once, and the mascot brings the
  /// water that it still waits for.
  void move(GardenTile from, GardenTile to) {
    _changes[to] = (at: seconds, sparkles: false);
    if (_ungrown.remove(from) case final before?) {
      gardener.dropTasks(from);
      _growLater(to, before);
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

  void greet() {
    if (_reduceMotion) return;
    _waveAt ??= seconds;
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
    gardener.finishTasks();
    _changes.clear();
    _rainAt = null;
    turn = gardener.facingLeft ? -1 : 1;
    _away = false;
    _spin = 0;
    pose = MascotPose(mirrored: turn < 0);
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
          if (plant.thirstyOn(_today)) bed,
      };
    picture.value = (
      garden: garden,
      health: {
        for (final MapEntry(key: bed, value: plant) in garden.entries)
          bed: (_ungrown[bed] ?? plant).healthOn(_today),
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

  void tick(double frameSeconds) {
    if (_reduceMotion) return;
    final dt = math.min(frameSeconds, _maxFrameSeconds);
    seconds += dt;
    gardener.update(dt);
    _turn(dt);
    if (gardener.activity != _activity) {
      _activity = gardener.activity;
      _blendFrom = pose;
      _blendAt = seconds;
      walkSeconds = 0;
    } else if (gardener.activity == GardenerActivity.walk) {
      _walk(dt);
    }
    final blend = (seconds - _blendAt) / _blendSeconds;
    final next = _poseNow();
    pose = blend >= 1 ? next : MascotPose.lerp(_blendFrom, next, blend);
    notifyListeners();
  }

  /// A faster mascot takes both longer and quicker steps.
  void _walk(double dt) {
    final hurry = gardener.speed / gardenerTilesPerSecond.first;
    final cadence = math.min(math.sqrt(hurry), _maxCadence);
    walkSeconds += dt * cadence;
    stride = math.min(hurry / cadence, _maxStride);
  }

  // Front and back, and the mirror, swap only when the face is edge on.
  void _turn(double dt) {
    final target = gardener.facingAway && _waveAt == null ? 1.0 : 0.0;
    final step = dt * _spinsPerSecond;
    final next = _spin + (target - _spin).clamp(-step, step);
    final edgeOn = (_spin - 0.5) * (next - 0.5) <= 0;
    _spin = next;
    _away = _spin > 0.5;
    if (edgeOn || _spin == target) turn = gardener.facingLeft ? -1 : 1;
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
    var next = switch (gardener.activity) {
      GardenerActivity.walk => stroll(rest, walkSeconds + mirrorStep),
      GardenerActivity.admire => breathe(
        rest.copyWith(smile: 1, gaze: const Offset(0.7, 0.1)),
        seconds,
      ),
      GardenerActivity.plant => sow(rest, taskProgress!),
      GardenerActivity.water => pour(rest, taskProgress!),
      GardenerActivity.cheer => cheer(rest, into),
      GardenerActivity.rest => breathe(rest, seconds),
    };
    final waveAt = _waveAt;
    if (waveAt != null) {
      final progress = (seconds - waveAt) / waveSeconds;
      if (progress >= 1) {
        _waveAt = null;
      } else if (gardener.task == null) {
        next = wave(next, progress);
      } else {
        next = next.copyWith(smile: 1);
      }
    }
    return next;
  }

  @override
  void dispose() {
    picture.dispose();
    super.dispose();
  }
}
