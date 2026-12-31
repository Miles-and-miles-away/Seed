// The work in the garden, laid over a walk: carry a tool, water, plant, admire.
import 'dart:math' as math;
import 'dart:ui';

import 'gestures.dart';
import 'kit.dart';
import 'smooth.dart';

/// What a mascot does at a bed. The bed is on the side of the tool.
enum GardenAct {
  water(_water, 2.6, Tool.can),
  plant(_plant, 2.4, Tool.pouch),
  admire(_admire, 2.6, null);

  const GardenAct(this._move, this.seconds, this.tool);
  final Pose Function(Pose rest, double progress, double side, bool ball) _move;
  final double seconds;

  /// The tool of the work, or null if each tool will do.
  final Tool? tool;
}

const ArmPose _carrying = ArmPose(swing: 40, lift: 58, bend: 8);
const ArmPose _behind = ArmPose(swing: -swingBack, bend: 20);
// The shares of the rest before the way: the hand is down, then the tool is in
// the other hand, then that hand is up.
const double _down = 0.26;
const double _over = 0.87;
const double _up = 1.17;

/// The pose of [w] at [t] with a [tool], and the place of the body.
///
/// The hand on the side of the path holds the tool. Before the way back the tool
/// goes behind the back to the other hand. With [last] the first way starts with
/// that tool in the other hand, and [tool] comes out from behind the back.
(Pose, ({double x, double z})) carry(
  Walker w,
  double t,
  Tool tool, {
  Tool? last,
}) {
  final (p, body) = w.at(t);
  final back = w.before != null;
  final first = back ? 1.0 : -1.0;
  final x = back || last != null ? (t - w.since) / restSeconds : _up;
  final hand = first * (1 - 2 * smoothstep(_down, _over, x));
  final passed = x >= (_down + _over) / 2;
  final low = smoothstep(0, _down, x) * (1 - smoothstep(_over, _up, x));
  ArmPose arm(ArmPose free, bool holds) =>
      mixArm(holds ? _carrying : free, _behind, low);
  return (
    p.copy(
      held: Held(passed ? tool : last ?? tool, hand: hand),
      armL: arm(p.armL, passed != back),
      armR: arm(p.armR, passed == back),
    ),
    body,
  );
}

/// The pose of [act] at [progress] over the carrying pose at [t]. The parts on
/// the ground sink for it, so that none covers the tool.
///
/// [over] is the pose that shows now, from `idle`, for the companions.
(Pose, ({double x, double z})) work(
  Walker w,
  GardenAct act,
  Tool tool,
  double t,
  double progress, {
  Tool? last,
  Pose? over,
}) {
  final (rest, body) = carry(w, t, tool, last: last);
  final since = progress.clamp(0, 1) * act.seconds;
  Pose clear(Pose p) => makeWay(
    w,
    over ?? rest,
    p.copy(
      ground: [
        for (var i = 0; i < w.parts; i++)
          rest.grown(i) * w.cleared(since, act.seconds, i),
      ],
    ),
    since,
    act.seconds,
  );
  if (progress <= 0 || progress >= 1) return (clear(rest), body);
  final p = act._move(rest, progress, rest.held!.hand, w.ball);
  final (pose, by) = fitMove(w, rest, p);
  return (clear(pose), (x: body.x + by.x, z: body.z + by.z));
}

double _swell(double t, double from, double to, double edge) =>
    smoothstep(0, edge, math.min(t - from, to - t));

const double _mostTurn = 26;

/// The body turns by [amount] to look at [to] degrees on [side].
double _turn(Pose p, double side, double to, double amount) =>
    p.yaw + (side * to - p.yaw).clamp(-_mostTurn, _mostTurn) * amount;

Pose _arms(Pose p, double side, ArmPose holds, double other, double amount) {
  ArmPose arm(ArmPose a, double hand) => hand == side
      ? mixArm(a, holds, amount)
      : ArmPose(swing: a.swing, lift: a.lift + other * amount, bend: a.bend);
  return p.copy(armL: arm(p.armL, 1), armR: arm(p.armR, -1));
}

const double _edge = 0.2;
const ArmPose _pouring = ArmPose(swing: 45, lift: 88);
// The body hides a far hand in a large turn, and a mouth needs a large one.
const double _mouthTurn = 36;
const double _pourTurn = 12;
const double _pourLean = 6;
const double _pourSquash = 0.03;
const double _pourSwing = 3;
const double _otherPour = 24;
const double _pourFrom = 0.2;
const double _pourTo = 0.86;

/// Reaches over the bed and tips the can. The eyes follow the water down.
Pose _water(Pose p, double progress, double side, bool ball) {
  final amount = _swell(progress, 0, 1, _edge);
  final sway = amount * math.sin(progress * 4 * math.pi);
  final held = Held(
    p.held!.tool,
    hand: side,
    tip: _swell(progress, 0.08, 0.92, _edge),
    flow: (progress - _pourFrom) / (_pourTo - _pourFrom),
  );
  final pour = ArmPose(
    swing: _pouring.swing,
    lift: _pouring.lift + _pourSwing * sway,
  );
  return _arms(p, side, pour, _otherPour, amount).copy(
    held: held,
    yaw: _turn(p, side, ball ? _mouthTurn : _pourTurn, amount),
    lean: p.lean + _pourLean * amount,
    stretch: p.stretch - _pourSquash * amount,
    blink: p.blink * (1 - amount),
    gaze: Offset(0.8 * side, 0.6) * amount,
  );
}

const ArmPose _sowing = ArmPose(swing: 50, lift: 72);
const double _sowLean = 8;
const double _sowSquash = 0.08;
const double _sowShakes = 5;
const double _shakeArm = 7;
const double _shakeTip = 0.08;
const double _otherSow = 17;
const double _sowFrom = 0.26;
const double _sowTo = 0.72;

/// Turns the pouch over the bed and shakes the seeds out.
Pose _plant(Pose p, double progress, double side, bool ball) {
  final amount = _swell(progress, 0, 1, _edge);
  final shake =
      _swell(progress, 0.2, 0.8, 0.12) *
      math.sin(progress * _sowShakes * 2 * math.pi);
  final held = Held(
    p.held!.tool,
    hand: side,
    tip: _swell(progress, 0.04, 0.96, 0.22) + _shakeTip * shake,
    flow: (progress - _sowFrom) / (_sowTo - _sowFrom),
  );
  final sow = ArmPose(
    swing: _sowing.swing,
    lift: _sowing.lift + _shakeArm * shake,
  );
  return _arms(p, side, sow, _otherSow, amount).copy(
    held: held,
    yaw: _turn(p, side, ball ? _mouthTurn : _pourTurn, amount),
    lean: p.lean + _sowLean * amount,
    stretch: p.stretch - _sowSquash * amount,
    blink: p.blink * (1 - amount),
    gaze: Offset(0.8 * side, 0.8) * amount,
  );
}

const double _admireTurn = 24;
const double _admireTilt = 3;
const double _admireLean = 3;

/// Turns to the bed, looks at it with open eyes, then smiles.
Pose _admire(Pose p, double progress, double side, bool ball) {
  final amount = _swell(progress, 0, 1, _edge);
  final smile = _swell(progress, 0.42, 0.94, 0.12);
  return p.copy(
    yaw: _turn(p, side, _admireTurn, amount),
    lean: p.lean + _admireLean * amount,
    roll: p.roll - side * _admireTilt * smile,
    blink: p.blink * (1 - amount),
    gaze: Offset(0.8 * side, 0.35) * amount,
    smile: smile,
  );
}
