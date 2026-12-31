// The tools of the garden: a watering can and a seed pouch.
import 'dart:math' as math;
import 'dart:ui';

import 'effects.dart';
import 'kit.dart';

// The colours of the app.
const Color _can = Color(0xFF5DB7C9);
const Color _canLit = Color(0xFF8AD3DF);
const Color _paper = Color(0xFFF7E3B5);
const Color _fold = Color(0xFFE3C584);
const Color _emblem = Color(0xFF6DB33F);
const Color _grain = Color(0xFF6B4A2B);
const Color _water = Color(0xFF58B9E8);
const Color _waterLit = Color(0xFFC9EDFB);

/// The angle from straight ahead to the bed side, where the spout points. It
/// lies flat to the viewer in the walk view.
const double _aside = 46;
const double _canTip = 34;
const double _pouchTip = 120;

// The hand holds the pouch at its near side, so that the body does not hide it.
// The mouth holds it at a corner and it hangs to the side, clear of the eyes.
const (double, double) _side = (6, 0);
const (double, double) _corner = (5, 5);
const double _mouthTurn = 78;

/// A point of the tool from the grip: along the spout, up, and across, in the
/// design units of the app. It gives the screen place and the depth.
typedef _Place = (Offset, double) Function(double u, double v, [double w]);

/// The outline round [points], with no dents.
Path _hull(List<Offset> points) {
  final all = [
    ...points,
  ]..sort((a, b) => a.dx == b.dx ? a.dy.compareTo(b.dy) : a.dx.compareTo(b.dx));
  List<Offset> half(Iterable<Offset> from) {
    final line = <Offset>[];
    for (final q in from) {
      while (line.length > 1) {
        final a = line[line.length - 2];
        final b = line.last;
        final turn = (b - a).dx * (q - a).dy - (b - a).dy * (q - a).dx;
        if (turn > 0) break;
        line.removeLast();
      }
      line.add(q);
    }
    return line..removeLast();
  }

  return Path()..addPolygon([...half(all), ...half(all.reversed)], true);
}

/// A flat ring round the point ([u], [v]).
List<Offset> _ring(_Place at, double v, double long, double wide) => [
  for (var a = 0.0; a < 360; a += 15) at(long * cosD(a), v, wide * sinD(a)).$1,
];

/// True if the viewer sees the ring from above.
bool _open(List<Offset> ring) {
  final a = ring[0] - ring[12];
  final b = ring[6] - ring[18];
  return a.dx * b.dy - a.dy * b.dx < 0;
}

void _solid(Canvas canvas, Path path, Color fill, double shade) {
  tone(canvas, path, fill, shade: crescent(path, shade));
  rim(canvas, path, scale: 0.8);
}

/// The tool of [p] in a hand or a mouth at [grip], for a character of [size].
void drawHeld(
  Canvas canvas,
  Pose p,
  Offset grip,
  double size, {
  bool mouth = false,
}) {
  final held = p.held!;
  final way = _aside * held.hand;
  final can = held.tool == Tool.can;
  final share = !mouth ? 1.0 : (can ? _canShare : _pouchShare);
  final k = design / size * share;
  final (x, y) = can ? (0.0, 0.0) : (mouth ? _corner : _side);
  final tip = can
      ? held.tip * _canTip
      : (mouth ? mix(_mouthTurn, _pouchTip, held.tip) : held.tip * _pouchTip);
  final c = cosD(tip);
  final s = sinD(tip);
  (Offset, double) at(double u, double v, [double w = 0]) {
    final out = (u + x) * c + (v + y) * s;
    final up = (v + y) * c - (u + x) * s;
    final q = V3(
      out * sinD(way) + w * cosD(way),
      up,
      out * cosD(way) - w * sinD(way),
    );
    return project(q * k, p.yaw, grip);
  }

  if (can) {
    _drawShower(canvas, held.flow, at(17, -2), at(23, -2).$1, k);
    _drawCan(canvas, at, k);
  } else {
    _drawSeeds(canvas, held.flow, at(0, 10), at(0, 16).$1, k);
    _drawPouch(canvas, at, k);
  }
}

void _drawCan(Canvas canvas, _Place at, double k) {
  final top = _ring(at, -5.5, 6.8, 6.8);
  void body() {
    final path = _hull([
      ...top,
      ..._ring(at, -7, 8, 8),
      ..._ring(at, -16, 8, 8),
      ..._ring(at, -18, 6.6, 6.6),
    ]);
    _solid(canvas, path, _can, 3 * k);
    if (_open(top)) {
      final lid = _hull(top);
      canvas.drawPath(lid, Paint()..color = _canLit);
      rim(canvas, lid, scale: 0.45);
    }
    final box = path.getBounds();
    canvas.drawOval(
      Rect.fromCenter(
        center: box.center + toLight * (4.2 * k),
        width: 5 * k,
        height: 3 * k,
      ),
      Paint()..color = _canLit,
    );
  }

  void spout() {
    final a = at(5, -13).$1;
    final b = at(15.4, -3.2).$1;
    final tube = ArmSpec(1, 1, 1.9 * k, 1.5 * k, 1.2 * k);
    ArmView(
      a,
      Offset.lerp(a, b, 0.5)!,
      b,
      tube,
      0,
    ).draw(canvas, _can, shadeOf(_can));
    // The rose is a round plate across the spout.
    List<Offset> plate(double far) => [
      for (var a = 0.0; a < 360; a += 15)
        at(
          16 + 0.73 * far + 2.05 * cosD(a),
          -2.6 + 0.68 * far - 2.2 * cosD(a),
          3 * sinD(a),
        ).$1,
    ];
    _solid(canvas, _hull([...plate(-0.7), ...plate(0.7)]), _canLit, 0.8 * k);
  }

  void handle() {
    final arch = smooth([
      for (final (u, v) in const [
        (-6.0, -6.2), (-5.0, -2.2), (-2.6, 0.0), (0.0, 0.6), //
        (2.6, 0.0), (5.0, -2.2), (6.0, -6.2),
      ])
        at(u, v).$1,
    ], closed: false);
    for (final (color, wide) in [(ink, 1.7 * k + 3.2), (_canLit, 1.7 * k)]) {
      canvas.drawPath(
        arch,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = wide,
      );
    }
  }

  final near = at(16, -3).$2 > at(0, -12).$2;
  if (!near) spout();
  body();
  handle();
  if (near) spout();
}

void _drawPouch(Canvas canvas, _Place at, double k) {
  // The bag is flat at the opening and thick where the seeds lie.
  double wide(double v) => 6 + (10 - v) / 16;
  double thick(double v) => 3.4 * math.sqrt(math.max(0.06, (10 - v) / 16));
  final mouth = _ring(at, 10, wide(10), thick(10));
  final path = _hull([
    ...mouth,
    for (var v = 7.0; v > -5; v -= 3) ..._ring(at, v, wide(v), thick(v)),
    ..._ring(at, -5, wide(-5), thick(-5)),
    ..._ring(at, -6, 5.8, 2.2),
  ]);
  final face = at(0, 0, 1).$2 > at(0, 0).$2 ? 1.0 : -1.0;
  Offset on(double u, double v) {
    final bulge = math.sqrt(math.max(0, 1 - math.pow(u / wide(v), 2)));
    return at(u, v, face * thick(v) * bulge).$1;
  }

  tone(
    canvas,
    path,
    _paper,
    shade: crescent(path, 2.6 * k),
    marks: () {
      canvas.drawPath(
        Path()
          ..addPolygon([for (var u = -6.0; u <= 6; u += 1) on(u, 7)], false),
        Paint()
          ..color = _fold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5 * k,
      );
      final leaf = smooth(
        [
          on(0, -4), on(-2.6, -1.6), on(-2.4, 1.6), on(0, 5), //
          on(2.4, 1.6), on(2.6, -1.6),
        ],
        corners: const {0, 3},
      );
      tone(canvas, leaf, _emblem, shade: crescent(leaf, 1.1 * k));
    },
  );
  rim(canvas, path, scale: 0.8);
  if (_open(mouth)) return;
  final hole = _hull(mouth);
  canvas.drawPath(hole, Paint()..color = _grain);
  rim(canvas, hole, scale: 0.45);
}

/// The share of the way down for a loose piece, from [from] with a start in the
/// direction of [aim], to the ground below.
Offset _fallTo((Offset, double) from, Offset aim, double t) {
  final (at, depth) = from;
  final low = stand.dy + pitch * depth;
  return Offset(
    at.dx + (aim.dx - at.dx) * t,
    mix(at.dy, math.max(low, at.dy), t * t),
  );
}

const int _drops = 12;
const double _dropLife = 0.22;

void _drawShower(
  Canvas canvas,
  double flow,
  (Offset, double) from,
  Offset aim,
  double k,
) {
  if (flow <= 0 || flow >= 1) return;
  for (var i = 0; i < _drops; i++) {
    final t = (flow / _dropLife + i / _drops) % 1;
    final born = flow - t * _dropLife;
    if (born < 0 || born > 1 - _dropLife) continue;
    final spread = Offset((i % 4 - 1.5) * 4, (i % 3 - 1) * 2) * (k * t);
    final c = _fallTo(from, aim, t) + spread;
    final drop = smooth(
      [
        c + Offset(0, -3.1 * k), c + Offset(1.7 * k, 0.5 * k), //
        c + Offset(0, 2.4 * k), c + Offset(-1.7 * k, 0.5 * k),
      ],
      corners: const {0},
    );
    tone(canvas, drop, _water);
    canvas.drawCircle(
      c + Offset(-0.5, 0.2) * k,
      0.65 * k,
      Paint()..color = _waterLit,
    );
    rim(canvas, drop, scale: 0.5);
  }
}

const int _grains = 4;
const double _grainLife = 0.45;

void _drawSeeds(
  Canvas canvas,
  double flow,
  (Offset, double) from,
  Offset aim,
  double k,
) {
  if (flow <= 0 || flow >= 1) return;
  for (var i = 0; i < _grains; i++) {
    final t = (flow - (1 - _grainLife) * i / (_grains - 1)) / _grainLife;
    if (t <= 0 || t >= 1) continue;
    final c = _fallTo(from, aim, t) + Offset((i - 1.5) * 4 * k * t, 0);
    final seed = Path()
      ..addOval(Rect.fromCenter(center: c, width: 3 * k, height: 4 * k));
    tone(canvas, seed, _grain, shade: crescent(seed, 0.8 * k));
    rim(canvas, seed, scale: 0.5);
  }
}

// The mouth holds a smaller tool, a little before the face.
const double _canShare = 0.75;
const double _pouchShare = 0.8;
const double _pastLips = 2.5;

/// The tool of stage 1. The body hides it when the face looks away.
void holdInMouth(
  Canvas canvas,
  Pose p,
  Form s,
  Face face,
  double size, {
  required bool front,
}) {
  final held = p.held;
  if (held == null || front != cosD(s.rel(p.face)) >= 0) return;
  final grip = s.on(p.face, face.mouthY, _pastLips * design / size);
  drawHeld(canvas, p, grip, size, mouth: true);
}
