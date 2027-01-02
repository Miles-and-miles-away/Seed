// The gestures of the cast. Each one is laid over the rest pose.
import 'dart:math' as math;
import 'dart:ui';

import 'cast.dart';
import 'coral.dart' show cheekOf, fishLong, shoals;
import 'effects.dart';
import 'fungi.dart' show sporePuffAt;
import 'kit.dart';
import 'seed.dart' show bird4, canopy4Path, perch4, seed4Form;
import 'smooth.dart';

part 'routines.dart';

/// A pose at a progress from 0 to 1, over [pose].
///
/// The degrees and shares fit the seed of stage 2. [playGesture] fits them to
/// the weight and the arms of each character.
typedef Move = Pose Function(Pose pose, double progress);

/// What a [Move] cannot know: exact arms and companions for the character of a
/// walker, over its fitted pose, [t] seconds after the start.
typedef Finish = Pose Function(Walker w, Pose pose, double t);

/// The gestures in place, with who can do them.
enum Gesture {
  nod(_nod, 1.5),
  lookAround(_lookAround, 4.2),
  giggle(_giggle, 2.4, firstStage: 2),
  wink(_wink, _winkSeconds, firstStage: 3),
  yawn(_yawn, _yawnSeconds),
  nuzzle(_nuzzle, 2.8),
  cheer(_cheer, 2.5),
  hum(_hum, 4.8, firstStage: 2),
  proud(_proud, 3.6),
  sparkle(_sparkle, 3),
  rustle(_rustle, 3, kind: 'seed', finish: _rustleWay),
  sporePuff(_sporePuff, 3.2, firstStage: 2, kind: 'fungi'),
  fishDart(_fishDart, 3.2, firstStage: 3, kind: 'coral', finish: _dartWay),
  perch(_perch, 4.4, firstStage: 4, kind: 'seed', finish: _perchWay),
  kiss(_kiss, 4, firstStage: 3, kind: 'coral', finish: _kissWay),
  hatTip(_hatTip, 3, firstStage: 2, kind: 'fungi', finish: _hatHand),
  pointWink(_wink, _winkSeconds, firstStage: 3, finish: _pointHand),
  wave(_wave, 2.4);

  const Gesture(
    this.move,
    this.seconds, {
    this.firstStage = 1,
    this.kind,
    this.finish,
  });

  final Move move;
  final double seconds;
  final int firstStage;
  final Finish? finish;

  /// The only character that can do it, or null for all of them.
  final String? kind;

  bool fits(String kind, int stage) =>
      stage >= firstStage && (this.kind ?? kind) == kind;
}

// The way of the arm of the seed from hanging to raised, in degrees.
const double _armWay = 80;

/// The pose of [g] at [progress] and the place of the body, for a character at
/// rest [t] seconds into its breath.
///
/// [over] is the pose that shows now, from [idle] or [follow], in place of the
/// rest pose. Give it in each frame, so that nothing jumps.
///
/// The feet stay on their places. A lifted foot is one with more knee bend.
(Pose, ({double x, double z})) playGesture(
  Walker w,
  Gesture g,
  double t,
  double progress, {
  Pose? over,
}) {
  final rest = over ?? w.at(t).$1;
  if (progress <= 0 || progress >= 1) return (rest, (x: 0, z: 0));
  final (pose, body) = fitMove(w, rest, g.move(rest, progress));
  final fits = g.fits(w.who.replaceAll(RegExp(r'\d'), ''), w.stage);
  final finish = fits ? g.finish : null;
  final since = progress * g.seconds;
  final done = finish?.call(w, pose, since) ?? pose;
  final share = swell(since, 0, g.seconds, _joinLong);
  return (_joinWay(w, pose, done, since, share), body);
}

/// The bird of [rest] in [p], moved with its places on the canopy. In the air it
/// moves between them.
Pose _seated(Walker w, Pose rest, Pose p) {
  final bird = rest.free?.first;
  if (w.who != 'seed4' || bird == null) return p;
  (Offset, Offset) seats(Pose q) {
    final s = seed4Form(q);
    final canopy = canopy4Path(s, q);
    Offset seat(double side) => fromBody(q, perch4(s, q, canopy, side));
    return (seat(-1), seat(1));
  }

  final (left, right) = seats(rest);
  final (nowLeft, nowRight) = seats(p);
  final at = bird.on(rest.yaw);
  final wide = right.dx - left.dx;
  final share = ((at.dx - left.dx) / wide).clamp(0.0, 1.0);
  final by = Offset.lerp(nowLeft - left, nowRight - right, share)!;
  return p.copy(
    free: [
      Free(
        unproject(at + by - stand, p.yaw, _idleDepth),
        turn: bird.turn,
        wing: bird.wing,
      ),
    ],
  );
}

const double _joinLong = 0.5;
const double _joinArc = 0.35;
const double _joinHigh = 40;
const double _joinFar = 20;
const double _joinDeep = 0.85;
const double _idleDepth = -20;

/// The companions of [w] at their usual places in [p].
List<Free> _atHome(Walker w, Pose p) {
  Free at(Offset place, int i, double wing) => Free(
    unproject(place - stand, p.yaw, _idleDepth),
    turn: p.drift?[i].turn ?? 0,
    wing: wing,
  );
  if (w.who == 'seed4') {
    final s = seed4Form(p);
    return [at(bird4(s, p, canopy4Path(s, p)), 0, p.wing)];
  }
  final fish = shoals[w.who]?.length ?? 0;
  return [for (var i = 0; i < fish; i++) at(_fishHome(w, p, i), i, 0)];
}

/// The pose [p] at [since] of the [seconds] of a walk or of garden work. The
/// companions go home from their places in [over] as it starts, the fish behind
/// the body and the bird over the canopy. At its end they go back.
Pose makeWay(Walker w, Pose over, Pose p, double since, double seconds) {
  final share = swell(since, 0, seconds, _joinLong);
  if (over.free == null || share >= 1) return p;
  return _joinWay(w, over, p.copy(free: _atHome(w, p)), since, share);
}

/// The companions of [p] go by [share] from their places in [rest] to their
/// ways in the gesture.
Pose _joinWay(Walker w, Pose rest, Pose p, double t, double share) {
  final way = p.free;
  if (way == null || identical(rest.free, way)) return p;
  final was = rest.free ?? (w.who == 'seed4' ? _atHome(w, rest) : null);
  if (was == null) return p;
  final bird = w.who == 'seed4';
  final mid = math.sin(math.pi * share);
  return p.copy(
    free: [
      for (final (i, to) in way.indexed)
        () {
          final from = was[i];
          final far = (to.at - from.at).length;
          final start = from.on(rest.yaw) - stand;
          final (end, depth) = project(to.at, p.yaw, Offset.zero);
          // It keeps its order with the body until it is almost there.
          final turned = smoothstep(_joinDeep, 1, share);
          // The bird goes over the canopy, not through it.
          final up = bird ? mid * math.min(far * _joinArc, _joinHigh) : 0.0;
          final flap = bird ? mid * math.min(far / _joinFar, 1) : 0.0;
          return Free(
            unproject(
              Offset.lerp(start, end, share)! - Offset(0, up),
              p.yaw,
              mix(_idleDepth, depth, turned),
            ),
            turn: bird
                ? birdTurn(mix(birdShare(from.turn), birdShare(to.turn), share))
                : mix(from.turn, to.turn, share),
            wing: mix(mix(from.wing, to.wing, share), wingAt(t), flap),
            beak: to.beak,
            song: to.song,
          );
        }(),
    ],
  );
}

/// The pose [p] of a [Move] over [rest], fitted to the character of [w].
(Pose, ({double x, double z})) fitMove(Walker w, Pose rest, Pose p) {
  final base = gaits[2]!;
  final k = w.k;
  final turned = p.yaw - rest.yaw;
  double fit(double from, double to, double share) =>
      from + (to - from) * share;

  final drawings = sheets[w.who]!.drawings;
  final raised = drawings['waveA']?.armL.lift ?? 0;
  final reach = (raised - drawings['rest']!.armL.lift) / _armWay;
  ArmPose arm(ArmPose from, ArmPose to) => ArmPose(
    swing: to.swing,
    lift: fit(from.lift, to.lift, reach),
    bend: to.bend,
  );

  final stretch = fit(rest.stretch, p.stretch, w.gait.crush / base.crush);
  final on = solve(k, rest);
  final now = solve(k, p);
  final wide = math.sqrt(stretch / rest.stretch);
  LegPose leg(int i, LegPose from) {
    if (w.ball) return from;
    final V3(:x, :z) = on.ankle[i];
    return legTo(
      k,
      i,
      (x * cosD(turned) - z * sinD(turned)) * wide,
      (x * sinD(turned) + z * cosD(turned)) * wide - k.hipZ,
      now.hip[i].y - now.ankle[i].y,
      from.turn - turned,
    );
  }

  final pose = p.copy(
    roll: fit(rest.roll, p.roll, w.gait.groove / base.groove),
    sway: fit(rest.sway, p.sway, w.heavyTop),
    flop: fit(rest.flop, p.flop, w.heavyTop),
    stretch: stretch,
    armR: arm(rest.armR, p.armR),
    armL: arm(rest.armL, p.armL),
    legR: leg(0, rest.legR),
    legL: leg(1, rest.legL),
    groundYaw: rest.groundYaw ?? rest.yaw,
  );
  // A body with no feet rolls, so its lowest point does not slide.
  final roll = w.ball ? k.base * rad(pose.tilt - rest.tilt) : 0.0;
  return (_seated(w, rest, pose), (x: roll, z: 0));
}

/// How far the face looks up in the hammock.
const double _bedFace = 8;
const List<double> _bare = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];

/// The sleeper [p] in the hammock by [share], which is 0 on the way there and 1
/// in the cloth. It looks at the viewer and a little up, so that the rim leaves
/// its face free. Its legs, the parts on the ground and the companions stay out
/// of the picture, and its arms go in behind its body.
Pose inHammock(Pose p, double share) {
  final bed = p.copy(
    yaw: mix(p.yaw, 0, share),
    groundYaw: mix(p.groundYaw ?? p.yaw, 0, share),
    armR: mixArm(p.armR, const ArmPose(), share),
    armL: mixArm(p.armL, const ArmPose(), share),
    faceUp: p.faceUp + _bedFace * share,
    inBed: share,
  );
  return bed.copy(
    ground: bed.company == 0
        ? _bare
        : [
            for (final (i, _) in (p.ground ?? _bare).indexed)
              p.grown(i) * bed.company,
          ],
  );
}

/// Seconds of the way to bed: the arms are up, the hop and its end, the arms
/// are down.
const double _bedUp = 0.55;
const double _bedHop = 0.9;
const double _bedIn = 1.4;
const double _bedDown = 1.8;
const double bedSeconds = 2.1;
const double _bedTall = 0.04;
const double _bedFold = 110;

/// The seconds from the start of the way to bed to the start of the sleep.
const double bedSleepAt = _bedHop;

/// The [sleeper] at [at] seconds of its way to bed, and its share in the
/// hammock. It yawns with its arms up and hops in. In the hop its arms fold in
/// behind its body, so that none swings out past a post. To get out, run [at]
/// back from [bedSeconds] to 0.
(Pose, double) toBed(Walker w, Pose sleeper, double at) {
  final share = ((at - _bedHop) / (_bedIn - _bedHop)).clamp(0.0, 1.0);
  final up = smoothstep(0, _bedUp, at) * (1 - smoothstep(_bedIn, _bedDown, at));
  final fold =
      smoothstep(_bedHop + 0.1, _bedIn - 0.1, at) *
      (1 - smoothstep(_bedDown, bedSeconds, at));
  final raised = sheets[w.who]!.drawings['waveA']?.armL.lift ?? 0;
  // The arms stay up in the hop. They come down behind the body.
  ArmPose arm(ArmPose from) {
    final arm = mixArm(
      at < _bedIn ? from : const ArmPose(),
      ArmPose(lift: raised),
      up,
    );
    return _arm(arm, 0, bend: _bedFold * fold);
  }

  return (
    inHammock(sleeper, share).copy(
      blink: math.max(sleeper.blink, up),
      wow: up,
      yawn: up,
      stretch: sleeper.stretch + _bedTall * up,
      armR: arm(sleeper.armR),
      armL: arm(sleeper.armL),
    ),
    share,
  );
}

/// 1 between [from] and [to], with soft ends of [edge] inside that time.
double swell(double t, double from, double to, double edge) =>
    smoothstep(0, edge, math.min(t - from, to - t));

double _sin(double turns) => math.sin(turns % 1 * 2 * math.pi);

ArmPose _arm(ArmPose a, double lift, {double swing = 0, double bend = 0}) =>
    ArmPose(swing: a.swing + swing, lift: a.lift + lift, bend: a.bend + bend);

/// Both knees bend by [by] degrees more, so the body goes down on its feet.
Pose _kneel(Pose p, double by) {
  LegPose leg(LegPose l) =>
      LegPose(swing: l.swing, knee: l.knee + by, cross: l.cross, turn: l.turn);
  return p.copy(legR: leg(p.legR), legL: leg(p.legL));
}

const double _awakeEdge = 0.3;

/// The rest blink of [p], held back while gesture [g] shows the eyes.
double _awake(Pose p, Gesture g, double progress) =>
    p.blink * (1 - swell(progress * g.seconds, 0, g.seconds, _awakeEdge));

const double _nodSquash = 0.035;
const double _nodLean = 15;
const double _nodLook = 1;
const double _nodKnee = 7;
const double _nodFace = 7;
const double _nodBack = 0.45;

/// Two tilts of the face and the body down, with a tilt back between them.
Pose _nod(Pose p, double progress) {
  final dip = math.pow(_sin(progress), 2) * 1.0;
  final back = swell(progress, 0, 1, 0.5) * (1 - dip);
  final tilt = dip - _nodBack * back;
  return _kneel(p, _nodKnee * dip).copy(
    blink: _awake(p, Gesture.nod, progress),
    gaze: Offset.lerp(p.gaze, const Offset(0, _nodLook), dip),
    faceUp: p.faceUp - _nodFace * tilt,
    lean: p.lean + _nodLean * tilt,
    stretch: p.stretch - _nodSquash * dip,
  );
}

const double _lookReach = 0.9;
const double _lookTurn = 8;
const double _lookLate = 0.12;
const double _lookBack = 6;
const double _lookTop = 4;

/// The eyes go left, right and up, and the body follows them.
Pose _lookAround(Pose p, double progress) {
  final t = progress * Gesture.lookAround.seconds;
  double side(double t) => swell(t, 1.4, 2.7, 0.3) - swell(t, 0.1, 1.4, 0.3);
  double up(double t) => swell(t, 2.7, 4, 0.3);
  final late = t - _lookLate;
  final own = 1 - swell(t, 0, Gesture.lookAround.seconds, 0.3);
  return p.copy(
    blink: _awake(p, Gesture.lookAround, progress),
    gaze: p.gaze * own + Offset(side(t), -up(t)) * _lookReach,
    yaw: p.yaw + _lookTurn * side(late),
    lean: p.lean - _lookBack * up(late),
    flop: p.flop - _lookTop * side(late - _lookLate),
  );
}

const double _giggleBobs = 5;
const double _giggleFade = 0.6;
const double _giggleDip = 0.075;
const double _giggleTilt = 4.3;
const double _giggleTop = 5;
const double _giggleLift = 32;
const double _giggleSwing = 20;
const double _giggleBend = 25;
// Between a smile and laughing eyes a face looks cross, so this is quick.
const double _giggleSnap = 0.06;
const double _giggleSmile = 0.3;

/// A tilt to one side, then to the other, with bobs that fade.
Pose _giggle(Pose p, double progress) {
  final end = Gesture.giggle.seconds;
  final t = progress * end;
  final amount = swell(t, 0, end, 0.35);
  final tilt = _sin(progress);
  final bob =
      amount *
      math.pow(_sin(progress * _giggleBobs / 2), 2) *
      (1 - _giggleFade * progress);
  final smile = swell(t, 0, end, _giggleSmile);
  final eyes = swell(t, _giggleSmile, end - _giggleSmile, _giggleSnap);
  ArmPose arm(ArmPose a) => _arm(
    a,
    _giggleLift * amount * (1 - bob / 3),
    swing: _giggleSwing * amount,
    bend: _giggleBend * amount,
  );
  return p.copy(
    laugh: (smile + eyes) / 2,
    roll: p.roll - _giggleTilt * tilt,
    flop: p.flop - _giggleTop * tilt,
    stretch: p.stretch - _giggleDip * bob,
    armR: arm(p.armR),
    armL: arm(p.armL),
  );
}

const double _winkSeconds = 3;
const double _winkTurn = 14;
const double _winkTilt = 4.5;
const double _winkTop = 3;
const double _winkFrom = 1.2;
const double _winkTo = 1.8;
const double _winkLid = 0.1;
const double _winkSmile = 0.6;

/// The body turns to the viewer, the head tilts and the near eye closes.
///
/// The mouth moves only while the lid is down, so the open eye stays open.
Pose _wink(Pose p, double progress) {
  const end = _winkSeconds;
  final t = progress * end;
  final near = _nearHand(p);
  final facing = swell(t, 0, end, 0.5);
  final tilt = near * swell(t, _winkFrom - 0.3, _winkTo + 0.5, 0.35);
  return p.copy(
    yaw: p.yaw + near * _winkTurn * facing,
    roll: p.roll - _winkTilt * tilt,
    flop: p.flop + _winkTop * tilt,
    blink: p.blink * (1 - facing),
    wink: near * swell(t, _winkFrom, _winkTo, _winkLid),
    smile:
        _winkSmile * swell(t, _winkFrom + _winkLid, _winkTo - _winkLid, 0.15),
  );
}

const double _yawnSeconds = 2.9;
const double _yawnDip = 0.075;
const double _yawnTall = 0.05;
const double _yawnSettle = 0.03;
const double _yawnLift = 80;
const double _yawnBack = 5;
const double _yawnTop = 5;

/// A dip, a long stretch with closed eyes, and a small settle.
Pose _yawn(Pose p, double progress) {
  final t = progress * _yawnSeconds;
  final dip = swell(t, 0, 0.9, 0.45);
  final reach = swell(t, 0.5, 2.5, 0.55);
  final settle = swell(t, 2.1, _yawnSeconds, 0.4);
  return p.copy(
    blink: math.max(p.blink, swell(t, 0.2, 2.75, 0.25)),
    wow: reach,
    yawn: reach,
    lean: p.lean - _yawnBack * reach,
    sway: p.sway + _yawnTop * reach,
    stretch:
        p.stretch - _yawnDip * dip + _yawnTall * reach - _yawnSettle * settle,
    armR: _arm(p.armR, _yawnLift * reach),
    armL: _arm(p.armL, _yawnLift * reach),
  );
}

const double _nuzzleTurn = 16;
const double _nuzzleTilt = 6;
const double _nuzzleRub = 2;
const double _nuzzleRubs = 2;
const double _nuzzleLean = 3;
const double _nuzzleDip = 0.045;
const double _nuzzleTop = 0.4;
const double _nuzzleKnee = 10;

/// Leans to the side of the viewer with happy closed eyes and rubs softly.
Pose _nuzzle(Pose p, double progress) {
  final end = Gesture.nuzzle.seconds;
  final amount = swell(progress * end, 0, end, 0.5);
  final near = _nearHand(p);
  final rub = _sin(progress * _nuzzleRubs);
  final tilt = near * amount * (_nuzzleTilt + _nuzzleRub * rub);
  return _kneel(p, _nuzzleKnee * amount).copy(
    glad: amount,
    yaw: p.yaw + near * _nuzzleTurn * amount,
    lean: p.lean + _nuzzleLean * amount,
    roll: p.roll - tilt,
    flop: p.flop - _nuzzleTop * tilt,
    stretch: p.stretch - amount * _nuzzleDip * (1 + rub) / 2,
  );
}

const double _cheerStamps = 5;
const double _cheerEdge = 0.35;
const double _cheerLift = 68;
const double _cheerPump = 14;
const double _cheerTilt = 3;
const double _cheerTop = 4;
const double _cheerDip = 0.055;
const double _cheerKnee = 22;
const double _cheerTurn = 14;

// The side of the arm near the viewer, from the feet: a look does not swap it.
double _nearHand(Pose p) => (p.groundYaw ?? p.yaw) < 0 ? 1 : -1;

/// Both arms pump, and the feet stamp one after the other.
Pose _cheer(Pose p, double progress) {
  final end = Gesture.cheer.seconds;
  final amount = swell(progress * end, 0, end, _cheerEdge);
  final side = amount * _sin(progress * _cheerStamps);
  final beat = side * side;
  LegPose leg(LegPose l, double way) => LegPose(
    swing: l.swing,
    knee: l.knee + _cheerKnee * math.pow(math.max(way * side, 0), 2),
    cross: l.cross,
    turn: l.turn,
  );
  final lift = _cheerLift * amount + _cheerPump * beat;
  return p.copy(
    smile: amount,
    yaw: p.yaw + _nearHand(p) * _cheerTurn * amount,
    roll: p.roll - _cheerTilt * side,
    flop: p.flop - _cheerTop * side,
    stretch: p.stretch - _cheerDip * (amount - beat),
    armR: _arm(p.armR, lift, bend: 15 * beat),
    armL: _arm(p.armL, lift, bend: 15 * beat),
    legR: leg(p.legR, 1),
    legL: leg(p.legL, -1),
  );
}

const double _waveEdge = 0.45;
const double _waveTurn = 0.9;
const double _waveSwings = 3;
const double _waveOther = 14;
const double _waveHand = 15;
const double _waveTilt = 3;
const double _waveTop = 4;

/// The body turns to the viewer and one hand waves. Stage 1 has no hand, so it
/// rocks.
Pose _wave(Pose p, double progress) {
  final end = Gesture.wave.seconds;
  final amount = swell(progress * end, 0, end, _waveEdge);
  final swing = amount * _sin(progress * _waveSwings);
  return p.copy(
    smile: amount,
    yaw: mix(p.yaw, frontYaw, swell(progress * end, 0, end, _waveTurn)),
    roll: p.roll - _waveTilt * swing,
    flop: p.flop + _waveTop * swing,
    armR: _arm(p.armR, _waveOther * amount),
    armL: _arm(p.armL, _armWay * amount, bend: _waveHand * (amount + swing)),
  );
}

const double _humSways = 3;
const double _humTilt = 4;
const double _humTop = 3;
const double _humLift = 17;
const double _humDip = 0.03;

/// Sways from side to side with happy closed eyes while notes go up.
Pose _hum(Pose p, double progress) {
  final end = Gesture.hum.seconds;
  final t = progress * end;
  final amount = swell(t, 0, end, 0.5);
  final sway = amount * _sin(progress * _humSways);
  return p.copy(
    glad: amount,
    tune: progress,
    roll: p.roll - _humTilt * sway,
    flop: p.flop - _humTop * sway,
    stretch: p.stretch - _humDip * sway * sway,
    armR: _arm(p.armR, _humLift * (amount + sway / 2)),
    armL: _arm(p.armL, _humLift * (amount - sway / 2)),
  );
}

const double _proudBreath = 0.09;
const double _proudChest = 0.04;
const double _proudBack = 9;
const double _proudTop = 5;
const double _proudLift = 49;
const double _proudBend = 45;

/// A breath in, then the chest goes out and the face up in a gold light.
Pose _proud(Pose p, double progress) {
  final end = Gesture.proud.seconds;
  final t = progress * end;
  final breath = swell(t, 0, 0.8, 0.4);
  final chest = swell(t, 0.4, end, 0.35);
  ArmPose arm(ArmPose a) =>
      _arm(a, _proudLift * chest, bend: _proudBend * chest);
  return p.copy(
    blink: _awake(p, Gesture.proud, progress),
    glad: chest,
    glow: progress,
    lean: p.lean - _proudBack * chest,
    sway: p.sway + _proudTop * chest,
    stretch: p.stretch - _proudBreath * breath + _proudChest * chest,
    armR: arm(p.armR),
    armL: arm(p.armL),
  );
}

const double _sparkleLift = 62;
const double _sparkleTall = 0.05;
const double _sparkleDip = 0.05;
const double _sparkleBobs = 2;

/// Wide eyes full of stars, an open mouth, and stars all round.
///
/// The eyes get their stars before the smile, so the smile does not close them.
Pose _sparkle(Pose p, double progress) {
  final end = Gesture.sparkle.seconds;
  final t = progress * end;
  final amount = swell(t, 0, end, 0.3);
  final star = swell(t, 0, end, 0.2);
  final bob = math.pow(_sin(progress * _sparkleBobs), 2) * amount;
  return p.copy(
    blink: p.blink * (1 - star),
    sparkle: star,
    smile: swell(t, 0.2, end - 0.2, 0.25),
    stars: progress,
    stretch: p.stretch + _sparkleTall * amount - _sparkleDip * bob,
    armR: _arm(p.armR, _sparkleLift * amount),
    armL: _arm(p.armL, _sparkleLift * amount),
  );
}

const double _rustleShakes = 6;
const double _rustleTilt = 2.2;
const double _rustleTop = 4;
const double _rustleLift = 34;
const double _rustleArm = 9;
const double _rustleKnee = 10;

/// Shakes its leaves with a smile. The leaves flutter by [Pose.quirk].
Pose _rustle(Pose p, double progress) {
  final end = Gesture.rustle.seconds;
  final amount = swell(progress, 0, 1, 0.25);
  final shake = amount * _sin(progress * _rustleShakes);
  return _kneel(p, _rustleKnee * amount).copy(
    smile: swell(progress * end, 0, end, 0.3),
    quirk: progress,
    roll: p.roll - _rustleTilt * shake,
    flop: p.flop - _rustleTop * shake,
    armR: _arm(p.armR, _rustleLift * amount + _rustleArm * shake),
    armL: _arm(p.armL, _rustleLift * amount - _rustleArm * shake),
  );
}

/// The bird flies once round the canopy and lands on its perch.
Pose _rustleWay(Walker w, Pose p, double t) {
  if (w.who != 'seed4') return p;
  final s = seed4Form(p);
  final end = Gesture.rustle.seconds;
  final home = bird4(s, p, canopy4Path(s, p)) - stand;
  final [x, y, depth, turned] = _along([
    (0.1, [home.dx, home.dy, -20, 0]),
    (0.5, [home.dx + 40, home.dy - 22, -10, 0]),
    (0.9, [118, -178, 20, 0.5]),
    (1.4, [0, -150, 60, 1]),
    (1.9, [-118, -178, 20, 0.5]),
    (2.35, [-52, home.dy - 24, -20, 0]),
    (end - 0.1, [home.dx, home.dy, -20, 0]),
  ], t);
  return p.copy(
    free: [
      Free(
        unproject(Offset(x, y), p.yaw, depth),
        turn: birdTurn(turned),
        wing: mix(p.wing, wingAt(t), swell(t, 0, end, 0.12)),
      ),
    ],
  );
}

const double _puffDip = 0.12;
const double _puffTall = 0.06;
const double _puffKnee = 30;
const double _puffLift = 40;

/// A squeeze with closed eyes, then a spring that lets the spores go.
Pose _sporePuff(Pose p, double progress) {
  final squeeze = swell(progress, 0, sporePuffAt + 0.06, 0.12);
  final spring = swell(progress, sporePuffAt, 0.55, 0.1);
  final happy = swell(progress, sporePuffAt, 0.9, 0.08);
  return _kneel(p, _puffKnee * squeeze).copy(
    blink: math.max(p.blink * (1 - happy), squeeze),
    smile: happy,
    quirk: progress,
    stretch: p.stretch - _puffDip * squeeze + _puffTall * spring,
    armR: _arm(p.armR, _puffLift * happy),
    armL: _arm(p.armL, _puffLift * happy),
  );
}

/// The values at [t] of [keys], a list of seconds and values. The way through
/// them is smooth and never goes past a key.
List<double> _along(List<(double, List<double>)> keys, double t) {
  if (t <= keys.first.$1) return keys.first.$2;
  if (t >= keys.last.$1) return keys.last.$2;
  final n = keys.lastIndexWhere((k) => k.$1 <= t);
  final (from, a) = keys[n];
  final (to, b) = keys[n + 1];
  final u = (t - from) / (to - from);
  return [
    for (var i = 0; i < a.length; i++)
      () {
        double slope(int n) {
          if (n < 0 || n + 2 > keys.length) return 0;
          final ((t0, a), (t1, b)) = (keys[n], keys[n + 1]);
          return (b[i] - a[i]) / (t1 - t0);
        }

        double way(int n) {
          final p = slope(n - 1);
          final q = slope(n);
          return p * q <= 0 ? 0 : 2 * p * q / (p + q);
        }

        final d = (to - from) * u * (1 - u);
        return mix(a[i], b[i], u * u * (3 - 2 * u)) +
            d * ((1 - u) * way(n) - u * way(n + 1));
      }(),
  ];
}

/// The eyes of [p] follow the screen point [at] by [amount].
Pose _watch(Walker w, Pose p, Offset at, double amount) => p.copy(
  gaze: Offset.lerp(
    p.gaze,
    unit(at - stand + Offset(0, w.k.base + _eyeRise)) * _lookReach,
    amount,
  ),
);

const double _eyeRise = 28;

Offset _fishHome(Walker w, Pose p, int i) =>
    stand + shoals[w.who]![i] + (p.drift?[i].by ?? Offset.zero);

const double _dartLift = 28;
const double _dartWow = 0.45;

/// Looks up with a small "oh" at the fish, then laughs with them.
Pose _fishDart(Pose p, double progress) {
  final look = swell(progress, 0, 0.75, 0.1);
  return p.copy(
    blink: _awake(p, Gesture.fishDart, progress),
    gaze: Offset.lerp(p.gaze, const Offset(0, -0.8), look),
    wow: _dartWow * look,
    smile: swell(progress, 0.68, 1, 0.08),
    armR: _arm(p.armR, _dartLift * look),
    armL: _arm(p.armL, _dartLift * look),
  );
}

const double _dartDepth = 60;
const double _dartDip = 17;
const double _dartDips = 3;
const double _dartTurn = 0.15;

/// Each fish swims once round the crown with 3 dives.
Pose _dartWay(Walker w, Pose p, double t) {
  final s = smoothstep(0, Gesture.fishDart.seconds, t);
  final dip = _dartDip * math.pow(math.sin(s * _dartDips * math.pi), 2);
  final turned = 90 * swell(s, 0, 1, _dartTurn);
  return p.copy(
    free: [
      for (var i = 0; i < shoals[w.who]!.length; i++)
        () {
          final home = _fishHome(w, p, i) - stand;
          final way = i == 0 ? 1.0 : -1.0;
          final depth = way * _dartDepth * _sin(s);
          final at = Offset(
            home.dx * math.cos(s * 2 * math.pi),
            home.dy + dip + pitch * depth,
          );
          return Free(
            unproject(at, p.yaw, depth),
            turn: way * turned - 360 * (s > 0.5 ? s - 1 : s),
          );
        }(),
    ],
  );
}

// Seconds: the bird leaves, sits, chirps, leaves the arm and is back.
const double _birdOff = 0.6;
const double _birdOn = 1.55;
const double _birdUp = 3.05;
const double _birdHome = 4;
const List<double> _chirpAt = [1.85, 2.2, 2.55];
const double _chirpLong = 0.24;
const double _chirpBob = 2.6;
const double _tuneLong = 1.35;
const double _perchTurn = 18;
const double _perchSeat = 0.35;
const double _perchDip = 7;
const ArmPose _level = ArmPose(lift: 92);
// The feet of the bird on an arm, and its beak from there.
const double _seatRise = 5.5;
const Offset _beakAt = Offset(-16, -24);

/// The body turns its far arm to the viewer and smiles with open eyes.
Pose _perch(Pose p, double progress) {
  final end = Gesture.perch.seconds;
  final t = progress * end;
  final amount = swell(t, 0, end, 0.6);
  return p.copy(
    blink: _awake(p, Gesture.perch, progress),
    grin: swell(t, _birdOn, _birdUp + 0.3, 0.25),
    yaw: p.yaw - _perchTurn * amount,
  );
}

/// The bird flies from the canopy to the level arm, chirps and flies back.
Pose _perchWay(Walker w, Pose rest, double t) {
  final end = Gesture.perch.seconds;
  final hold = swell(t, 0.1, end - 0.1, 0.7);
  final weight =
      _perchDip * swell(t, _birdOn - 0.05, _birdOn + 0.4, 0.15) -
      _perchDip * 0.6 * swell(t, _birdUp, _birdUp + 0.4, 0.15);
  final arm = mixArm(rest.armL, _level, hold);
  final p = rest.copy(
    armL: ArmPose(swing: arm.swing, lift: arm.lift - weight, bend: arm.bend),
  );
  final b = solve(w.k, p);
  final s = seed4Form(p);
  final on = b.elbow[1] + (b.wrist[1] - b.elbow[1]) * _perchSeat;
  final seat =
      fromBody(p, project(on, p.yaw, stand).$1) +
      const Offset(0, -_seatRise) -
      stand;
  final home = bird4(s, p, canopy4Path(s, p)) - stand;
  List<double> key(Offset q, double depth, double turn) => [
    q.dx,
    q.dy,
    depth,
    turn,
  ];
  final [x, y, depth, turned] = _along([
    (_birdOff, key(home, -20, 0)),
    (0.8, key(home + const Offset(14, -24), 0, 0)),
    (1.05, key(const Offset(98, -196), 30, 0)),
    (1.27, key(const Offset(116, -140), 40, 0.5)),
    (_birdOn, key(seat, 40, 1)),
    (_birdUp, key(seat, 40, 1)),
    (3.4, key(const Offset(84, -150), 40, 1)),
    (3.72, key(home + const Offset(8, -26), 0, 1)),
    (_birdHome, key(home, -20, 1)),
    (_birdHome + 0.2, key(home, -20, 0)),
  ], t);
  final chirp = [
    for (final at in _chirpAt)
      math.pow(math.sin(((t - at) / _chirpLong).clamp(0, 1) * math.pi), 2),
  ].fold<double>(0, (a, b) => a + b);
  final fly =
      swell(t, _birdOff - 0.1, _birdOn, 0.12) +
      swell(t, _birdUp - 0.1, _birdHome, 0.12);
  V3 at(Offset q) => unproject(q, p.yaw, depth);
  final place = Offset(x, y);
  return _watch(w, p, stand + place, hold).copy(
    free: [
      Free(
        at(place + Offset(0, -_chirpBob * chirp)),
        turn: birdTurn(turned),
        wing: mix(p.wing, wingAt(t), fly),
        beak: chirp,
        song: (at(seat + _beakAt), (t - _chirpAt.first) / _tuneLong),
      ),
    ],
  );
}

// Seconds: each fish touches a cheek, and the red leaves the cheeks.
const List<double> _kissAt = [1.25, 1.75];
const double _kissLong = 0.35;
const double _heartLong = 1.1;
const double _kissTurn = 20;
const double _kissDip = 0.03;
const double _kissLift = 26;
const double _blushFrom = 2.7;
const double _kissSwap = 1.6;
// The mouth of a fish goes past the middle of the cheek by this much.
const double _kissDeep = -5;

/// The body faces the viewer, and its eyes go glad at the kiss.
Pose _kiss(Pose p, double progress) {
  final end = Gesture.kiss.seconds;
  final t = progress * end;
  final amount = swell(t, 0, end, 0.6);
  final glad = swell(t, _kissAt.first, 3.3, 0.25);
  return p.copy(
    blink: _awake(p, Gesture.kiss, progress),
    glad: glad,
    yaw: p.yaw - _kissTurn * amount,
    stretch: p.stretch - _kissDip * glad,
    armR: _arm(p.armR, _kissLift * glad),
    armL: _arm(p.armL, _kissLift * glad),
  );
}

/// Each fish swims to its cheek, leaves a heart there and swims back.
Pose _kissWay(Walker w, Pose p, double t) {
  final end = Gesture.kiss.seconds;
  double red(int i) =>
      smoothstep(0, 0.4, t - _kissAt[i] - 0.05) *
      (1 - smoothstep(_blushFrom, end, t));
  Free fish(int i) {
    final way = i == 0 ? -1.0 : 1.0;
    final on = _kissAt[i];
    final off = on + _kissLong;
    final cheek = cheekOf(w.who, p, way) - stand;
    final mouth = cheek + Offset(way * (fishLong - _kissDeep), 0);
    final home = _fishHome(w, p, i) - stand;
    List<double> key(Offset q, double depth, double turn) => [
      q.dx,
      q.dy,
      depth,
      turn,
    ];
    final wide = way * (home.dx.abs() + 12);
    final to = i == 0 ? 0.0 : 180.0;
    final [x, y, depth, turn] = _along([
      (on - 1, key(home, -20, 0)),
      (on - 0.7, key(Offset(wide, home.dy + 14), 20, 90)),
      (on - 0.35, key(Offset(wide, cheek.dy - 22), 50, 90)),
      (on, key(mouth, 60, to)),
      (off, key(mouth, 60, to)),
      (off + 0.4, key(Offset(wide, cheek.dy - 22), 50, i == 0 ? 180 : 0)),
      (off + 0.85, key(Offset(wide, home.dy + 14), 10, i == 0 ? 270 : -60)),
      (off + 1.2, key(home, -20, i == 0 ? 360 : 0)),
    ], t);
    V3 at(Offset q) => unproject(q, p.yaw, depth);
    return Free(
      at(Offset(x, y)),
      turn: i == 0 && t > off ? turn - 360 : turn,
      song: (
        unproject(cheek + Offset(way * 8, -12), p.yaw, 60),
        (t - on - 0.1) / _heartLong,
      ),
    );
  }

  final two = shoals[w.who]!.length > 1;
  final free = [fish(0), if (two) fish(1)];
  final near = two && t > _kissSwap ? 1 : 0;
  final look = near == 0
      ? swell(t, 0.15, two ? _kissSwap : 3.4, 0.25)
      : swell(t, _kissSwap, 3.6, 0.25);
  return _watch(
    w,
    p,
    free[near].on(p.yaw),
    look,
  ).copy(free: free, blushR: red(0), blushL: two ? red(1) : 0);
}

const double _hatTurn = 12;
const double _hatLean = 14;
const double _hatTipBy = 13;
const double _hatDip = 0.03;
const double _hatTop = 3;
const double _hatFrom = 0.6;
const double _hatTo = 2.4;
const ArmPose _toRim = ArmPose(lift: 128, bend: 10);
// In the bow the cap comes down to the hand. The hand goes out to the rim edge,
// and this share of the arm shows before the cap.
const ArmPose _atRim = ArmPose(lift: 96, bend: 8);
const double _rimShown = 0.2;

/// A bow with closed eyes. The cap tips to the viewer with the body.
Pose _hatTip(Pose p, double progress) {
  final end = Gesture.hatTip.seconds;
  final t = progress * end;
  final amount = swell(t, 0, end, 0.5);
  final bow = swell(t, _hatFrom, _hatTo, 0.5);
  return p.copy(
    blink: math.max(
      _awake(p, Gesture.hatTip, progress),
      swell(t, _hatFrom + 0.3, _hatTo - 0.3, 0.12),
    ),
    grin: amount,
    yaw: p.yaw - _hatTurn * amount,
    lean: p.lean + _hatLean * bow,
    sway: p.sway + _hatTop * bow,
    tip: mix(p.tip, -_hatTipBy, bow),
    stretch: p.stretch - _hatDip * bow,
  );
}

/// The far hand goes up to the rim and stays there in the bow.
Pose _hatHand(Walker w, Pose p, double t) {
  final end = Gesture.hatTip.seconds;
  final bow = swell(t, _hatFrom, _hatTo, 0.5);
  final rim = mixArm(_toRim, _atRim, bow);
  return p.copy(
    armL: mixArm(p.armL, rim, swell(t, 0, end, 0.55)),
    ahead: Ahead(1, swell(t, 0.3, end - 0.3, 0.2) * mix(1, _rimShown, bow)),
  );
}

const ArmPose _toViewer = ArmPose(swing: 60, lift: 24);

/// The near hand points at the viewer. A star comes with the wink.
Pose _pointHand(Walker w, Pose p, double t) {
  const end = _winkSeconds;
  final near = _nearHand(p);
  final amount = swell(t, 0.1, end - 0.1, 0.55);
  final arm = mixArm(near < 0 ? p.armR : p.armL, _toViewer, amount);
  return p.copy(
    armR: near < 0 ? arm : null,
    armL: near < 0 ? null : arm,
    ahead: Ahead(
      near,
      swell(t, 0.1, end - 0.1, 0.3),
      point: swell(t, 0.35, end - 0.35, 0.35),
      glint: (t - _winkFrom) / (_winkTo - _winkFrom + 0.2),
    ),
  );
}

/// Seconds: the way into the sit, the way out, one breath, and the loop, which
/// is 2 breaths.
const double sleepIn = 1.6;
const double sleepOut = 1.6;
const double sleepBreath = 5.4;
const double sleepLoop = 2 * sleepBreath;
const double _sleepShut = 0.6;
const double _sleepDeep = 0.028;
const double _sleepSlump = 0.04;
const double _sleepLean = 7;
const double _sleepTop = 4;
const double _sleepAhead = 26;
const double _sleepFlat = 0.13;
// The "Zzz" comes as a breath goes out.
const double _snoozeAt = sleepBreath / 4;
const double _snoozeSeconds = 3.4;
const double _snoozeFade = 0.5;

/// How far the body goes down until it sits on the ground, in skeleton units.
const Map<String, double> _seat = {
  'seed': 15, 'coral': 12, 'fungi': 8, 'seed3': 15, 'coral3': 12, //
  'fungi3': 9, 'seed4': 11, 'coral4': 12, 'fungi4': 9,
};

/// The seconds of a sleep with [asleep] seconds between the ways in and out.
double sleepSeconds(double asleep) => sleepIn + asleep + sleepOut;

/// The sleep, [since] seconds after its start, at the film time [t]. Between the
/// ways in and out it is a loop of [sleepLoop] seconds. With no end, [asleep] is
/// infinite. A wake at [since] sets it to [since] - [sleepIn]. [over] is as in
/// [playGesture].
///
/// The feet go ahead a little as the body sits down. A body with no feet only
/// gets flat.
(Pose, ({double x, double z})) playSleep(
  Walker w,
  double t,
  double since,
  double asleep, {
  Pose? over,
}) {
  final rest = over ?? w.at(t).$1;
  final end = sleepSeconds(asleep);
  final k = w.k;
  if (since <= 0 || since >= end) return (rest, (x: 0, z: 0));
  final settle =
      smoothstep(0, sleepIn, since) * smoothstep(0, sleepOut, end - since);
  final shut = swell(since, 0, end, _sleepShut);
  final breath = _sleepDeep * _sin(since / sleepBreath);
  final still = w.at(0).$1;
  double to(double from, double asleep) => mix(from, asleep, settle);

  final on = solve(k, rest);
  final drop = (_seat[w.who] ?? 0) * settle;
  LegPose leg(int i, LegPose from) {
    if (w.ball) return from;
    final hip = on.hip[i];
    final ankle = on.ankle[i];
    return legTo(
      k,
      i,
      ankle.x,
      ankle.z - k.hipZ + _sleepAhead * settle,
      hip.y - ankle.y - drop,
      from.turn,
    );
  }

  ArmPose arm(ArmPose from, ArmPose asleep) => ArmPose(
    swing: to(from.swing, asleep.swing),
    lift: to(from.lift, asleep.lift),
    bend: to(from.bend, asleep.bend),
  );
  final slump = w.ball ? _sleepFlat : _sleepSlump;
  final into = since % sleepLoop - _snoozeAt;
  final pose = rest.copy(
    blink: math.max(rest.blink, shut),
    lean: to(rest.lean, still.lean + _sleepLean),
    sway: to(rest.sway, still.sway + _sleepTop * w.heavyTop),
    flop: to(rest.flop, still.flop),
    stretch: to(rest.stretch, 1 - slump + breath),
    snooze: (into / _snoozeSeconds).clamp(0, 1).toDouble(),
    snoozeOut: smoothstep(0, _snoozeFade, since - (end - sleepOut)),
    armR: arm(rest.armR, still.armR),
    armL: arm(rest.armL, still.armL),
    legR: leg(0, rest.legR),
    legL: leg(1, rest.legL),
    groundYaw: rest.groundYaw ?? rest.yaw,
  );
  final roll = w.ball ? k.base * rad(pose.tilt - rest.tilt) : 0.0;
  return (_seated(w, rest, pose), (x: roll, z: 0));
}
