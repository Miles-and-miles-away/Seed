// ignore_for_file: do_not_use_environment
// Writes the frames of the smooth walks to --dart-define=OUT=<folder>.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'actions.dart' show keyOf, species, stages;
import 'cast.dart';
import 'coral.dart';
import 'effects.dart';
import 'fungi.dart';
import 'garden.dart';
import 'gestures.dart';
import 'harness.dart';
import 'kit.dart';
import 'seed.dart';
import 'smooth.dart';

const String _out = String.fromEnvironment('OUT');
const int _cell = 400;
// A foot shows when at least this share of it is in view.
const double _shows = 0.2;

Future<double> _heightOf(String who) async {
  final recorder = PictureRecorder();
  sheets[who]!.draw(Canvas(recorder), sheets[who]!.drawings['rest']!);
  final image = await recorder.endRecording().toImage(_cell, _cell);
  final data = (await image.toByteData())!;
  for (var i = 3; i < data.lengthInBytes; i += 4) {
    if (data.getUint8(i) > 128) return stand.dy - i ~/ (4 * _cell);
  }
  throw StateError(who);
}

final Map<String, Path Function(Pose)> _bodies = {
  'seed': (p) => seedForm(p).outline().path,
  'coral': (p) => coralForm(p).outline().path,
  'fungi': (p) => stemForm(p).outline().path,
  'seed3': (p) => seed3Form(p).outline().path,
  'coral3': (p) => coral3Form(p).outline().path,
  'fungi3': (p) => stem3Form(p).outline().path,
  'seed4': (p) => trunk4Path(seed4Form(p), p),
  'coral4': (p) => coral4Form(p).outline().path,
  'fungi4': (p) => stem4Form(p).outline().path,
};

/// The caps are in front of both arms.
final Map<String, Path Function(Pose)> _caps = {
  'fungi': (p) => capForm(p).outline().path,
  'fungi3': (p) => cap3Form(p).outline().path,
  'fungi4': (p) => cap4Form(p).outline().path,
};

final List<String> _cast = [
  for (var stage = 2; stage <= stages; stage++)
    for (final who in species) keyOf(who, stage),
];

final List<String> _all = [for (final who in species) keyOf(who, 1), ..._cast];

Future<Walker> _actor(String who) async =>
    Walker(who, await _heightOf(who), acts: true);

/// The drawn places in film pixels at [t]: the feet and the wrists, or the
/// lowest point of a body with none.
List<Offset> _joints(Walker w, double t) => _jointsOf(w, w.at(t));

List<Offset> _jointsOf(Walker w, (Pose, ({double x, double z})) at) {
  final (p, body) = at;
  final ground = Offset(body.x, body.z * pitch);
  Offset film(Offset q) =>
      (ground + Offset(q.dx / math.sqrt(p.stretch), q.dy * p.stretch - p.up)) *
      w.unit;
  if (w.ball) return [film(Offset.zero)];
  final b = solve(w.k, p);
  return [
    for (final f in feetOf(Offset.zero, p, w.k, b)) film(f.$1),
    for (final v in b.wrist) film(project(v, p.yaw, Offset.zero).$1),
  ];
}

/// The trip to the right with the walk, then the trip back with skips.
Future<Walker> _skipper(String who) async {
  final height = await _heightOf(who);
  final walk = Walker(who, height, trip: true);
  return Walker(who, height, trip: true, skips: true, before: walk);
}

/// The film places of the body and of its top at [t].
(Offset, Offset) _ends(Walker w, double t) => _endsOf(w, w.at(t));

(Offset, Offset) _endsOf(Walker w, (Pose, ({double x, double z})) at) {
  final (p, body) = at;
  final foot = Offset(body.x, body.z * pitch - p.up);
  final tilt = p.topTilt;
  final high = w.high * p.stretch;
  final top = foot + Offset(high * sinD(tilt), -high * cosD(tilt));
  return (foot * w.unit, top * w.unit);
}

/// The share of each foot in [p] that no body and no nearer foot covers.
List<double> _feetSeen(Walker w, Pose p) {
  const parts = 24;
  final body = _bodies[w.who]!(p);
  final feet = feetOf(stand, p, w.k, solve(w.k, p));
  return [
    for (final i in const [0, 1])
      () {
        final (_, depth, path) = feet[i];
        final other = feet[1 - i];
        final box = path.getBounds();
        var all = 0;
        var seen = 0;
        for (var j = 0; j < parts * parts; j++) {
          final q =
              box.topLeft +
              Offset(
                (j % parts + 0.5) / parts * box.width,
                (j ~/ parts + 0.5) / parts * box.height,
              );
          if (!path.contains(q)) continue;
          all++;
          if (body.contains(q)) continue;
          if (other.$2 <= depth || !other.$3.contains(q)) seen++;
        }
        return seen / all;
      }(),
  ];
}

/// The share of the middle line of arm [i] that shows in [p].
double _seen(Walker w, Pose p, int i) {
  const parts = 200;
  final body = _bodies[w.who]!(p);
  final b = solve(w.k, p);
  final cap = _caps[w.who]?.call(p) ?? Path();
  Offset at(V3 v) => project(v, p.yaw, stand).$1;
  final arm = ArmView(
    at(b.shoulder[i]),
    at(b.elbow[i]),
    at(b.wrist[i]),
    w.k.arm,
    0,
  );
  final out = armOut(p, i);
  final from = out > 0 ? arm.partFrom(body, out) : 2;
  var n = 0;
  for (var j = 0; j <= parts; j++) {
    final q = arm.at(j / parts);
    if (!cap.contains(q) && (j / parts >= from || !body.contains(q))) n++;
  }
  return n / (parts + 1);
}

/// The numbers of [p] that a gesture may change.
List<double> _values(Pose p) => [
  p.yaw, p.lean, p.sway, p.roll, p.up, p.stretch, p.flop, p.tip, //
  p.fly,
  p.wing,
  p.blink,
  p.smile,
  p.gaze.dx,
  p.gaze.dy,
  p.faceUp,
  p.glad,
  p.laugh,
  p.wow, p.wink, p.blush, p.nearFrom, p.leaf, p.yawn, p.sparkle, p.grin,
  p.blushR, p.blushL, p.ahead?.out ?? 0, p.ahead?.point ?? 0,
  for (final a in [p.armR, p.armL]) ...[a.swing, a.lift, a.bend],
  for (final l in [p.legR, p.legL]) ...[l.swing, l.knee, l.cross, l.turn],
];

Future<Walker> _still(String who) async =>
    Walker.still(who, await _heightOf(who));

const List<Gesture> _firstReel = [
  Gesture.nod, Gesture.lookAround, Gesture.giggle, Gesture.wink, //
  Gesture.yawn, Gesture.nuzzle, Gesture.cheer,
];
const List<Gesture> _secondReel = [
  Gesture.yawn, Gesture.nod, Gesture.nuzzle, Gesture.lookAround, //
  Gesture.hum, Gesture.proud, Gesture.sparkle, Gesture.rustle,
  Gesture.sporePuff,
];
const double _asleep = 3;
const List<Gesture> _thirdReel = [
  Gesture.fishDart, Gesture.perch, Gesture.kiss, Gesture.hatTip, //
  Gesture.pointWink,
];

/// The third film of [stage]: each gesture and its start in seconds.
List<(Gesture, double)> _reel3(int stage) {
  final reel = <(Gesture, double)>[];
  var t = _gap;
  for (final g in _thirdReel) {
    if (!species.any((kind) => g.fits(kind, stage))) continue;
    reel.add((g, t));
    t += g.seconds + _gap;
  }
  return reel;
}

/// The second film of [stage]: name, start, seconds and the gesture. The sleep
/// has no gesture. All characters have the same times.
List<(String, double, double, Gesture?)> _reel2(int stage) {
  final reel = <(String, double, double, Gesture?)>[];
  var t = _gap;
  void add(String name, double seconds, Gesture? g) {
    reel.add((name, t, seconds, g));
    t += seconds + _gap;
  }

  for (final g in _secondReel) {
    if (species.any((kind) => g.fits(kind, stage))) add(g.name, g.seconds, g);
  }
  add('sleep', sleepSeconds(_asleep), null);
  return reel;
}

/// The gestures of the character at [cast] in [_all].
Iterable<Gesture> _gesturesOf(int cast) =>
    Gesture.values.where((g) => g.fits(species[cast % 3], cast ~/ 3 + 1));

/// The pose of [g], or of the sleep, [since] seconds after its start. A
/// character without the gesture is at rest.
(Pose, ({double x, double z})) _play(
  Walker w,
  int cast,
  Gesture? g,
  double t,
  double since,
) {
  if (g == null) return playSleep(w, t, since, _asleep);
  final fits = g.fits(species[cast % 3], cast ~/ 3 + 1);
  return playGesture(w, g, t, fits ? since / g.seconds : 0);
}

/// The gestures of [stage] in the film order, with the start of each one.
List<(Gesture, double)> _reel(int stage) {
  final reel = <(Gesture, double)>[];
  var t = _gap;
  for (final g in _firstReel.where((g) => g.firstStage <= stage)) {
    reel.add((g, t));
    t += g.seconds + _gap;
  }
  return reel;
}

const double _gap = 0.6;
const Color _grey = Color(0xFF888888);

/// The 2 moments of each gesture that tell the most.
const Map<Gesture, List<double>> _telling = {
  Gesture.nod: [0.25, 0.5],
  Gesture.lookAround: [0.19, 0.5],
  Gesture.giggle: [0.3, 0.7],
  Gesture.wink: [0.3, 0.5],
  Gesture.yawn: [0.15, 0.55],
  Gesture.nuzzle: [0.36, 0.63],
  Gesture.cheer: [0.45, 0.55],
  Gesture.hum: [0.42, 0.58],
  Gesture.proud: [0.1, 0.55],
  Gesture.sparkle: [0.35, 0.6],
  Gesture.rustle: [0.35, 0.6],
  Gesture.sporePuff: [0.15, 0.5],
};
// Shares of the whole sleep of the second film.
const List<double> _tellingSleep = [0.15, 0.6];

Future<void> _write(
  String path,
  void Function(Canvas) draw, {
  double wide = cellWide,
  double high = cellHigh,
}) async {
  final recorder = PictureRecorder();
  draw(Canvas(recorder)..drawColor(const Color(0xFFFFFFFF), BlendMode.src));
  final image = await recorder.endRecording().toImage(
    wide.toInt(),
    high.toInt(),
  );
  final data = await image.toByteData(format: ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
  image.dispose();
}

final Map<String, Walker> _walkers = {};

const List<(Tool, GardenAct)> _jobs = [
  (Tool.can, GardenAct.water),
  (Tool.pouch, GardenAct.plant),
];
const Map<GardenAct, List<double>> _tellingWork = {
  GardenAct.water: [0.3, 0.6],
  GardenAct.plant: [0.3, 0.55],
  GardenAct.admire: [0.3, 0.65],
};

// The water at the end of the way stays in the cell.
const double _gardenScale = 0.84;

/// The way to a bed, room for [act] there, and the way back. Stage 1 hops, and
/// the others walk to the bed and skip back.
Future<Walker> _gardener(String who, GardenAct act) async {
  final height = await _heightOf(who);
  final to = Walker(who, height, trip: true);
  return Walker(
    who,
    height,
    trip: true,
    skips: !to.ball,
    before: to,
    wait: act.seconds + _gap,
  );
}

/// The job of [w] at [t]. At the end it admires the bed.
(Pose, ({double x, double z})) _garden(Walker w, Tool tool, double t) {
  final (_, act) = _jobs.firstWhere((j) => j.$1 == tool);
  final to = w.before!;
  final last = tool == Tool.can ? null : Tool.can;
  return t < w.since
      ? work(to, act, tool, t, (t - to.tripEnd) / act.seconds, last: last)
      : work(
          w,
          GardenAct.admire,
          tool,
          t,
          (t - w.tripEnd) / GardenAct.admire.seconds,
        );
}

/// The seconds of a job. Only the last one ends with a look at the bed.
double _jobSeconds(Walker w, Tool tool) =>
    w.tripEnd + (tool == _jobs.last.$1 ? GardenAct.admire.seconds + _gap : 0);

String _jobName(Walker w, Tool tool, double t) {
  final act = _jobs.firstWhere((j) => j.$1 == tool).$2;
  final to = w.before!;
  final go = w.ball ? 'hop' : 'walk';
  final back = w.ball ? 'hop' : 'skip';
  if (t < to.start) return 'rest, ${tool.name}';
  if (t < to.end) return '$go, ${tool.name}';
  if (t >= to.tripEnd && t < to.tripEnd + act.seconds) return act.name;
  if (t < w.since) return 'rest, ${tool.name}';
  if (t < w.start) return 'change of side';
  if (t < w.end) return '$back, ${tool.name}';
  if (t < w.tripEnd) return 'rest, ${tool.name}';
  return tool == _jobs.last.$1 ? GardenAct.admire.name : '';
}

/// The place of the grip of the tool in film pixels. A tool that changes hands is
/// between them.
Offset _gripOf(Walker w, (Pose, ({double x, double z})) at) {
  final [..., r, l] = _jointsOf(w, at);
  return Offset.lerp(r, l, (at.$1.held!.hand + 1) / 2)!;
}

/// The film pixels that the tool of [at] changes, in a grid of [_grid] pixels.
Future<List<Offset>> _toolPixels(
  Walker w,
  (Pose, ({double x, double z})) at,
  Pose rest,
) async {
  final (p, body) = at;
  Future<ByteData> shot(Pose p) async {
    final recorder = PictureRecorder();
    w.paintPose(Canvas(recorder), p, body);
    final image = await recorder.endRecording().toImage(
      cellWide.toInt(),
      cellHigh.toInt(),
    );
    final data = await image.toByteData();
    image.dispose();
    return data!;
  }

  final held = await shot(p);
  final free = await shot(_noTool(rest, p));
  return [
    for (var y = 0; y < cellHigh; y += _grid)
      for (var x = 0; x < cellWide; x += _grid)
        if ((y * cellWide.toInt() + x) * 4 case final i
            when held.getUint32(i) != free.getUint32(i))
          Offset(x * 1.0, y * 1.0),
  ];
}

const int _grid = 2;

/// [p] with free hands over [rest], a pose with no tool at the same time.
Pose _noTool(Pose rest, Pose p) => rest
    .blend(p, 1)
    .copy(
      blink: p.blink,
      smile: p.smile,
      gaze: p.gaze,
      nearFrom: p.nearFrom,
      groundYaw: p.groundYaw,
    );

/// The walkers of the three changes of one character, one after the other, with
/// the film time when each change and its rest end. All characters wait for the
/// slowest one.
const double _changeRest = 1;

Future<List<({Walker old, Walker now, double from, double to})>> _changes(
  String kind,
) async {
  final all = [
    for (final who in species)
      [
        for (var n = 1; n <= stages; n++)
          (keyOf(who, n), await _heightOf(keyOf(who, n))),
      ],
  ];
  final row = species.indexOf(kind);
  var from = _changeRest;
  return [
    for (var n = 1; n < stages; n++)
      () {
        Walker to(int i) => evolving(all[i][n].$1, all[i][n].$2, from);
        final end = [
          for (var i = 0; i < species.length; i++) evolvedAt(to(i)),
        ].reduce(math.max);
        final (who, high) = all[row][n - 1];
        final change = (
          old: Walker.still(who, high),
          now: to(row),
          from: from,
          to: end + _changeRest,
        );
        from = change.to;
        return change;
      }(),
  ];
}

/// The largest steps in one frame of a routine: film pixels, the face, and the
/// degrees of the top away from its rest.
typedef _Steps = ({double px, double face, double top, double slide});

_Steps _stepsOf(
  Walker w,
  (Pose, ({double x, double z})) Function(double t) at,
  double from,
  double to,
) {
  var px = 0.0;
  var face = 0.0;
  var top = 0.0;
  var slide = 0.0;
  final calm = Walker.still(w.who, w.high * w.unit / w.scale);
  final rest = _jointsOf(w, at(from));
  for (var t = from; t + 1 / fps <= to; t += 1 / fps) {
    final a = at(t);
    final b = at(t + 1 / fps);
    final (p, q) = (a.$1, b.$1);
    final (low, high) = _endsOf(w, a);
    final (low2, high2) = _endsOf(w, b);
    final now = _jointsOf(w, a);
    final then = _jointsOf(w, b);
    for (final (x, y) in [
      (low, low2),
      (high, high2),
      for (var i = 0; i < now.length; i++) (now[i], then[i]),
    ]) {
      px = math.max(px, (x - y).distance);
    }
    for (final (x, y) in [
      (p.smile, q.smile), (p.wow, q.wow), (p.blink, q.blink), //
      (p.gaze.dx, q.gaze.dx), (p.gaze.dy, q.gaze.dy),
    ]) {
      face = math.max(face, (x - y).abs());
    }
    top = math.max(top, (p.topTilt - calm.at(t).$1.topTilt).abs());
    if (w.ball) continue;
    for (final i in const [0, 1]) {
      slide = math.max(slide, (now[i] - rest[i]).dx.abs());
    }
  }
  return (px: px, face: face, top: top, slide: slide);
}

void _expectSoft(String who, _Steps s, Walker w, {double top = 7}) {
  // ignore: avoid_print
  print(
    '$who: ${s.px.toStringAsFixed(1)} px and face '
    '${s.face.toStringAsFixed(2)} a frame, top ${s.top.toStringAsFixed(1)} '
    'degrees, foot ${s.slide.toStringAsFixed(2)} px',
  );
  expect(s.px, lessThan(14), reason: who);
  expect(s.face, lessThan(0.65), reason: who);
  expect(s.slide, lessThan(0.5), reason: who);
  if (w.heavyTop < 1) expect(s.top, lessThan(top), reason: who);
}

/// The places of the companions of [p] from the ground point.
List<Offset> _friendsOf(Walker w, Pose p) {
  if (p.free case final ways?) return [for (final f in ways) f.on(p.yaw)];
  if (w.who == 'seed4') {
    final form = seed4Form(p);
    return [bird4(form, p, canopy4Path(form, p))];
  }
  return [
    for (final (i, at) in (shoals[w.who] ?? const <Offset>[]).indexed)
      stand + at + p.drift![i].by,
  ];
}

/// The pointer of the film: a figure of eight in [_pointerLong] seconds.
const double _pointerLong = 8;

Offset _pointer(double t) {
  final a = t / _pointerLong * 2 * math.pi;
  return Offset(320 + 265 * math.sin(a), 235 + 165 * math.sin(2 * a));
}

/// The look at [t] of an eye that follows [_pointer] from the first frame.
Look _lookAt(Walker w, double t) {
  var look = noLook;
  for (var f = 1; f <= (t * fps).round(); f++) {
    look = chase(look, lookTo(w, _pointer(f / fps)), 1 / fps);
  }
  return look;
}

void _dot(Canvas c, Offset at) =>
    c.drawCircle(at, 6, Paint()..color = const Color(0xFF9A9A9A));

/// [columns] cells for each of [rows], in the middle part of a film cell.
Future<void> _board(
  String file,
  List<List<(String, void Function(Canvas))>> rows, {
  double wide = 420,
}) => _write(
  '$_out/$file',
  wide: rows.first.length * wide,
  high: rows.length * cellHigh,
  (c) {
    for (final (j, row) in rows.indexed) {
      for (final (i, (name, draw)) in row.indexed) {
        c
          ..save()
          ..translate(i * wide, j * cellHigh)
          ..clipRect(Rect.fromLTWH(0, 0, wide, cellHigh))
          ..drawParagraph(
            label(name, color: _grey, size: 16),
            const Offset(6, 6),
          )
          ..translate((wide - cellWide) / 2, 0);
        draw(c);
        c.restore();
      }
    }
  },
);

void main() {
  test('the support foot does not slide', () async {
    for (final who in _cast) {
      final height = await _heightOf(who);
      for (final front in const [false, true]) {
        final w = Walker(who, height, front: front);
        var worst = 0.0;
        for (var n = 1; n < steps - 1; n++) {
          final spots = [
            for (var i = 1; i < 10; i++)
              if (w.at(restSeconds + (n + i / 10) / w.gait.cadence) case (
                final p,
                final body,
              ))
                (body.x +
                        project(
                              solve(w.k, p).ankle[w.support(n)],
                              p.yaw,
                              Offset.zero,
                            ).$1.dx /
                            (front ? 1 : math.sqrt(p.stretch))) *
                    w.unit,
          ]..sort();
          worst = worst > spots.last - spots.first
              ? worst
              : spots.last - spots.first;
        }
        // ignore: avoid_print
        print(
          '$who height $height stride ${(w.stride * w.unit).toStringAsFixed(1)}'
          ' px along the path, slide ${worst.toStringAsFixed(2)} px',
        );
        expect(worst, lessThan(0.5));
      }
    }
  });

  test('the drawn support foot does not slide or pivot', () async {
    final bad = <String>[];
    for (final who in _cast) {
      final w = Walker(who, await _heightOf(who));
      var slide = 0.0;
      var pivot = 0.0;
      for (var n = 0; n < steps; n++) {
        final i = w.support(n);
        final spots = <(Offset, double)>[];
        for (var s = 0.02; s < 1; s += 0.06) {
          final (p, body) = w.at(restSeconds + (n + s) / w.gait.cadence);
          final foot = feetOf(Offset.zero, p, w.k, solve(w.k, p))[i].$1;
          final leg = i == 0 ? p.legR : p.legL;
          final x = body.x + foot.dx / math.sqrt(p.stretch);
          final y = body.z * pitch + foot.dy * p.stretch;
          spots.add((Offset(x, y) * w.unit, p.yaw + leg.turn));
        }
        for (final (at, yaw) in spots) {
          slide = math.max(slide, (at - spots.first.$1).distance);
          pivot = math.max(pivot, (yaw - spots.first.$2).abs());
        }
      }
      // ignore: avoid_print
      print(
        'support $who: slide ${slide.toStringAsFixed(2)} px, '
        'pivot ${pivot.toStringAsFixed(1)} degrees',
      );
      if (slide >= 0.75 || pivot >= 0.5) bad.add(who);
    }
    expect(bad, isEmpty);
  });

  test('the feet do not overlap at a contact', () async {
    final bad = <String>[];
    for (final who in _cast) {
      final w = Walker(who, await _heightOf(who));
      final gaps = <int>[];
      var least = double.infinity;
      var worst = 0.0;
      var at = 0.0;
      var where = 0.0;
      for (var j = 0; j <= steps * 20; j++) {
        final u = j / 20;
        final p = w.at(restSeconds + u / w.gait.cadence).$1;
        final feet = [
          for (final f in feetOf(stand, p, w.k, solve(w.k, p))) f.$3,
        ];
        final [a, b] = [for (final f in feet) f.getBounds()];
        final gap = math.max(a.left - b.right, b.left - a.right) * w.unit;
        if (j % 20 == 0) gaps.add(gap.round());
        if (j % 20 == 0 && gap < least) (least, at) = (gap, u);
        if (gap > 0) continue;
        final body = _bodies[who]!(p);
        // The rows and columns of the picture where both feet show.
        final both = a.intersect(b);
        var rows = 0;
        for (var y = both.top; y < both.bottom; y += 1 / w.unit) {
          for (var x = both.left; x < both.right; x += 1 / w.unit) {
            final q = Offset(x, y);
            if (body.contains(q)) continue;
            if (!feet.every((f) => f.contains(q))) continue;
            rows++;
            break;
          }
        }
        if (rows > worst) (worst, where) = (rows * 1.0, u);
      }
      String yaw(double u) =>
          w.at(restSeconds + u / w.gait.cadence).$1.yaw.toStringAsFixed(0);
      // ignore: avoid_print
      print(
        'feet $who: least gap at a contact ${least.toStringAsFixed(1)} px '
        '(step $at, yaw ${yaw(at)}), deepest overlap in view '
        '$worst px (step $where, yaw ${yaw(where)}), contacts $gaps',
      );
      if (least <= 0) bad.add(who);
    }
    expect(bad, isEmpty);
  });

  test('both feet show in the walk view', () async {
    final bad = <String>[];
    for (final who in _cast) {
      final w = Walker(who, await _heightOf(who));
      // Two steps on the way out and two on the way back.
      final seen = [
        for (final from in const [3, 10])
          for (var j = 0; j < 40; j++)
            _feetSeen(
              w,
              w.at(restSeconds + (from + j / 20) / w.gait.cadence).$1,
            ),
      ];
      final shares = [
        for (final i in const [0, 1])
          seen.where((s) => s[i] >= _shows).length / seen.length,
      ];
      final both = seen.where((s) => s.every((v) => v >= _shows)).length;
      // ignore: avoid_print
      print(
        'view $who: right foot ${shares[0].toStringAsFixed(2)}, left foot '
        '${shares[1].toStringAsFixed(2)}, both '
        '${(both / seen.length).toStringAsFixed(2)} of the time',
      );
      if (shares.any((s) => s < 0.85)) bad.add(who);
    }
    expect(bad, isEmpty);
  });

  test('both feet show in the skip', () async {
    for (final who in _cast) {
      final w = await _skipper(who);
      // The cycle in the full side view.
      final seen = [
        for (var u = 1.5; u < 3.5; u += 0.05)
          _feetSeen(w, w.at(w.start + u / w.cadence).$1),
      ];
      double share(bool Function(List<double>) test) =>
          seen.where(test).length / seen.length;
      final right = share((s) => s[0] >= _shows);
      final left = share((s) => s[1] >= _shows);
      final both = share((s) => s.every((v) => v >= _shows));
      // ignore: avoid_print
      print(
        'skip view $who: right foot ${right.toStringAsFixed(2)}, left foot '
        '${left.toStringAsFixed(2)}, both ${both.toStringAsFixed(2)}',
      );
      expect(both, greaterThan(0.8), reason: who);
    }
  });

  test('a foot on the ground does not slide in the skip', () async {
    for (final who in _cast) {
      final w = await _skipper(who);
      var slide = 0.0;
      for (var n = 0; n < tripSkips; n++) {
        for (final (from, to) in const [(0.01, skipUp), (skipDown, 0.99)]) {
          final spots = [
            for (var s = from; s <= to; s += 0.02)
              _joints(w, w.start + (n + s) / w.cadence)[w.support(n)],
          ];
          for (final q in spots) {
            slide = math.max(slide, (q - spots.first).distance);
          }
        }
      }
      // ignore: avoid_print
      print('skip slide $who: ${slide.toStringAsFixed(2)} px');
      expect(slide, lessThan(0.75), reason: who);
    }
  });

  test('the skip has no jerk', () async {
    for (final who in _cast) {
      final w = await _skipper(who);
      double fastest(double from, double to, Offset Function(double) at) => [
        for (var f = (from * fps).ceil(); f < to * fps; f++)
          (at((f + 1) / fps) - at(f / fps)).distance,
      ].reduce(math.max);
      final steps = [
        for (final at in [
          (double t) => _ends(w, t).$1,
          (double t) => _ends(w, t).$2,
          for (var i = 0; i < (w.at(0).$1.drift?.length ?? 0); i++)
            (double t) {
              final (p, body) = w.at(t);
              final by = p.drift![i].by;
              return Offset(body.x + by.dx, body.z * pitch + by.dy) * w.unit;
            },
        ]) ...[fastest(0, w.since, at), fastest(w.since, w.tripEnd, at)],
      ];
      // ignore: avoid_print
      print(
        'skip step $who, walk and skip: body, top, companions '
        '${[for (final s in steps) s.toStringAsFixed(1)]} px a frame',
      );
      final [_, body, _, top, ...] = steps;
      expect(body, lessThan(20), reason: who);
      expect(top, lessThan(27), reason: who);
    }
  });

  test('the skip rests as the walk does', () async {
    for (final who in _cast) {
      final w = await _skipper(who);
      final walk = w.before!;
      final (p, at) = w.at(w.end + 0.6);
      final (q, stop) = walk.at(walk.end + 0.6);
      // The breath is not at the same place, so its parts may differ.
      expect(p.yaw, closeTo(q.yaw, 0.01), reason: who);
      expect(p.lean, closeTo(q.lean, 0.01), reason: who);
      expect(p.sway, closeTo(q.sway, 0.01), reason: who);
      expect(p.up, closeTo(q.up, 0.01), reason: who);
      expect(p.smile, closeTo(q.smile, 0.01), reason: who);
      expect(p.stretch, closeTo(q.stretch, 0.04), reason: who);
      for (final (a, b) in [(p.legR, q.legR), (p.legL, q.legL)]) {
        expect(a.swing, closeTo(b.swing, 1), reason: who);
        expect(a.knee, closeTo(b.knee, 4), reason: who);
        expect(a.turn, closeTo(b.turn, 0.01), reason: who);
      }
      expect(at.x, closeTo(-stop.x, 0.1), reason: who);
      // The second trip starts where the first one stops.
      final (last, now) = (w.at(w.since - 0.0001), w.at(w.since));
      expect(now.$2.x, closeTo(last.$2.x, 0.01), reason: who);
      expect(now.$2.z, closeTo(last.$2.z, 0.01), reason: who);
      expect(now.$1.yaw, closeTo(last.$1.yaw, 0.01), reason: who);
    }
  });

  test('the bird never faces the viewer', () async {
    final w = Walker('seed4', await _heightOf('seed4'));
    for (var f = 0; f < filmFrames; f++) {
      final turn = w.at(f / fps).$1.drift!.first.turn;
      expect(cosD(turn).abs(), greaterThan(0.75), reason: 'frame $f');
    }
  });

  test('the front walk goes as far as the three-quarter walk', () async {
    for (final who in _cast) {
      final w = Walker(who, await _heightOf(who), front: true);
      final xs = [
        for (var f = 0; f < filmFrames; f++) w.at(f / fps).$2.x * w.unit,
      ];
      final far = xs.reduce(math.max) - xs.first;
      expect(far, closeTo(w.way, 5), reason: who);
    }
  });

  test('the near arm changes its order with no jump', () async {
    const step = 0.5;
    const middle = steps / 2;
    for (final who in _cast) {
      final w = Walker(who, await _heightOf(who));
      // The parts of the walk where the yaw of an arm goes through the change.
      for (final (name, i, from, to) in const [
        ('start', 0, 0.6, 1.9),
        ('in', 0, middle - 1.7, middle),
        ('out', 1, middle, middle + 1.7),
        ('end', 1, steps - 1.8, steps - 0.0),
      ]) {
        var least = 1.0;
        var jump = 0.0;
        var yaws = 0;
        double? yaw;
        double? last;
        var then = from;
        for (var u = from; u <= to; u += 0.001) {
          final p = w.at(restSeconds + u / w.gait.cadence).$1;
          final turned = yaw == null || (p.yaw - yaw).abs() >= step;
          if (!turned && u - then < 0.02) continue;
          final seen = _seen(w, p, i);
          least = math.min(least, seen);
          if (last != null) jump = math.max(jump, (seen - last).abs());
          (yaw, last, then, yaws) = (p.yaw, seen, u, yaws + 1);
        }
        // ignore: avoid_print
        print(
          'arm $who $name: $yaws yaws, least ${least.toStringAsFixed(2)}, '
          'jump ${jump.toStringAsFixed(2)}',
        );
        expect(least, greaterThan(0.2), reason: '$who $name');
        expect(jump, lessThan(0.05), reason: '$who $name');
      }
    }
  });

  test('planted feet stay in the jump and the dance', () async {
    for (final who in _cast) {
      final w = await _actor(who);
      double slide(int i, double from, double to) {
        final spots = [for (var t = from; t <= to; t += 0.01) _joints(w, t)[i]];
        return [
          for (final q in spots) (q - spots.first).distance,
        ].reduce(math.max);
      }

      var jump = 0.0;
      var dance = 0.0;
      for (final i in const [0, 1]) {
        jump = [
          jump,
          slide(i, w.jumpAt, w.takeoff - 0.001),
          slide(i, w.landing + 0.001, w.danceAt),
        ].reduce(math.max);
      }
      // The body goes to the left foot (1) on each even beat.
      for (var beat = 0; beat < danceBeats; beat++) {
        final from = w.danceAt + beat * w.gait.beat;
        final i = beat.isEven ? 1 : 0;
        dance = math.max(dance, slide(i, from, from + w.gait.beat - 0.001));
      }
      // ignore: avoid_print
      print(
        'planted $who: jump ${jump.toStringAsFixed(2)} px, '
        'dance ${dance.toStringAsFixed(2)} px',
      );
      expect(jump, lessThan(0.75), reason: who);
      expect(dance, lessThan(0.75), reason: who);
    }
  });

  test('stage 1 stays in its place on the ground', () async {
    for (final who in _all.take(species.length)) {
      final w = await _actor(who);
      final hop = 1 / w.gait.cadence;
      for (var n = 0; n < hops - 1; n++) {
        final from = w.start + n * hop + hopAir;
        final at = w.at(from).$2;
        for (var t = from; t < w.start + (n + 1) * hop - 0.001; t += 0.01) {
          final (p, body) = w.at(t);
          expect(p.up, closeTo(0, 0.01), reason: '$who $n');
          expect(body.x, closeTo(at.x, 0.01), reason: '$who $n');
          expect(body.z, closeTo(at.z, 0.01), reason: '$who $n');
        }
      }
    }
  });

  test('the squash keeps the volume', () async {
    for (final who in _all) {
      final w = await _actor(who);
      var low = 1.0;
      var tall = 1.0;
      for (var f = 0; f < w.frames; f++) {
        final p = w.at(f / fps).$1;
        final canvas = Canvas(PictureRecorder());
        beginBody(canvas, 1, const Color(0xFF000000), p);
        final m = canvas.getTransform();
        expect(m[0] * m[0] * m[5], closeTo(1, 0.001), reason: '$who $f');
        low = math.min(low, p.stretch);
        tall = math.max(tall, p.stretch);
      }
      // ignore: avoid_print
      print(
        'stretch $who: ${low.toStringAsFixed(3)} to ${tall.toStringAsFixed(3)}',
      );
      expect(low, greaterThan(0.82), reason: who);
      expect(tall, lessThan(1.12), reason: who);
    }
  });

  test('the actions join with no cut', () async {
    const fine = 40;
    for (final who in _all) {
      final w = await _actor(who);
      double move(double t, double step) {
        final a = _joints(w, t);
        final b = _joints(w, t + step);
        return [
          for (var i = 0; i < a.length; i++) (a[i] - b[i]).distance,
        ].reduce(math.max);
      }

      // The walk and its wave have their own tests.
      var cut = 0.0;
      var cutAt = 0.0;
      for (var j = (w.waveEnd * fps * fine).ceil(); j < w.frames * fine; j++) {
        final m = move(j / fps / fine, 1 / fps / fine);
        if (m > cut) (cut, cutAt) = (m, j / fine);
      }
      final joins = [
        for (final t in [w.waveEnd, w.jumpAt, w.danceAt, w.danceEnd])
          [
            for (var f = t == w.waveEnd ? 0 : -3; f < 3; f++)
              move(t + f / fps, 1 / fps),
          ].reduce(math.max),
      ];
      // ignore: avoid_print
      print(
        'join $who: ${[for (final j in joins) j.toStringAsFixed(1)]} px a '
        'frame, worst fine step '
        '${cut.toStringAsFixed(2)} px at frame ${cutAt.toStringAsFixed(1)}',
      );
      expect(joins.reduce(math.max), lessThan(14), reason: who);
      expect(cut, lessThan(1.5), reason: who);
    }
  });

  test('the dance ends where it starts', () async {
    for (final who in _all) {
      final w = await _actor(who);
      final a = _joints(w, w.danceAt);
      final b = _joints(w, w.danceEnd);
      // The breath goes on, so the wrists are not at one place.
      for (var i = 0; i < a.length; i++) {
        expect((a[i] - b[i]).distance, lessThan(i < 2 ? 0.5 : 5), reason: who);
      }
      final p = w.at(w.danceAt).$1;
      final q = w.at(w.danceEnd).$1;
      expect(q.yaw, closeTo(p.yaw, 0.01), reason: who);
      expect(q.roll, closeTo(p.roll, 0.01), reason: who);
      expect(q.smile, closeTo(p.smile, 0.01), reason: who);
      expect(q.yaw, closeTo(w.at(0).$1.yaw, 0.01), reason: who);
    }
  });

  test('ground parts sink before the first move and grow at the end', () async {
    for (final who in const ['coral4', 'fungi4']) {
      final w = await _actor(who);
      final all = [for (var f = 0; f < w.frames; f++) w.at(f / fps)];
      for (final (p, _) in [all.first, all.last]) {
        expect(p.ground, everyElement(1), reason: who);
        expect(p.ground, hasLength(w.parts), reason: who);
      }
      for (var f = 1; f < all.length; f++) {
        final (p, body) = all[f];
        final (before, from) = all[f - 1];
        final why = '$who frame $f';
        for (var i = 0; i < w.parts; i++) {
          final step = (p.grown(i) - before.grown(i)).abs();
          expect(step, lessThan(0.28), reason: why);
        }
        final still =
            p.up.abs() < 0.001 &&
            (p.yaw - before.yaw).abs() < 0.001 &&
            (body.x - from.x).abs() < 0.001 &&
            (body.z - from.z).abs() < 0.001;
        if (still) continue;
        expect(p.ground, everyElement(0), reason: why);
        expect(before.ground, everyElement(0), reason: why);
      }
    }
  });

  test('the last frame of stage 4 draws the mascot of the first', () async {
    for (final who in species) {
      final w = await _actor(keyOf(who, 4));
      Future<List<int>> shot(int f) async {
        final recorder = PictureRecorder();
        sheets[w.who]!.draw(Canvas(recorder), w.at(f / fps).$1);
        final image = await recorder.endRecording().toImage(_cell, _cell);
        return (await image.toByteData())!.buffer.asUint8List();
      }

      expect(await shot(w.frames - 1), await shot(0), reason: who);
    }
  });

  test('strip of the ground parts', () async {
    const cell = 600;
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder)
      ..drawColor(const Color(0xFFFFFFFF), BlendMode.src);
    for (final (row, who) in const ['coral4', 'fungi4'].indexed) {
      final w = await _actor(who);
      final grow = (w.growAt * fps).ceil();
      for (final (half, frames) in [
        const [0, 15, 17, 19, 21, 24],
        [
          for (final f in const [2, 8, 13, 18, 23, 33]) grow + f,
        ],
      ].indexed) {
        for (final (i, f) in frames.indexed) {
          canvas
            ..save()
            ..translate(cell * i * 1.0, cell * (row * 2 + half) * 1.0)
            ..scale(cell / _cell);
          sheets[who]!.draw(canvas, w.at(f / fps).$1);
          canvas.restore();
        }
      }
    }
    final image = await recorder.endRecording().toImage(cell * 6, cell * 4);
    final data = await image.toByteData(format: ImageByteFormat.png);
    File('$_out/ground_sink.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  }, skip: _out.isEmpty);

  test('no turn is faster than the turn of the walk', () async {
    for (final who in _all) {
      final w = await _actor(who);
      double fastest(double from, double to) => [
        for (var t = from; t < to; t += 0.01)
          (w.at(t + 0.01).$1.yaw - w.at(t).$1.yaw).abs(),
      ].reduce(math.max);
      final walk = fastest(0, w.gait.waveAt);
      expect(fastest(w.gait.waveAt, w.danceEnd), lessThan(walk), reason: who);
    }
  });

  test('a gesture starts and ends in the rest pose', () async {
    for (final who in _all) {
      final w = await _still(who);
      for (final g in Gesture.values) {
        for (final (at, near) in const [(0.0, 1e-6), (1.0, 1 - 1e-6)]) {
          final (rest, _) = w.at(2);
          expect(_values(g.move(rest, at)), _values(rest), reason: g.name);
          expect(_values(playGesture(w, g, 2, at).$1), _values(rest));
          // The layer adds no step of its own.
          final (p, body) = playGesture(w, g, 2, near);
          for (final (i, v) in _values(p).indexed) {
            final why = '$who ${g.name} value $i';
            expect(v, closeTo(_values(rest)[i], 0.01), reason: why);
          }
          expect(body.x, closeTo(0, 0.01), reason: who);
        }
      }
    }
  });

  test('a character at rest only breathes and blinks', () async {
    for (final who in _all) {
      final w = await _still(who);
      final walk = Walker(who, await _heightOf(who), trip: true);
      expect(_values(w.at(0).$1), _values(walk.at(0).$1), reason: who);
      for (var t = 0.0; t < 25; t += 0.1) {
        final p = w.at(t).$1;
        expect(p.yaw, w.at(0).$1.yaw, reason: who);
        expect([p.up, p.fly], everyElement(0), reason: who);
        expect(p.ground, everyElement(1), reason: who);
      }
    }
  });

  test('a gesture has no jerk and keeps its feet', () async {
    for (final (n, who) in _all.indexed) {
      final w = await _still(who);
      for (final g in _gesturesOf(n)) {
        (Pose, ({double x, double z})) at(double t) =>
            playGesture(w, g, t, t / g.seconds);
        List<Offset> places(double t) {
          final (low, top) = _endsOf(w, at(t));
          return [..._jointsOf(w, at(t)), low, top];
        }

        final rest = _jointsOf(w, at(0));
        var step = 0.0;
        var face = 0.0;
        var slide = 0.0;
        var swing = 0.0;
        for (var f = 0; f < g.seconds * fps; f++) {
          final a = places(f / fps);
          final b = places((f + 1) / fps);
          for (var i = 0; i < a.length; i++) {
            step = math.max(step, (a[i] - b[i]).distance);
          }
          final p = at(f / fps).$1;
          final q = at((f + 1) / fps).$1;
          for (final (x, y) in [
            (p.smile, q.smile),
            (p.glad, q.glad),
            (p.wow, q.wow),
            (p.wink, q.wink),
            (p.yawn, q.yawn),
            (p.sparkle, q.sparkle),
            (p.blink, q.blink),
            (math.min(p.laugh, 0.5), math.min(q.laugh, 0.5)),
          ]) {
            face = math.max(face, (x - y).abs());
          }
          swing = math.max(swing, (p.topTilt - w.at(f / fps).$1.topTilt).abs());
          if (w.ball) continue;
          for (final i in const [0, 1]) {
            final by = a[i] - rest[i];
            slide = math.max(slide, by.dx.abs());
            if (g != Gesture.cheer) slide = math.max(slide, by.dy.abs());
          }
        }
        // ignore: avoid_print
        print(
          'gesture $who ${g.name}: ${step.toStringAsFixed(1)} px and face '
          '${face.toStringAsFixed(2)} a frame, foot ${slide.toStringAsFixed(2)}'
          ' px, top ${swing.toStringAsFixed(1)} degrees',
        );
        expect(step, lessThan(14), reason: '$who ${g.name}');
        expect(face, lessThan(0.65), reason: '$who ${g.name}');
        expect(slide, lessThan(0.5), reason: '$who ${g.name}');
        final most = g == Gesture.nod ? 9 : 7;
        if (w.heavyTop < 1) {
          expect(swing, lessThan(most), reason: '$who ${g.name}');
        }
      }
    }
  });

  test('a rest blink does not hide a look', () async {
    for (final who in _all) {
      final w = await _still(who);
      var shut = 1.0;
      while (w.at(shut).$1.blink < 1) {
        shut += 0.01;
      }
      for (final g in const [Gesture.lookAround, Gesture.nod]) {
        final end = g.seconds;
        for (final at in const [0.25, 0.5, 0.75]) {
          for (final off in const [-0.05, 0.0, 0.05]) {
            final t = shut + off;
            final p = playGesture(w, g, t, at + off / end).$1;
            for (final side in const [-1.0, 1.0]) {
              expect(p.eyeOf(side), closeTo(1, 0.01), reason: '$who ${g.name}');
            }
          }
        }
        // The gesture starts in the blink: the lids open and do not jump.
        double blink(double since) =>
            playGesture(w, g, shut + since, since / end).$1.blink;
        expect(blink(0), 1, reason: who);
        for (var s = -0.1; s < 0.5; s += 0.001) {
          expect((blink(s + 0.001) - blink(s)).abs(), lessThan(0.02));
        }
      }
    }
  });

  test('the laughing eyes come and go in 2 frames', () async {
    final w = await _still('seed');
    const g = Gesture.giggle;
    var cross = 0.0;
    for (var t = 0.0; t < g.seconds; t += 0.001) {
      final laugh = playGesture(w, g, t, t / g.seconds).$1.laugh;
      if (laugh > 0.51 && laugh < 0.99) cross += 0.001;
    }
    expect(cross / 2, lessThan(2 / fps));
  });

  test('a gesture changes the picture and leaves the companions', () async {
    for (final (n, who) in _all.indexed) {
      final w = await _still(who);
      Future<List<int>> shot(Pose p) async {
        final recorder = PictureRecorder();
        sheets[who]!.draw(Canvas(recorder), p);
        final image = await recorder.endRecording().toImage(_cell, _cell);
        return (await image.toByteData())!.buffer.asUint8List();
      }

      for (final g in _gesturesOf(n)) {
        // The middle of the nod is between its 2 dips.
        final at = g == Gesture.nod ? 0.25 : 0.5;
        final rest = w.at(2).$1;
        final p = playGesture(w, g, 2, at).$1;
        final a = await shot(rest);
        final b = await shot(p);
        var changed = 0;
        for (var i = 0; i < a.length; i += 4) {
          if (a[i] != b[i] || a[i + 1] != b[i + 1]) changed++;
        }
        expect(changed, greaterThan(300), reason: '$who ${g.name}');
        expect(p.drift, rest.drift, reason: '$who ${g.name}');
        expect(p.ground, rest.ground, reason: '$who ${g.name}');
        expect(p.groundYaw, rest.yaw, reason: '$who ${g.name}');
        expect([p.fly, p.wing, p.up], [rest.fly, rest.wing, rest.up]);
      }
    }
  });

  test('a gesture keeps its first stage', () {
    List<Gesture> of(int stage) => [
      for (final g in Gesture.values)
        if (species.every((kind) => g.fits(kind, stage))) g,
    ];
    expect(of(1), isNot(contains(Gesture.giggle)));
    expect(of(2), contains(Gesture.giggle));
    expect(of(2), isNot(contains(Gesture.wink)));
    final shared = Gesture.values.where((g) => g.kind == null);
    expect(of(3), shared);
    expect(of(4), shared);
  });

  test('a gesture of one character keeps to it', () {
    for (var stage = 1; stage <= stages; stage++) {
      List<String> who(Gesture g) => [
        for (final kind in species)
          if (g.fits(kind, stage)) kind,
      ];
      expect(who(Gesture.rustle), ['seed']);
      expect(who(Gesture.sporePuff), stage < 2 ? isEmpty : ['fungi']);
      expect(who(Gesture.hum), stage < 2 ? isEmpty : species);
      expect(who(Gesture.proud), species);
      expect(who(Gesture.sparkle), species);
      expect(who(Gesture.fishDart), stage < 3 ? isEmpty : ['coral']);
      expect(who(Gesture.kiss), stage < 3 ? isEmpty : ['coral']);
      expect(who(Gesture.perch), stage < 4 ? isEmpty : ['seed']);
      expect(who(Gesture.hatTip), stage < 2 ? isEmpty : ['fungi']);
      expect(who(Gesture.pointWink), stage < 3 ? isEmpty : species);
    }
  });

  test(
    'a companion leaves its place, swims or flies, and comes back',
    () async {
      for (final (who, g) in const [
        ('coral3', Gesture.fishDart),
        ('coral4', Gesture.fishDart),
        ('coral3', Gesture.kiss),
        ('coral4', Gesture.kiss),
        ('seed4', Gesture.perch),
        ('seed4', Gesture.rustle),
      ]) {
        final w = await _still(who);
        final bird = who == 'seed4';
        Pose at(double t) => playGesture(w, g, t, t / g.seconds).$1;
        List<Offset> homes(Pose p) => [
          if (bird)
            bird4(seed4Form(p), p, canopy4Path(seed4Form(p), p))
          else
            for (final (i, q) in shoals[who]!.indexed)
              stand + q + p.drift![i].by,
        ];
        expect([at(0).free, at(g.seconds).free], [null, null], reason: who);
        for (final t in [1e-6, g.seconds - 1e-6]) {
          final p = at(t);
          for (final (i, f) in p.free!.indexed) {
            final off = (f.on(p.yaw) - homes(p)[i]).distance;
            expect(off, lessThan(0.05), reason: '$who ${g.name}');
            expect(cosD(f.turn), closeTo(1, 1e-3), reason: '$who ${g.name}');
          }
        }
        var step = 0.0;
        var far = 0.0;
        var swaps = 0;
        for (var n = 1; n < g.seconds * fps - 1; n++) {
          final p = at(n / fps);
          final q = at((n + 1) / fps);
          for (final (i, f) in p.free!.indexed) {
            final next = q.free![i];
            final a = f.on(p.yaw);
            final b = next.on(q.yaw);
            step = math.max(step, (a - b).distance * w.scale);
            far = math.max(far, (a - homes(p)[i]).distance);
            if (bird) expect(cosD(f.turn).abs(), greaterThan(0.76));
            if (f.before(p.yaw) == next.before(q.yaw)) continue;
            swaps++;
            // It is clear of the body and the top when it changes its order.
            final s = bird ? canopy4Path(seed4Form(p), p) : _bodies[who]!(p);
            for (var d = 0.0; d < 360; d += 15) {
              final edge = a + Offset(16 * cosD(d), (bird ? 0 : 7) * sinD(d));
              expect(s.contains(edge), false, reason: '$who ${g.name} $n');
            }
            if (!bird) expect((a.dx - stand.dx).abs(), greaterThan(60));
          }
        }
        // ignore: avoid_print
        print(
          'companion $who ${g.name}: ${step.toStringAsFixed(1)} px a frame, '
          '${far.toStringAsFixed(0)} units away',
        );
        // A dart is one turn round the crown.
        final each = g == Gesture.fishDart ? 1 : 2;
        expect(swaps, each * homes(at(1)).length, reason: '$who ${g.name}');
        expect(step, lessThan(26), reason: '$who ${g.name}');
        expect(far, greaterThan(50), reason: '$who ${g.name}');
      }
    },
  );

  test('a kiss reddens only the cheek that gets it', () async {
    final w = await _still('coral3');
    final one = playGesture(w, Gesture.kiss, 2.4, 0.6).$1;
    expect([one.blushR > 0.9, one.blushL], [true, 0]);
    final two = playGesture(await _still('coral4'), Gesture.kiss, 2.4, 0.6).$1;
    expect([two.blushR > 0.9, two.blushL > 0.9], [true, true]);
  });

  test('a hat tip shows no gills', () async {
    for (final (who, cap) in [('fungi3', cap3Form), ('fungi4', cap4Form)]) {
      final w = await _still(who);
      for (var i = 0; i <= 60; i++) {
        final p = playGesture(w, Gesture.hatTip, 0, i / 60).$1;
        expect(gillPath(cap(p)).getBounds().isEmpty, true, reason: '$who $i');
      }
    }
  });

  test(
    'the hand goes out to the rim in a hat tip and the arm stays short',
    () async {
      for (final who in const ['fungi', 'fungi3', 'fungi4']) {
        final w = await _still(who);
        Offset arm(double t) {
          final p = playGesture(w, Gesture.hatTip, 0, t / 3).$1;
          final b = solve(w.k, p);
          Offset on(V3 v) => project(v, p.yaw, Offset.zero).$1;
          return on(b.wrist[1]) - on(b.shoulder[1]);
        }

        final up = arm(0.75);
        final bow = arm(1.5);
        expect(bow.dx, greaterThan(up.dx), reason: who);
        expect(bow.distance, lessThan(up.distance * 1.1), reason: who);
      }
    },
  );

  test('the loose pieces are absent at rest and stay in the cell', () async {
    Future<Uint8List> shot(Walker w, (Pose, ({double x, double z})) p) async {
      final recorder = PictureRecorder();
      w.paintPose(Canvas(recorder), p.$1, p.$2);
      final image = await recorder.endRecording().toImage(
        cellWide.toInt(),
        cellHigh.toInt(),
      );
      return (await image.toByteData())!.buffer.asUint8List();
    }

    for (final (n, who) in _all.indexed) {
      final w = await _still(who);
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder)
        ..translate(cellWide / 2, groundY)
        ..scale(w.scale)
        ..translate(-stand.dx, -stand.dy);
      sheets[who]!.draw(canvas, w.at(2).$1);
      final image = await recorder.endRecording().toImage(
        cellWide.toInt(),
        cellHigh.toInt(),
      );
      final bare = (await image.toByteData())!.buffer.asUint8List();
      final rest = w.at(2).$1;
      expect(await shot(w, (rest, (x: 0, z: 0))), bare, reason: who);
      for (final done in const [0.0, 1.0]) {
        final p = rest.copy(
          stars: done,
          tune: done,
          snooze: done,
          glow: done,
          quirk: done,
        );
        expect(await shot(w, (p, (x: 0, z: 0))), bare, reason: who);
      }
      final stage = n ~/ species.length + 1;
      for (final (name, _, seconds, g) in [
        ..._reel2(stage),
        for (final (g, at) in _reel3(stage)) (g.name, at, g.seconds, g),
      ]) {
        for (var i = 1; i < 12; i++) {
          final since = seconds * i / 12;
          final b = await shot(w, _play(w, n, g, since, since));
          const wide = cellWide ~/ 1;
          const high = cellHigh ~/ 1;
          var edge = 0;
          for (var x = 0; x < wide; x++) {
            edge = [
              edge,
              b[4 * x + 3],
              b[4 * ((high - 1) * wide + x) + 3],
            ].reduce(math.max);
          }
          for (var y = 0; y < high; y++) {
            edge = [
              edge,
              b[4 * y * wide + 3],
              b[4 * (y * wide + wide - 1) + 3],
            ].reduce(math.max);
          }
          expect(edge, 0, reason: '$who $name $i');
        }
      }
    }
  });

  test('no leg, companion or ground part lies in the hammock', () async {
    Future<List<int>> draw(String who, Pose p) async {
      final recorder = PictureRecorder();
      sheets[who]!.draw(Canvas(recorder), p);
      final image = await recorder.endRecording().toImage(_cell, _cell);
      return (await image.toByteData())!.buffer.asUint8List();
    }

    for (final who in _all) {
      final w = await _still(who);
      final p = playSleep(w, 2, sleepIn + 1, double.infinity).$1;
      expect(await draw(who, inHammock(p, 0)), await draw(who, p), reason: who);
      expect(w.parts, lessThanOrEqualTo(inHammock(p, 1).ground!.length));
      for (final share in [0.5, 1.0]) {
        final bed = inHammock(p, share);
        final seen = await draw(who, bed);
        final moved = bed.copy(
          wing: 1,
          free: const [Free(V3(0, 90, 60)), Free(V3(40, 90, 60))],
        );
        expect(await draw(who, moved), seen, reason: '$who $share');
        // One turned leg moves the body, but both sides move it alike.
        const calm = LegPose();
        const turned = LegPose(turn: 40);
        expect(
          await draw(who, bed.copy(legR: turned, legL: calm)),
          await draw(who, bed.copy(legR: calm, legL: turned)),
          reason: '$who $share',
        );
      }
    }
  });

  test('a sleeper turns to the viewer on its way into the hammock', () {
    const p = Pose(yaw: 40, ground: [1, 0.8]);
    for (final share in const [0.25, 0.5, 1.0]) {
      final bed = inHammock(p, share);
      final far = 40 * (1 - share);
      expect([bed.yaw, bed.groundYaw], [far, far]);
      expect(bed.faceUp, greaterThan(inHammock(p, share / 2).faceUp));
      expect([bed.mirror.inBed, bed.inBed], [share, share]);
      expect(p.blend(bed, 0.5).inBed, share / 2);
    }
    expect(inHammock(p, 0.25).ground, [0.5, 0.4]);
    expect(fungi3Skel.sizeOf(p), fungi3Skel.size);
    expect(
      fungi3Skel.sizeOf(inHammock(p, 1)),
      closeTo(fungi3Skel.size * fungi3Skel.bedSize, 1e-9),
    );
  });

  test('the crown over the rim is the crown of the sleeper', () async {
    Future<Uint8List> draw(void Function(Canvas) paint) async {
      final recorder = PictureRecorder();
      paint(Canvas(recorder));
      final image = await recorder.endRecording().toImage(_cell, _cell);
      return (await image.toByteData())!.buffer.asUint8List();
    }

    for (final MapEntry(key: who, value: crown) in crowns.entries) {
      final w = await _still(who);
      final p = inHammock(playSleep(w, 2, sleepIn + 1, double.infinity).$1, 1);
      final whole = await draw((c) => sheets[who]!.draw(c, p));
      final alone = await draw((c) => crown(c, p));
      var seen = 0;
      for (var i = 0; i < whole.length; i += 4) {
        if (alone[i + 3] < 255) continue;
        seen++;
        for (var j = i; j < i + 4; j++) {
          expect(alone[j], closeTo(whole[j], 2), reason: '$who ${i ~/ 4}');
        }
      }
      expect(seen, greaterThan(1000), reason: who);
    }
  });

  test('the sleep starts, loops and ends with no jerk', () async {
    const asleep = 2 * sleepLoop;
    final end = sleepSeconds(asleep);
    for (final who in _all) {
      final w = await _still(who);
      final rest = w.at(2).$1;
      for (final since in [0.0, 1e-6, end - 1e-6, end]) {
        final p = playSleep(w, 2, since, asleep).$1;
        for (final (i, v) in _values(p).indexed) {
          expect(v, closeTo(_values(rest)[i], 0.01), reason: '$who value $i');
        }
        expect(p.snooze == 0 || p.snoozeOut == 1, isTrue);
      }
      const inside = sleepIn + 1;
      final a = playSleep(w, 2, inside, asleep).$1;
      final b = playSleep(w, 2, inside + sleepLoop, asleep).$1;
      for (final (i, v) in _values(b).indexed) {
        expect(v, closeTo(_values(a)[i], 1e-6), reason: '$who value $i');
      }
      expect(b.snooze, closeTo(a.snooze, 1e-6), reason: who);
      expect([a.blink, a.snooze > 0], [1, true], reason: who);
      expect(a.drift, rest.drift, reason: who);
      expect(a.ground, rest.ground, reason: who);
      expect(a.groundYaw, rest.yaw, reason: who);
      const night = 4000 * sleepLoop;
      final late = playSleep(w, 2, inside + night, double.infinity).$1;
      for (final (i, v) in _values(late).indexed) {
        expect(v, closeTo(_values(a)[i], 1e-6), reason: '$who value $i');
      }
      for (var at = 0.1; at < sleepIn + sleepLoop; at += 0.37) {
        final before = playSleep(w, at, at, double.infinity).$1;
        final waking = playSleep(w, at, at, at - sleepIn).$1;
        for (final (i, v) in _values(waking).indexed) {
          expect(v, closeTo(_values(before)[i], 1e-6), reason: '$who wake $i');
        }
        expect(
          [waking.snooze, waking.snoozeOut],
          [before.snooze, closeTo(0, 1e-9)],
          reason: who,
        );
      }
      var step = 0.0;
      var low = 0.0;
      var swing = 0.0;
      for (var f = 0; f < end * fps; f++) {
        final p = playSleep(w, f / fps, f / fps, asleep);
        final q = playSleep(w, (f + 1) / fps, (f + 1) / fps, asleep);
        final here = _jointsOf(w, p);
        final next = _jointsOf(w, q);
        for (var i = 0; i < here.length; i++) {
          step = math.max(step, (here[i] - next[i]).distance);
        }
        low = math.max(low, -solve(w.k, p.$1).rise);
        final calm = w.at(f / fps).$1.topTilt;
        swing = math.max(swing, (p.$1.topTilt - calm).abs());
      }
      // ignore: avoid_print
      print(
        'sleep $who: ${step.toStringAsFixed(1)} px a frame, '
        'down ${low.toStringAsFixed(1)}, '
        'top ${swing.toStringAsFixed(1)} degrees',
      );
      expect(step, lessThan(14), reason: who);
      expect(low, w.ball ? 0 : greaterThan(5), reason: who);
      if (w.heavyTop < 1) expect(swing, lessThan(7), reason: who);
    }
  });

  test('storyboards of the gestures', () async {
    await loadLabelFont();
    const wide = 330.0;
    const high = 330.0;
    const left = 130.0;
    const head = 40.0;
    for (var stage = 1; stage <= stages; stage++) {
      final cast = [for (final who in species) await _still(keyOf(who, stage))];
      final reel = _reel(stage);
      await _write(
        '$_out/gestures_stage$stage.png',
        wide: left + 6 * wide,
        high: head + reel.length * high,
        (c) {
          for (final (i, who) in species.indexed) {
            c.drawParagraph(
              label(keyOf(who, stage), color: _grey),
              Offset(left + (i * 2 + 1) * wide - 40, 8),
            );
          }
          for (final (row, (g, _)) in reel.indexed) {
            final top = head + row * high;
            c.drawParagraph(label(g.name, color: _grey), Offset(8, top + 160));
            for (final (i, w) in cast.indexed) {
              for (final (j, at) in _telling[g]!.indexed) {
                final x = left + (i * 2 + j) * wide;
                c
                  ..drawParagraph(
                    label('${(at * 100).round()}%', color: _grey, size: 14),
                    Offset(x + 4, top + 4),
                  )
                  ..save()
                  ..translate(x + (wide - cellWide) / 2, top + 300 - groundY);
                final (pose, body) = playGesture(w, g, at * g.seconds, at);
                w.paintPose(c, pose, body);
                c.restore();
              }
            }
          }
        },
      );
    }
  }, skip: _out.isEmpty);

  test(
    'frames of the gestures',
    () async {
      await loadLabelFont();
      for (final (n, who) in _all.indexed) {
        final w = await _still(who);
        final stage = n ~/ species.length + 1;
        final reel = _reel(stage);
        final (last, from) = reel.last;
        final frames = ((from + last.seconds + _gap) * fps).ceil();
        // ignore: avoid_print
        print(
          '$who: frames $frames, '
          '${[for (final (g, t) in reel) '${g.name} ${(t * fps).round()}']}',
        );
        for (var f = 0; f < frames; f++) {
          final t = f / fps;
          final on = reel.where((r) => t >= r.$2 && t < r.$2 + r.$1.seconds);
          await _write('$_out/$who/gest/${'$f'.padLeft(4, '0')}.png', (c) {
            if (on.isEmpty) return w.paintPose(c, w.at(t).$1, (x: 0, z: 0));
            final (g, start) = on.single;
            if (who.startsWith(species.first)) {
              final name = label(g.name, color: _grey, size: 18);
              c.drawParagraph(name, labelAt);
            }
            final p = playGesture(w, g, t, (t - start) / g.seconds);
            w.paintPose(c, p.$1, p.$2);
          });
        }
      }
    },
    skip: _out.isEmpty,
    timeout: const Timeout(Duration(minutes: 10)),
  );

  test('storyboards of the second gestures', () async {
    await loadLabelFont();
    const wide = 330.0;
    const high = 330.0;
    const left = 130.0;
    const head = 40.0;
    for (var stage = 1; stage <= stages; stage++) {
      final from = (stage - 1) * species.length;
      final cast = [for (final who in species) await _still(keyOf(who, stage))];
      final reel = _reel2(stage);
      await _write(
        '$_out/gestures2_stage$stage.png',
        wide: left + 6 * wide,
        high: head + reel.length * high,
        (c) {
          for (final (i, who) in species.indexed) {
            c.drawParagraph(
              label(keyOf(who, stage), color: _grey),
              Offset(left + (i * 2 + 1) * wide - 40, 8),
            );
          }
          for (final (row, (name, _, seconds, g)) in reel.indexed) {
            final top = head + row * high;
            c.drawParagraph(label(name, color: _grey), Offset(8, top + 160));
            for (final (i, w) in cast.indexed) {
              for (final (j, at) in (_telling[g] ?? _tellingSleep).indexed) {
                final x = left + (i * 2 + j) * wide;
                c
                  ..drawParagraph(
                    label('${(at * 100).round()}%', color: _grey, size: 14),
                    Offset(x + 4, top + 4),
                  )
                  ..save()
                  ..translate(x + (wide - cellWide) / 2, top + 300 - groundY);
                final t = at * seconds;
                final p = _play(w, from + i, g, t, t);
                w.paintPose(c, p.$1, p.$2);
                c.restore();
              }
            }
          }
        },
      );
    }
  }, skip: _out.isEmpty);

  test(
    'frames of the second gestures',
    () async {
      await loadLabelFont();
      for (final (n, who) in _all.indexed) {
        final w = await _still(who);
        final reel = _reel2(n ~/ species.length + 1);
        final (_, from, seconds, _) = reel.last;
        final frames = ((from + seconds + _gap) * fps).ceil();
        // ignore: avoid_print
        print(
          '$who: frames $frames, '
          '${[for (final r in reel) '${r.$1} ${(r.$2 * fps).round()}']}',
        );
        for (var f = 0; f < frames; f++) {
          final t = f / fps;
          final on = reel.where((r) => t >= r.$2 && t < r.$2 + r.$3);
          await _write('$_out/$who/gest2/${'$f'.padLeft(4, '0')}.png', (c) {
            if (on.isEmpty) return w.paintPose(c, w.at(t).$1, (x: 0, z: 0));
            final (name, start, _, g) = on.single;
            if (who.startsWith(species.first)) {
              c.drawParagraph(label(name, color: _grey, size: 18), labelAt);
            }
            final p = _play(w, n, g, t, t - start);
            w.paintPose(c, p.$1, p.$2);
          });
        }
      }
    },
    skip: _out.isEmpty,
    timeout: const Timeout(Duration(minutes: 10)),
  );

  test('storyboards of the third gestures', () async {
    await loadLabelFont();
    const wide = 440.0;
    const high = 440.0;
    const zoom = 1.3;
    const moments = {
      Gesture.fishDart: [0.12, 0.3, 0.42, 0.55, 0.7, 0.88],
      Gesture.perch: [0.2, 0.28, 0.447, 0.527, 0.75, 0.84],
      Gesture.kiss: [0.18, 0.34, 0.41, 0.49, 0.62, 0.85],
      Gesture.hatTip: [0.14, 0.25, 0.35, 0.5, 0.75, 0.9],
      Gesture.pointWink: [0.1, 0.2, 0.33, 0.5, 0.7, 0.88],
      Gesture.rustle: [0.1, 0.22, 0.35, 0.48, 0.62, 0.8],
      Gesture.nod: [0.02, 0.25, 0.5, 0.75],
    };
    for (final MapEntry(key: g, value: at) in moments.entries) {
      final cast = [
        for (final (n, who) in _all.indexed)
          if (_gesturesOf(n).contains(g)) await _still(who),
      ];
      await _write(
        '$_out/own_${g.name.toLowerCase()}.png',
        wide: 6 * wide,
        high: cast.length * high,
        (c) {
          for (final (row, w) in cast.indexed) {
            for (final (i, at) in at.indexed) {
              final x = i * wide;
              final y = row * high;
              final name = '${w.who} ${(at * g.seconds).toStringAsFixed(2)} s';
              c
                ..drawParagraph(
                  label(name, color: _grey, size: 16),
                  Offset(x + 8, y + 6),
                )
                ..save()
                ..clipRect(Rect.fromLTWH(x, y, wide, high))
                ..translate(x + wide / 2, y + high - 30)
                ..scale(zoom)
                ..translate(-cellWide / 2, -groundY);
              final p = playGesture(w, g, at * g.seconds, at);
              w.paintPose(c, p.$1, p.$2);
              c.restore();
            }
          }
        },
      );
    }
  }, skip: _out.isEmpty);

  test(
    'frames of the third gestures',
    () async {
      await loadLabelFont();
      for (final (n, who) in _all.indexed) {
        final stage = n ~/ species.length + 1;
        final reel = _reel3(stage);
        if (reel.isEmpty) continue;
        final w = await _still(who);
        final (last, from) = reel.last;
        final frames = ((from + last.seconds + _gap) * fps).ceil();
        // ignore: avoid_print
        print(
          '$who: frames $frames, '
          '${[for (final (g, t) in reel) '${g.name} ${(t * fps).round()}']}',
        );
        for (var f = 0; f < frames; f++) {
          final t = f / fps;
          final on = reel.where((r) => t >= r.$2 && t < r.$2 + r.$1.seconds);
          await _write('$_out/$who/gest3/${'$f'.padLeft(4, '0')}.png', (c) {
            if (on.isEmpty) return w.paintPose(c, w.at(t).$1, (x: 0, z: 0));
            final (g, start) = on.single;
            if (who.startsWith(species.first)) {
              c.drawParagraph(label(g.name, color: _grey, size: 18), labelAt);
            }
            final p = g.fits(species[n % 3], stage)
                ? playGesture(w, g, t, (t - start) / g.seconds)
                : (w.at(t).$1, (x: 0.0, z: 0.0));
            w.paintPose(c, p.$1, p.$2);
          });
        }
      }
    },
    skip: _out.isEmpty,
    timeout: const Timeout(Duration(minutes: 10)),
  );

  test('strip of the skip', () async {
    const cols = 8;
    const wide = 300.0;
    const high = 320.0;
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder)
      ..drawColor(const Color(0xFFFFFFFF), BlendMode.src);
    for (final (row, who) in _cast.indexed) {
      final w = await _skipper(who);
      for (var i = 0; i < cols; i++) {
        final u = 1.5 + i * 2 / cols;
        canvas
          ..save()
          ..translate(wide * (i + 0.5), high * (row + 1) - 30)
          ..scale(w.scale)
          ..translate(-stand.dx, -stand.dy);
        sheets[who]!.draw(canvas, w.at(w.start + u / w.cadence).$1);
        canvas.restore();
      }
    }
    final image = await recorder.endRecording().toImage(
      (cols * wide).toInt(),
      (_cast.length * high).toInt(),
    );
    final data = await image.toByteData(format: ImageByteFormat.png);
    File('$_out/skip_strip.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  }, skip: _out.isEmpty);

  test(
    'frames of the skip',
    () async {
      for (final (n, who) in _cast.indexed) {
        final w = await _skipper(who);
        final cell = n % species.length;
        // A fish goes on into the next cell. The 40 px keep the bird in view.
        final row = [
          for (final kind in species)
            await _skipper(_cast[n - cell + species.indexOf(kind)]),
        ];
        for (var f = 0; f < w.frames; f++) {
          await _write('$_out/$who/skip/${'$f'.padLeft(4, '0')}.png', (c) {
            for (final (i, other) in row.indexed) {
              c
                ..save()
                ..translate((i - cell) * cellWide, 40);
              other.paint(c, f / fps);
              c.restore();
            }
          });
        }
        String f(double t) => (t * fps).toStringAsFixed(1);
        final walk = w.before!;
        final speed = w.stride * w.cadence / walk.stride / walk.cadence;
        // ignore: avoid_print
        print(
          '$who: walk ${f(walk.start)} to ${f(walk.end)}, crouch '
          '${f(w.begin)}, skip ${f(w.start)} to ${f(w.end)}, frames '
          '${w.frames}, speed ${speed.toStringAsFixed(2)} of the walk',
        );
      }
    },
    skip: _out.isEmpty,
    timeout: const Timeout(Duration(minutes: 10)),
  );

  test(
    'frames of all actions',
    () async {
      for (final who in _all) {
        final w = await _actor(who);
        String f(double t) => (t * fps).toStringAsFixed(1);
        // ignore: avoid_print
        print(
          '$who: travel ${f(w.start)} to ${f(w.end)}, wave '
          '${f(w.gait.waveAt)} to ${f(w.waveEnd)}, crouch ${f(w.jumpAt)}, air '
          '${f(w.takeoff)} to ${f(w.landing)}, dance ${f(w.danceAt)} to '
          '${f(w.danceEnd)}, frames ${w.frames}',
        );
        for (var f = 0; f < w.frames; f++) {
          await _write(
            '$_out/$who/all/${'$f'.padLeft(4, '0')}.png',
            (c) => w.paint(c, f / fps),
          );
        }
      }
    },
    skip: _out.isEmpty,
    timeout: const Timeout(Duration(minutes: 10)),
  );

  test(
    'frames',
    () async {
      for (final who in _cast) {
        final height = await _heightOf(who);
        final walkers = {
          'kit': Walker(who, height),
          'front': Walker(who, height, front: true),
        };
        for (var f = 0; f < filmFrames; f++) {
          final name = '${'$f'.padLeft(4, '0')}.png';
          for (final MapEntry(:key, :value) in walkers.entries) {
            await _write(
              '$_out/$who/$key/$name',
              (c) => value.paint(c, f / fps),
            );
          }
        }
      }
    },
    skip: _out.isEmpty,
    timeout: const Timeout(Duration(minutes: 10)),
  );

  test('no drawing and no present film holds a tool', () async {
    for (final who in _all) {
      for (final p in sheets[who]!.drawings.values) {
        expect(p.held, isNull, reason: who);
      }
      final w = await _still(who);
      expect(w.at(0).$1.held, isNull);
      final p = carry(w, 0, Tool.can).$1;
      final free = _noTool(w.at(0).$1, p);
      expect(free.held, isNull);
      expect(_values(free), _values(p));
    }
  });

  test('the work in the garden starts and ends in the carrying pose', () async {
    for (final who in _all) {
      final w = await _still(who);
      for (final act in GardenAct.values) {
        for (final tool in Tool.values) {
          final from = _values(carry(w, 0, tool).$1);
          for (final (progress, limit) in [
            (0.0, 0.0), (1.0, 0.0), (0.0001, 0.05), (0.9999, 0.05), //
          ]) {
            final p = work(w, act, tool, 0, progress).$1;
            final to = _values(p);
            for (var i = 0; i < from.length; i++) {
              expect(to[i], closeTo(from[i], limit), reason: '$who $act $i');
            }
            expect(p.held!.tip, closeTo(0, limit));
          }
        }
      }
    }
  });

  test('the work in the garden has no jerk', () async {
    for (final who in _all) {
      for (final (tool, act) in _jobs) {
        final w = await _gardener(who, act);
        final to = w.before!;
        final frames = (_jobSeconds(w, tool) * fps).floor();
        var grip = 0.0;
        var tip = 0.0;
        var slide = 0.0;
        var swing = 0.0;
        var face = 0.0;
        for (var f = 0; f < frames; f++) {
          final t = f / fps;
          final a = _garden(w, tool, t);
          final b = _garden(w, tool, t + 1 / fps);
          final (p, q) = (a.$1, b.$1);
          final by = _endsOf(w, b).$1 - _endsOf(w, a).$1;
          final free = (t < w.since ? to : w).at(t).$1;
          tip = math.max(tip, (p.held!.tip - q.held!.tip).abs());
          swing = math.max(swing, (p.topTilt - free.topTilt).abs());
          face = math.max(face, (p.smile - q.smile).abs());
          if (w.ball) continue;
          final move = _gripOf(w, b) - _gripOf(w, a) - by;
          grip = math.max(grip, move.distance);
          if (t < to.tripEnd || t > to.tripEnd + act.seconds) continue;
          final rest = _jointsOf(w, carry(to, to.tripEnd, tool));
          for (final i in const [0, 1]) {
            slide = math.max(slide, (_jointsOf(w, a)[i] - rest[i]).distance);
          }
        }
        // ignore: avoid_print
        print(
          'garden $who ${tool.name}: grip ${grip.toStringAsFixed(1)} px, tip '
          '${tip.toStringAsFixed(2)} and face ${face.toStringAsFixed(2)} a '
          'frame, foot ${slide.toStringAsFixed(2)} px, top '
          '${swing.toStringAsFixed(1)} degrees',
        );
        expect(grip, lessThan(14), reason: '$who ${tool.name}');
        expect(tip, lessThan(0.3), reason: '$who ${tool.name}');
        expect(face, lessThan(0.65), reason: '$who ${tool.name}');
        expect(slide, lessThan(0.5), reason: '$who ${tool.name}');
        if (w.heavyTop < 1) {
          expect(swing, lessThan(7), reason: '$who ${tool.name}');
        }
      }
    }
  });

  test(
    'the arm with the tool does not swing in the walk and the skip',
    () async {
      for (final who in _cast) {
        final w = await _gardener(who, GardenAct.water);
        final to = w.before!;
        for (final (trip, left) in [(to, true), (w, false)]) {
          final lifts = <double>{};
          final swings = <double>{};
          for (var t = trip.start; t < trip.end; t += 1 / fps) {
            final p = carry(trip, t, Tool.can).$1;
            final arm = left ? p.armL : p.armR;
            lifts.add(arm.lift);
            swings.add(arm.swing);
          }
          expect(lifts, hasLength(1), reason: who);
          expect(swings, hasLength(1), reason: who);
        }
      }
    },
  );

  test('the tool shows at the hand and passes behind the body', () async {
    for (final who in _cast) {
      for (final (tool, act) in _jobs) {
        final w = await _gardener(who, act);
        var worst = 0.0;
        var least = 1 << 30;
        var passing = 0;
        for (var t = 0.0; t < _jobSeconds(w, tool); t += 3 / fps) {
          final at = _garden(w, tool, t);
          final held = at.$1.held!;
          final free = (t < w.since ? w.before! : w).at(t).$1;
          final seen = await _toolPixels(w, at, free);
          if (held.hand.abs() < 0.5) {
            passing = math.max(passing, seen.length);
            continue;
          }
          if (held.hand.abs() < 1) continue;
          final to = w.before!;
          if ((t > to.start && t < to.tripEnd + act.seconds) || t > w.start) {
            least = math.min(least, seen.length);
          }
          if (seen.isEmpty) continue;
          final grip = _gripOf(w, at) + const Offset(cellWide / 2, groundY);
          final near = seen.map((q) => (q - grip).distance).reduce(math.min);
          worst = math.max(worst, near);
        }
        // ignore: avoid_print
        print(
          'tool $who ${tool.name}: ${worst.toStringAsFixed(1)} px from the '
          'hand, at least $least points show, $passing behind the back',
        );
        expect(worst, lessThan(24), reason: '$who ${tool.name}');
        expect(least, greaterThan(30), reason: '$who ${tool.name}');
        expect(passing, lessThan(160), reason: '$who ${tool.name}');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('sheets of the tools', () async {
    await loadLabelFont();
    const cell = 330.0;
    const head = 40.0;
    Future<void> sheet(String file, List<List<(String, String, Pose)>> rows) =>
        _write(
          '$_out/$file',
          wide: rows.first.length * cell,
          high: rows.length * (cell + head),
          (c) {
            for (final (j, row) in rows.indexed) {
              for (final (i, (name, who, pose)) in row.indexed) {
                final w = _walkers[who]!;
                c
                  ..save()
                  ..translate(i * cell, j * (cell + head))
                  ..drawParagraph(label(name, color: _grey), const Offset(8, 8))
                  ..translate((cell - cellWide) / 2, head + 290 - groundY);
                w.paintPose(c, pose, (x: 0, z: 0));
                c.restore();
              }
            }
          },
        );
    for (final who in _all) {
      _walkers[who] = await _still(who);
    }
    await sheet('tools.png', [
      for (var row = 0; row < stages; row++)
        [
          for (final tool in Tool.values)
            for (final kind in species)
              if (keyOf(kind, row + 1) case final who)
                ('$who, ${tool.name}', who, carry(_walkers[who]!, 0, tool).$1),
        ],
    ]);
    await sheet('tools_turn.png', [
      for (final who in const ['coral', 'seed4'])
        for (final tool in Tool.values)
          [
            for (var yaw = 0.0; yaw < 360; yaw += 45)
              (
                '${tool.name}, ${yaw.round()}',
                who,
                carry(_walkers[who]!, 0, tool).$1.at(yaw),
              ),
          ],
    ]);
  }, skip: _out.isEmpty);

  test('storyboards of the garden', () async {
    await loadLabelFont();
    const wide = 330.0;
    const high = 330.0;
    const left = 130.0;
    const head = 40.0;
    for (var stage = 1; stage <= stages; stage++) {
      final cast = [for (final who in species) await _still(keyOf(who, stage))];
      await _write(
        '$_out/garden_stage$stage.png',
        wide: left + 6 * wide,
        high: head + GardenAct.values.length * high,
        (c) {
          for (final (i, who) in species.indexed) {
            c.drawParagraph(
              label(keyOf(who, stage), color: _grey),
              Offset(left + (i * 2 + 1) * wide - 40, 8),
            );
          }
          for (final (row, act) in GardenAct.values.indexed) {
            final top = head + row * high;
            c.drawParagraph(
              label(act.name, color: _grey),
              Offset(8, top + 160),
            );
            for (final (i, w) in cast.indexed) {
              for (final (j, at) in _tellingWork[act]!.indexed) {
                final x = left + (i * 2 + j) * wide;
                c
                  ..drawParagraph(
                    label('${(at * 100).round()}%', color: _grey, size: 14),
                    Offset(x + 4, top + 4),
                  )
                  ..save()
                  ..translate(x + (wide - cellWide) / 2, top + 300 - groundY);
                final tool = act.tool ?? Tool.pouch;
                final p = work(w, act, tool, at * act.seconds, at);
                final from = w.at(at * act.seconds).$2.x;
                w.paintPose(c, p.$1, (x: p.$2.x - from, z: 0));
                c.restore();
              }
            }
          }
        },
      );
    }
  }, skip: _out.isEmpty);

  test(
    'frames of the garden',
    () async {
      await loadLabelFont();
      for (final who in _all) {
        var from = 0;
        for (final (tool, act) in _jobs) {
          final w = await _gardener(who, act);
          final frames = (_jobSeconds(w, tool) * fps).ceil();
          for (var f = 0; f < frames; f++) {
            final name = '${from + f}'.padLeft(4, '0');
            await _write('$_out/$who/garden/$name.png', (c) {
              if (who.startsWith(species.first)) {
                final name = _jobName(w, tool, f / fps);
                c.drawParagraph(label(name, color: _grey, size: 18), labelAt);
              }
              final (pose, body) = _garden(w, tool, f / fps);
              c
                ..translate(cellWide / 2, groundY)
                ..scale(_gardenScale)
                ..translate(-cellWide / 2, -groundY);
              w.paintPose(c, pose, body);
            });
          }
          // ignore: avoid_print
          print(
            '$who ${tool.name}: from $from, frames $frames, work '
            '${(w.before!.tripEnd * fps).round()}, back '
            '${(w.start * fps).round()} to ${(w.end * fps).round()}',
          );
          from += frames;
        }
      }
    },
    skip: _out.isEmpty,
    timeout: const Timeout(Duration(minutes: 10)),
  );

  test('the hatch has no jerk and ends at rest', () async {
    for (final who in _all.take(species.length)) {
      final calm = await _still(who);
      final w = hatching(who, await _heightOf(who));
      final end = w.danceEnd;
      _expectSoft(
        'hatch $who',
        _stepsOf(w, (t) => playHatch(w, t), eggSeconds, w.danceAt),
        w,
      );
      for (final t in [end, end + 0.7]) {
        final (p, body) = playHatch(w, t);
        expect(_values(p), _values(calm.at(t).$1), reason: who);
        expect(body, (x: 0.0, z: 0.0), reason: who);
      }
      final (p, _) = playHatch(w, end - 1e-6);
      for (final (i, v) in _values(p).indexed) {
        expect(
          v,
          closeTo(_values(calm.at(end).$1)[i], 0.01),
          reason: '$who $i',
        );
      }
    }
  });

  test('a change of stage starts and ends at rest with no jerk', () async {
    for (final kind in species) {
      for (final (:old, :now, :from, :to) in await _changes(kind)) {
        final name = '${old.who} to ${now.who}';
        final swap = from + swapSeconds;
        final end = evolvedAt(now);
        final calm = await _still(now.who);
        for (final (t, w) in [(from, old), (end, calm), (to, calm)]) {
          final (who, (p, body)) = playEvolve(old, now, t);
          expect(who.who, w.who, reason: name);
          for (final (i, v) in _values(p).indexed) {
            expect(
              v,
              closeTo(_values(w.at(t).$1)[i], 1e-9),
              reason: '$name $i',
            );
          }
          expect(p.free, isNull, reason: name);
          expect(p.ground, everyElement(1), reason: name);
          expect(body, (x: 0.0, z: 0.0), reason: name);
        }
        (Pose, ({double x, double z})) at(double t) =>
            playEvolve(old, now, t).$2;
        _expectSoft('$name before', _stepsOf(old, at, from, swap - 1e-6), old);
        final after = _stepsOf(now, at, swap, now.danceAt);
        _expectSoft('$name after', after, now);
        // Just after the swap the ground is empty, and it is full at the end.
        expect(at(swap).$1.ground, everyElement(0), reason: name);
        final (last, _) = at(end - 1e-4);
        for (final v in last.ground!) {
          expect(v, closeTo(1, 0.01), reason: name);
        }
        final home = _friendsOf(now, calm.at(end).$1);
        for (final (i, q) in _friendsOf(now, last).indexed) {
          expect((q - home[i]).distance, lessThan(0.1), reason: name);
        }
        var step = 0.0;
        for (var t = swap + 1e-6; t < to; t += 1 / fps) {
          final a = _friendsOf(now, at(t).$1);
          final b = _friendsOf(now, at(t + 1 / fps).$1);
          for (var i = 0; i < a.length; i++) {
            step = math.max(step, (a[i] - b[i]).distance * now.unit);
          }
        }
        // ignore: avoid_print
        print('$name companions: ${step.toStringAsFixed(1)} px a frame');
        expect(step, lessThan(26), reason: name);
      }
    }
  });

  test('the smoke hides the change of stage', () async {
    for (final kind in species) {
      for (final (:old, :now, :from, to: _) in await _changes(kind)) {
        Future<ByteData> shot(void Function(Canvas) draw) async {
          final recorder = PictureRecorder();
          draw(Canvas(recorder));
          final image = await recorder.endRecording().toImage(640, 480);
          return (await image.toByteData())!;
        }

        final swap = from + swapSeconds;
        final full = await shot((c) => paintEvolve(c, old, now, swap));
        final smoke = await shot((c) => paintSmoke(c, old, now, swap));
        var out = 0;
        for (var i = 3; i < full.lengthInBytes; i += 4) {
          if (full.getUint8(i) > 0 && smoke.getUint8(i) < 255) {
            if (smoke.getUint32(i - 3) != full.getUint32(i - 3)) out++;
          }
        }
        // ignore: avoid_print
        print('${now.who}: $out pixels show round the smoke');
        expect(out, lessThan(100), reason: now.who);
      }
    }
  });

  test('a pointer on the face leaves the rest pose', () async {
    for (final who in _all) {
      final w = await _still(who);
      final look = chase(noLook, lookTo(w, faceIn(w)), 1 / fps);
      for (final t in [0.0, 0.55, 2.0]) {
        expect(
          _values(follow(w, t, look).$1),
          _values(w.at(t).$1),
          reason: who,
        );
      }
      expect(lookTo(w, Offset(cellWide, faceIn(w).dy)), const Offset(1, 0));
    }
  });

  test('the mascot follows a pointer with no jerk and still blinks', () async {
    for (final who in _all) {
      final w = await _still(who);
      final looks = [
        for (var f = 0; f <= _pointerLong * fps; f++) _lookAt(w, f / fps),
      ];
      (Pose, ({double x, double z})) at(double t) =>
          follow(w, t, looks[(t * fps).round()]);
      _expectSoft('follow $who', _stepsOf(w, at, 0, _pointerLong), w);
      final last = looks.last;
      expect(last.eyes.distance, lessThan(0.9));
      expect(at(14 / fps).$1.blink, w.at(14 / fps).$1.blink);
      expect(at(14 / fps).$1.blink, greaterThan(0.5));
    }
  });

  test('the companions at rest go across and come home', () async {
    for (final who in const ['seed4', 'coral3', 'coral4']) {
      final w = await _still(who);
      var step = 0.0;
      var far = 0.0;
      var turn = 0.0;
      for (final t in [0.0, idleLoop, 2 * idleLoop]) {
        final home = _friendsOf(w, w.at(t).$1);
        expect(idle(w, t).free, isNull, reason: who);
        for (final near in [t + 1e-4, if (t > 0) t - 1e-4]) {
          for (final (i, q) in _friendsOf(w, idle(w, near)).indexed) {
            expect((q - home[i]).distance, lessThan(0.05), reason: who);
          }
        }
      }
      for (var t = 0.0; t < idleLoop; t += 1 / fps) {
        final p = idle(w, t);
        final q = idle(w, t + 1 / fps);
        expect(_values(p), _values(w.at(t).$1), reason: who);
        final a = _friendsOf(w, p);
        final b = _friendsOf(w, q);
        for (var i = 0; i < a.length; i++) {
          step = math.max(step, (a[i] - b[i]).distance * w.unit);
          far = math.min(far, (a[i].dx - stand.dx) * (i == 0 ? 1 : -1));
          turn = math.max(
            turn,
            ((p.free?[i].turn ?? 0) - (q.free?[i].turn ?? 0)).abs(),
          );
        }
      }
      // ignore: avoid_print
      print(
        'idle $who: ${step.toStringAsFixed(1)} px, turn '
        '${turn.toStringAsFixed(0)} degrees a frame, far $far',
      );
      expect(step, lessThan(14), reason: who);
      expect(far, lessThan(who == 'seed4' ? -20 : -70), reason: who);
    }
  });

  test('storyboards of the routines', () async {
    await loadLabelFont();
    final eggs = [
      for (final who in _all.take(species.length))
        hatching(who, await _heightOf(who)),
    ];
    await _board('hatch.png', [
      for (final w in eggs)
        [
          for (final t in const [
            0.6,
            1.3,
            1.55,
            1.8,
            2.2,
            2.9,
            3.7,
            4.4,
            5.2,
            6.8,
          ])
            ('$t s', (c) => paintHatch(c, w, t)),
        ],
    ], wide: 300);
    final rows = [for (final kind in species) await _changes(kind)];
    await _board('evolve.png', [
      for (var n = 0; n < stages - 1; n++)
        for (final changes in rows)
          [
            for (final (name, at)
                in <(String, double Function(Walker, double))>[
                  ('shake', (_, from) => from + 0.55),
                  ('smoke', (_, from) => from + 0.85),
                  ('swap', (_, from) => from + 1.7),
                  ('look', (_, from) => from + 2.5),
                  ('dance', (w, _) => w.danceAt + w.gait.beat * 1.5),
                  ('end', (w, _) => evolvedAt(w)),
                ])
              if (changes[n] case (:final old, :final now, :final from, to: _))
                (
                  '${old.who} to ${now.who}, $name',
                  (c) => paintEvolve(c, old, now, at(now, from)),
                ),
          ],
    ]);
    final places = [
      for (final q in const [
        (-260, -120),
        (0, -190),
        (260, -120),
        (260, 90),
        (0, 120),
        (-260, 90), //
      ])
        Offset(q.$1 * 1.0, q.$2 * 1.0),
    ];
    await _board('follow.png', wide: 640, [
      for (final n in const [2, 4])
        for (final kind in species)
          [
            for (final q in places)
              if (await _still(keyOf(kind, n)) case final w)
                (
                  w.who,
                  (c) {
                    final at = faceIn(w) + q;
                    final look = lookTo(w, at);
                    final (p, body) = follow(w, 0, (eyes: look, body: look));
                    _dot(c, at);
                    w.paintPose(c, p, body);
                  },
                ),
          ],
    ]);
    await _board('idle.png', [
      for (final who in const ['seed4', 'coral3', 'coral4'])
        if (await _still(who) case final w)
          [
            for (final t in const [
              0.0,
              0.4,
              3.0,
              3.7,
              4.4,
              5.7,
              6.2,
              9.0,
              10.0,
              11.8,
            ])
              ('$t s', (c) => w.paintPose(c, idle(w, t), (x: 0, z: 0))),
          ],
    ]);
  }, skip: _out.isEmpty);

  test(
    'frames of the routines',
    () async {
      await loadLabelFont();
      Future<void> film(
        String name,
        String cell,
        double seconds,
        void Function(Canvas, double t, int f) draw,
      ) async {
        final frames = (seconds * fps).ceil();
        for (var f = 0; f < frames; f++) {
          await _write(
            '$_out/$name/$cell/${'$f'.padLeft(4, '0')}.png',
            (c) => draw(c, f / fps, f),
          );
        }
        // ignore: avoid_print
        print('$name $cell: $frames frames');
      }

      const still = (x: 0.0, z: 0.0);
      for (final (i, kind) in species.indexed) {
        final cell = 'abc'[i];
        final egg = hatching(keyOf(kind, 1), await _heightOf(keyOf(kind, 1)));
        await film(
          'hatch',
          cell,
          egg.danceEnd + 1,
          (c, t, _) => paintHatch(c, egg, t),
        );
        final changes = await _changes(kind);
        await film('evolve', cell, changes.last.to, (c, t, _) {
          final n = changes.indexWhere((x) => t < x.to);
          if (i == 0) {
            final name = 'stage ${n + 1} to ${n + 2}';
            c.drawParagraph(label(name, color: _grey, size: 18), labelAt);
          }
          paintEvolve(c, changes[n].old, changes[n].now, t);
        });
        for (final n in const [2, 4]) {
          final w = await _still(keyOf(kind, n));
          var look = noLook;
          await film('follow_stage$n', cell, _pointerLong, (c, t, f) {
            if (f > 0) look = chase(look, lookTo(w, _pointer(t)), 1 / fps);
            final (p, body) = follow(w, t, look);
            w.paintPose(c..save(), p, body);
            _dot(c..restore(), _pointer(t));
          });
        }
        final w = await _still(const ['seed4', 'coral3', 'coral4'][i]);
        await film('idle_companions', cell, idleLoop, (c, t, _) {
          w.paintPose(c, idle(w, t), still);
        });
      }
    },
    skip: _out.isEmpty,
    timeout: const Timeout(Duration(minutes: 20)),
  );
}
