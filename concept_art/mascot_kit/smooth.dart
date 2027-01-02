// The cast in motion with one computed pose for each film frame.
import 'dart:math' as math;
import 'dart:ui';

import 'cast.dart';
import 'coral.dart';
import 'effects.dart';
import 'fungi.dart';
import 'kit.dart';
import 'seed.dart';

const double cellWide = 640;
const double cellHigh = 480;
const double figureHigh = 200;
const double groundY = 330;
const int filmFrames = 276;
const double restSeconds = 1;
const List<double> blinks = [0.5, 3.4, 8.4];
// The blinks of a character that only rests start again after this time.
const double _blinkLoop = 11;

/// One garden walk of the app at stage 2, one way, at a height of [figureHigh].
const Map<String, double> legPixels = {
  'seed': 272.5,
  'coral': 350.6,
  'fungi': 361.0,
};

/// Stages 3 and 4: the way in lengths of the leg, about that of stage 2.
const Map<String, double> _legs = {'seed': 4.0, 'coral': 4.2, 'fungi': 5.35};

/// Stages 2 to 4: film pixels for each cell unit, one value for equal volumes.
const double _limbScale = 0.75;

// The feet of the tree are long, so its walk view needs a longer way.
const double _treeWay = 1.27;

/// Stage 1 has no limbs, so its skeleton is only a base and a size.
Skel _ball(double base, double size) => Skel(
  base: base,
  shoulderX: 0,
  shoulderY: 0,
  hipX: 0,
  hipZ: 0,
  leg: 0,
  arm: const ArmSpec(0, 0, 0, 0, 0),
  foot: Size.zero,
  size: size,
);

final Map<String, Skel> _skels = {
  'seed1': _ball(48, seed1Size),
  'coral1': _ball(41, coral1Size),
  'fungi1': _ball(37, fungi1Size),
  'seed': seedSkel,
  'coral': coralSkel,
  'fungi': fungiSkel,
  'seed3': seed3Skel,
  'coral3': coral3Skel,
  'fungi3': fungi3Skel,
  'seed4': seed4Skel,
  'coral4': coral4Skel,
  'fungi4': fungi4Skel,
};

/// The motion values that change with the weight: steps each second, the start
/// of the wave, degrees, shares of the height, and the lag of the top part.
///
/// Then the jump: its height as a share of the character, the seconds of the
/// crouch, the push, the flight and the settle, the squash of the crouch, and the
/// squash of the landing as a share of it. Last the dance: the seconds of a beat
/// and the lean in degrees.
class Gait {
  const Gait({
    required this.cadence,
    required this.waveAt,
    required this.waddle,
    required this.topSway,
    required this.squash,
    required this.bounce,
    required this.late,
    required this.leap,
    required this.down,
    required this.push,
    required this.air,
    required this.settle,
    required this.crush,
    required this.land,
    required this.beat,
    required this.groove,
  });

  final double cadence;
  final double waveAt;
  final double waddle;
  final double topSway;
  final double squash;
  final double bounce;
  final double late;
  final double leap;
  final double down;
  final double push;
  final double air;
  final double settle;
  final double crush;
  final double land;
  final double beat;
  final double groove;
}

const Map<int, Gait> gaits = {
  1: Gait(
    cadence: 1.9,
    waveAt: 7.6,
    waddle: 0,
    topSway: 0,
    squash: 0,
    bounce: 0,
    late: 0.8,
    leap: 0.3,
    down: 0.3,
    push: 0.1,
    air: 0.46,
    settle: 0.46,
    crush: 0.15,
    land: 0.9,
    beat: 0.48,
    groove: 11,
  ),
  2: Gait(
    cadence: 3.9,
    waveAt: 5.6,
    waddle: 4.3,
    topSway: 5.7,
    squash: 0.045,
    bounce: 0.04,
    late: 0.9,
    leap: 0.19,
    down: 0.32,
    push: 0.12,
    air: 0.44,
    settle: 0.5,
    crush: 0.09,
    land: 0.9,
    beat: 0.5,
    groove: 5,
  ),
  3: Gait(
    cadence: 3.6,
    waveAt: 5.9,
    waddle: 3.9,
    topSway: 5.2,
    squash: 0.04,
    bounce: 0.034,
    late: 1.05,
    leap: 0.15,
    down: 0.36,
    push: 0.13,
    air: 0.42,
    settle: 0.58,
    crush: 0.08,
    land: 1.1,
    beat: 0.55,
    groove: 4.5,
  ),
  4: Gait(
    cadence: 3.3,
    waveAt: 6.3,
    waddle: 3.4,
    topSway: 4.6,
    squash: 0.035,
    bounce: 0.028,
    late: 1.2,
    leap: 0.1,
    down: 0.42,
    push: 0.15,
    air: 0.38,
    settle: 0.7,
    crush: 0.07,
    land: 1.35,
    beat: 0.62,
    groove: 4,
  ),
};

// A companion: its lag, its turn after the body, and its float in seconds, and
// the height of the float. A bird in the air stays clear of the canopy.
const double _followLate = 0.35;
const double _lookLate = 0.12;
const double _lookSeconds = 0.5;
const double _floatSeconds = 2.7;
const double _float = 3;
const double _flySeconds = 0.7;
const double _clear = 14;
const double _wingSeconds = 0.25;
// The bird has no front view: at the top of a small arc its turn goes from this
// yaw to the same yaw on the other side.
const double _birdYaw = 40;
const double _arc = 12;

/// The wing angle of a bird that flies.
double wingAt(double t) => 20 + 50 * math.cos(t * 2 * math.pi / _wingSeconds);

/// The turn of a bird at [share] of its way from right to left.
double birdTurn(double share) =>
    share < 0.5 ? share * 2 * _birdYaw : 180 - (1 - share) * 2 * _birdYaw;

/// The share that gives [turn] in [birdTurn].
double birdShare(double turn) =>
    turn < 90 ? turn / (2 * _birdYaw) : 1 - (180 - turn) / (2 * _birdYaw);

// A fish that leads swims this share of the lag ahead, clear of the crown.
const double _lead = -0.25;
const double _leafLag = 1.6;

// The motion values of the app, in degrees or as shares.
const double _breathSeconds = 3.6;
const double _breath = 0.016;
const double _breathTop = 2.9;
const double _breathArm = 3.4;
const double _waveSeconds = 1.6;
const double _waveEdge = 0.22;
const double _waveTop = 6.9;
const double _waveRoll = 2.6;
const double _waveOther = 14;
const double _waveSwings = 3;
const double _shutSeconds = 0.083;
const double _holdSeconds = 0.05;
const double _openSeconds = 0.133;

const double _armSwing = 30;
const double _armMid = 5;
const double _armFlap = 10;
// The front view shows only the sideways part of an arm, so it flaps as in the
// app. The far arm also flaps, higher, so that its hand clears the body.
const double _frontMid = 9;
const double _frontFlap = 19.5;
const double _farLift = 80;
const double _farFlap = 12;
// The near arm changes its order with the hand clear of the body.
const double _startLift = 72;
const double _passLift = 45;
const double _passSwing = -25;
const double _passFrom = 16;
// The steps in which the arm goes up before the first turn.
const double _armsUp = 0.6;
const double _walkLean = 5;

// Stage 1 goes by hops: their number, the way to one side in film pixels, the
// film pixels for each cell unit, the seconds in the air, and the height.
const int hops = 11;
const double _hopWay = 270;
const double _ballScale = 0.9;
const double hopAir = 0.3;
const double _hopHigh = 0.17;
// Its greeting: seconds, tilt, and the height of the bounce in units.
const double _greetSeconds = 2;
const double _greetRoll = 9;
const double _rockUp = 5;
const double _greetTop = 2;

// The squash goes from -1 in the crouch to these values: at the push, before
// the landing and in the overshoot of the settle.
const double _tall = 0.5;
const double _fall = 0.35;
const double _over = 0.22;
// Above 2 the jump hangs at its top.
const double _hang = 2.4;
// Shares of the leg: the lower hips in a crouch, the higher hips in a stretch,
// and the feet that go up below the body in the air.
const double _kneel = 0.11;
const double _tiptoe = 0.06;
const double _tuck = 0.08;
// What follows late: seconds for each unit of [Gait.late], and degrees.
const double _lagSeconds = 0.08;
const double _topThrow = 11;
const double _hopTop = 18;
const double _armThrow = 12;
const double _join = 0.22;
const double _pause = 0.3;
const double _endRest = 1.5;
// After the wave the body goes back to its rest yaw with one small step a foot.
const double _backSeconds = 0.6;
const double _backLift = 0.12;

// The dance, from the app: two bars, the hips as a share of the hip width, the
// free foot as a share of the leg, and the top part in degrees.
const int danceBeats = 8;
const int shortBeats = 4;
const int evolveBeats = 2;
const double _danceHip = 0.35;
const double _danceLift = 0.12;
const double _danceTop = 8;
const double _danceDip = 0.85;
const double _danceTall = 0.25;
// The parts on the ground: the seconds that one takes to sink and to grow, the
// seconds from the first to the last one, the wait after the dance and the rest
// after the growth. [_crest] is the share of the way up to the overshoot.
const double _sinkSeconds = 0.38;
const double _sinkSpread = 0.17;
const double _growSeconds = 0.75;
const double _growSpread = 0.6;
const double _growWait = 0.3;
const double _grownRest = 0.5;
const double _crest = 0.7;
const double _overgrow = 0.06;
// The way that a companion goes up, late, when the body jumps.
const double _fishRise = 7;
const double _birdRise = 15;

const int steps = 15;
// Shares of the leg: the lift of a passing foot and the lower hips at a contact.
const double _lift = 0.12;
const double _frontLift = 0.2;
const double _drop = 0.04;
const double _frontDrop = 0.08;
// The passing foot of the walk view stays below the body. It goes up early and
// comes down softly, passes the other foot fast between these shares of a step,
// and goes round its viewer side by a share of the hip width.
const double _liftEarly = 0.7;
const double _passStart = 0.15;
const double _passEnd = 0.75;
const double _round = 0.4;

// The skip. One step place is a step and a hop on the same foot, so the body goes
// up twice in a cycle. First its places each second as a share of [Gait.cadence],
// then the number of steps and of skips for one trip of the same length, and
// the hops of stage 1 for a shorter one.
const double _skipCadence = 0.64;
const int tripSteps = 9;
const int tripSkips = 5;
const int tripHops = 6;
// Shares of a step place: the push and the landing of the hop. Then the two
// places of the foot on the path.
const double skipUp = 0.32;
const double skipDown = 0.72;
const double _stepAt = 0.2;
const double _hopTo = 0.76;
// The height of the hop as a share of [Gait.leap], the squash as a share of
// [Gait.crush], and the part of [_hopTop] that the top gets.
const double _skipHigh = 0.5;
const double _skipCrush = 0.8;
const double _skipTop = 0.5;
// The knee: shares of the leg up and ahead, and the time when it is ahead.
const double _kneeUp = 0.32;
const double _kneeAhead = 0.5;
const double _kneeAt = 0.45;
// The other foot in the hop: shares of the leg behind and below the body.
const double _trail = 0.15;
const double _reach = 0.14;
// The lower hips of a landing, less than [_kneel], so that both feet show.
const double _skipKneel = 0.04;
// The share of a step place that the last step takes.
const double _closing = 0.5;
// The arms in degrees: the middle, the swing, the lift to the side, and the elbow
// of the arm in front.
const double _skipMid = 15;
const double _skipSwing = 45;
const double _skipLift = 22;
const double _skipBend = 25;
const double _tripRest = 0.8;

/// The feet of the walk view go on one line, so no contact closes them.
const double _narrow = 0.9;
const double _hipShift = 0.06;
const double _openShift = 0.18;
// Half the steps of the turn at the far end.
const double _turnHalf = 1.7;
const double _frontTurnHalf = 1.3;
// For one degree of turn in a step: the lean into the turn and the lag of the
// top part, then the shares of the lean against it before and after.
const double _turnLean = 0.1;
const double _turnTop = 0.14;
const double _before = 0.35;
const double _after = 0.3;
const double _apart = 1.7;

typedef _Ground = ({double x, double z});

_Ground _add(_Ground a, double yaw, double side, double ahead) => (
  x: a.x + side * cosD(yaw) + ahead * sinD(yaw),
  z: a.z - side * sinD(yaw) + ahead * cosD(yaw),
);

double _ease(double t) => smoothstep(0, 1, t);

/// 1 from [from] to [to], with soft ends inside that time.
double _span(double t, double from, double to, [double soft = _join]) =>
    _ease((t - from) / soft) * _ease((to - t) / soft);

/// The share of the closed eyes.
double _blink(double t, List<double> times) {
  for (final b in times) {
    final s = t - b;
    if (s < 0 || s >= _shutSeconds + _holdSeconds + _openSeconds) continue;
    if (s < _shutSeconds) return s / _shutSeconds;
    return (1 - (s - _shutSeconds - _holdSeconds) / _openSeconds).clamp(0, 1);
  }
  return 0;
}

/// The angles of leg [i] with its foot at [x] and [z] from the middle of the
/// hips and [h] below them. [turn] is the yaw of the foot from the body.
LegPose legTo(Skel k, int i, double x, double z, double h, double turn) {
  final inward = k.hipX - x * (i == 0 ? -1 : 1);
  final cross = math.asin((inward / k.leg).clamp(-1.0, 1.0));
  final len = math.sqrt(z * z + h * h) / math.cos(cross);
  return LegPose(
    swing: deg(math.atan2(z, h)),
    knee: 2 * deg(math.acos(math.min(len / k.leg, 1))),
    cross: deg(cross),
    turn: turn,
  );
}

const int _cell = 400;

/// The height of [who] at rest, from the ground to the top of its drawing.
Future<double> heightOf(String who) async {
  final recorder = PictureRecorder();
  sheets[who]!.draw(Canvas(recorder), sheets[who]!.drawings['rest']!);
  final image = await recorder.endRecording().toImage(_cell, _cell);
  final data = (await image.toByteData())!;
  for (var i = 3; i < data.lengthInBytes; i += 4) {
    if (data.getUint8(i) > 128) return stand.dy - i ~/ (4 * _cell);
  }
  throw StateError(who);
}

/// One character that walks its path, in the walk view or with its [front] to
/// the viewer. With [acts] it also jumps and dances after the wave.
///
/// A [trip] goes one way and stops, with no wave. The trip after [before] goes
/// back to the left. With [skips] it does not walk.
///
/// With [Walker.still] it only rests, and `at` gives the breath and the blinks.
class Walker {
  Walker(
    this.who,
    double height, {
    this.front = false,
    this.acts = false,
    this.trip = false,
    this.skips = false,
    this.before,
    this.wait = 0,
    this.still = false,
    this.dances,
    this.beats = shortBeats,
  }) : k = _skels[who]!,
       stage = int.tryParse(who[who.length - 1]) ?? 2 {
    scale = ball ? _ballScale : _limbScale;
    unit = scale * k.size;
    high = height * scale / unit;
    final longer = !front && _kind == 'seed' ? _treeWay : 1;
    way = switch (stage) {
      1 => _hopWay,
      2 => legPixels[who]! * height * scale / figureHigh,
      _ => _legs[_kind]! * k.leg * unit * longer,
    };
    _rest = sheets[who]!.drawings['rest']!;
    _wave = sheets[who]!.drawings['waveA'] ?? _rest;
    final leg = way / unit;
    var x = 0.0;
    var z = 0.0;
    var far = 0.0;
    for (var i = 0; i <= _n * _fine; i++) {
      _way.add((x: x, z: z));
      final u = i / _fine;
      final yaw = _heading(u);
      final v = _speed(u) / _fine;
      x += v * sinD(yaw);
      z += v * cosD(yaw);
      far = math.max(far, x.abs());
    }
    _far = far;
    // A trip has the steps of the full walk, and the way back is as long.
    stride = before != null
        ? before!._far * before!.stride / far
        : (trip ? Walker(who, height).stride : leg / far);
    final mid = _left ? -far / 2 : far / 2;
    final from = before?._way.last.z ?? (trip ? -z * stride : 0);
    for (final (i, p) in _way.indexed) {
      _way[i] = (x: (p.x - mid) * stride, z: from + p.z * stride);
    }
  }

  Walker.still(
    String who,
    double height, {
    double? dances,
    int beats = shortBeats,
  }) : this(who, height, trip: true, still: true, dances: dances, beats: beats);

  static const int _fine = 100;

  final String who;
  final bool front;
  final bool acts;
  final bool trip;
  final bool skips;
  final bool still;
  final Walker? before;

  /// The film time when a character at rest starts its short dance, or null.
  final double? dances;

  /// The beats of the dance that starts at [dances].
  final int beats;

  /// The seconds of rest between the two trips, for work at the far end.
  final double wait;
  final Skel k;
  final int stage;
  late final double scale;

  /// The film pixels of one skeleton unit, the height of the character in these
  /// units, and the film pixels of its way to one side.
  late final double unit;
  late final double high;
  late final double way;

  /// The body travel for one step.
  late final double stride;
  late final double _far;
  late final Pose _rest;
  late final Pose _wave;
  final List<_Ground> _way = [];

  String get _kind => stage == 2 ? who : who.substring(0, who.length - 1);
  Gait get gait => gaits[stage]!;
  bool get ball => stage == 1;

  // A cap or a canopy is heavy: it moves less than leaves in an action.
  double get heavyTop =>
      who == 'seed4' || (_kind == 'fungi' && !ball) ? 0.45 : 1;

  bool get _left => before != null;
  double get cadence => gait.cadence * (skips ? _skipCadence : 1);

  /// The length of the soft ends of the way, in step places of the walk.
  double get _soft => skips ? _skipCadence : 1;

  /// The film time of the first frame and of the first move.
  double get since => (before?.tripEnd ?? 0) + wait;
  double get begin => still ? _never : since + restSeconds;

  /// The first push off the ground of stage 1, or the first step.
  double get start =>
      begin +
      (ball || skips ? gait.down + gait.push : 0) -
      (skips ? skipUp / cadence : 0);
  double get end => start + _n / cadence - (ball ? 1 / cadence - hopAir : 0);
  double get tripEnd => stage == 4 ? growAt + _growRest : end + _tripRest;

  double get waveAt => trip ? _never : gait.waveAt;
  static const double _never = 1000000000000;
  double get waveEnd => waveAt + (ball ? _greetSeconds : _waveSeconds);
  double get jumpAt =>
      acts ? waveEnd + _backSeconds + _pause / 2 : double.infinity;
  double get takeoff => jumpAt + gait.down + gait.push;
  double get landing => takeoff + gait.air;
  double get danceAt => dances ?? landing + gait.settle + _pause;
  double get danceEnd =>
      danceAt + (dances == null ? danceBeats : beats) * gait.beat;
  double get growAt => (trip ? end : danceEnd) + _growWait;
  int get frames =>
      ((trip ? tripEnd : (_loops ? growAt + _growRest : danceEnd + _endRest)) *
              24)
          .ceil();
  static const double _growRest = _growSpread + _growSeconds + _grownRest;

  /// The film of stage 4 ends in the pose of its first frame.
  bool get _loops => acts && stage == 4;

  /// [seconds], or the nearest time that goes a whole number of times into the
  /// film.
  double _cycle(double seconds) {
    if (!_loops) return seconds;
    final last = (frames - 1) / 24;
    return last / (last / seconds).round();
  }

  /// The parts on the ground. The threads of the fungi are the first one.
  late final int parts = switch (who) {
    'coral4' => blades4.length,
    'fungi4' => babies4.length + 1,
    _ => 0,
  };

  /// How much of the ground part [i] shows. The last one to grow sinks first.
  double _grown(double t, int i) =>
      t < begin ? _sinking(begin - t, i) : growing(t - growAt, i);

  /// How much of the ground part [i] shows [left] seconds before all are gone.
  double _sinking(double left, int i) =>
      _growth((left - _sinkSpread * i / (parts - 1)) / _sinkSeconds);

  /// How much of the ground part [i] shows [t] seconds after the growth starts.
  double growing(double t, int i) =>
      _growth((t - _growSpread * i / (parts - 1)) / _growSeconds);

  static double _growth(double x) {
    if (x >= 1) return 1;
    return x < _crest
        ? (1 + _overgrow) * _ease(x / _crest)
        : mix(1 + _overgrow, 1, _ease((x - _crest) / (1 - _crest)));
  }

  late final List<double> _blinks = acts
      ? [...blinks.take(2), danceEnd + _endRest / 2]
      : (trip && !still ? [since + blinks.first] : blinks);

  late final int _n = ball
      ? (trip ? tripHops : hops)
      : (trip ? (skips ? tripSkips : tripSteps) : steps);
  double get _half => front ? _frontTurnHalf : _turnHalf;
  double _speed(double at) {
    // A hop keeps its speed in the air.
    final u = ball ? at.floor() + 0.5 : at;
    return smoothstep(0, _soft, u) *
        (1 - smoothstep(_n - 1.6 * _soft, _n - 0.3 * _soft, u));
  }

  /// The foot that stands in step [n]. The walk view starts with the far foot,
  /// because the near one would close the feet.
  int support(int n) => n.isEven == (front || _left) ? 1 : 0;

  double _yaw(double u) => front ? frontYaw : _heading(u);

  double get _endFrom => front ? 2.2 : 1.8;
  double get _endTo => front ? 0.2 : 0;

  /// The direction of the path.
  double _heading(double u) => trip ? _oneWay(u) : _wayAndBack(u);

  double _oneWay(double u) {
    final from = _left ? frontYaw : _rest.yaw;
    final to = _left ? -walkYaw : walkYaw;
    return from +
        (to - from) * smoothstep(_armsUp * _soft, 1.9 * _soft, u) +
        (frontYaw - to) * smoothstep(_n - _endFrom * _soft, _n * 1.0, u);
  }

  double _wayAndBack(double u) =>
      _rest.yaw +
      (walkYaw - _rest.yaw) * smoothstep(_armsUp, 1.9, u) -
      2 * walkYaw * smoothstep(_n / 2 - _half, _n / 2 + _half, u) +
      (walkYaw + frontYaw) * smoothstep(_n - _endFrom, _n - _endTo, u);

  _Ground _path(double u) {
    final i = (u * _fine).clamp(0.0, _way.length - 1.0);
    final a = _way[i.floor()];
    final b = _way[i.ceil()];
    final t = i - i.floor();
    return (x: mix(a.x, b.x, t), z: mix(a.z, b.z, t));
  }

  // The far arm of the other two is too short to pass the body side.
  int get _farShows => _kind == 'seed' ? 1 : 0;

  /// 0 = the walk view, 1 = the body faces the viewer.
  double _open(double yaw) =>
      smoothstep(cosD(walkYaw), cosD(frontYaw), cosD(yaw));

  /// The same for the feet, which cross on the screen until later.
  double _facing(double yaw) => smoothstep(cosD(22), cosD(5), cosD(yaw));

  /// 1 while arm [i] goes between behind and in front of the body.
  double _passes(double u, int i) {
    if (front) return 0;
    double at(double from, double to, double soft) =>
        smoothstep(from - soft, from, u) * (1 - smoothstep(to, to + soft, u));
    if (trip) {
      if ((i == 1) != _left) return 0;
      return at(_armsUp * _soft, 1.7 * _soft, _armsUp * _soft) +
          at(_n - 1.8 * _soft, _n - 0.9 * _soft, _soft);
    }
    final mid = _n / 2;
    return i == 0
        ? at(_armsUp, 1.7, _armsUp) + at(mid - _turnHalf, mid - 0.5, 1)
        : at(mid + 0.5, mid + _turnHalf, 1) + at(_n - 1.8, _n - 0.9, 1);
  }

  /// The degrees that the body turns round the step place [u] in one step.
  double _turns(double u) => _yaw(u + 0.5) - _yaw(u - 0.5);

  /// Foot [i] (0 = right) for the support step [n]: its place and its yaw. With
  /// [hopped] it is the second place of a skip.
  (_Ground, double) _plant(int n, int i, {bool hopped = false}) {
    final at = !skips ? 0.5 : (hopped ? _hopTo : _stepAt);
    final u = n < (skips && hopped ? 0 : 1)
        ? 0.0
        : (n >= _n - 1 ? _n * 1.0 : n + at);
    final still = u == 0 || u == _n;
    final yaw = _yaw(u);
    final inward = still || front ? 0.0 : _narrow * (1 - _facing(yaw));
    final side = (i == 0 ? -1 : 1) * k.hipX * (1 - inward);
    return (_add(_path(u), yaw, side, k.hipZ), yaw);
  }

  /// The step place. It stands still while a hopping body is on the ground.
  double _u(double t) {
    final v = ((t - start) * cadence).clamp(0.0, _n * 1.0);
    if (!ball) return v;
    return v.floor() + math.min(1, (v - v.floor()) / (hopAir * gait.cadence));
  }

  /// The squash and the height share of one leap, [s] seconds after the push.
  (double, double) _leap(double s, double air) {
    final Gait(:down, :push, :settle, :land) = gait;
    if (s < -push) return (-_ease((s + push + down) / down), 0);
    if (s < 0) return (mix(-1, _tall, math.pow(1 + s / push, 2) * 1.0), 0);
    if (s < air) {
      final a = (2 * s / air - 1).abs();
      final q = (s < air / 2 ? _tall : _fall) * a * a;
      return (q, 1 - math.pow(a, _hang) * 1.0);
    }
    // Down fast, up over the rest height, and back.
    final x = (s - air) / settle;
    if (x < 0.22) return (mix(_fall, -land, sinD(90 * x / 0.22)), 0);
    if (x < 0.62) return (mix(-land, _over, _ease((x - 0.22) / 0.4)), 0);
    return (_over * (1 - _ease((x - 0.62) / 0.38)), 0);
  }

  /// The squash and the height share of the hops on the way. The last place of a
  /// skip has no hop.
  (double, double) _hop(double t) {
    final step = 1 / cadence;
    final v = t - start - (skips ? skipUp * step : 0);
    final air = skips ? (skipDown - skipUp) * step : hopAir;
    final last = _n - (skips ? 2 : 1);
    final i = (v / step).floor().clamp(0, last);
    final s = v - i * step;
    if (s < air || i == last) return _leap(s, air);
    final x = (s - air) / (step - air);
    final from = mix(_fall, _tall, x);
    return (from - (from + gait.land) * math.sin(math.pi * x), 0);
  }

  /// The squash of the hops and the jump, and the height in units.
  (double, double) _spring(double t) {
    final (q, h) = _leap(t - takeoff, gait.air);
    final (hopQ, hopH) = ball || skips ? _hop(t) : (0.0, 0.0);
    return (
      q + hopQ * (skips ? _skipCrush : 1),
      (h * gait.leap + hopH * (skips ? _skipHigh * gait.leap : _hopHigh)) *
          high,
    );
  }

  /// The bird leaves before the first step and sits down before the wave.
  double _fly(double t) => _kind != 'seed'
      ? 0
      : _ease((t - begin + _flySeconds) / _flySeconds) *
                (1 - _ease((t - end - 0.05) / _flySeconds)) +
            (acts
                ? _span(t, waveEnd, danceEnd + 0.05 + _flySeconds, _flySeconds)
                : 0);

  /// The time when the path goes to the left.
  double get _turnAt => _left
      ? start
      : (trip ? double.infinity : restSeconds + _n / 2 / gait.cadence);

  /// Companion [i] follows the path late, with no part in the waddle. Its place
  /// is relative to the ground point [body].
  Drift _drift(double t, int i, _Ground body, double? clock) {
    final now = _path(_u(t));
    final then = _path(_u(t - _followLate * (1 + i * 0.3)));
    // Fish 0 is on the left, fish 1 on the right.
    final lag = then.x - now.x;
    final fish = _kind == 'coral';
    final near = fish && (i == 0 ? lag > 0 : lag < 0);
    final late = i * _lookLate;
    final mid = _turnAt;
    final back = fish ? mid : mid + _followLate - _lookSeconds / 2;
    final turnsBack = trip && !_left ? double.infinity : end;
    double part(double from) =>
        ((t - from - late) / _lookSeconds).clamp(0.0, 1.0);
    double look(double from) {
      final share = _ease(part(from));
      if (fish) return 180 * share;
      return birdTurn(share);
    }

    double arc(double from) => fish ? 0 : _arc * math.sin(math.pi * part(from));
    final free = fish ? 1.0 : _fly(t);
    final jump = _span(t - late, takeoff - 0.3, landing + 0.8, 0.5);
    final float = math.sin(_clocked(t, clock, _floatSeconds * (1 + i * 0.2)));
    return (
      by: Offset(
        (now.x - body.x + lag * (near ? _lead : 1)) * free,
        ((then.z - body.z) * pitch + _float * float - (fish ? 0 : _clear)) *
                free -
            jump * (fish ? _fishRise : _birdRise) -
            arc(back) -
            arc(turnsBack),
      ),
      turn: look(back) - look(turnsBack),
    );
  }

  double _clocked(double t, double? clock, double seconds) =>
      (clock ?? t) * 2 * math.pi / (clock == null ? _cycle(seconds) : seconds);

  /// The pose at [t] seconds and the place of the body on the ground. With the
  /// [clock] of the idle pose, the breath and the blinks go on from it.
  (Pose, _Ground) at(double t, {double? clock}) {
    if (before != null && t < since) return before!.at(t, clock: clock);
    final Gait(
      :waddle,
      :topSway,
      :squash,
      :bounce,
      :late,
      :crush,
      :beat,
      :groove,
    ) = gait;
    final u = _u(t);
    // The time share of the turn after the wave. The feet turn one by one.
    final back = acts ? ((t - waveEnd) / _backSeconds).clamp(0.0, 1.0) : 0.0;
    final yaw = _yaw(u) + (_rest.yaw - frontYaw) * _ease(back);
    final phase = math.pi * (front || _left ? u : u + 1);
    final on =
        smoothstep(0, 1.2 * _soft, u) *
        (1 - smoothstep(_n - 1.2 * _soft, _n * 1.0, u));
    final side = on * math.sin(phase);
    final breathing = _clocked(t, clock, _breathSeconds);
    // The lean goes on after the last step.
    final v = (t - start) * cadence;
    double turned(double late) =>
        (_turns(v - late) -
            _before * _turns(v - late + _apart) -
            _after * _turns(v - late - _apart)) *
        _soft;
    final busy = math.max(
      _span(t, jumpAt, danceAt - _pause),
      _span(t, danceAt, danceEnd),
    );
    final idle = (1 - on) * (1 - busy);
    final br = idle * math.sin(breathing);
    final brTop = idle * math.sin(breathing - late);

    final w = (t - waveAt) / (waveEnd - waveAt);
    final up = _ease((math.min(w, 1 - w) / _waveEdge).clamp(0.0, 1.0));
    double swing(double lag) =>
        math.sin(w * 2 * math.pi * _waveSwings - lag) * up;

    final lag = late * _lagSeconds;
    final (spring, rise) = _spring(t);
    final springLate = _spring(t - lag).$1;
    // One side for each beat. The body dips on the beat, as in the app.
    final dance = _span(t, danceAt, danceEnd);
    double beatAt(double lag) =>
        dance == 0 ? 0 : dance * math.sin(math.pi * (t - danceAt) / beat - lag);
    final sideways = beatAt(0);
    // The arms have a longer way, so they take a full beat to join.
    final armsIn = _span(t, danceAt, danceEnd, beat);
    double dip(double amount, double side) =>
        amount * _danceTall - (_danceDip + _danceTall) * (amount - side.abs());
    final greet = ball ? swing(0) : 0.0;
    final q = spring + dip(dance, sideways) + (ball ? dip(up, greet) : 0);
    final rock = groove * sideways + _greetRoll * greet;

    // The hips go over the support foot.
    final shift = front ? 0 : k.hipX * mix(_hipShift, _openShift, _facing(yaw));
    // A body with no feet rolls, so its lowest point does not slide.
    final over = ball
        ? k.base * rad(rock)
        : side * shift + sideways * _danceHip * k.hipX;
    final body = _add(_path(u), yaw, over, 0);
    final stand = k.leg * cosD(standKnee / 2);
    final flight = rise / (gait.leap * high);
    final tuck = skips ? 0.0 : _tuck * k.leg * flight;
    final hipY =
        stand -
        on * (front ? _frontDrop : _drop) * k.leg +
        (skips ? 0 : bounce * high * side.abs()) +
        q * (q < 0 ? (skips ? _skipKneel : _kneel) : _tiptoe) * k.leg +
        (skips ? _reach * k.leg * flight / _skipHigh : 0);

    final n = math.min(u.floor(), _n - 1);
    final s = u - n;
    final stretch =
        1 -
        (skips ? 0 : on * squash * (1 - side.abs())) +
        _breath * br +
        crush * q;
    // The squash makes the drawing wide, and a planted foot stays.
    final wide = front ? 1 : math.sqrt(stretch);
    LegPose leg(int i) {
      final stands = support(n) == i;
      var (foot, footYaw) = _plant(stands ? n : n - 1, i, hopped: !stands);
      final free = math.max<double>(0, (i == 0 ? 1 : -1) * sideways);
      var lift = tuck + free * free * _danceLift * k.leg;
      if (back > 0) {
        final f = (back * 2 - i).clamp(0.0, 1.0);
        footYaw = mix(frontYaw, _rest.yaw, _ease(f));
        foot = _add(_path(u), footYaw, (i == 0 ? -1 : 1) * k.hipX, k.hipZ);
        lift += _backLift * k.leg * math.sin(math.pi * f);
      } else if (skips && n < _n - 1) {
        // A foot in the air goes with the body, from place to place.
        final (to, toYaw) = _plant(stands ? n : n + 1, i, hopped: stands);
        final off = stands ? skipUp : 0.0;
        final down = stands ? skipDown : 1.0;
        if (s >= down) {
          (foot, footYaw) = (to, toYaw);
        } else if (s > off) {
          final f = smoothstep(off, stands ? down : _kneeAt, s);
          final a = _path(n + off);
          final b = _path(n + down);
          final now = _path(u);
          final arch = math.sin(math.pi * (s - off) / (down - off));
          final ahead = stands ? -_trail : _kneeAhead;
          foot = _add(
            (
              x: now.x + mix(foot.x - a.x, to.x - b.x, f),
              z: now.z + mix(foot.z - a.z, to.z - b.z, f),
            ),
            yaw,
            stands ? 0 : -_round * k.hipX * sinD(yaw) / sinD(walkYaw) * arch,
            ahead * k.leg * arch,
          );
          footYaw = mix(footYaw, toYaw, f);
          if (!stands) lift = _kneeUp * k.leg * arch * arch;
        }
      } else if (!stands) {
        final (to, toYaw) = _plant(n + 1, i);
        // The last step of a skip is quick, or the hem hides the foot.
        final way = skips ? math.min<double>(1, s / _closing) : s;
        final f = front ? _ease(s) : smoothstep(_passStart, _passEnd, way);
        final round = -_round * k.hipX * sinD(yaw) / sinD(walkYaw);
        foot = _add(
          (x: mix(foot.x, to.x, f), z: mix(foot.z, to.z, f)),
          yaw,
          front ? 0 : round * math.sin(math.pi * way),
          0,
        );
        footYaw = mix(footYaw, toYaw, f);
        lift =
            (front ? _frontLift : _lift) *
            k.leg *
            (front
                ? math.sqrt(math.sin(math.pi * s))
                : math.sin(math.pi * math.pow(way, _liftEarly)));
      }
      final dx = (foot.x - body.x) * wide;
      final dz = (foot.z - body.z) * wide;
      final x = dx * cosD(yaw) - dz * sinD(yaw);
      final z = dx * sinD(yaw) + dz * cosD(yaw) - k.hipZ;
      return legTo(k, i, x, z, hipY - lift, footYaw - yaw);
    }

    // The arms go up late and come down late.
    final reach =
        _ease((t - takeoff + 0.04) / 0.28) * (1 - _ease((t - landing) / 0.36));
    final hang = _rest.armR;
    final pump = on * (skips ? -math.sin(phase - late / 2) : math.cos(phase));
    final open = _open(yaw);
    final home = _loops ? _ease(back) : 0.0;
    final pass = [
      for (final i in const [0, 1]) _passes(u, i) * (1 - home),
    ];
    ArmPose arm(int i) {
      final way = i == 0 ? 1 : -1;
      final raise = i == 1 ? up : 0.0;
      final far = on * smoothstep(0.2, 0.6, -way * sinD(yaw)) * _farShows;
      final flap = way * side * mix(_armFlap, _frontFlap, open);
      final near =
          hang.lift +
          on * _frontMid * open +
          flap +
          (skips ? on * _skipLift : 0);
      // An arm in front goes in the walk direction. To the side it is a stump.
      final front = skips ? math.max<double>(0, way * pump) : 0.0;
      final lift = mix(
        near * (1 - front),
        _farLift + _farFlap * way * side,
        far,
      );
      final beatUp = armsIn * (0.5 + 0.5 * way * beatAt(late / 2));
      final high = math.max(reach, beatUp);
      return ArmPose(
        swing:
            springLate * _armThrow +
            mix(
              on * (skips ? _skipMid : _armMid) +
                  way * (skips ? _skipSwing : _armSwing) * pump,
              _passSwing,
              pass[i],
            ),
        lift:
            mix(
              mix(lift, u < 3 ? _startLift : _passLift, pass[i]),
              _wave.armL.lift,
              math.max(raise, high),
            ) +
            springLate * _armThrow * (1 - high) +
            br * _breathArm +
            (i == 0 ? up * _waveOther : 0),
        bend:
            mix(hang.bend, _wave.armL.bend + 15, math.max(raise, high)) +
            (i == 1 ? 15 * swing(0) : 0) +
            _skipBend * front * (1 - pass[i]),
      );
    }

    final show = cosD(yaw);
    final restFrom = math.min(_rest.nearFrom, _rest.yaw);
    return (
      Pose(
        yaw: yaw,
        lean: mix(_rest.lean, _walkLean, on),
        sway:
            mix(_rest.sway, ball ? 0 : -4, on) -
            (ball || skips
                ? on * springLate * _hopTop * (skips ? _skipTop * heavyTop : 1)
                : 0),
        roll:
            -(waddle * side + (ball ? 0 : _turnLean * turned(0))) / show +
            (ball ? 0 : _waveRoll * up) -
            rock,
        flop:
            (-topSway *
                        (skips ? heavyTop : 1) *
                        on *
                        math.sin(phase - late / 2) -
                    _turnTop * turned(late)) /
                show +
            brTop * _breathTop +
            heavyTop *
                (_waveTop * (ball ? _greetTop : 1) * swing(late) +
                    _danceTop * beatAt(late) -
                    (1 - on) * springLate * _topThrow),
        up:
            rise +
            tuck +
            _rockUp * (ball ? sideways * sideways + greet * greet : 0),
        stretch: stretch,
        armR: arm(0),
        armL: arm(1),
        legR: ball ? const LegPose() : leg(0),
        legL: ball ? const LegPose() : leg(1),
        blink: clock == null
            ? _blink(still ? t % _blinkLoop : t, _blinks)
            : _blink(clock % _blinkLoop, blinks),
        smile: [
          up,
          dance,
          _span(t, takeoff - 0.08, landing + 0.32),
          if (skips) _span(t, begin, end + _join),
        ].reduce(math.max),
        nearFrom: u < 3 && !_left
            ? restFrom
            : mix(
                mix(_rest.nearFrom, restFrom, home),
                _passFrom,
                math.max(pass[0], pass[1]),
              ),
        leaf:
            _leafLag *
            (waddle * on * math.sin(phase - late) +
                4 * swing(late) +
                groove * beatAt(late) +
                6 * springLate),
        fly: _fly(t),
        wing: _fly(t) * wingAt(t),
        drift: [
          for (final i in const [0, 1]) _drift(t, i, body, clock),
        ],
        ground: [for (var i = 0; i < parts; i++) _grown(t, i)],
      ),
      body,
    );
  }

  void paint(Canvas canvas, double t) {
    final (pose, body) = at(t);
    paintPose(canvas, pose, body);
  }

  void paintPose(Canvas canvas, Pose pose, ({double x, double z}) body) {
    canvas
      ..translate(cellWide / 2, groundY)
      ..translate(body.x * unit, body.z * unit * pitch)
      ..scale(scale)
      ..translate(-stand.dx, -stand.dy);
    final tall = high * k.size;
    drawGlow(canvas, pose.glow, tall);
    sheets[who]!.draw(canvas, pose);
    drawAir(canvas, pose, rooms[who]!, tall);
  }
}
