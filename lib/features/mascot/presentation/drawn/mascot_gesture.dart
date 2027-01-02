import 'dart:math' as math;

import 'package:seed_app/features/mascot/presentation/drawn/mascot_gestures.dart'
    as gestures;
import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart'
    as poses;

/// The one-shot gestures of the hero, with who can do them.
enum MascotGesture {
  wave(poses.wave, poses.waveSeconds),
  nod(gestures.nod, gestures.nodSeconds),
  lookAround(gestures.lookAround, gestures.lookAroundSeconds),
  giggle(gestures.giggle, gestures.giggleSeconds, firstStage: 2),
  wink(gestures.wink, gestures.winkSeconds, firstStage: 3),
  yawn(gestures.yawn, gestures.yawnSeconds),
  hum(gestures.hum, gestures.humSeconds, firstStage: 2),
  nuzzle(gestures.nuzzleOnce, gestures.nuzzleOnceSeconds),
  grow(gestures.grow, gestures.growSeconds),
  proud(gestures.proud, gestures.proudSeconds),
  sparkle(gestures.sparkle, gestures.sparkleSeconds),
  smile(gestures.smile, gestures.smileSeconds),
  sleepyEyes(gestures.sleepyEyes, gestures.sleepyEyesSeconds),
  rustle(gestures.rustle, gestures.rustleSeconds, speciesId: 'seed'),
  fishDart(
    gestures.fishDart,
    gestures.fishDartSeconds,
    speciesId: 'coral',
    firstStage: 3,
  ),
  sporePuff(
    gestures.sporePuff,
    gestures.sporePuffSeconds,
    speciesId: 'fungi',
    firstStage: 2,
  ),
  pointWink(gestures.pointWink, gestures.winkSeconds, firstStage: 3),
  perch(
    gestures.perch,
    gestures.perchSeconds,
    speciesId: 'seed',
    firstStage: 4,
  ),
  kiss(gestures.kiss, gestures.kissSeconds, speciesId: 'coral', firstStage: 3),
  hatTip(
    gestures.hatTip,
    gestures.hatTipSeconds,
    speciesId: 'fungi',
    firstStage: 2,
  );

  const MascotGesture(
    this.move,
    this.seconds, {
    this.firstStage = 1,
    this.speciesId,
  });

  /// The pose at a progress from 0 to 1.
  final poses.MascotPose Function(poses.MascotPose pose, double progress) move;
  final double seconds;
  final int firstStage;

  /// The only species that can do it, or null for all of them.
  final String? speciesId;

  Duration get duration => Duration(
    microseconds: (seconds * Duration.microsecondsPerSecond).round(),
  );

  bool fits(String speciesId, int stage) =>
      stage >= firstStage && (this.speciesId ?? speciesId) == speciesId;

  /// The gesture that [stage] opens for the species, its own one first.
  static MascotGesture? openedAt(String speciesId, int stage) {
    final opened = [
      for (final gesture in values)
        if (gesture.firstStage == stage && gesture.fits(speciesId, stage))
          gesture,
    ];
    return opened.where((gesture) => gesture.speciesId != null).firstOrNull ??
        opened.firstOrNull;
  }
}

/// Draws one of [weights] that the mascot can do.
///
/// The first entry is the everyday gesture. It alone may follow itself, so
/// the others stay as rare as their weights say.
MascotGesture pickGesture(
  Map<MascotGesture, int> weights, {
  required String speciesId,
  required int stage,
  required math.Random random,
  MascotGesture? last,
}) {
  final everyday = weights.keys.first;
  final fitting = [
    for (final MapEntry(key: gesture, value: weight) in weights.entries)
      if (gesture.fits(speciesId, stage) &&
          (gesture == everyday || gesture != last))
        (gesture: gesture, weight: weight),
  ];
  var ticket = random.nextInt(
    fitting.fold(0, (sum, entry) => sum + entry.weight),
  );
  for (final (:gesture, :weight) in fitting) {
    if (ticket < weight) return gesture;
    ticket -= weight;
  }
  return everyday;
}
