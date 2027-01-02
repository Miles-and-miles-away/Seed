import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/animation.dart';

import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart';

// 1 between [from] and [to], easing in and out over [edge] at each end.
double _swell(double t, double from, double to, double edge) => Curves.easeInOut
    .transform((math.min(t - from, to - t) / edge).clamp(0.0, 1.0));

const double _winkFaceSeconds = 1.2;
const double _winkShutSeconds = 0.6;
const double winkSeconds = _winkFaceSeconds * 2 + _winkShutSeconds;
const double _winkLidSeconds = 0.06;
const double _winkMouthSeconds = 0.14;
const double _winkSmile = 0.6;

/// A wink of the screen-right eye; [progress] runs 0..1.
///
/// The eyes face the viewer for a second before and after it, and the
/// mouth moves only while the lid is down, so the open eye never narrows.
MascotPose wink(MascotPose pose, double progress) {
  final t = progress.clamp(0.0, 1.0) * winkSeconds;
  const shut = _winkFaceSeconds;
  const open = _winkFaceSeconds + _winkShutSeconds;
  final facing = _swell(t, 0, winkSeconds, 0.2);
  return pose.copyWith(
    gaze: pose.gaze * (1 - facing),
    eyeOpen: lerpDouble(pose.eyeOpen, 1, facing),
    wink: _swell(t, shut, open, _winkLidSeconds),
    smile: math.max(
      pose.smile,
      _winkSmile *
          _swell(
            t,
            shut + _winkLidSeconds,
            open - _winkLidSeconds,
            _winkMouthSeconds,
          ),
    ),
  );
}

const double _pointEdge = 0.55;

/// A [wink] with a hand that points at the viewer; [progress] runs 0..1.
MascotPose pointWink(MascotPose pose, double progress) {
  final t = progress.clamp(0.0, 1.0) * winkSeconds;
  return wink(
    pose,
    progress,
  ).copyWith(point: _swell(t, 0.1, winkSeconds - 0.1, _pointEdge));
}

const double perchSeconds = 4.4;

/// When the bird leaves the canopy, lands on the arm, leaves the arm and is
/// home again, in seconds.
const double perchOff = 0.6;
const double perchOn = 1.55;
const double perchUp = 3.05;
const double perchHome = 4;
const List<double> perchChirps = [1.85, 2.2, 2.55];
// With the rest angle of the tree, this holds the arm level.
const double _perchArm = 0.62;
const double _perchDip = 0.12;
const Offset _perchLook = Offset(0.8, 0.1);

/// The tree holds an arm out, and its bird flies down to sit and sing on
/// it; [progress] runs 0..1.
MascotPose perch(MascotPose pose, double progress) {
  final p = progress.clamp(0.0, 1.0);
  final t = p * perchSeconds;
  final hold = _swell(t, 0.1, perchSeconds - 0.1, 0.7);
  final weight =
      _swell(t, perchOn - 0.05, perchOn + 0.4, 0.15) -
      0.6 * _swell(t, perchUp, perchUp + 0.4, 0.15);
  return pose.copyWith(
    armR: lerpDouble(pose.armR, _perchArm, hold)! - _perchDip * weight,
    gaze: Offset.lerp(pose.gaze, _perchLook, hold),
    smile: math.max(pose.smile, _swell(t, perchOn, perchUp + 0.3, 0.25)),
    visit: p,
  );
}

const double kissSeconds = 4;

/// When each fish reaches a cheek, in seconds, and how long it stays.
const List<double> kissAt = [1.25, 1.75];
const double kissLong = 0.35;
const double kissGladUntil = 3.3;
const double _kissDip = -0.03;
const double _kissArms = 0.45;

/// The coral faces the viewer while each fish swims up to kiss a cheek;
/// [progress] runs 0..1.
MascotPose kiss(MascotPose pose, double progress) {
  final p = progress.clamp(0.0, 1.0);
  final t = p * kissSeconds;
  final facing = _swell(t, 0, kissSeconds, 0.6);
  final glad = _swell(t, kissAt.first, kissGladUntil, 0.25);
  return pose.copyWith(
    gaze: pose.gaze * (1 - facing),
    squash: pose.squash * (1 - glad) + _kissDip * glad,
    glad: math.max(pose.glad, glad),
    armL: pose.armL + _kissArms * glad,
    armR: pose.armR + _kissArms * glad,
    visit: p,
  );
}

const double hatTipSeconds = 3;
const double _bowFrom = 0.6;
const double _bowTo = 2.4;
const double _bowDip = -0.07;
const double _bowLook = 0.7;
const double _bowSmile = 0.5;
// Far enough up for the hand to meet the rim of the cap.
const double _rimArm = 2;

/// The mushroom takes the rim of its cap and bows with shut eyes;
/// [progress] runs 0..1.
MascotPose hatTip(MascotPose pose, double progress) {
  final t = progress.clamp(0.0, 1.0) * hatTipSeconds;
  final bow = _swell(t, _bowFrom, _bowTo, 0.5);
  final shut = _swell(t, _bowFrom + 0.3, _bowTo - 0.3, 0.12);
  return pose.copyWith(
    gaze: Offset.lerp(pose.gaze, const Offset(0, _bowLook), bow),
    eyeOpen: math.min(pose.eyeOpen, 1 - shut),
    smile: math.max(pose.smile, _bowSmile * shut),
    squash: pose.squash + _bowDip * bow,
    topSway: pose.topSway * (1 - bow),
    armL: lerpDouble(pose.armL, _rimArm, _swell(t, 0, hatTipSeconds, 0.55)),
    tip: bow,
  );
}

const double sleepSettleSeconds = 1.6;
const double sleepBreathSeconds = 5.4;
const double _sleepShutSeconds = 0.6;
const double _sleepBreath = 0.028;
const double _sleepSlump = -0.05;
const double _sleepSink = 0.8;
const double _sleepLean = 0.05;
const double _sleepDroop = 0.1;
const double _snoozeFrom = sleepBreathSeconds / 4;
const double _snoozeEvery = sleepBreathSeconds * 2;
const double _snoozeSeconds = 4.6;

/// Sits down, shuts the eyes and breathes slowly and deeply.
///
/// A "Zzz" floats up as every second breath goes out.
MascotPose sleep(MascotPose pose, double seconds) {
  final settle = Curves.easeInOut.transform(
    (seconds / sleepSettleSeconds).clamp(0.0, 1.0),
  );
  final shut = Curves.easeIn.transform(
    (seconds / _sleepShutSeconds).clamp(0.0, 1.0),
  );
  final breath = math.sin(seconds / sleepBreathSeconds * 2 * math.pi);
  final snooze = (seconds - _snoozeFrom) % _snoozeEvery / _snoozeSeconds;
  return pose.copyWith(
    gaze: pose.gaze * (1 - shut),
    eyeOpen: math.min(pose.eyeOpen, 1 - shut),
    squash: pose.squash + settle * (_sleepSlump + _sleepBreath * breath),
    sink: pose.sink + settle * _sleepSink,
    lean: pose.lean + settle * _sleepLean,
    topSway: pose.topSway + settle * _sleepDroop * (1 + breath / 4),
    snooze: seconds < _snoozeFrom ? 0 : math.min(snooze, 1),
  );
}

const double yawnSeconds = 2.6;
const double _yawnArms = 1.5;
const double _yawnDip = -0.12;
const double _yawnLean = 0.06;

/// A dip, then a yawning stretch; [progress] runs 0..1.
///
/// The deep dip carries the stretch at stage 1, which has no arms.
MascotPose yawn(MascotPose pose, double progress) {
  final t = progress.clamp(0.0, 1.0) * yawnSeconds;
  final dip = _swell(t, 0, 0.9, 0.45);
  final stretch = _swell(t, 0.5, 2.5, 0.55);
  final shut = _swell(t, 0.2, yawnSeconds, 0.25);
  return pose.copyWith(
    gaze: pose.gaze * (1 - shut),
    eyeOpen: math.min(pose.eyeOpen, 1 - shut),
    wow: math.max(pose.wow, stretch),
    squash: pose.squash * (1 - stretch) + _yawnDip * dip,
    armL: pose.armL + _yawnArms * stretch,
    armR: pose.armR + _yawnArms * stretch,
    lean: pose.lean - _yawnLean * stretch,
  );
}

const double smileSeconds = 2.2;

/// A warm smile that comes and goes; [progress] runs 0..1.
MascotPose smile(MascotPose pose, double progress) {
  final t = progress.clamp(0.0, 1.0) * smileSeconds;
  return pose.copyWith(
    smile: math.max(pose.smile, _swell(t, 0, smileSeconds, 0.4)),
  );
}

const double sleepyEyesSeconds = 3.6;
const double _sleepyBlinks = 3;
const double _sleepyOpen = 0.45;

/// Heavy lids that rise part of the way and fall shut again, a few times;
/// [progress] runs 0..1. A sleeper sleeps on.
MascotPose sleepyEyes(MascotPose pose, double progress) {
  final p = progress.clamp(0.0, 1.0);
  final amount = _swell(p * sleepyEyesSeconds, 0, sleepyEyesSeconds, 0.3);
  final lift = math.pow(math.sin(p * math.pi * _sleepyBlinks), 2);
  return pose.copyWith(
    eyeOpen: lerpDouble(pose.eyeOpen, _sleepyOpen * lift, amount),
  );
}

const double giggleSeconds = 2.4;
const double _giggleBobs = 5;
const double _giggleFade = 0.6;
const double _giggleDip = -0.085;
const double _giggleTilt = 0.075;
const double _giggleArms = 0.75;
const double _giggleSway = 0.09;

/// Happy shut eyes, a tilt to one side then the other, and soft chuckle
/// bobs that fade; [progress] runs 0..1.
MascotPose giggle(MascotPose pose, double progress) {
  final p = progress.clamp(0.0, 1.0);
  final amount = _swell(p * giggleSeconds, 0, giggleSeconds, 0.35);
  final tilt = math.sin(p * 2 * math.pi);
  final chuckle = math.pow(math.sin(p * math.pi * _giggleBobs), 2);
  final bob = amount * chuckle * (1 - _giggleFade * p);
  return pose.copyWith(
    squash: pose.squash * (1 - amount) + _giggleDip * bob,
    lean: pose.lean + _giggleTilt * tilt,
    armL: pose.armL + amount * _giggleArms * (1 - bob / 3),
    armR: pose.armR + amount * _giggleArms * (1 - bob / 3),
    topSway: pose.topSway - _giggleSway * tilt,
    smile: math.max(pose.smile, amount),
  );
}

const double rustleSeconds = 2.4;
const double rustleShakes = 5;
const double _rustleSway = 0.07;
const double _rustleLean = 0.03;
const double _rustleArms = 0.6;

/// The sprout shakes its leaves with a smile; [progress] runs 0..1.
MascotPose rustle(MascotPose pose, double progress) {
  final p = progress.clamp(0.0, 1.0);
  final amount = _swell(p, 0, 1, 0.25);
  final shake = amount * math.sin(p * 2 * math.pi * rustleShakes);
  return pose.copyWith(
    squash: pose.squash * (1 - amount),
    topSway: pose.topSway + _rustleSway * shake,
    lean: pose.lean - _rustleLean * shake,
    armL: pose.armL + amount * _rustleArms,
    armR: pose.armR + amount * _rustleArms,
    smile: math.max(pose.smile, amount),
    quirk: p,
  );
}

const double sporePuffSeconds = 3.2;

/// When the spores leave the cap, as a share of [sporePuffSeconds].
const double sporePuffAt = 0.24;
const double _puffDip = -0.12;
const double _puffStretch = 0.04;
const double _puffArms = 0.7;

/// The mushroom squeezes down, then springs up and lets a cloud of spores
/// go; [progress] runs 0..1.
MascotPose sporePuff(MascotPose pose, double progress) {
  final p = progress.clamp(0.0, 1.0);
  final squeeze = _swell(p, 0, sporePuffAt + 0.06, 0.12);
  final spring = _swell(p, sporePuffAt, 0.5, 0.08);
  final happy = _swell(p, sporePuffAt, 0.85, 0.08);
  return pose.copyWith(
    squash: pose.squash + _puffDip * squeeze + _puffStretch * spring,
    eyeOpen: math.min(pose.eyeOpen, 1 - squeeze),
    armL: pose.armL + _puffArms * spring,
    armR: pose.armR + _puffArms * spring,
    smile: math.max(pose.smile, happy),
    quirk: p,
  );
}

const double fishDartSeconds = 3.2;
const double _dartLook = -0.8;
const double _dartWow = 0.45;
const double _dartArms = 0.5;

/// The coral looks up while its fish dart around it, then smiles;
/// [progress] runs 0..1.
MascotPose fishDart(MascotPose pose, double progress) {
  final p = progress.clamp(0.0, 1.0);
  final look = _swell(p, 0, 0.75, 0.1);
  final happy = _swell(p, 0.68, 1, 0.08);
  return pose.copyWith(
    gaze: Offset.lerp(pose.gaze, const Offset(0, _dartLook), look),
    wow: math.max(pose.wow, _dartWow * look),
    armL: pose.armL + _dartArms * look,
    armR: pose.armR + _dartArms * look,
    smile: math.max(pose.smile, happy),
    quirk: p,
  );
}

const double lookAroundSeconds = 3.4;
const double _lookReach = 0.9;
const double _lookLean = 0.045;

/// A curious glance to one side, then the other; [progress] runs 0..1.
MascotPose lookAround(MascotPose pose, double progress) {
  final t = progress.clamp(0.0, 1.0) * lookAroundSeconds;
  final left = _swell(t, 0.1, 1.6, 0.3);
  final right = _swell(t, 1.6, 3.2, 0.3);
  final own = 1 - _swell(t, 0, lookAroundSeconds, 0.1);
  final look = right - left;
  return pose.copyWith(
    gaze: pose.gaze * own + Offset(_lookReach * look, 0),
    lean: pose.lean + _lookLean * look,
    topSway: pose.topSway - _lookLean * look,
  );
}

const double humSeconds = 4.8;
const double _humSways = 3;
const double _humHips = 2;
const double _humLean = 0.035;
const double _humSway = 0.07;
const double _humArms = 0.3;

/// Happy shut eyes, a closed mouth and a slow sway while a few notes float
/// up; [progress] runs 0..1.
MascotPose hum(MascotPose pose, double progress) {
  final p = progress.clamp(0.0, 1.0);
  final amount = _swell(p * humSeconds, 0, humSeconds, 0.5);
  final sway = amount * math.sin(p * 2 * math.pi * _humSways);
  return pose.copyWith(
    squash: pose.squash * (1 - amount),
    glad: math.max(pose.glad, amount),
    hips: pose.hips - _humHips * sway,
    lean: pose.lean + _humLean * sway,
    topSway: pose.topSway - _humSway * sway,
    armL: pose.armL + amount * _humArms,
    armR: pose.armR + amount * _humArms,
    tune: p,
  );
}

const double _nuzzleSettleSeconds = 0.5;
const double _nuzzleRubSeconds = 1.4;
const double _nuzzleLean = 0.08;
const double _nuzzleHips = 1.6;
const double _nuzzleDip = -0.035;

/// Leans towards the gaze with happy shut eyes and rubs softly against it.
MascotPose nuzzle(MascotPose pose, double seconds) {
  final amount = Curves.easeInOut.transform(
    (seconds / _nuzzleSettleSeconds).clamp(0.0, 1.0),
  );
  final rub = math.sin(seconds / _nuzzleRubSeconds * 2 * math.pi);
  final toward = amount * pose.gaze.dx * (0.8 + 0.2 * rub);
  return pose.copyWith(
    squash: pose.squash * (1 - amount) + amount * _nuzzleDip * (1 + rub) / 2,
    glad: math.max(pose.glad, amount),
    lean: pose.lean + _nuzzleLean * toward,
    hips: pose.hips - _nuzzleHips * toward,
    topSway: pose.topSway - _nuzzleLean * toward,
  );
}

const double nuzzleOnceSeconds = 2.8;

/// One [nuzzle] to the side that ends by itself.
MascotPose nuzzleOnce(MascotPose pose, double progress) => MascotPose.lerp(
  pose,
  nuzzle(pose.copyWith(gaze: const Offset(1, 0)), progress * nuzzleOnceSeconds),
  _swell(progress, 0, 1, 0.2),
);

const double nodSeconds = 1.5;
const double _nodDips = 2;
const double _nodLook = 0.9;
const double _nodSquash = -0.07;

/// Two soft dips of the face and the body; [progress] runs 0..1.
MascotPose nod(MascotPose pose, double progress) {
  final p = progress.clamp(0.0, 1.0);
  final own = 1 - _swell(p, 0, 1, 0.1);
  final dip = math.pow(math.sin(p * math.pi * _nodDips), 2);
  return pose.copyWith(
    gaze: pose.gaze * own + Offset(0, _nodLook * dip),
    squash: pose.squash + _nodSquash * dip,
  );
}

const double growSeconds = 1.25;
const double _growAt = 0.42;
const double _growCrouch = -0.17;
const double _growSpring = 0.17;
const double _growArms = 1.1;

// 0 to 1 between [from] and [to], easing in and out.
double _ease(double t, double from, double to) =>
    Curves.easeInOut.transform(((t - from) / (to - from)).clamp(0.0, 1.0));

/// How much of a new size shows during [grow], from 0 to 1.
const Curve growthCurve = Interval(
  _growAt / growSeconds,
  (_growAt + 0.16) / growSeconds,
  curve: Curves.easeOut,
);

/// A deep crouch with the eyes shut, then a spring up with the arms high
/// that wobbles to rest; [progress] runs 0..1.
MascotPose grow(MascotPose pose, double progress) {
  final t = progress.clamp(0.0, 1.0) * growSeconds;
  final since = math.max<double>(0, t - _growAt);
  final rest = 1 - _ease(t, 0.9, growSeconds);
  final crouch =
      _ease(t, 0, 0.3) * (1 - _ease(t, _growAt - 0.04, _growAt + 0.08));
  final shut = _ease(t, 0.05, 0.2) * (1 - _ease(t, _growAt, _growAt + 0.08));
  final up = _ease(t, _growAt, _growAt + 0.15) * rest;
  final wobble =
      math.exp(-4.6 * since) *
      math.sin(2 * math.pi * 2.3 * since + 0.5) *
      _ease(since, 0, 0.06) *
      rest;
  return pose.copyWith(
    squash: pose.squash + _growCrouch * crouch + _growSpring * wobble,
    eyeOpen: math.min(pose.eyeOpen, 1 - shut),
    smile: math.max(pose.smile, up),
    armL: pose.armL + _growArms * up,
    armR: pose.armR + _growArms * up,
  );
}

const double proudSeconds = 3.6;
const double _proudBreath = -0.1;
const double _proudLean = -0.045;
const double _proudLift = -0.9;
const double _proudArms = 0.85;
const double _proudSmile = 0.7;
const double _proudPuff = -0.035;

/// A deep breath, then the chest out, the chin up and the arms wide in a
/// light; [progress] runs 0..1.
MascotPose proud(MascotPose pose, double progress) {
  final p = progress.clamp(0.0, 1.0);
  final t = p * proudSeconds;
  final breath = _swell(t, 0, 0.8, 0.4);
  final chest = _swell(t, 0.4, proudSeconds, 0.35);
  return pose.copyWith(
    gaze: Offset.lerp(pose.gaze, const Offset(0, _proudLift), chest),
    squash:
        pose.squash * (1 - chest) + _proudBreath * breath + _proudPuff * chest,
    lean: pose.lean + _proudLean * chest,
    armL: pose.armL + _proudArms * chest,
    armR: pose.armR + _proudArms * chest,
    glad: math.max(pose.glad, chest),
    smile: math.max(pose.smile, _proudSmile * chest),
    glow: p,
  );
}

const double sparkleSeconds = 3;
const double _sparkleArms = 0.8;

/// Star-struck: stars in wide eyes, a big smile and more stars that twinkle
/// all around; [progress] runs 0..1.
MascotPose sparkle(MascotPose pose, double progress) {
  final p = progress.clamp(0.0, 1.0);
  final amount = _swell(p * sparkleSeconds, 0, sparkleSeconds, 0.3);
  return pose.copyWith(
    gaze: pose.gaze * (1 - amount),
    eyeOpen: lerpDouble(pose.eyeOpen, 1, amount),
    smile: math.max(pose.smile, amount),
    sparkle: amount,
    stars: p,
    armL: pose.armL + _sparkleArms * amount,
    armR: pose.armR + _sparkleArms * amount,
  );
}
