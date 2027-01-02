// The skeleton check: bone lengths, joint limits, support feet on the ground.
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'actions.dart';
import 'cast.dart';
import 'coral.dart';
import 'fungi.dart';
import 'kit.dart';
import 'seed.dart';
import 'smooth.dart';

const double _eps = 1e-6;
const double _filmScale = 1.6;
const Pose _wild = Pose(
  armR: ArmPose(swing: 170, lift: 300, bend: 200),
  armL: ArmPose(swing: -170, lift: -40, bend: -30),
  legR: LegPose(swing: 80, knee: 200, cross: 90),
  legL: LegPose(swing: -80, knee: -20, cross: -90),
);

void _check(Skel k, Pose p) {
  final b = solve(k, p);
  expect(b.rise, lessThanOrEqualTo(_eps));
  var low = double.infinity;
  for (var i = 0; i < 2; i++) {
    final side = i == 0 ? -1.0 : 1.0;
    final u = b.elbow[i] - b.shoulder[i];
    final f = b.wrist[i] - b.elbow[i];
    final t = b.knee[i] - b.hip[i];
    final s = b.ankle[i] - b.knee[i];
    expect(u.length, closeTo(k.arm.l1, _eps));
    expect(f.length, closeTo(k.arm.l2, _eps));
    expect(t.length, closeTo(k.leg / 2, _eps));
    expect(s.length, closeTo(k.leg / 2, _eps));
    final bend = deg(math.acos((u.dot(f) / u.length / f.length).clamp(-1, 1)));
    expect(bend, inInclusiveRange(-_eps, bendMax + _eps));
    // The forearm leaves the line of the upper arm to the front or up.
    final w = f - u * (u.dot(f) / u.dot(u));
    expect(w.z > -_eps || w.y > -_eps, isTrue);
    final lift = deg(math.asin((side * u.x / u.length).clamp(-1, 1)));
    expect(lift, inInclusiveRange(-_eps, 90 + _eps));
    if (u.y < 0) {
      final swing = deg(math.atan2(u.z, -u.y));
      expect(swing, inInclusiveRange(-swingBack - _eps, swingFront + _eps));
    }
    final leg = b.ankle[i] - b.hip[i];
    final hip = deg(math.atan2(leg.z, -leg.y));
    expect(hip, inInclusiveRange(-hipMax - _eps, hipMax + _eps));
    final cross = deg(math.asin((-side * t.x / t.length).clamp(-1, 1)));
    expect(cross, inInclusiveRange(-crossMax - _eps, crossMax + _eps));
    expect(b.ankle[i].y, greaterThanOrEqualTo(-_eps));
    if (b.toe[i] == 0) expect(b.ankle[i].y, closeTo(0, _eps));
    low = math.min(low, b.ankle[i].y);
  }
  // At least one foot carries the body.
  expect(low, closeTo(0, _eps));
}

// The mean x of the part of [area] inside [body].
double _middle(Path area, Path body) {
  final r = body.getBounds();
  var sum = 0.0;
  var n = 0;
  for (var x = r.left; x < r.right; x++) {
    for (var y = r.top; y < r.bottom; y++) {
      final q = Offset(x, y);
      if (body.contains(q) && area.contains(q)) (sum, n) = (sum + x, n + 1);
    }
  }
  return sum / n;
}

// The area of the closed [path], in cell units.
double _area(Path path, double size) {
  var sum = 0.0;
  for (final m in path.computeMetrics()) {
    for (var i = 0; i < 400; i++) {
      final a = m.getTangentForOffset(m.length * i / 400)!.position;
      final b = m.getTangentForOffset(m.length * (i + 1) / 400)!.position;
      sum += (a.dx * b.dy - b.dx * a.dy) / 2;
    }
  }
  return sum.abs() * size * size;
}

// The stem and the cap as one shape.
Path _whole(Form stem, Form cap) =>
    Path.combine(PathOperation.union, stem.outline().path, cap.outline().path);

// The height of [path] on the upright line at [x].
double _height(Path path, double x) {
  const step = 0.05;
  final r = path.getBounds();
  var n = 0;
  for (var y = r.top; y < r.bottom; y += step) {
    if (path.contains(Offset(x, y))) n++;
  }
  return n * step;
}

Future<Uint8List> _pixels(String who, double yaw) =>
    _draw(who, sheets[who]!.drawings['rest']!.at(yaw));

Future<Uint8List> _draw(String who, Pose p) async {
  final sheet = sheets[who]!;
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawColor(const Color(0xFFFFFFFF), BlendMode.src);
  sheet.draw(canvas, p);
  final image = await recorder.endRecording().toImage(400, 400);
  return (await image.toByteData())!.buffer.asUint8List();
}

// The dark pixels that [draw] puts within 4 units of [at], 10 px a unit.
Future<int> _ink(Offset at, void Function(Canvas) draw) async {
  final recorder = PictureRecorder();
  draw(
    Canvas(recorder)
      ..drawColor(const Color(0xFFFFFFFF), BlendMode.src)
      ..translate(40, 40)
      ..scale(10)
      ..translate(-at.dx, -at.dy),
  );
  final image = await recorder.endRecording().toImage(80, 80);
  final px = (await image.toByteData())!;
  image.dispose();
  return [
    for (var i = 0; i < px.lengthInBytes; i += 4)
      if (px.getUint8(i) < 128) i,
  ].length;
}

const Pose _plain = Pose(yaw: 0);

// The box round the point at angle [a] and height [y] of the coral face.
Rect _faceBox(Pose p, double a, double y, double wide, double high) {
  final at = coralForm(p).on(a + p.face, y);
  return Rect.fromCenter(
    center: stand + (at - stand) * coralSkel.size,
    width: wide,
    height: high,
  );
}

Rect _eyeBox(Pose p, double side) => _faceBox(p, side * 20.5, 20, 30, 24);
Rect _mouthBox(Pose p) => _faceBox(p, 0, 12.4, 22, 14);

Iterable<(Offset, List<int>)> _inBox(Uint8List px, Rect box) sync* {
  for (var y = box.top.round(); y < box.bottom.round(); y++) {
    for (var x = box.left.round(); x < box.right.round(); x++) {
      final i = (y * 400 + x) * 4;
      yield (Offset(x * 1.0, y * 1.0), px.sublist(i, i + 3));
    }
  }
}

bool _same(Uint8List a, Uint8List b, Rect box) => listEquals(
  [for (final (_, c) in _inBox(a, box)) ...c],
  [for (final (_, c) in _inBox(b, box)) ...c],
);

int _light(List<int> c) => (c[0] + c[1] + c[2]) ~/ 3;

// The middle of the dark part in [box].
Offset _dark(Uint8List px, Rect box) {
  var sum = Offset.zero;
  var n = 0;
  for (final (at, c) in _inBox(px, box)) {
    if (_light(c) < 100) (sum, n) = (sum + at, n + 1);
  }
  return sum / n.toDouble();
}

// The largest change of one degree in [box], in medians of all the changes.
Future<double> _jump(String who, int from, int to, Rect box) async {
  final all = <int>[];
  var last = await _pixels(who, from - 1.0);
  for (var yaw = from; yaw <= to; yaw++) {
    final now = await _pixels(who, yaw * 1.0);
    var n = 0;
    for (var y = box.top.toInt(); y < box.bottom; y++) {
      for (var x = box.left.toInt(); x < box.right; x++) {
        final i = (y * 400 + x) * 4;
        if ([0, 1, 2].any((c) => (now[i + c] - last[i + c]).abs() > 20)) n++;
      }
    }
    all.add(n);
    last = now;
  }
  all.sort();
  return all.last / all[all.length ~/ 2];
}

final Map<String, Skel> _skels = {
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

// The part of the 400 x 400 picture [data] inside [box].
List<int> _crop(Uint8List data, Rect box) => [
  for (var y = box.top.toInt(); y < box.bottom; y++)
    ...data.sublist(
      (y * 400 + box.left.toInt()) * 4,
      (y * 400 + box.right.toInt()) * 4,
    ),
];

// The frames of the jump and the dance, one for each drawing.
List<Frame> _moves(String who) => [
  for (final action in const ['jump', 'dance'])
    for (final (i, frame) in framesOf(who, action).indexed)
      if (i.isEven) frame,
];

// The support foot of each walk drawing until the next one.
const _support = {'c1': 0, 'p1': 0, 'c2': 1, 'p2': 1};

// The frames of the circle, with no rest before and after it.
List<Frame> _round(String key) => [
  for (final frame in framesOf(key, 'walk 360'))
    if (_support.containsKey(frame.$1)) frame,
];

void main() {
  test('no jump or dance drawing moves the ground parts', () {
    for (final who in ['coral4', 'fungi4']) {
      List<double>? first;
      for (final (name, p) in _moves(who)) {
        final canvas = Canvas(PictureRecorder());
        beginBody(canvas, 1.5, ink, p);
        onGround(canvas, p, () {
          final now = canvas.getTransform();
          first ??= now;
          for (var i = 0; i < 16; i++) {
            expect(now[i], closeTo(first![i], 1e-3), reason: '$who $name');
          }
        });
      }
    }
  });
  test('a planted foot stays in the jump and the dance', () {
    for (final MapEntry(key: who, value: k) in _skels.entries) {
      var planted = 0;
      var worst = 0.0;
      final all = _moves(who);
      for (var i = 1; i < all.length; i++) {
        final (_, p) = all[i - 1];
        final (now, q) = all[i];
        if (p.up > 0 || q.up > 0) continue;
        final a = solve(k, p).ankle;
        final b = solve(k, q).ankle;
        for (var f = 0; f < 2; f++) {
          if (a[f].y > _eps || b[f].y > _eps) continue;
          planted++;
          expect((b[f] - a[f]).length, lessThan(_eps), reason: '$who $now $i');
          Offset at(V3 v, Pose p) =>
              fromBody(p, stand + project(v, p.yaw, Offset.zero).$1);
          final moved = (at(b[f], q) - at(a[f], p)).distance;
          worst = math.max(worst, moved * k.size * _filmScale);
        }
      }
      expect(planted, greaterThan(40), reason: who);
      debugPrint('planted $who $planted, turn ${worst.toStringAsFixed(1)} px');
    }
  });
  test('the bird keeps its place in the jump and the dance', () {
    final all = <Offset>{};
    for (final (_, p) in _moves('seed4')) {
      final s = seed4Form(p);
      if (p.fly == 2) all.add(bird4(s, p, canopy4Path(s, p)));
    }
    expect(all.length, 1);
  });
  test('the fish keep their place in the jump and the dance', () async {
    for (final (who, box) in const [
      ('coral3', Rect.fromLTRB(0, 60, 95, 150)),
      ('coral4', Rect.fromLTRB(0, 20, 84, 130)),
    ]) {
      final first = _crop(await _draw(who, _moves(who).first.$2), box);
      for (final (i, (name, p)) in _moves(who).indexed) {
        final now = _crop(await _draw(who, p), box);
        var off = 0;
        for (var j = 0; j < now.length; j++) {
          off = math.max(off, (now[j] - first[j]).abs());
        }
        // Undoing the stretch rounds the edge colours a little.
        expect(off, lessThan(20), reason: '$who $name $i');
      }
    }
  });
  test('the light keeps its side in the jump and the dance', () {
    for (final (who, form) in [
      ('seed1', seed1Form),
      ('coral1', coral1Form),
      ('fungi1', fungi1Form),
      ('seed', seedForm),
      ('coral', coralForm),
      ('fungi', stemForm),
      ('fungi', capForm),
      ('seed3', seed3Form),
      ('coral3', coral3Form),
      ('fungi3', stem3Form),
      ('fungi3', cap3Form),
      ('seed4', seed4Form),
      ('coral4', coral4Form),
      ('fungi4', stem4Form),
      ('fungi4', cap4Form),
    ]) {
      for (final (name, p) in _moves(who)) {
        final f = form(p);
        final body = f.outline().path;
        final mid = body.getBounds().center.dx;
        expect(
          _middle(f.shade(), body),
          greaterThan(mid),
          reason: '$who $name',
        );
        if (f.rounded) expect(f.gleam.dx, lessThan(mid), reason: '$who $name');
      }
    }
  });
  test('the support foot moves only by the step and the turn', () {
    for (final MapEntry(key: who, value: k) in _skels.entries) {
      final round = _round(who);
      final px = k.size * _filmScale;
      expect(round.length, roundFrames);
      var turn = 0.0;
      var step = 0.0;
      var turnAt = 0;
      var stepAt = 0;
      for (var i = 1; i < round.length; i++) {
        final (was, p) = round[i - 1];
        final (now, q) = round[i];
        final a = solve(k, p).ankle[_support[was]!];
        final b = solve(k, q).ankle[_support[was]!];
        Offset at(V3 v, Pose p) => project(v, p.yaw, Offset.zero).$1 * px;
        final moved = (at(b, q) - at(a, p)).distance;
        final off = b - a + V3(0, 0, was == now ? 0 : strideOf(k));
        expect(off.length, lessThan(_eps), reason: '$who $i');
        if (was == now) {
          if (moved > turn) (turn, turnAt) = (moved, i);
        } else if (moved > step) {
          (step, stepAt) = (moved, i);
        }
      }
      debugPrint(
        'foot $who turn ${turn.toStringAsFixed(1)} px at $turnAt, '
        'step ${step.toStringAsFixed(1)} px at $stepAt',
      );
    }
  });
  test('the light keeps its side in the walk', () {
    for (final (who, form) in [
      ('seed', seedForm),
      ('coral', coralForm),
      ('fungi', stemForm),
      ('fungi', capForm),
      ('seed3', seed3Form),
      ('coral3', coral3Form),
      ('fungi3', stem3Form),
      ('fungi3', cap3Form),
      ('seed4', seed4Form),
      ('coral4', coral4Form),
      ('fungi4', stem4Form),
      ('fungi4', cap4Form),
    ]) {
      for (final (i, (_, p)) in _round(who).indexed) {
        if (i % 6 != 0) continue;
        final f = form(p);
        final body = f.outline().path;
        final mid = body.getBounds().center;
        expect(
          _middle(f.shade(), body),
          greaterThan(mid.dx),
          reason: '$who $i',
        );
        if (f.rounded) expect(f.gleam.dx, lessThan(mid.dx), reason: '$who $i');
      }
    }
  });
  test('the bird keeps its place in the walk', () {
    final xs = <double>[];
    final ys = <double>[];
    for (final (name, p) in framesOf('seed4', 'walk 360')) {
      final s = seed4Form(p);
      final at = bird4(s, p, canopy4Path(s, p));
      if (p.fly > 0) xs.add(at.dx);
      if (p.fly == 1 && name != 'rest') ys.add(at.dy);
    }
    expect(xs.reduce(math.max) - xs.reduce(math.min), lessThan(1));
    expect(ys.reduce(math.max) - ys.reduce(math.min), lessThan(_eps));
  });
  test('no walk drawing moves the ground parts', () {
    for (final who in ['coral4', 'fungi4']) {
      final all = <String>{};
      for (final (_, p) in framesOf(who, 'walk 360')) {
        final canvas = Canvas(PictureRecorder());
        beginBody(canvas, 1.5, ink, p);
        onGround(canvas, p, () => all.add('${canvas.getTransform()}'));
      }
      expect(all.length, 1, reason: who);
    }
  });
  test('blossoms go round to the edge with no jump', () {
    final last = List<double?>.filled(blossoms4.length, null);
    for (var yaw = 0.0; yaw < 360; yaw += 0.5) {
      final p = seed4Poses['r0']!.at(yaw);
      final s = seed4Form(p);
      final canopy = canopy4Path(s, p);
      var seen = 0;
      for (final (i, b) in blossoms4.indexed) {
        final (at, _, _, wide) = blossomAt(s, p, b);
        if (wide > 0.3) seen++;
        if (last[i] case final was?) {
          expect((wide - was).abs(), lessThan(0.02));
        }
        last[i] = wide;
        if (wide.abs() < 0.02) {
          final out = Offset((at - s.pt(0, s.top, 0)).dx.sign * 4, 0);
          expect(canopy.contains(at + out), isFalse, reason: '$yaw $b');
        }
      }
      expect(seen, inInclusiveRange(3, 6), reason: '$yaw');
    }
  });
  test('the bird keeps its place and the canopy its outline', () {
    for (var yaw = 0.0; yaw < 360; yaw += 0.25) {
      final p = seed4Poses['r0']!.at(yaw);
      final s = seed4Form(p);
      final canopy = canopy4Path(s, p);
      final seat = rot(perch4(s, p, canopy) - s.pt(0, s.top, 0), -p.topTilt);
      expect(seat.dx, closeTo(33, 2), reason: '$yaw');
      expect(seat.dy, closeTo(-51, 3), reason: '$yaw');
      final round = [
        for (final (at, r) in lobes4(s, p))
          Rect.fromCircle(center: at, radius: r),
      ].reduce((a, b) => a.expandToInclude(b));
      // The points of the line: getBounds also holds the control points.
      final line = canopy.computeMetrics().single;
      final box = [
        for (var at = 0.0; at < line.length; at++)
          line.getTangentForOffset(at)!.position & Size.zero,
      ].reduce((a, b) => a.expandToInclude(b));
      expect(box.top, closeTo(round.top, 0.5), reason: '$yaw');
      expect(box.bottom, closeTo(round.bottom, 0.5), reason: '$yaw');
      expect(box.width, closeTo(round.width, 0.5), reason: '$yaw');
    }
  });
  test('the high lobes have no shade', () async {
    const shade = Color(0xFF62993F);
    for (var yaw = 0; yaw < 360; yaw += 20) {
      final px = await _pixels('seed4', yaw * 1.0);
      var n = 0;
      for (var i = 0; i < 400 * 62 * 4; i += 4) {
        final near = [
          shade.r,
          shade.g,
          shade.b,
        ].indexed.every((c) => (px[i + c.$1] - c.$2 * 255).abs() < 6);
        if (near) n++;
      }
      expect(n, 0, reason: '$yaw');
    }
  });
  test('back marks show from the back only', () {
    for (final (form, poses, y) in [
      (seed1Form, seed1Poses, -3.0),
      (seedForm, seedPoses, 16.7),
      (seed3Form, seed3Poses, 36.1),
      (seed4Form, seed4Poses, 24.0),
    ]) {
      for (var yaw = -180; yaw < 180; yaw++) {
        final s = form(poses['r0']!.at(yaw * 1.0));
        final seen = [
          for (final (a, up, _) in backMarks)
            if (s.disc(a, y + up * s.sec(y).rx, 1, 1).$2 > 0.1) a,
        ].length;
        if (yaw.abs() <= 30) expect(seen, 0, reason: '$yaw');
        if (yaw.abs() >= 90) expect(seen, greaterThan(1), reason: '$yaw');
      }
    }
  });
  test('back marks of coral and fungi show from the back only', () {
    for (final (form, poses, y, marks) in [
      (coral1Form, coral1Poses, 3.5, coralBack),
      (coralForm, coralPoses, 12.4, coralBack),
      (coral3Form, coral3Poses, 14.5, coralBack),
      (coral4Form, coral4Poses, 15.0, coralBack),
      (fungi1Form, fungi1Poses, 2.0, fungiBack),
      (stemForm, fungiPoses, 10.4, fungiBack),
      (stem3Form, fungi3Poses, 13.5, fungiBack),
      (stem4Form, fungi4Poses, 17.2, fungiBack),
    ]) {
      for (var yaw = -180; yaw < 180; yaw++) {
        final s = form(poses['r0']!.at(yaw * 1.0));
        final seen = [
          for (final (a, up, w, h) in backMarksOn(s, y, marks))
            if (s.disc(a, up, w, h).$2 > 0.1 * math.min(w, h)) a,
        ].length;
        if (yaw.abs() <= 45) expect(seen, 0, reason: '$y $yaw');
        if (yaw.abs() >= 120) expect(seen, greaterThan(1), reason: '$y $yaw');
      }
    }
  });
  test('stage 4 garden parts do not stack in a side view', () {
    double x(V3 v, double yaw) => project(v, yaw, Offset.zero).$1.dx;
    for (final yaw in [90.0, 270.0]) {
      final [(_, a, _), (_, b, _)] = tubes4;
      expect((x(a, yaw) - x(b, yaw)).abs(), greaterThan(20));
    }
  });
  test('tube openings hide from the back', () {
    for (final (from, to, _) in tubes4) {
      final open = [
        for (var yaw = 0.0; yaw < 360; yaw++) tubeOpen(from, to, yaw),
      ];
      expect(open.reduce(math.min), lessThan(0));
      expect(open.reduce(math.max), greaterThan(0));
    }
  });
  test('ground parts change order beside the body', () {
    final half = coral4Form(coral4Poses['r0']!).sec(0).rx;
    for (final (root, _, _) in blades4) {
      expect(math.sqrt(root.x * root.x + root.z * root.z), greaterThan(half));
    }
    final stem = stem4Form(fungi4Poses['r0']!).sec(0).rx;
    for (final (_, out, k, _) in babies4) {
      expect(out - 6.4 * k, greaterThan(stem));
    }
  });
  test('a hop does not move the ground parts', () {
    const p = Pose(up: 20, stretch: 1.2);
    final at = <double>[];
    for (final ground in [true, false]) {
      final canvas = Canvas(PictureRecorder());
      beginBody(canvas, 1.5, ink, ground ? p : const Pose());
      void read() => at.addAll(canvas.getTransform());
      ground ? onGround(canvas, p, read) : read();
      canvas.restore();
    }
    for (var i = 0; i < 16; i++) {
      expect(at[i], closeTo(at[i + 16], 1e-3));
    }
  });
  test('fish do not turn with the mascot', () async {
    for (final (who, box) in const [
      ('coral3', Rect.fromLTRB(0, 60, 95, 150)),
      ('coral4', Rect.fromLTRB(0, 20, 84, 130)),
    ]) {
      final first = await _pixels(who, 0);
      for (var yaw = 15.0; yaw < 360; yaw += 15) {
        final now = await _pixels(who, yaw);
        for (var y = box.top.toInt(); y < box.bottom; y++) {
          final from = (y * 400 + box.left.toInt()) * 4;
          final to = (y * 400 + box.right.toInt()) * 4;
          expect(
            now.sublist(from, to),
            first.sublist(from, to),
            reason: '$who $yaw $y',
          );
        }
      }
    }
  });
  test('top leaves of stage 3 change order with no jump', () async {
    const top = Rect.fromLTRB(0, 0, 400, 95);
    for (final yaw in [34, 214]) {
      final jump = await _jump('seed3', yaw - 6, yaw + 6, top);
      debugPrint('top leaves $yaw $jump');
      expect(jump, lessThan(2.5));
    }
  });
  test('leaf shade turns with no jump', () async {
    const top = Rect.fromLTRB(0, 0, 400, 145);
    for (final yaw in [52, 113, 237, 276]) {
      final jump = await _jump('seed', yaw - 6, yaw + 6, top);
      debugPrint('leaf $yaw $jump');
      expect(jump, lessThan(1.6));
    }
  });
  test('near arm comes out with no jump', () async {
    const left = Rect.fromLTRB(90, 180, 200, 310);
    for (final who in ['seed', 'coral', 'fungi']) {
      final jump = await _jump(who, 29, 46, left);
      debugPrint('arm $who $jump');
      expect(jump, lessThan(1.55));
    }
  });
  test('far arm goes behind the body with no jump', () async {
    const right = Rect.fromLTRB(200, 150, 330, 310);
    for (final (who, yaw, most) in const [
      ('seed', 16, 2.0),
      ('coral', 15, 2.0),
      ('fungi', 11, 2.0),
      ('seed3', 44, 2.0),
      ('seed4', 39, 2.0),
    ]) {
      final jump = await _jump(who, yaw - 8, yaw + 8, right);
      debugPrint('far arm $who $jump');
      expect(jump, lessThan(most), reason: who);
    }
  });
  test('a face mark narrows to a line at the edge', () {
    double? last;
    for (var yaw = 0.0; yaw < 360; yaw += 0.5) {
      final f = seedForm(seedPoses['r0']!.at(yaw));
      final wide = f.facing(21, 24, 14.4, 1).$2;
      if (last != null) expect((wide - last).abs(), lessThan(0.05));
      if (f.rel(21).abs() > 110) expect(wide, 0, reason: '$yaw');
      last = wide;
    }
  });
  test('a twig leaf stays above its twig', () {
    for (final (k, poses) in [
      (seed3Skel, seed3Poses),
      (seed4Skel, seed4Poses),
    ]) {
      for (final e in poses.entries) {
        for (var yaw = 0.0; yaw < 360; yaw += 3) {
          final p = e.value.at(yaw);
          final b = solve(k, p);
          Offset at(V3 v) => project(v, yaw, stand).$1;
          for (var i = 0; i < 2; i++) {
            final arm = ArmView(
              at(b.shoulder[i]),
              at(b.elbow[i]),
              at(b.wrist[i]),
              k.arm,
              0,
            );
            final (root, way) = twigLeaf(p, b, i, arm);
            expect(root.dy, lessThan(arm.at(0.84).dy), reason: '${e.key} $yaw');
            expect(way.dy, lessThan(0), reason: '${e.key} $yaw');
          }
        }
      }
    }
  });
  test('the canopy is one shape with no hole', () {
    for (final (pose, yaw) in [('r0', 351.95), ('c1', 41.45), ('c1', 318.55)]) {
      final p = seed4Poses[pose]!.at(yaw);
      final s = seed4Form(p);
      final canopy = canopy4Path(s, p);
      expect(canopy.computeMetrics().length, 1);
      for (final (at, r) in lobes4(s, p)) {
        for (var a = 0.0; a < 360; a += 5) {
          final q = at + polar(a, r * 0.98);
          expect(canopy.contains(q), isTrue, reason: '$yaw');
        }
      }
    }
  });
  test('the line of the canopy has no dot where it starts', () async {
    for (var yaw = 0.0; yaw < 360; yaw += 3) {
      final p = seed4Poses['r0']!.at(yaw);
      final canopy = canopy4Path(seed4Form(p), p);
      final m = canopy.computeMetrics().single;
      Future<int> ink(double at) => _ink(
        m.getTangentForOffset(at)!.position,
        (canvas) => rim(canvas, canopy),
      );
      final (was, now, next) = (
        await ink(m.length - 5),
        await ink(0),
        await ink(5),
      );
      expect(now, lessThan(math.max(was, next) * 1.1), reason: '$yaw');
    }
  });
  test('a line keeps its weight in a corner', () async {
    final path = Path()
      ..moveTo(0, 30)
      ..lineTo(0, 0.4)
      ..lineTo(30, 0.4);
    final corner = await _ink(
      const Offset(0, 0.4),
      (canvas) => pen(canvas, path, [4]),
    );
    final line = await _ink(
      const Offset(15, 0.4),
      (canvas) => pen(canvas, path, [4]),
    );
    expect(corner / line, greaterThan(0.96));
  });
  test('the kept plants follow each turn and each growth', () async {
    for (final who in const ['coral4', 'fungi4']) {
      final rest = sheets[who]!.drawings['rest']!;
      final other = rest.copy(yaw: 100, ground: List.filled(12, 0.7));
      final poses = [
        rest.copy(yaw: 20),
        rest.copy(yaw: 200),
        rest.copy(yaw: 200, ground: List.filled(12, 0.4)),
      ];
      final fresh = <Uint8List>[];
      for (final p in poses) {
        await _draw(who, other);
        fresh.add(await _draw(who, p));
      }
      for (final (i, p) in [...poses, poses.last].indexed) {
        final whole = fresh[math.min(i, poses.length - 1)];
        expect(await _draw(who, p), whole, reason: '$who $i');
      }
    }
  });
  test('the kept plants are drawn once for each turn and growth', () {
    var drawn = 0;
    final kept = Kept();
    final canvas = Canvas(PictureRecorder());
    void show(double yaw, List<double>? grown) =>
        kept.show(canvas, yaw, grown, (_) => drawn++);
    for (var i = 0; i < 3; i++) {
      show(20, List.filled(3, 0.5));
    }
    expect(drawn, 1);
    show(21, List.filled(3, 0.5));
    show(21, List.filled(3, 0.6));
    show(21, null);
    show(21, null);
    expect(drawn, 4);
    show(22, List.filled(3, 0));
    expect(drawn, 4);
  });
  test('a companion shrinks around its place and then goes away', () async {
    const at = Offset(20, 20);
    Future<int> seen(double inBed) => _ink(
      at,
      (canvas) => drawCompanion(
        canvas,
        Pose(yaw: 0, inBed: inBed),
        at,
        () => canvas.drawRect(
          Rect.fromCircle(center: at, radius: 2),
          Paint()..color = const Color(0xFF000000),
        ),
      ),
    );
    expect(
      [
        for (final share in const [0.0, 0.25, 0.5, 1.0]) await seen(share),
      ],
      [1600, 400, 0, 0],
    );
  });
  test('the shade is on the side away from the light', () {
    final shade = crescent(
      Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 20)),
      6,
    );
    expect(shade.contains(toLight * -18), isTrue);
    expect(shade.contains(toLight * 18), isFalse);
  });
  test('the shade stays inside its part', () async {
    final part = Path()
      ..addOval(Rect.fromCircle(center: Offset.zero, radius: 20));
    final outside = await _ink(
      toLight * 27,
      (canvas) => tone(canvas, part, ink, shade: crescent(part, 9)),
    );
    expect(outside, 0);
  });
  test('an arm is lit on top and has its shade below', () async {
    const lit = Color(0xFFFF0000);
    const shade = Color(0xFF00FF00);
    for (final MapEntry(key: who, value: k) in _skels.entries) {
      final arm = ArmView(
        Offset.zero,
        const Offset(20, 0),
        const Offset(40, 0),
        k.arm,
        0,
      );
      final recorder = PictureRecorder();
      arm.draw(Canvas(recorder)..translate(0, 20), lit, shade);
      final image = await recorder.endRecording().toImage(40, 40);
      final px = (await image.toByteData())!;
      Color at(double side) {
        final y = 20 + side * k.arm.width(0.75);
        final i = 4 * (y.floor() * 40 + 30);
        return Color.fromARGB(
          255,
          px.getUint8(i),
          px.getUint8(i + 1),
          px.getUint8(i + 2),
        );
      }

      expect([at(-0.7), at(0.7)], [lit, shade], reason: who);
    }
  });
  test('an arm has its full width between the joints', () {
    for (final skel in _skels.values) {
      for (final wrist in const [Offset(30, 0), Offset(22, 22)]) {
        final arm = ArmView(
          Offset.zero,
          const Offset(2, 22),
          const Offset(2, 22) + wrist * 0.7,
          skel.arm,
          0,
        );
        final shape = arm.shape();
        for (var t = 0.02; t < 0.98; t += 0.005) {
          final way = unit(arm.at(t + 0.01) - arm.at(t - 0.01));
          final out = normal(way) * (skel.arm.width(t) * 0.99);
          expect(shape.contains(arm.at(t) + out), isTrue, reason: '$t');
          expect(shape.contains(arm.at(t) - out), isTrue, reason: '$t');
        }
      }
    }
  });
  test('cap', () {
    for (final (form, poses, crown) in [
      (capForm, fungiPoses, 0.72),
      (cap3Form, fungi3Poses, 0.96),
      (cap4Form, fungi4Poses, 0.96),
    ]) {
      (Offset, double)? last;
      for (var yaw = 0.0; yaw < 360; yaw += 0.5) {
        final cap = form(poses['r0']!.at(yaw));
        // The lit side of the crown has no shade below its line.
        final box = cap.outline().path.getBounds();
        final dark = cap.shade(under: 0.2, crown: crown, bare: true);
        for (final x in [-6.0, -3.0, 0.0]) {
          for (var y = 1.5; y < 4; y += 0.5) {
            final q = Offset(box.center.dx + x, box.top + y);
            if (cap.outline().path.contains(q)) {
              expect(dark.contains(q), isFalse, reason: '$yaw $q');
            }
          }
        }
        // A spot moves and gets thin with no jump.
        final wide = cap.disc(20, 30, 20, 14).$2;
        final at = cap.on(20, 30);
        if (last != null) {
          expect((at - last.$1).distance, lessThan(1.2));
          expect((wide - last.$2).abs(), lessThan(0.4));
        }
        last = (at, wide);
      }
    }
  });
  test('gills stay hidden under a level cap', () async {
    const gill = 0xFFF3DCFF;
    for (final (who, stemOf, capOf) in [
      ('fungi3', stem3Form, cap3Form),
      ('fungi4', stem4Form, cap4Form),
    ]) {
      final drawings = sheets[who]!.drawings;
      final size = _skels[who]!.size;
      // The pixels in the gill colour from the red part to the face.
      Future<int> seen(Pose p) async {
        final cap = capOf(p);
        final red = capPath(cap);
        expect(gillPath(cap).getBounds().isEmpty, p.tip == 0);
        expect(
          gillPath(cap, stem: stemAt(stemOf(p), cap)).getBounds().isEmpty,
          p.tip == 0,
        );
        final data = ByteData.sublistView(await _draw(who, p));
        final wide = size / math.sqrt(p.stretch);
        final high = size * p.stretch;
        final low = red.getBounds().bottom + 6;
        var n = 0;
        for (var y = 0; y < 400; y++) {
          for (var x = 0; x < 400; x++) {
            if (data.getUint32((y * 400 + x) * 4) != gill) continue;
            final q = Offset(
              200 + (x + 0.5 - 200) / wide,
              350 + (y + 0.5 + p.up * size - 350) / high,
            );
            if (q.dy < low && !red.contains(q)) n++;
          }
        }
        return n;
      }

      for (var yaw = 0.0; yaw < 360; yaw += 0.5) {
        expect(await seen(drawings['rest']!.at(yaw)), 0, reason: '$who $yaw');
      }
      for (final MapEntry(:key, :value) in drawings.entries) {
        expect(await seen(value), 0, reason: '$who $key');
      }
      expect(await seen(drawings['front']!.copy(tip: 10)), greaterThan(20));
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
  test('gills open with the tip of the cap and with no jump', () {
    for (final (poses, stemOf, capOf) in [
      (fungi3Poses, stem3Form, cap3Form),
      (fungi4Poses, stem4Form, cap4Form),
    ]) {
      for (final yaw in [-34.0, 0.0, 10.0, 34.0, 44.0]) {
        var band = 0.0;
        var area = 0.0;
        final shown = <String>[];
        final steps = <double>[];
        for (var tip = 0.0; tip <= 20; tip += 0.25) {
          final p = poses['rest']!.at(yaw).copy(tip: tip);
          final cap = capOf(p);
          final stem = stemOf(p);
          final path = gillPath(cap, stem: stemAt(stem, cap));
          final now = _height(path, cap.origin.dx);
          final all = _area(gillPath(cap), 1);
          expect(now, greaterThanOrEqualTo(band - 0.11));
          expect(now - band, lessThan(0.5), reason: '$yaw $tip');
          expect(all, greaterThanOrEqualTo(area - 0.5), reason: '$yaw $tip');
          steps.add(all - area);
          (band, area) = (now, all);
          if (tip % 5 == 0) shown.add(now.toStringAsFixed(1));
        }
        debugPrint('gill band at yaw $yaw, tip 0 to 20: $shown');
        expect(band, greaterThan(5));
        expect(steps.reduce(math.max), lessThan(4 * area / steps.length));
      }
    }
  });
  test('stage 4 volume', () {
    final p = fungi4Poses['r0']!;
    final areas = {
      'seed': _area(
        trunk4Path(seed4Form(seed4Poses['r0']!), seed4Poses['r0']!),
        seed4Skel.size,
      ),
      'coral': _area(
        coral4Form(coral4Poses['r0']!).outline().path,
        coral4Skel.size,
      ),
      'fungi': _area(_whole(stem4Form(p), cap4Form(p)), fungi4Skel.size),
    };
    debugPrint('$areas');
    final all = areas.values;
    expect(all.reduce(math.max) / all.reduce(math.min), lessThan(1.1));
  });
  test('stage 3 volume', () {
    final p = fungi3Poses['r0']!;
    final areas = {
      'seed': _area(
        seed3Form(seed3Poses['r0']!).outline().path,
        seed3Skel.size,
      ),
      'coral': _area(
        coral3Form(coral3Poses['r0']!).outline().path,
        coral3Skel.size,
      ),
      'fungi': _area(_whole(stem3Form(p), cap3Form(p)), fungi3Skel.size),
    };
    debugPrint('$areas');
    final all = areas.values;
    expect(all.reduce(math.max) / all.reduce(math.min), lessThan(1.1));
  });
  test('stage 2 volume in the film', () {
    final p = fungiPoses['r0']!;
    final areas = {
      for (final (name, path, k) in [
        ('seed', seedForm(seedPoses['r0']!).outline().path, seedSkel),
        ('coral', coralForm(coralPoses['r0']!).outline().path, coralSkel),
        ('fungi', _whole(stemForm(p), capForm(p)), fungiSkel),
      ])
        name: _area(path, Walker(name, path.getBounds().height * k.size).unit),
    };
    debugPrint('$areas');
    final all = areas.values;
    expect(all.reduce(math.max) / all.reduce(math.min), lessThan(1.1));
  });
  test('stage 1 volume', () {
    final areas = {
      for (final (name, form, poses, size) in [
        ('seed', seed1Form, seed1Poses, seed1Size),
        ('coral', coral1Form, coral1Poses, coral1Size),
        ('fungi', fungi1Form, fungi1Poses, fungi1Size),
      ])
        name: _area(form(poses['front']!).outline().path, size),
    };
    debugPrint('$areas');
    final all = areas.values;
    expect(all.reduce(math.max) / all.reduce(math.min), lessThan(1.1));
  });
  test('light', () {
    final forms = {
      seedForm: seedPoses,
      coralForm: coralPoses,
      capForm: fungiPoses,
      stemForm: fungiPoses,
      seed1Form: seed1Poses,
      coral1Form: coral1Poses,
      fungi1Form: fungi1Poses,
      seed3Form: seed3Poses,
      coral3Form: coral3Poses,
      cap3Form: fungi3Poses,
      stem3Form: fungi3Poses,
      seed4Form: seed4Poses,
      coral4Form: coral4Poses,
      cap4Form: fungi4Poses,
      stem4Form: fungi4Poses,
    };
    const marked = [
      capForm, stemForm, cap3Form, stem3Form, //
      seed4Form, cap4Form, stem4Form,
    ];
    for (final e in forms.entries) {
      for (var yaw = 0; yaw < 360; yaw += 45) {
        final f = e.key(e.value['r$yaw']!);
        final body = f.outline().path;
        final mid = body.getBounds().center;
        expect(_middle(f.shade(), body), greaterThan(mid.dx));
        expect(f.rounded, !marked.contains(e.key));
        if (!f.rounded) continue;
        expect(f.gleam.dx, lessThan(mid.dx));
        expect(f.gleam.dy, lessThan(mid.dy));
      }
    }
    // The limb on the right of the screen is in shade, the left one is lit.
    expect(limbShade(1, 0), 1);
    expect(limbShade(-1, 0), 0);
  });
  test('skeleton', () {
    final cast = {
      seedSkel: seedPoses,
      coralSkel: coralPoses,
      fungiSkel: fungiPoses,
      seed3Skel: seed3Poses,
      coral3Skel: coral3Poses,
      fungi3Skel: fungi3Poses,
      seed4Skel: seed4Poses,
      coral4Skel: coral4Poses,
      fungi4Skel: fungi4Poses,
    };
    for (final e in cast.entries) {
      for (final p in [...e.value.values, _wild]) {
        for (var yaw = 0.0; yaw < 360; yaw += 45) {
          _check(e.key, p.at(yaw));
        }
      }
    }
  });
  test('each face value shows on all 12 mascots', () async {
    final faces = [
      _plain.copy(gaze: const Offset(1, 0)),
      _plain.copy(glad: 1),
      _plain.copy(shut: true, open: true),
      _plain.copy(laugh: 1),
      _plain.copy(wow: 1),
      _plain.copy(wink: 1),
      _plain.copy(blush: 1),
    ];
    for (final who in sheets.keys) {
      final seen = [await _draw(who, _plain)];
      for (final p in faces) {
        final now = await _draw(who, p);
        for (final old in seen) {
          expect(listEquals(now, old), isFalse, reason: who);
        }
        seen.add(now);
      }
    }
  });
  test('the gaze moves the bead at each yaw', () async {
    for (var yaw = -60.0; yaw <= 60; yaw += 30) {
      final p = _plain.at(yaw);
      final box = _eyeBox(p, yaw > 0 ? -1 : 1);
      Future<Offset> bead(Offset gaze) async =>
          _dark(await _draw('coral', p.copy(gaze: gaze)), box);
      final mid = await bead(Offset.zero);
      expect((await bead(const Offset(1, 0))).dx, greaterThan(mid.dx + 0.2));
      expect((await bead(const Offset(-1, 0))).dx, lessThan(mid.dx - 0.2));
      expect((await bead(const Offset(0, 1))).dy, greaterThan(mid.dy + 0.2));
      expect((await bead(const Offset(0, -1))).dy, lessThan(mid.dy - 0.2));
    }
  });
  test('glad has the eyes of the smile and the mouth of the rest', () async {
    final rest = await _draw('coral', _plain);
    final glad = await _draw('coral', _plain.copy(glad: 1));
    final smile = await _draw('coral', _plain.copy(shut: true, open: true));
    final mouth = _mouthBox(_plain);
    expect(_same(glad, rest, mouth), isTrue);
    expect(_same(smile, rest, mouth), isFalse);
    for (final side in const [-1.0, 1.0]) {
      expect(_same(glad, smile, _eyeBox(_plain, side)), isTrue);
      expect(_same(glad, rest, _eyeBox(_plain, side)), isFalse);
    }
  });
  test('laugh has the mouth of the smile and eyes that point inward', () async {
    final smile = await _draw('coral', _plain.copy(shut: true, open: true));
    final half = await _draw('coral', _plain.copy(laugh: 0.5));
    final laugh = await _draw('coral', _plain.copy(laugh: 1));
    expect(listEquals(half, smile), isTrue);
    expect(_same(laugh, smile, _mouthBox(_plain)), isTrue);
    for (final side in const [-1.0, 1.0]) {
      final box = _eyeBox(_plain, side);
      final mid = box.center;
      // The tip is on the middle line, the 2 ends are above and below it.
      final tip = Rect.fromCenter(center: mid, width: 30, height: 3);
      final top = Rect.fromLTRB(box.left, box.top, box.right, mid.dy - 6);
      final low = Rect.fromLTRB(box.left, mid.dy + 6, box.right, box.bottom);
      for (final end in [top, low]) {
        final inward = _dark(laugh, tip).dx - _dark(laugh, end).dx;
        expect(inward * -side, greaterThan(4));
      }
    }
  });
  test('wow makes the eyes and the mouth larger', () async {
    final rest = await _draw('coral', _plain);
    final wow = await _draw('coral', _plain.copy(wow: 1));
    int dark(Uint8List px, Rect box) =>
        _inBox(px, box).where((e) => _light(e.$2) < 130).length;
    for (final side in const [-1.0, 1.0]) {
      final box = _eyeBox(_plain, side).inflate(3);
      expect(dark(wow, box) / dark(rest, box), inInclusiveRange(1.15, 1.35));
    }
    final mouth = _mouthBox(_plain);
    expect(dark(wow, mouth), greaterThan(dark(rest, mouth)));
  });
  test('a wink closes one eye, and its mirror the other one', () async {
    final wink = _plain.copy(wink: 1, gaze: const Offset(0.5, 0.2));
    expect(wink.mirror.wink, -1);
    expect(wink.mirror.gaze, const Offset(-0.5, 0.2));
    final rest = await _draw('coral', _plain);
    final glad = await _draw('coral', _plain.copy(glad: 1));
    final happy = _plain.copy(shut: true, open: true);
    for (final side in const [-1.0, 1.0]) {
      for (final p in [_plain, happy]) {
        final now = await _draw('coral', p.copy(wink: side));
        expect(_same(now, glad, _eyeBox(_plain, side)), isTrue);
        expect(_same(now, rest, _eyeBox(_plain, -side)), isTrue);
      }
    }
  });
  test('the blush gets redder', () async {
    final box = _faceBox(_plain, 24.6, 5, 12, 6);
    var last = -1000.0;
    for (final blush in const [0.0, 0.5, 1.0]) {
      final px = await _draw('coral', _plain.copy(blush: blush));
      final all = [for (final (_, c) in _inBox(px, box)) c[0] - c[2]];
      final red = all.reduce((a, b) => a + b) / all.length;
      expect(red, greaterThan(last + 10));
      last = red;
    }
  });
}
