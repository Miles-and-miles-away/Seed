part of 'gestures.dart';

typedef Placed = (Pose, ({double x, double z}));

// The child leaves the egg small, with a hop, and lands. Seconds and units.
const double _popSeconds = 0.6;
const double _popSmall = 0.5;
const double _popHop = 44;
const double _popDip = 0.045;
const double _popSettle = 0.35;
// Seconds from the split of the egg: the eyes open, look and see the viewer.
const double _wakeAt = 0.7;
const double _lookAt = 1.1;
const double _gaspAt = 2.7;
const double _hatchDance = 3.3;
const double _gaspIn = 0.25;
const double _gaspOut = 0.2;
const double _gaspTall = 0.04;

/// The pose of the walker of a routine, and the way of its body from its place.
Placed _inPlace(Walker w, double t) {
  final (pose, body) = w.at(t);
  final from = w.at(0).$2;
  return (pose, (x: body.x - from.x, z: body.z - from.z));
}

double _easeOut(double t) => 1 - math.pow(1 - t.clamp(0.0, 1.0), 2) * 1.0;

/// The face of a surprise of [long] seconds: the round mouth, then the smile
/// that goes on into the dance.
Pose _gasp(Pose p, double t, double long) {
  final smile = smoothstep(long - _gaspOut, long, t);
  return p.copy(
    wow: _easeOut(t / _gaspIn) * (1 - smile),
    smile: math.max(p.smile, t < long + _gaspIn ? smile : 0),
  );
}

/// The walker of a stage 1 character that comes out of its egg at [since].
Walker hatching(String who, double height, [double since = 0]) =>
    Walker.still(who, height, dances: since + eggSeconds + _hatchDance);

/// The pose of the child of [w] at film time [t]. Before the egg splits it is
/// the pose of the split.
Placed playHatch(Walker w, double t) {
  final (rest, by) = _inPlace(w, t);
  final s = math.max<double>(0, t - w.danceAt + _hatchDance);
  if (t >= w.danceEnd) return (rest, by);
  final look = -_sin(
    (s - _lookAt).clamp(0, _gaspAt - _lookAt) / (_gaspAt - _lookAt),
  );
  final settle = ((s - _popSeconds) / _popSettle).clamp(0.0, 1.0);
  final shut = 1 - _easeOut((s - _wakeAt) / (_lookAt - _wakeAt));
  final gasp = _swell(s, _gaspAt, _hatchDance, _gaspIn);
  final p = s < _gaspAt
      ? rest
      : _gasp(rest, s - _gaspAt, _hatchDance - _gaspAt);
  final (pose, body) = fitMove(
    w,
    rest,
    p.copy(
      blink: s < _hatchDance ? shut : rest.blink,
      gaze: Offset(_lookReach * look, 0),
      yaw: rest.yaw + _lookTurn * look,
      stretch:
          rest.stretch -
          _popDip * math.sin(math.pi * settle) +
          _gaspTall * gasp,
    ),
  );
  return (pose, (x: body.x + by.x, z: by.z));
}

void paintHatch(Canvas canvas, Walker w, double t) {
  final egg = t - w.danceAt + _hatchDance + eggSeconds;
  void shell({required bool front}) {
    canvas
      ..save()
      ..translate(cellWide / 2, groundY)
      ..scale(w.scale)
      ..translate(-stand.dx, -stand.dy);
    drawEgg(canvas, egg, front: front);
    canvas.restore();
  }

  shell(front: false);
  if (egg >= eggSeconds) {
    final u = math.min<double>((egg - eggSeconds) / _popSeconds, 1);
    final size = mix(_popSmall, 1, easeOutBack(u));
    final hop = _popHop * math.sin(math.pi * u) * w.scale;
    final (pose, body) = playHatch(w, t);
    canvas
      ..save()
      ..translate(cellWide / 2, groundY - hop)
      ..scale(size)
      ..translate(-cellWide / 2, -groundY);
    w.paintPose(canvas, pose, body);
    canvas.restore();
  }
  shell(front: true);
}

// Seconds from the swap: the look at the new body, and the crouch.
const double _newLook = 1.8;
const double _newCrouch = 0.35;
// The old stage shakes: its start, its growth, the shakes a second and degrees.
const double _trembleAt = 0.2;
const double _trembleIn = 0.6;
const double _trembles = 6;
const double _trembleRoll = 1.3;
const double _trembleTop = 1.6;
const double _newArms = 30;
const double _newLean = 5;
const double _newKnee = 26;
const double _newDip = 0.09;
// A glow that stays in its fade range shows at about half strength.
const double _glowLong = 2.6;
const double _softGlow = 0.09;
// The companions and the ground parts come after the dance.
const double _comeAt = 0.3;
const double _comeLong = 2.2;
// A place out of the cell, from its middle, in cell units.
const double _outside = 470;
// The box of 100 of the smoke, as a share of the taller stage.
const double _smokeRoom = 1.2;

/// The walker of [who] that takes the place of its last stage. The change
/// starts at [since].
Walker evolving(String who, double height, double since) => Walker.still(
  who,
  height,
  dances: since + swapSeconds + _newLook + _newCrouch,
  beats: evolveBeats,
);

/// The film time when the change to the stage of [now] has ended.
double evolvedAt(Walker now) =>
    now.danceEnd + (now.parts > 0 || _comes(now) > 0 ? _comeAt + _comeLong : 0);

/// The number of companions that are new at the stage of [w].
int _comes(Walker w) => w.who == 'seed4' || shoals.containsKey(w.who) ? 1 : 0;

double _swapAt(Walker now) => now.danceAt - _newLook - _newCrouch;

/// The character that shows at film time [t] while [old] becomes [now], with
/// its pose.
(Walker, Placed) playEvolve(Walker old, Walker now, double t) {
  final s = t - _swapAt(now);
  final w = s < 0 ? old : now;
  final (rest, body) = _inPlace(w, t);
  final since = s + swapSeconds;
  if (since <= 0 || t >= evolvedAt(now)) return (w, (rest, body));
  if (s < 0) {
    final amount = _easeOut((since - _trembleAt) / _trembleIn);
    final shake = since < _trembleAt ? 0.0 : amount * _sin(_trembles * since);
    final p = rest.copy(
      roll: rest.roll + _trembleRoll * shake,
      flop: rest.flop - _trembleTop * shake,
    );
    return (w, fitMove(w, rest, p));
  }
  final wow = _swell(s, 0, _newLook, _gaspIn);
  final down = math.sin(math.pi * (s / _newLook).clamp(0, 1));
  final dip = math.sin(math.pi * ((s - _newLook) / _newCrouch).clamp(0, 1));
  final p = _kneel(_gasp(rest, s, _newLook + _newCrouch), _newKnee * dip);
  final (pose, by) = fitMove(
    w,
    rest,
    p.copy(
      wow: wow,
      blink: s < _newLook + _newCrouch ? 0 : rest.blink,
      gaze: Offset(0, _lookReach * down),
      lean: rest.lean + _newLean * down,
      stretch: rest.stretch - _newDip * dip,
      armR: _arm(rest.armR, _newArms * wow),
      armL: _arm(rest.armL, _newArms * wow),
      glow: _softGlow * math.sin(math.pi * (s / _glowLong).clamp(0, 1)),
    ),
  );
  final come = t - now.danceEnd - _comeAt;
  return (
    w,
    (
      _arrive(
        now,
        old,
        pose.copy(
          ground: [for (var i = 0; i < w.parts; i++) w.growing(come, i)],
        ),
        s,
        come,
      ),
      (x: by.x + body.x, z: body.z),
    ),
  );
}

/// The new companions come in from the side, [come] seconds after they start.
/// [s] is the time from the swap.
Pose _arrive(Walker w, Walker old, Pose p, double s, double come) {
  if (_comes(w) == 0 || come >= _comeLong) return p;
  const depth = -20.0;
  if (w.who == 'seed4') {
    final form = seed4Form(p);
    final home = bird4(form, p, canopy4Path(form, p)) - stand;
    final [x, y, turn] = _along([
      (0, [_outside, home.dy - 70, 1]),
      (1.4, [home.dx + 14, home.dy - 42, 1]),
      (1.75, [home.dx + 2, home.dy - 30, 0]),
      (2, [home.dx, home.dy, 0]),
    ], come);
    final fly = 1 - smoothstep(1.9, 2.05, come);
    return p.copy(
      free: [
        Free(
          unproject(Offset(x, y), p.yaw, depth),
          turn: birdTurn(turn),
          wing: mix(p.wing, wingAt(come), fly),
        ),
      ],
    );
  }
  final all = shoals[w.who]!;
  final before = shoals[old.who];
  return p.copy(
    free: [
      for (var i = 0; i < all.length; i++)
        () {
          final home = _fishHome(w, p, i) - stand;
          final way = i == 0 ? -1.0 : 1.0;
          final Offset at;
          var turn = 0.0;
          if (before != null && i < before.length) {
            at = home + (before[i] - all[i]) * (1 - smoothstep(0, _newLook, s));
          } else {
            final u = _easeOut(come / 1.7);
            at = Offset(mix(way * _outside, home.dx, u), home.dy);
            if (i > 0) turn = 180 * (1 - smoothstep(1.5, _comeLong, come));
          }
          return Free(unproject(at, p.yaw, depth), turn: turn);
        }(),
    ],
  );
}

void paintEvolve(Canvas canvas, Walker old, Walker now, double t) {
  final (w, (pose, body)) = playEvolve(old, now, t);
  canvas.save();
  w.paintPose(canvas, pose, body);
  canvas.restore();
  paintSmoke(canvas, old, now, t);
}

/// The smoke round [old] and [now], sized for the taller one.
void paintSmoke(Canvas canvas, Walker old, Walker now, double t) {
  final tall = math.max(old.high * old.unit, now.high * now.unit);
  canvas
    ..save()
    ..translate(cellWide / 2, groundY);
  drawSmoke(canvas, t - _swapAt(now) + swapSeconds, _smokeRoom * tall / 100);
  canvas.restore();
}

/// The look after a point: [eyes] go first and [body] follows. Each axis is -1
/// to 1, x right and y down.
typedef Look = ({Offset eyes, Offset body});
const Look noLook = (eyes: Offset.zero, body: Offset.zero);

// The full look is this far from the face, in film pixels. Then the shares of
// the way that the eyes and the body do each second, and degrees.
const double _followFar = 240;
const double _followHigh = 130;
const double _eyeRate = 9;
const double _bodyRate = 5;
// The rest view faces right, so the turn to the left is the larger one.
const double _turnLeft = 24;
const double _turnRight = 8;
const double _followLean = 5;
const double _followRoll = 1.5;
const double _followTop = 2.5;
const double _followFace = 7;
const double _followTall = 0.05;
const double _followTip = 7;

/// The middle of the face of [w] in its cell.
Offset faceIn(Walker w) =>
    Offset(cellWide / 2, groundY - (w.k.base + _eyeRise) * w.unit);

/// The look from the face of [w] to the point [at] in its cell.
Offset lookTo(Walker w, Offset at) {
  final d = at - faceIn(w);
  return Offset(
    (d.dx / _followFar).clamp(-1, 1),
    (d.dy / _followHigh).clamp(-1, 1),
  );
}

/// The look [dt] seconds after [now] on its way to [to]. Without a pointer, [to]
/// is zero.
Look chase(Look now, Offset to, double dt) {
  Offset go(Offset from, double rate) =>
      Offset.lerp(from, to, 1 - math.exp(-dt * rate))!;
  return (eyes: go(now.eyes, _eyeRate), body: go(now.body, _bodyRate));
}

/// The rest pose of [w] at [t] with [look]. The blinks go on. [over] is as in
/// [playGesture].
Placed follow(Walker w, double t, Look look, {Pose? over}) {
  final rest = over ?? w.at(t).$1;
  final Offset(:dx, :dy) = look.body;
  if (look == noLook) return (rest, (x: 0, z: 0));
  return fitMove(
    w,
    rest,
    rest.copy(
      gaze: look.eyes * _lookReach,
      yaw: rest.yaw + (dx < 0 ? _turnLeft : _turnRight) * dx,
      faceUp: -_followFace * dy,
      stretch: rest.stretch * (1 - _followTall * dy),
      tip: rest.tip - _followTip * math.max(dy, 0),
      lean: rest.lean + _followLean * dy,
      roll: rest.roll - _followRoll * dx,
      flop: rest.flop - _followTop * dx,
    ),
  );
}

/// Seconds of the loop of the companions while the body is at rest.
const double idleLoop = 12;
const double _swimLeg = idleLoop / 2;
const double _swimTurn = 0.1;
// The bird leaves its two seats at these times and flies this long and high.
const List<double> _crossAt = [2.6, 8.4];
const double _crossLong = 2.2;
const double _crossArc = 46;
const double _crossTurn = 0.3;

/// The rest pose of [w] at [t]. The bird and the fish go to the other side and
/// back once in each [idleLoop].
Pose idle(Walker w, double t) {
  final p = w.at(t).$1;
  final c = t % idleLoop;
  final ways = switch (w.who) {
    'seed4' => _birdIdle(p, c),
    'coral3' || 'coral4' => _fishIdle(w, p, c),
    _ => null,
  };
  return ways == null || c == 0 ? p : p.copy(free: ways);
}

List<Free>? _birdIdle(Pose p, double c) {
  final [away, back] = _crossAt;
  if (c <= away || c >= back + _crossLong) return null;
  final s = seed4Form(p);
  final canopy = canopy4Path(s, p);
  Offset seat(double side) => fromBody(p, perch4(s, p, canopy, side)) - stand;
  final first = c < back;
  final u = ((c - (first ? away : back)) / _crossLong).clamp(0.0, 1.0);
  final share = smoothstep(0, 1, u);
  final turn = smoothstep(0, _crossTurn, u);
  final at =
      Offset.lerp(seat(1), seat(-1), first ? share : 1 - share)! -
      Offset(0, _crossArc * math.pow(math.sin(math.pi * u), 0.8));
  return [
    Free(
      unproject(at, p.yaw, -20),
      turn: birdTurn(first ? turn : 1 - turn),
      wing: wingAt(c) * _swell(u, 0, 1, 0.08),
    ),
  ];
}

List<Free> _fishIdle(Walker w, Pose p, double c) {
  final leg = c ~/ _swimLeg;
  final u = c / _swimLeg - leg;
  final share = smoothstep(0, 1, u);
  return [
    for (var i = 0; i < shoals[w.who]!.length; i++)
      () {
        final home = _fishHome(w, p, i) - stand;
        final x = mix(home.dx, -home.dx, leg == 0 ? share : 1 - share);
        // Fish 0 looks at the crown at rest and fish 1 looks away from it.
        final turned = i == 0
            ? smoothstep(1 - _swimTurn, 1, u)
            : smoothstep(0, _swimTurn, u);
        return Free(
          unproject(Offset(x, home.dy), p.yaw, -20),
          turn: 180 * (leg == 0 ? turned : 1 - turned),
        );
      }(),
  ];
}
