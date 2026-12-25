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

/// The plants as drawn, and the beds the mascot still has to change.
typedef GardenPicture = ({Garden garden, Set<GardenTile> pending});

/// The live picture of the garden: the mascot's motion, and the plants as
/// far as the mascot has come with its tasks.
///
/// The stored garden runs ahead, because a tap saves at once. Each task
/// remembers how its bed looked, and the bed looks so until the mascot
/// gets there. Notifies on every frame; [picture] only when a bed changes.
class GardenAnimator extends ChangeNotifier {
  GardenAnimator({math.Random? random}) : _random = random ?? math.Random() {
    gardener = Gardener(random: _random);
  }

  static const double _maxFrameSeconds = 0.1;
  static const double _blendSeconds = 0.22;
  static const double _spinsPerSecond = 4;

  final math.Random _random;
  late final Gardener gardener;

  final ValueNotifier<GardenPicture> picture = ValueNotifier((
    garden: const {},
    pending: const {},
  ));
  final Map<GardenTile, GardenPlant?> _before = {};
  final Map<GardenTile, ({double at, bool sparkles})> _changes = {};
  Garden _stored = const {};
  bool _reduceMotion = false;

  /// The plant on its way from one bed to another.
  GardenPlant? carried;

  /// Seconds of motion so far.
  double seconds = 0;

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

  void setReduceMotion({required bool enabled}) {
    _reduceMotion = enabled;
    if (enabled) _settle();
  }

  /// The garden as stored, which may be ahead of the picture.
  void sync(Garden garden) {
    _stored = garden;
    _refresh();
  }

  // One task per bed at a time: a bed in [GardenPicture.pending] takes none.
  void plant(GardenTile bed) => _do(GardenerActivity.plant, bed, null);

  void water(GardenTile bed) => _do(GardenerActivity.water, bed, _stored[bed]);

  void move(GardenTile from, GardenTile to) {
    final plant = _stored[from];
    _do(GardenerActivity.lift, from, plant, lifts: true);
    _do(GardenerActivity.plant, to, null);
  }

  void greet() {
    if (_reduceMotion) return;
    _waveAt ??= seconds;
  }

  void _do(
    GardenerActivity activity,
    GardenTile bed,
    GardenPlant? before, {
    bool lifts = false,
  }) {
    assert(!_before.containsKey(bed), 'the bed waits for the mascot');
    _before[bed] = before;
    gardener.addTask(
      GardenerTask(
        activity,
        bed,
        onReveal: () {
          carried = lifts ? before : null;
          _reveal(bed);
        },
      ),
    );
    _refresh();
    if (_reduceMotion) _settle();
  }

  void _settle() {
    gardener.finishTasks();
    _changes.clear();
    carried = null;
    turn = gardener.facingLeft ? -1 : 1;
    _away = false;
    _spin = 0;
    pose = MascotPose(mirrored: turn < 0);
    notifyListeners();
  }

  void _reveal(GardenTile bed) {
    final before = _before.remove(bed);
    _refresh();
    final after = picture.value.garden[bed];
    if (after == null) return;
    _changes[bed] = (
      at: seconds,
      sparkles:
          before != null && (after.fullGrown || after.stage > before.stage),
    );
  }

  void _refresh() {
    final garden = {..._stored};
    for (final MapEntry(key: bed, value: plant) in _before.entries) {
      if (plant == null) {
        garden.remove(bed);
      } else {
        garden[bed] = plant;
      }
    }
    gardener.planted = garden.keys.toSet();
    picture.value = (garden: garden, pending: _before.keys.toSet());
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
  /// when it grows, and at every watering once it is full grown.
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
    }
    final blend = (seconds - _blendAt) / _blendSeconds;
    final next = _poseNow();
    pose = blend >= 1 ? next : MascotPose.lerp(_blendFrom, next, blend);
    notifyListeners();
  }

  // The body keeps its width and the face slides round it. Front and back
  // swap when the face is edge on, and the mirror never swaps in between.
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
      GardenerActivity.walk => stroll(rest, into + mirrorStep),
      GardenerActivity.admire => breathe(
        rest.copyWith(smile: 1, gaze: const Offset(0.7, 0.1)),
        seconds,
      ),
      GardenerActivity.plant ||
      GardenerActivity.lift => sow(rest, taskProgress!),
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
