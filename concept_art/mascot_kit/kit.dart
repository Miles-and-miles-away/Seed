// Shared drawing tools of the cast: line, forms, short limbs, faces.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/foundation.dart' show listEquals;

import 'skin.dart';
import 'strokes.dart';
import 'tools.dart';
import 'wet.dart';

/// The line colour of the character in work. Each draw function sets it.
Color ink = const Color(0xFF2C2233);

/// The weight of all outlines: 1 = the approved line. The face keeps its own.
// ignore: do_not_use_environment
const double lineWeight = int.fromEnvironment('LINE', defaultValue: 100) / 100;
const Color eyeWhite = Color(0xFFFFFBF2);
const double pitch = 0.14;

double rad(double d) => d * math.pi / 180;
double deg(double r) => r * 180 / math.pi;
double mix(double a, double b, double t) => a + (b - a) * t;

double smoothstep(double e0, double e1, double x) {
  final t = ((x - e0) / (e1 - e0)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

Offset polar(double d, double len) =>
    Offset(math.cos(rad(d)), math.sin(rad(d))) * len;

Offset rot(Offset p, double d) {
  final c = math.cos(rad(d));
  final s = math.sin(rad(d));
  return Offset(p.dx * c - p.dy * s, p.dx * s + p.dy * c);
}

// The tone step of the cast: the same hue, one step darker.
const Color _step = Color(0xFFD3CCDA);

Color _times(Color c, Color m) =>
    Color.from(alpha: c.a, red: c.r * m.r, green: c.g * m.g, blue: c.b * m.b);

Color shadeOf(Color c) => _times(c, _step);

/// The way to the light, fixed to the camera: x right, y up, z to the viewer.
/// All shade, sheen, cast shade and line weight come from this value.
const V3 lightDir = V3(-0.5, 0.7, 0.51);
final Offset toLight = unit(Offset(lightDir.x, -lightDir.y));
final double _lightTurn = deg(math.atan2(lightDir.x, lightDir.z));

/// The crescent of [part] on the side away from the light, [w] wide.
///
/// Draw it inside a clip of [part]: it also covers a strip on the lit side.
Path crescent(Path part, double w) => Path()
  ..fillType = PathFillType.evenOdd
  ..addPath(part, Offset.zero)
  ..addPath(part, toLight * w);

/// The hard shade that [part] puts on [on], [reach] units from the light.
void castShade(Canvas canvas, Path on, Path part, double reach, Color shade) {
  if (dusky || skin == Skin.cut) return;
  if (skin == Skin.pencil) {
    inside = on;
    mark(canvas, part.shift(toLight * -reach), shade);
    inside = null;
    return;
  }
  if (skin == Skin.brush) {
    canvas
      ..save()
      ..clipPath(on)
      ..drawPath(
        part.shift(toLight * -reach * 0.9),
        Paint()
          ..color = const Color(0x5C8A4A9A)
          ..blendMode = BlendMode.multiply
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2),
      )
      ..restore();
    return;
  }
  canvas
    ..save()
    ..clipPath(on)
    ..drawPath(
      part.shift(toLight * -reach),
      Paint()
        ..color = skin == Skin.ink ? shade : tint(shade).withValues(alpha: 0.55)
        ..blendMode = BlendMode.darken,
    )
    ..restore();
}

/// 0 = a limb is in the light, 1 = the body keeps the light from it. [x] and
/// [d] are the side and the depth of its root, on a circle of radius 1.
double limbShade(double x, double d) => smoothstep(
  -0.1,
  0.7,
  -(x * lightDir.x + d * lightDir.z) / Offset(lightDir.x, lightDir.z).distance,
);

Offset _handle(Offset from, Offset dir, Offset to) {
  final len = dir.distance;
  if (len < 1e-6) return from;
  final reach = math.min(len / 6, (to - from).distance * 0.42);
  return from + dir / len * reach;
}

/// A drawn contour through [pts]. Points in [corners] stay sharp.
///
/// A piece between 2 of its points is one stroke with its own weights.
class Contour {
  Contour(this.pts, {this.corners = const {}, this.closed = true});

  final List<Offset> pts;
  final Set<int> corners;
  final bool closed;

  int get n => pts.length;
  int _i(int i) => closed ? (i % n + n) % n : i.clamp(0, n - 1);
  Offset _p(int i) => pts[_i(i)];

  void _seg(Path path, int i) {
    final p0 = _p(i - 1);
    final p1 = _p(i);
    final p2 = _p(i + 1);
    final p3 = _p(i + 2);
    final c1 = corners.contains(_i(i)) ? p1 : _handle(p1, p2 - p0, p2);
    final c2 = corners.contains(_i(i + 1)) ? p2 : _handle(p2, p1 - p3, p1);
    path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
  }

  Path get path {
    final path = Path()..moveTo(pts[0].dx, pts[0].dy);
    final segs = closed ? n : n - 1;
    for (var i = 0; i < segs; i++) {
      _seg(path, i);
    }
    if (closed) path.close();
    return path;
  }

  /// The open piece from point [from] to point [to]. It wraps when closed.
  Path sub(int from, int to) {
    final count = to > from ? to - from : to - from + n;
    final path = Path()..moveTo(_p(from).dx, _p(from).dy);
    for (var i = 0; i < count; i++) {
      _seg(path, from + i);
    }
    return path;
  }
}

/// A smooth path through [pts]. Points in [corners] stay sharp.
Path smooth(
  List<Offset> pts, {
  bool closed = true,
  Set<int> corners = const {},
}) {
  final p = <Offset>[];
  for (final q in pts) {
    if (corners.isNotEmpty || p.isEmpty || (q - p.last).distance > 0.25) {
      p.add(q);
    }
  }
  if (closed && p.length > 2 && (p.first - p.last).distance <= 0.25) {
    if (corners.isEmpty) p.removeLast();
  }
  return Contour(p, corners: corners, closed: closed).path;
}

double _weightAt(List<double> w, double f) {
  if (w.length == 1) return w[0];
  final x = f.clamp(0.0, 1.0) * (w.length - 1);
  final i = math.min(x.floor(), w.length - 2);
  final t = x - i;
  return mix(w[i], w[i + 1], t * t * (3 - 2 * t));
}

// Points on a line for each unit of its length.
const double _samples = 0.7;

/// The points of [m], and 2 more close to each corner: the share of the length,
/// the place and the way there.
List<(double, Offset, Offset)> _trace(PathMetric m, int least) {
  (double, Offset, Offset) at(double f) {
    final t = m.getTangentForOffset(m.length * f)!;
    return (f, t.position, t.vector);
  }

  final n = math.max(least, (m.length * _samples).round());
  var a = at(0);
  final start = a;
  final all = [a];
  for (var i = 1; i <= n; i++) {
    final next = i == n && m.isClosed ? (1.0, start.$2, start.$3) : at(i / n);
    if ((next.$3 - a.$3).distanceSquared > 0.25) {
      var b = next;
      for (var k = 0; k < 4; k++) {
        final mid = at((a.$1 + b.$1) / 2);
        final late = (b.$3 - mid.$3).distance > (mid.$3 - a.$3).distance;
        late ? a = mid : b = mid;
      }
      all.addAll([a, b]);
    }
    all.add(a = next);
  }
  return all;
}

/// Draws one stroke along [path]. [w] is its weight from start to end.
///
/// The artist sets [w] for each stroke. A 0 opens the line or tapers an end.
void pen(Canvas canvas, Path path, List<double> w, {Color? color}) {
  if ((soft || skin == Skin.flat || skin == Skin.brush) && color == null) {
    return;
  }
  final paint = Paint()..color = color ?? ink;
  for (final m in path.computeMetrics()) {
    if (m.length < 0.5) continue;
    final at = _trace(m, 8);
    _strips(canvas, paint, at, [
      for (final (f, _, _) in at) _weightAt(w, f) * _lineScale,
    ]);
  }
}

/// Fills the stroke through the points [at], [ws] wide.
void _strips(
  Canvas canvas,
  Paint paint,
  List<(double, Offset, Offset)> at,
  List<double> ws,
) {
  const min = 0.14;
  final last = at.length - 1;
  Offset side(int i, double share) {
    final (_, c, way) = at[i];
    return c + Offset(way.dy, -way.dx) * (ws[i] * share);
  }

  var from = 0;
  while (from <= last) {
    while (from <= last && ws[from] < min) {
      from++;
    }
    var to = from;
    while (to <= last && ws[to] >= min) {
      to++;
    }
    if (to - from >= 2) {
      final strip = [
        for (var i = from; i < to; i++) side(i, 0.5),
        for (var i = to - 1; i >= from; i--) side(i, -0.5),
      ];
      canvas.drawPath(Path()..addPolygon(strip, true), paint);
      for (var i = from; i < to; i++) {
        final hard =
            i > from && (at[i].$3 - at[i - 1].$3).distanceSquared > 0.0625;
        if (hard || i == from || i == to - 1) {
          canvas.drawCircle(at[i].$2, ws[i] / 2, paint);
        }
      }
    }
    from = to;
  }
}

/// The line round a closed [path]: thin in the light, heavy away from it.
void rim(Canvas canvas, Path path, {double scale = 1}) {
  if (soft || skin == Skin.flat || skin == Skin.pencil) return;
  final mid = path.getBounds().center;
  for (final m in path.computeMetrics()) {
    if (m.length < 0.5) continue;
    final at = _trace(m, 60);
    var area = 0.0;
    for (var i = 1; i < at.length; i++) {
      final a = at[i - 1].$2;
      final b = at[i].$2;
      area += a.dx * b.dy - b.dx * a.dy;
    }
    final w = [
      for (final (_, _, way) in at)
        scale *
            _lineScale *
            mix(
              1.3,
              3.4,
              smoothstep(
                -0.7,
                0.8,
                (way.dy * toLight.dx - way.dx * toLight.dy) * -area.sign,
              ),
            ),
    ];
    if (skin == Skin.brush) {
      final wet = Paint()..color = ink;
      for (var pass = 0; pass < 4; pass++) {
        final line = brushLine(at, w, mid, pass, scale * _lineScale);
        _strips(canvas, wet, line.$1, line.$2);
      }
      continue;
    }
    _strips(canvas, Paint()..color = ink, at, [
      for (final (i, v) in w.indexed)
        if (skin == Skin.cut) knife(v, at[i].$2 - mid) else v,
    ]);
  }
}

/// A stroke through [pts] with the weights [w].
void penPts(
  Canvas canvas,
  List<Offset> pts,
  List<double> w, {
  Color? color,
  Set<int> corners = const {},
}) => pen(
  canvas,
  Contour(pts, closed: false, corners: corners).path,
  w,
  color: color,
);

/// A mark on a part. In pencil it gets its own strokes in its own colour.
void mark(Canvas canvas, Path path, Color color, [double? alpha]) {
  if (skin == Skin.pencil) return crayon(canvas, path, color, alpha ?? 1);
  final c = tint(color);
  canvas.drawPath(
    path,
    Paint()..color = alpha == null ? c : c.withValues(alpha: alpha),
  );
}

/// A round [mark].
void speck(Canvas canvas, Offset at, double r, Color color) =>
    skin == Skin.pencil
    ? crayon(
        canvas,
        Path()..addOval(Rect.fromCircle(center: at, radius: r)),
        color,
        1,
      )
    : canvas.drawCircle(at, r, Paint()..color = tint(color));

/// Fills [path] and paints [shade] and [marks] inside it. It draws no line.
void tone(
  Canvas canvas,
  Path path,
  Color fill, {
  Path? shade,
  Color? shadeColor,
  void Function()? marks,
}) {
  if (skin != Skin.ink) {
    return _wornTone(canvas, path, fill, shade, shadeColor, marks);
  }
  canvas.drawPath(path, Paint()..color = fill);
  if (shade == null && marks == null) return;
  canvas
    ..save()
    ..clipPath(path);
  if (shade != null) {
    canvas.drawPath(shade, Paint()..color = shadeColor ?? shadeOf(fill));
  }
  marks?.call();
  canvas.restore();
}

/// A [tone] in each skin but the ink one.
void _wornTone(
  Canvas canvas,
  Path path,
  Color fill,
  Path? shade,
  Color? shadeColor,
  void Function()? marks,
) {
  if (skin == Skin.pencil) {
    return shadePart(canvas, path, strong(fill), marks: marks);
  }
  final box = path.getBounds();
  skin == Skin.brush
      ? wetPart(canvas, path, fill)
      : canvas.drawPath(path, fillOf(fill, box, toLight));
  canvas
    ..save()
    ..clipPath(path);
  final under = shadeColor ?? shadeOf(tint(fill));
  if (shade != null && (skin == Skin.flat || skin == Skin.grove)) {
    canvas.drawPath(
      shade,
      Paint()
        ..color = shadeColor == null
            ? under
            : tint(shadeColor).withValues(alpha: soft ? 0.7 : 1),
    );
  } else if (shade != null && skin == Skin.cut && !isBody(fill)) {
    canvas.drawPath(shade, Paint()..color = ink);
  }
  canvas.save();
  marks?.call();
  canvas.restore();
  if (skin == Skin.gradient) {
    canvas.drawPath(
      crescent(path, -math.min<double>(box.shortestSide * 0.035, 3)),
      rimLight(fill),
    );
  }
  canvas.restore();
}

/// One section of a body form: half width, front depth, back depth.
class Sec {
  const Sec(this.y, this.rx, this.rf, this.rb);
  final double y;
  final double rx;
  final double rf;
  final double rb;
}

/// A round body form that turns. Features sit on it by angle and height.
class Form {
  Form(
    this.secs, {
    required this.origin,
    required this.yaw,
    this.tilt = 0,
    this.k = pitch,
    this.capTop = 0,
    this.capBot = 0,
    this.rounded = false,
  });

  final List<Sec> secs;
  final Offset origin;
  final double yaw;
  final double tilt;
  final double k;
  final double capTop;
  final double capBot;

  /// For a rounded form with no surface marks that show the curve.
  final bool rounded;

  double get bottom => secs.first.y - capBot;
  double get top => secs.last.y + capTop;

  double _h(double Function(Sec) v, double y) {
    var i = 0;
    while (i < secs.length - 2 && y > secs[i + 1].y) {
      i++;
    }
    final a = secs[i];
    final b = secs[i + 1];
    double slope(int j) {
      if (j == 0) {
        final p = secs[0];
        final q = secs[1];
        return capBot > 0 ? 0 : (v(q) - v(p)) / (q.y - p.y);
      }
      if (j == secs.length - 1) {
        final p = secs[j - 1];
        final q = secs[j];
        return (v(q) - v(p)) / (q.y - p.y);
      }
      final p = secs[j - 1];
      final q = secs[j + 1];
      return (v(q) - v(p)) / (q.y - p.y);
    }

    final h = b.y - a.y;
    final t = ((y - a.y) / h).clamp(0.0, 1.0);
    final t2 = t * t;
    final t3 = t2 * t;
    return (2 * t3 - 3 * t2 + 1) * v(a) +
        (t3 - 2 * t2 + t) * h * slope(i) +
        (-2 * t3 + 3 * t2) * v(b) +
        (t3 - t2) * h * slope(i + 1);
  }

  Sec? _last;

  /// The section at height [y]. It keeps the last one: callers repeat [y].
  Sec sec(double y) => _last?.y == y ? _last! : _last = _secAt(y);

  Sec _secAt(double y) {
    final lo = secs.first;
    final hi = secs.last;
    if (y > hi.y || y < lo.y) {
      final e = y > hi.y ? hi : lo;
      final cap = y > hi.y ? capTop : capBot;
      final t = cap <= 0 ? 1.0 : ((y - e.y).abs() / cap).clamp(0.0, 1.0);
      final f = math.sqrt(1 - t * t);
      return Sec(y, e.rx * f, e.rf * f, e.rb * f);
    }
    return Sec(y, _h((s) => s.rx, y), _h((s) => s.rf, y), _h((s) => s.rb, y));
  }

  /// A point of the form space on the screen.
  Offset pt(double x, double y, double z) {
    final c = cosD(yaw);
    final s = sinD(yaw);
    return origin + rot(Offset(x * c + z * s, -y + k * (z * c - x * s)), tilt);
  }

  /// The point on the surface at angle [a] and height [y].
  Offset on(double a, double y, [double lift = 0]) {
    final p = _at(a, y, lift);
    return pt(p.x, p.y, p.z);
  }

  V3 _at(double a, double y, [double lift = 0]) {
    final s = sec(y);
    final ca = cosD(a);
    final sa = sinD(a);
    final r = ca >= 0 ? s.rf : s.rb;
    return V3((s.rx + lift) * sa, y, (r + lift) * ca);
  }

  /// The angle [a] from the middle of the seen side. 0 faces the viewer.
  double rel(double a) => wrap(a + yaw);

  double aRight(double y) {
    final s = sec(y);
    final sn = sinD(yaw);
    return deg(math.atan2(s.rx * cosD(yaw), (sn >= 0 ? s.rf : s.rb) * sn));
  }

  /// The left end of the seen side. It is below [aRight], with no wrap.
  double aLeft(double y) {
    final s = sec(y);
    final sn = sinD(yaw);
    final r = aRight(y);
    final l = math.atan2(-s.rx * cosD(yaw), -(sn >= 0 ? s.rb : s.rf) * sn);
    return r - (r - deg(l)) % 360;
  }

  static double wrap(double a) {
    var v = a % 360;
    if (v > 180) v -= 360;
    return v;
  }

  bool sees(double a, double y, [double margin = 0]) {
    final r = aRight(y);
    final d = (r - a) % 360;
    return d >= -margin && d <= r - aLeft(y) + margin || d >= 360 - margin;
  }

  /// [a] as an angle of the seen side, or the nearer end of that side.
  double clampA(double a, double y) {
    final r = aRight(y);
    final l = aLeft(y);
    final d = (r - a) % 360;
    if (d <= r - l) return r - d;
    return d - (r - l) <= 360 - d ? l : r;
  }

  List<double> _levels(int n) => [
    for (var i = 0; i <= n; i++)
      mix(bottom, top, 0.5 - 0.5 * math.cos(math.pi * i / n)),
  ];

  /// The 2 sides of the outline, each from the bottom to the top.
  List<Offset> side({required bool left}) => [
    for (final y in _levels(30)) on(left ? aLeft(y) : aRight(y), y),
  ];

  /// The front edge of the form at height [y], from right to left.
  List<Offset> rimArc(double y, {int n = 12}) {
    final l = aLeft(y);
    final r = aRight(y);
    return [for (var i = 1; i < n; i++) on(mix(r, l, i / n), y)];
  }

  /// The outline as strokes: left side, top, right side, bottom.
  Outline outline() {
    final l = side(left: true);
    final r = side(left: false).reversed.toList();
    final pts = <Offset>[...l];
    final topL = l.length - 1;
    if ((pts.last - r.first).distance < 0.3) r.removeAt(0);
    final topR = pts.length - 1;
    pts.addAll(r);
    var botR = pts.length - 1;
    if (sec(bottom).rx > 1) {
      pts.addAll(rimArc(bottom));
    } else if ((pts.last - pts.first).distance < 0.3) {
      pts.removeLast();
      botR = pts.length;
    }
    return Outline(Contour(pts), topL, topR, botR);
  }

  /// The angle at height [y] where the light leaves the form.
  double termA(double y) {
    final s = sec(y);
    final l = rad(_lightTurn - yaw);
    final way = lightDir.x.sign;
    final lx = math.sin(l) * way;
    final lz = math.cos(l) * way;
    var a = math.atan2(-lz * s.rx, lx * s.rf);
    if (math.cos(a) < 0) a = math.atan2(-lz * s.rx, lx * s.rb);
    return clampA(deg(a), y);
  }

  /// The one shade shape: the side away from the light and the underside.
  ///
  /// Its edge is a line on the surface, so it changes when the form turns.
  /// With [bare] no part of it is on the top line.
  Path shade({
    double under = 0.5,
    double foot = 0.3,
    double crown = 0.72,
    bool bare = false,
  }) {
    final right = lightDir.x < 0;
    final edge = <Offset>[];
    final term = <Offset>[];
    for (final y in _levels(30)) {
      final t = (y - bottom) / (top - bottom);
      final far = right ? aRight(y) : aLeft(y);
      final near = right ? aLeft(y) : aRight(y);
      final end = smoothstep(crown, 1, t);
      final a0 = mix(termA(y), far, end);
      final a = mix(a0, near, under * (1 - smoothstep(0, foot, t)));
      final e = on(far, y);
      edge.add(
        e + (e - on(near, y)) * 0.1 - toLight * (bare ? 2.8 * (1 - end) : 2.8),
      );
      term.add(on(a, y));
    }
    return smooth([...edge, ...term.reversed]);
  }

  /// The place of the sheen: the surface there faces the light, a little
  /// to the viewer, so it stays when the form turns.
  Offset get gleam {
    final z = lightDir.z + 0.1;
    final flat = Offset(lightDir.x, z).distance;
    final y = _levels(
      60,
    ).firstWhere((y) => sec(y).rx - sec(y + 0.5).rx > 0.5 * lightDir.y / flat);
    final s = sec(y);
    final l = math.atan2(lightDir.x, z) - rad(yaw);
    final r = math.cos(l) >= 0 ? s.rf : s.rb;
    return on(deg(math.atan2(s.rx * math.sin(l), r * math.cos(l))), y);
  }

  /// The one sheen, if the form is [rounded].
  void sheen(Canvas canvas, Color color) {
    if (!rounded || skin == Skin.pencil) return;
    final len = secs.map((s) => s.rx).reduce(math.max) * 0.36;
    canvas
      ..save()
      ..translate(gleam.dx, gleam.dy)
      ..rotate(toLight.direction + math.pi / 2);
    final oval = _oval(0, 0, len / 2, len / 4);
    canvas
      ..drawOval(
        oval,
        Paint()
          ..color = tint(color)
          ..maskFilter = skin == Skin.brush
              ? const MaskFilter.blur(BlurStyle.normal, 2.5)
              : null,
      )
      ..restore();
  }

  /// A closed shape on the surface from [a, y] points.
  Path patch(List<List<double>> pts) =>
      smooth([for (final p in pts) on(clampA(p[0], p[1]), p[1])]);

  /// An open line on the surface from [a, y] points.
  Path curve(List<List<double>> pts) => smooth([
    for (final p in pts) on(clampA(p[0], p[1]), p[1]),
  ], closed: false);

  /// A round mark of [w] x [h] units at angle [a], as [a, y] points.
  List<List<double>> spot(double a, double y, double w, double h) {
    final s = sec(y);
    final da = deg(w / 2 / math.max((s.rx + s.rf) / 2, 1));
    return [
      for (var i = 0; i < 8; i++)
        [a + sinD(45.0 * i) * da, y + cosD(45.0 * i) * h / 2],
    ];
  }

  /// An oval of [w] x [h] units that lies on the surface at angle [a], and its
  /// smaller width on the screen. The width is below 0 on the far side.
  (Path, double) disc(double a, double y, double w, double h) {
    const e = 0.1;
    Offset flat(V3 d) => pt(d.x, d.y, d.z) * (1 / d.length) - origin / d.length;
    final u = flat(_at(a + e, y) - _at(a - e, y)) * w;
    final v = flat(_at(a, y + e) - _at(a, y - e)) * h;
    final area = u.dy * v.dx - u.dx * v.dy;
    final c = on(a, y);
    final path = smooth([
      for (var i = 0; i < 360; i += 45)
        c + u * (sinD(i * 1.0) / 2) + v * (cosD(i * 1.0) / 2),
    ]);
    return (path, area / math.max(u.distance, v.distance));
  }

  /// The middle of a flat mark [w] wide at angle [a], and its width share.
  /// Near the edge [share] goes over to the width that the surface shows.
  (Offset, double) facing(double a, double y, double w, double share) {
    final c = on(a, y);
    final turn = rel(a).abs();
    final h = deg(w / 2 / sec(y).rx);
    if (turn > 120) return (c, 0);
    final l = on(clampA(a - h, y), y);
    final r = on(clampA(a + h, y), y);
    final t = smoothstep(_faceTurn, 80, turn);
    return (
      Offset.lerp(c, (l + r) / 2, t)!,
      mix(share, (r - l).distance / w, t),
    );
  }

  /// The root of a limb at angle [a] and height [y].
  ///
  /// It stays [inset] units inside the outline in each view.
  Offset root(double a, double y, double inset) {
    final p = on(a, y);
    final l = on(aLeft(y), y);
    final r = on(aRight(y), y);
    final m = (inset / (r - l).distance).clamp(0.0, 0.5);
    final t = ((p.dx - l.dx) / (r.dx - l.dx)).clamp(m, 1 - m);
    return Offset(mix(l.dx, r.dx, t), mix(l.dy, r.dy, t));
  }
}

// The largest turn of a face mark in the three-quarter view.
const double _faceTurn = 58;
const double _faceLine = 0.03;
const double _shutBelow = 0.14;
const double _tongueFrom = 0.45;
const double _gazeReach = 20;
const double _wowGrowth = 0.12;

/// A mark on a form: its angle, height, width and length.
typedef Mark = (double, double, double, double);

/// Flat ovals on the surface of [f]. Each fades out when it is almost a line.
void drawMarks(Canvas canvas, Form f, List<Mark> marks, Color color) {
  for (final (a, y, w, h) in marks) {
    final (path, wide) = f.disc(a, y, w, h);
    final alpha = smoothstep(0.1, 0.5, wide / math.min(w, h));
    if (alpha == 0) continue;
    mark(canvas, path, color, alpha);
  }
}

/// Back marks: an angle, then the height above [mouthY], the width and the
/// length as shares of the half width of [f] there.
List<Mark> backMarksOn(Form f, double mouthY, List<Mark> shares) {
  final unit = f.sec(mouthY).rx;
  return [
    for (final (a, up, w, h) in shares)
      (a, mouthY + up * unit, w * unit, h * unit),
  ];
}

/// The outline of a form as 4 strokes.
class Outline {
  const Outline(this.contour, this.topL, this.topR, this.botR);
  final Contour contour;
  final int topL;
  final int topR;
  final int botR;
  Path get path => contour.path;
  Path get left => contour.sub(0, topL);
  Path get right => contour.sub(topR, botR);
  Path get bottom => contour.sub(botR, 0);
}

/// The outline of round lobes that grow together.
///
/// Exact arcs: Path.combine is slow, and it drops a lobe at a few angles.
Path puff(List<(Offset, double)> lobes) {
  const round = math.pi * 2;
  const tiny = 1e-6;
  final path = Path();
  final arcs = <(Rect, Offset, Offset, double, double)>[];
  for (final (i, (c, r)) in lobes.indexed) {
    // The angles of this circle inside each other lobe: a start and a length.
    final hid = <(double, double)>[];
    var gone = false;
    for (final (j, (at, r2)) in lobes.indexed) {
      final d = (at - c).distance;
      if (i == j || d >= r + r2 || d < r - r2) continue;
      if (d <= r2 - r) {
        if (d < r2 - r || r < r2 || j < i) gone = true;
        continue;
      }
      final half = math.acos(
        ((d * d + r * r - r2 * r2) / (2 * d * r)).clamp(-1.0, 1.0),
      );
      hid.add((((at - c).direction - half) % round, half * 2));
    }
    if (gone) continue;
    final box = Rect.fromCircle(center: c, radius: r);
    if (hid.isEmpty) {
      path.addOval(box);
      continue;
    }
    hid.sort((a, b) => a.$1.compareTo(b.$1));
    var a = hid.map((h) => h.$1 + h.$2).reduce(math.max) - round;
    for (final (from, long) in hid) {
      if (from - a > tiny) {
        final start = c + Offset.fromDirection(a, r);
        arcs.add((box, start, c + Offset.fromDirection(from, r), a, from - a));
      }
      a = math.max(a, from + long);
    }
  }
  while (arcs.isNotEmpty) {
    // From the middle of an arc, so that no line starts in a corner.
    final first = arcs.removeLast();
    final half = first.$5 / 2;
    path.arcTo(first.$1, first.$4 + half, half, true);
    var end = first.$3;
    while (true) {
      double far((Rect, Offset, Offset, double, double) a) =>
          (a.$2 - end).distanceSquared;
      final next = arcs.fold(first, (a, b) => far(b) < far(a) ? b : a);
      if (next == first) break;
      arcs.remove(next);
      path.arcTo(next.$1, next.$4, next.$5, false);
      end = next.$3;
    }
    path
      ..arcTo(first.$1, first.$4, half, false)
      ..close();
  }
  return path;
}

Path minus(Path a, Path b) => Path.combine(PathOperation.difference, a, b);

Offset unit(Offset d) =>
    d.distance < 1e-6 ? const Offset(1, 0) : d / d.distance;
Offset normal(Offset u) => Offset(-u.dy, u.dx);
double dot(Offset a, Offset b) => a.dx * b.dx + a.dy * b.dy;
double cosD(double d) => math.cos(rad(d));
double sinD(double d) => math.sin(rad(d));

/// The bone lengths of an arm and its half width at the shoulder, the elbow
/// and the hand. A [fin] has straight sides from the shoulder to the tip.
class ArmSpec {
  const ArmSpec(this.l1, this.l2, this.w0, this.w1, this.w2) : fin = false;
  const ArmSpec.fin(this.l1, this.l2, this.w0, this.w2)
    : w1 = (w0 + w2) / 2,
      fin = true;
  final bool fin;
  final double l1;
  final double l2;
  final double w0;
  final double w1;
  final double w2;

  /// The arm that points at the viewer by [share]: its hand is nearer and so
  /// larger.
  ArmSpec near(double share) {
    final from = mix(w0, _handSize * 0.55, share);
    final to = mix(w2, _handSize, share);
    return fin
        ? ArmSpec.fin(l1, l2, from, to)
        : ArmSpec(l1, l2, from, mix(w1, (from + to) / 2, share), to);
  }

  double width(double t) => fin
      ? mix(w0, w2, t)
      : t < 0.5
      ? mix(w0, w1, smoothstep(0, 0.5, t))
      : mix(w1, w2, smoothstep(0.5, 1, t));
}

const int _dabs = 72;
// The far arm slides behind the body while its part outside goes from the first
// share to the second, [_tuckWay] units in all.
const double _leastArm = 1 / 3;
const double _noArm = 0.1;
const double _tuckWay = 14;
const double _thinArm = 2.5;
const double _armLine = 1.25;
final Offset _armHeavy = toLight * -0.55;

/// One arm on the screen: its joints and its tone.
class ArmView {
  const ArmView(this.s, this.e, this.w, this.spec, this.dark, [this.from = 0]);
  final Offset s;
  final Offset e;
  final Offset w;
  final ArmSpec spec;

  /// 0 = the arm is in the light, 1 = it is all in shade.
  final double dark;

  /// The drawn part starts here: 0 = the shoulder, 1 = the hand.
  final double from;

  ArmView cut(double from) => ArmView(s, e, w, spec, dark, from);

  Offset at(double t) {
    final q = 1 - t;
    final mid = e * 1.5 - (s + w) * 0.25;
    return s * (q * q) + mid * (2 * q * t) + w * (t * t);
  }

  ArmView move(double dx) {
    final d = Offset(dx, 0);
    return ArmView(s + d, e + d, w + d, spec, dark, from);
  }

  /// The part of the arm with its middle line outside [body].
  double shown(Path body) {
    const n = 24;
    bool out(double t) => !body.contains(at(t));
    var sum = 0.0;
    var was = out(0);
    for (var i = 1; i <= n; i++) {
      final now = out(i / n);
      var a = (i - 1) / n;
      var b = i / n;
      if (was == now) {
        if (now) sum += b - a;
      } else {
        for (var k = 0; k < 6; k++) {
          final mid = (a + b) / 2;
          out(mid) == was ? a = mid : b = mid;
        }
        sum += was ? a - (i - 1) / n : i / n - b;
      }
      was = now;
    }
    return sum;
  }

  /// True if more than a thin line of the arm shows on the side [way] of [body].
  bool peeks(Path body, double way) {
    for (var i = 0; i <= _dabs; i++) {
      final out = way * (spec.width(i / _dabs) - _thinArm);
      if (!body.contains(at(i / _dabs) + Offset(out, 0))) return true;
    }
    return false;
  }

  /// 0 = the arm behind [body] is in its place, 1 = it is all behind it.
  double tuck(Path body) =>
      ((shown(body) - _leastArm) / (_noArm - _leastArm)).clamp(0.0, 1.0);

  /// The place nearest to the hand where the middle line is inside [body].
  double inside(Path body) {
    var i = _dabs;
    while (i > 0 && !body.contains(at(i / _dabs))) {
      i--;
    }
    return i / _dabs;
  }

  /// Where the part before [body] starts, for the share [out] of the change
  /// from behind the body to before it.
  double partFrom(Path body, double out) =>
      (inside(body) + spec.width(1) * 1.3 / (w - s).distance) * (1 - out);

  /// The number of straight parts in [shape].
  int get steps {
    final long = (e - s).distance + (w - e).distance;
    return (long / math.min(spec.w0, spec.w2) * 2.5).ceil().clamp(24, _dabs);
  }

  /// The arm as a row of discs with straight sides between them.
  ///
  /// A foreshortened arm becomes one clean disc. With [line] it is the
  /// larger shape under the fill.
  Path shape({bool line = false}) {
    final path = Path();
    final n = steps;
    var last = Offset.zero;
    var wide = 0.0;
    for (var i = 0; i <= n; i++) {
      final t = mix(from, math.max(from, 1), i / n);
      final ink = line ? mix(0.8, 1, smoothstep(0.1, 0.4, t)) : 0.0;
      final grow = line ? mix(-0.8, _armLine * _lineScale, ink) : 0.0;
      final c = at(t) + _armHeavy * (ink * _lineScale);
      final r = spec.width(t) + grow;
      path.addOval(Rect.fromCircle(center: c, radius: r));
      if (i > 0) {
        final out = normal(unit(c - last));
        final a = out * wide;
        final b = out * r;
        path.addPolygon([last - a, c - b, c + b, last + a], true);
      }
      last = c;
      wide = r;
    }
    return path;
  }

  void draw(Canvas canvas, Color lit, Color shade) =>
      drawLimbs(canvas, [this], lit, shade);
}

void _duskyLimbs(
  Canvas canvas,
  List<ArmView> limbs,
  Path fill,
  Path Function({bool line}) all,
  Color lit,
  double dark,
) {
  final body = isBody(lit);
  final c = tint(lit);
  if (skin == Skin.brush) {
    final thread = lit.toARGB32() == 0xFFFFF3DC;
    if (!thread) {
      final low = fill.shift(toLight * -limbs.first.spec.w1 * 0.24);
      canvas
        ..drawPath(low, Paint()..color = ink)
        ..drawPath(fill, Paint()..color = const Color(0xFFFFFFFF));
    }
    final wash = thread ? const Color(0xFFC79A78) : lit;
    return wetPart(canvas, fill, wash);
  }
  if (skin == Skin.cut) {
    canvas
      ..drawPath(all(line: true), Paint()..color = ink)
      ..drawPath(
        fill.shift(toLight * -limbs.first.spec.w1 * 0.28),
        Paint()..color = ink,
      );
  }
  final paint = Paint()
    ..color = skin == Skin.flat && body
        ? Color.lerp(c, const Color(0xFFB79AC0), 0.28)!
        : c;
  canvas
    ..drawPath(fill, paint)
    ..save()
    ..clipPath(fill);
  if (skin == Skin.cut) {
    canvas
      ..drawPath(fill, Paint()..color = ink)
      ..drawPath(fill.shift(toLight * (limbs.first.spec.w1 * 0.4)), paint);
  } else if (!body) {
    canvas
      ..drawPath(fill, Paint()..color = shadeOf(c))
      ..drawPath(fill.shift(toLight * (limbs.first.spec.w1 * 0.7)), paint);
  }
  canvas.restore();
}

/// The line, the fill and one hard shade of [limbs] that grow together.
void drawLimbs(Canvas canvas, List<ArmView> limbs, Color lit, Color shade) {
  Path all({bool line = false}) {
    if (limbs.length == 1) return limbs.single.shape(line: line);
    final path = Path();
    for (final limb in limbs) {
      path.addPath(limb.shape(line: line), Offset.zero);
    }
    return path;
  }

  final fill = all();
  if (skin != Skin.ink) {
    final box = fill.getBounds();
    final dark = limbs.first.dark;
    if (dusky || skin == Skin.cut || skin == Skin.brush) {
      return _duskyLimbs(canvas, limbs, fill, all, lit, dark);
    }
    if (skin == Skin.pencil) {
      return shadePart(canvas, fill, strong(lit), dark: dark);
    }
    canvas
      ..saveLayer(null, Paint())
      ..drawPath(fill, limbOf(lit, box, toLight, math.max(dark, 0.45)))
      ..clipPath(fill);
    final hand = handOf(lit);
    if (hand != null) {
      final limb = limbs.first;
      final r = limb.spec.width(1);
      canvas.drawCircle(limb.at(1), r * 1.7, Paint()..color = hand);
    }
    canvas.restore();
    return;
  }
  final light = toLight * mix(limbs.first.spec.w1 * 0.7, 50, limbs.first.dark);
  // One layer, so that a clip leaves no trace of the line.
  canvas
    ..saveLayer(null, Paint())
    ..drawPath(all(line: true), Paint()..color = ink)
    ..drawPath(fill, Paint()..color = shade)
    ..clipPath(fill)
    ..drawPath(fill.shift(light), Paint()..color = lit)
    ..restore();
}

/// The foot of the app: one oval of [size] on [sole], turned by [deg].
Path footPath(Offset sole, double deg, Size size, double yaw) {
  final sn = sinD(yaw);
  // A foot that points at the viewer or away is shorter.
  final rx = size.width / 2 * mix(0.86, 1, sn.abs());
  final ry = size.height / 2;
  final c = sole + Offset(0, -ry);
  // The toe side is longer.
  double x(double v) => v * (v * sn > 0 ? 1 + 0.3 * sn.abs() : 1);
  // From the lowest point round the oval.
  return smooth([
    for (var i = 0; i < 10; i++)
      c + rot(Offset(x(-rx * sinD(36.0 * i)), ry * cosD(36.0 * i)), deg),
  ]);
}

void _drawFoot(
  Canvas canvas,
  Path foot,
  Size size,
  Color fill,
  Color shade,
  double dark,
) {
  final w = mix(size.height / 2 * 0.55, size.width * 1.5, dark);
  tone(canvas, foot, fill, shade: crescent(foot, w), shadeColor: shade);
  rim(canvas, foot);
}

Paint _line(double w) => Paint()
  ..color = dusky ? paper : ink
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

Rect _oval(double x, double y, double rx, double ry) =>
    Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2);

/// The width share of an eye or a cheek at angle [a].
double _flat(Form f, double a) =>
    math.pow(math.max(cosD(f.rel(a)), 0), 0.6).toDouble();

/// A star with 4 points and 4 waists. At [star] 0 it is a circle.
Path glint(Offset c, double radius, double star) {
  final tip = radius * mix(1, 1.75, star);
  final waist = radius * mix(math.sqrt2, 0.3, star);
  final path = Path()..moveTo(c.dx, c.dy - tip);
  for (var a = -90.0; a < 270; a += 90) {
    final m = c + polar(a + 45, waist);
    final e = c + polar(a + 90, tip);
    path.quadraticBezierTo(m.dx, m.dy, e.dx, e.dy);
  }
  return path..close();
}

/// The eye of the app face, [w] wide, on the form. [side] is -1 or +1.
///
/// The layers are in the eye units of the app: 176 wide, centre 100, 122.
/// An eye that turns away gets narrower. [open] is the height share. Below
/// [_shutBelow] the eye is a line, from the blink curve to the [arch] of a smile.
/// [laugh] turns the arch into a chevron that points to the other eye.
void drawEye(
  Canvas canvas,
  Form f,
  double a,
  double y,
  double w,
  double side, {
  required Color bead,
  required Color glow,
  double open = 1,
  double arch = 0,
  double laugh = 0,
  Offset gaze = Offset.zero,
  double star = 0,
  bool lash = false,
}) {
  final (c, wide) = f.facing(a, y, w, _flat(f, a));
  if (wide < _faceLine) return;
  final k = w / 176;
  canvas
    ..save()
    ..translate(c.dx, c.dy)
    ..rotate(rad(f.tilt))
    ..scale(k * wide, k)
    ..translate(-100, -122);
  if (open < _shutBelow) {
    final ends = mix(126, 138, arch);
    final bend = mix(150, 52, arch);
    final line = Path()..moveTo(mix(26, 36, laugh), mix(ends, 147, laugh));
    if (laugh == 0) {
      line.quadraticBezierTo(100, bend, 174, ends);
    } else {
      final high = (ends + bend) / 2;
      final y = mix(high, 122, laugh);
      final end = mix(174, 164, laugh);
      final near = mix(63, 68, laugh);
      line
        ..quadraticBezierTo(near, y, 100, mix(high, 97, laugh))
        ..quadraticBezierTo(200 - near, y, end, mix(ends, 147, laugh));
      canvas
        ..translate(100, 122)
        ..rotate(rad(-90 * side * laugh))
        ..translate(-100, -122);
    }
    skin == Skin.pencil
        ? sketch(canvas, line, ink, 26)
        : canvas.drawPath(line, _line(32));
  } else {
    if (skin != Skin.pencil && skin != Skin.ink) {
      final look = gaze / math.max(gaze.distance, 1) * _gazeReach;
      canvas
        ..translate(0, 122)
        ..scale(1, open)
        ..translate(0, -122)
        ..drawOval(
          skin == Skin.grove
              ? _oval(100, 122, 46, 80)
              : _oval(100, 122, dusky ? 74 : 62, dusky ? 90 : 84),
          Paint()..color = dusky ? paper : ink,
        );
      if (dusky) {
        canvas.drawOval(
          _oval(100 + look.dx, 126 + look.dy, 46, 62),
          Paint()..color = ink,
        );
      }
      if (skin != Skin.grove || star > 0) {
        canvas.drawPath(
          glint(Offset(118, dusky ? 100 : 84) + look, dusky ? 19 : 25, star),
          Paint()..color = eyeWhite,
        );
      }
      canvas.restore();
      return;
    }
    final opening = _oval(100, 122, 82, 88);
    final look = gaze / math.max(gaze.distance, 1) * _gazeReach;
    final white = Paint()..color = eyeWhite;
    if (open < 1) {
      canvas
        ..translate(0, 122)
        ..scale(1, open)
        ..translate(0, -122);
    }
    if (skin == Skin.pencil) {
      strokeEye(canvas, opening, bead, glow, ink, side, lash, look, star);
      return canvas.restore();
    }
    canvas
      ..drawOval(opening, white)
      ..save()
      ..clipPath(Path()..addOval(opening))
      ..translate(look.dx - side * 5, look.dy)
      ..drawOval(_oval(100, 122, 76, 86), Paint()..color = bead)
      ..drawOval(
        _oval(100, 122, 70, 80),
        Paint()..color = Color.lerp(bead, glow, 0.16)!,
      )
      ..drawOval(
        _oval(100, 166, 50, 34),
        Paint()..color = glow.withValues(alpha: 0.45),
      )
      ..drawOval(_oval(100, 118, 34, 44), Paint()..color = bead)
      ..drawOval(
        _oval(100, 34, 100, 44),
        Paint()..color = ink.withValues(alpha: 0.6),
      );
    for (final (at, r) in const [
      (Offset(72, 92), 28.0),
      (Offset(126, 154), 14.0),
    ]) {
      star == 0
          ? canvas.drawCircle(at, r, white)
          : canvas.drawPath(glint(at, r, star), white);
    }
    canvas
      ..restore()
      ..drawOval(opening, _line(lash ? 8.4 : 14));
    if (lash) {
      final corner = Offset(100 + side * 79.6, 100.7);
      canvas
        ..drawArc(opening, rad(194.4), rad(151.2), false, _line(20))
        ..drawLine(corner, corner + Offset(side * 20, -12), _line(12));
    }
  }
  canvas.restore();
}

const Color _blush = Color(0x50FC9078);
const Color _redBlush = Color(0x98F4604C);

/// The blush: one flat oval under an eye. [red] goes from 0 to 1.
void drawBlush(
  Canvas canvas,
  Form f,
  double a,
  double y,
  double w,
  double h, {
  double red = 0,
}) {
  if (f.rel(a).abs() > 120) return;
  if (skin == Skin.pencil) {
    return rouge(canvas, f.patch(f.spot(a, y, w, h)), red);
  }
  canvas.drawPath(
    f.patch(f.spot(a, y, w, h)),
    Paint()..color = Color.lerp(_blush, _redBlush, red)!,
  );
}

/// The 3 blush lines of a happy face, on the cheek of [drawBlush].
void drawBlushLines(
  Canvas canvas,
  Form f,
  double a,
  double y,
  double w,
  double smile,
) {
  final (c, wide) = f.facing(a, y, w, _flat(f, a));
  final k = w / 13;
  final seen = smoothstep(0.25, 0.5, wide) * smile;
  if (seen == 0) return;
  final line = _line(0.75)
    ..color = const Color(0xFFE8705A).withValues(alpha: 0.7 * seen);
  canvas
    ..save()
    ..translate(c.dx, c.dy)
    ..rotate(rad(f.tilt))
    ..scale(k * wide, k);
  for (final x in const [-1.8, 0.0, 1.8]) {
    canvas.drawLine(Offset(x + 0.6, -1.3), Offset(x - 0.6, 1.3), line);
  }
  canvas.restore();
}

/// A point of the body space: x to the left of the character, y up,
/// z to the face side. The origin is on the ground under the body centre.
class V3 {
  const V3(this.x, this.y, this.z);
  final double x;
  final double y;
  final double z;
  V3 operator +(V3 o) => V3(x + o.x, y + o.y, z + o.z);
  V3 operator -(V3 o) => V3(x - o.x, y - o.y, z - o.z);
  V3 operator *(double k) => V3(x * k, y * k, z * k);
  double dot(V3 o) => x * o.x + y * o.y + z * o.z;
  double get length => math.sqrt(dot(this));
}

/// The screen place of [p] at [yaw] from the ground point [root], and its
/// depth. A larger depth is nearer to the viewer.
(Offset, double) project(V3 p, double yaw, Offset root) {
  final c = cosD(yaw);
  final s = sinD(yaw);
  final d = p.z * c - p.x * s;
  return (root + Offset(p.x * c + p.z * s, -p.y + pitch * d), d);
}

/// The point of body space that [project] shows at [at], from the ground point,
/// with that [depth].
V3 unproject(Offset at, double yaw, double depth) {
  final c = cosD(yaw);
  final s = sinD(yaw);
  return V3(
    at.dx * c - depth * s,
    pitch * depth - at.dy,
    at.dx * s + depth * c,
  );
}

const double _castSize = 1.6;
double _lineScale = 1;

/// The fixed skeleton of one character. Heights are from the ground.
class Skel {
  const Skel({
    required this.base,
    required this.shoulderX,
    required this.shoulderY,
    required this.hipX,
    required this.hipZ,
    required this.leg,
    required this.arm,
    required this.foot,
    this.size = _castSize,
    this.bedSize = 1,
  });

  /// The height of the body form origin when the character stands.
  final double base;
  final double shoulderX;
  final double shoulderY;
  final double hipX;
  final double hipZ;

  /// Thigh plus shin, equal. The character stands with bent knees.
  final double leg;
  final ArmSpec arm;
  final Size foot;

  /// The scale of the whole character. The line weight does not follow it.
  final double size;

  /// The share of [size] in the hammock. A wide character is smaller there, so
  /// that it fits between the posts.
  final double bedSize;

  double sizeOf(Pose p) => size * mix(1, bedSize, p.inBed);
}

/// The joint limits in degrees.
const double swingBack = 25;
const double swingFront = 60;
const double liftMax = 160;
const double bendMax = 120;
const double hipMax = 50;
const double crossMax = 25;
const double kneeMax = 150;

/// The knee bend of a character that stands.
const double standKnee = 90;

/// The joint angles of one arm: forward swing, lift to the side, elbow.
class ArmPose {
  const ArmPose({this.swing = 0, this.lift = 0, this.bend = 0});
  final double swing;
  final double lift;
  final double bend;
}

ArmPose mixArm(ArmPose a, ArmPose b, double t) => ArmPose(
  swing: mix(a.swing, b.swing, t),
  lift: mix(a.lift, b.lift, t),
  bend: mix(a.bend, b.bend, t),
);

/// The joint angles of one leg: forward swing of the hip, knee bend, and
/// [cross], the angle of the leg to the body middle.
///
/// More knee bend than [standKnee] lifts the foot. Less makes the leg long.
/// [turn] is the yaw of the foot from the body, so a planted foot can stay.
class LegPose {
  const LegPose({
    this.swing = 0,
    this.knee = standKnee,
    this.cross = 0,
    this.turn = 0,
  });
  final double swing;
  final double knee;
  final double cross;
  final double turn;
}

/// How a companion moves by itself: its way from its place in the drawing, and
/// its turn from looking right. At 90 degrees it looks at the viewer.
typedef Drift = ({Offset by, double turn});

/// The x places of the eyes that show on a small animal, each with its share of
/// the full width. The eyes are [x] from its middle to the front and [half] to
/// each side. An eye gets narrow before it goes out of view.
List<(double, double)> eyesAt(double x, double half, double turn) => [
  for (final side in const [1, -1])
    if (side * cosD(turn - side * _eyeSide) case final seen when seen > 0)
      (x * cosD(turn) - side * half * sinD(turn), math.min(1, seen * 2)),
];
const double _eyeSide = 30;

/// A companion on a way of its own at [at] in body space, with the [turn] of a
/// [Drift]. In front of the body middle it is drawn before the body.
class Free {
  const Free(this.at, {this.turn = 0, this.wing = 0, this.beak = 0, this.song});
  final V3 at;

  /// The wing angle of the bird, and how far its beak is open.
  final double turn;
  final double wing;
  final double beak;

  /// What it leaves in the air: the first place and the progress.
  final (V3, double)? song;

  Offset on(double yaw) => project(at, yaw, stand).$1;
  bool before(double yaw) => project(at, yaw, stand).$2 > 0;
}

/// The arm on side [hand] (1 = left, -1 = right) comes before the body and the
/// cap by the share [out]. The far arm still starts behind the body.
class Ahead {
  const Ahead(this.hand, this.out, {this.point = 0, this.glint = 0});
  final double hand;
  final double out;

  /// 0 to 1: how far the hand points at the viewer. Then the progress of the
  /// star at the hand.
  final double point;
  final double glint;
}

enum Tool { can, pouch }

/// The tool that an arm holds, or the mouth at stage 1.
class Held {
  const Held(this.tool, {this.hand = 1, this.tip = 0, this.flow = 0});
  final Tool tool;

  /// 1 = the left hand, -1 = the right hand. Between them it passes behind the
  /// back.
  final double hand;

  /// How far the tool is tipped to its side, and the progress of its drops or
  /// seeds. At 0 and 1 of [flow] there are none.
  final double tip;
  final double flow;
}

/// One pose in body space. It draws at each [yaw] with no other change.
class Pose {
  const Pose({
    this.yaw = walkYaw,
    this.lean = 0,
    this.sway = 0,
    this.roll = 0,
    this.armR = const ArmPose(),
    this.armL = const ArmPose(),
    this.legR = const LegPose(),
    this.legL = const LegPose(),
    this.up = 0,
    this.stretch = 1,
    this.flop = 0,
    this.tip = 0,
    this.fly = 0,
    this.wing = 0,
    this.shut = false,
    this.open = false,
    this.blink = 0,
    this.smile = 0,
    this.gaze = Offset.zero,
    this.faceUp = 0,
    this.glad = 0,
    this.laugh = 0,
    this.wow = 0,
    this.wink = 0,
    this.blush = 0,
    this.yawn = 0,
    this.sparkle = 0,
    this.stars = 0,
    this.tune = 0,
    this.snooze = 0,
    this.snoozeOut = 0,
    this.glow = 0,
    this.quirk = 0,
    this.nearFrom = 34,
    this.leaf = 0,
    this.drift,
    this.ground,
    this.groundYaw,
    this.held,
    this.grin = 0,
    this.blushR = 0,
    this.blushL = 0,
    this.free,
    this.inBed = 0,
    this.ahead,
  });

  /// The view of the body: 0 = front, 44 = walk view, 180 = back.
  final double yaw;

  /// The forward lean of the body and the lag of the top part, in degrees.
  final double lean;
  final double sway;

  /// The sideways tilt. Above 0 the body tilts to its right side.
  final double roll;
  final ArmPose armR;
  final ArmPose armL;
  final LegPose legR;
  final LegPose legL;

  /// The height of a hop above the ground, and the body height as a share of
  /// the rest height. The body gets wider when it gets lower.
  final double up;
  final double stretch;

  /// The sideways lag of the top part. Above 0 it hangs to the left side.
  final double flop;

  /// The backward pitch of the fungi cap from stage 2, in degrees. Above 0 its
  /// front rim rises, below 0 the cap tips to the viewer.
  final double tip;

  /// The bird: 0 = it sits, 1 = it is above its perch, 2 = it is beside the
  /// top, clear of a jump. Above 1 the fish do not follow the body.
  /// [wing] is the wing angle.
  final double fly;
  final double wing;

  /// The eyes are closed. The mouth is open.
  final bool shut;
  final bool open;

  /// Closed eyes with an open mouth are the happy face.
  bool get happy => shut && open;

  /// The same faces in between, for motion: [blink] closes the eyes, [smile]
  /// goes from the rest face to the happy face.
  final double blink;
  final double smile;

  /// Where the eyes look on the screen, each axis -1 to 1: x right, y down.
  final Offset gaze;

  /// How far the face is above its place on the body, in body units.
  final double faceUp;

  /// 0 to 1: [glad] closes the eyes into arches and leaves the mouth, [wow]
  /// gives large eyes and a round mouth, [blush] makes the cheeks redder.
  final double glad;
  final double wow;
  final double blush;

  /// 0 to 1: from the rest face through the happy face, at half, to eyes like
  /// > < with the open mouth.
  final double laugh;

  /// 1 closes the eye on the right of the screen, -1 the eye on the left. The
  /// other eye stays open, also in a smile.
  final double wink;

  /// 0 to 1: [yawn] makes the round mouth of [wow] tall and large. [sparkle]
  /// turns the lights in the eyes into stars and keeps the eyes open in a smile.
  final double yawn;
  final double sparkle;

  /// The progress of what is loose in the air: stars, notes and "Zzz", then the
  /// gold light behind the body. 0 and 1 show none.
  final double stars;
  final double tune;
  final double snooze;
  final double glow;

  /// How far the "Zzz" has faded: 1 shows none.
  final double snoozeOut;

  /// The progress of what only one character does: the seed shakes its leaves,
  /// the fungi let spores go. 0 and 1 are at rest.
  final double quirk;

  /// The yaw where the near arm starts to come before the body. A fast turn
  /// starts earlier, while the hand is still clear of the body.
  final double nearFrom;

  /// The lag of a leaf near a hand, in degrees on the screen.
  final double leaf;

  /// The companions, when they do not follow the body.
  final List<Drift>? drift;

  /// How much of each part on the ground shows: 0 = hidden, 1 = all of it. Null
  /// shows all parts.
  final List<double>? ground;

  double grown(int i) => ground?[i] ?? 1;

  /// The yaw of the parts on the ground. Null turns them with the body.
  final double? groundYaw;

  /// The tool in the hand. Null = both hands are free.
  final Held? held;

  /// 0 to 1: the open mouth of the happy face, with the eyes as they are.
  final double grin;

  /// 0 to 1: [blush] on one cheek only.
  final double blushR;
  final double blushL;

  /// The companions on ways of their own. Null leaves each in its place.
  final List<Free>? free;

  /// 0 to 1: how far it is in the hammock. From the middle on it lies behind the
  /// cloth, with no legs, companions or parts on the ground.
  final double inBed;

  /// How much of the companions shows on the way to the hammock.
  double get company => math.max(1 - 2 * inBed, 0);

  /// How far the arms are in behind the body, once it is over the cloth.
  double get landed => math.max(2 * inBed - 1, 0);

  final Ahead? ahead;

  double get _happy => math.max(smile, math.min(laugh * 2, 1));
  double get arch => happy ? 1 : _happy;
  double get mouth => open ? 1 : math.max(_happy, grin);

  /// How much the blush lines show.
  double get warm => [arch, glad, wink.abs()].reduce(math.max);

  /// How far the eye on [side] is an arch, and how far it is open.
  double archOf(double side) {
    final both = math.max(arch, glad);
    final one = wink * side;
    return (one > 0 ? math.max(both, one) : both * (1 + one)) * (1 - sparkle);
  }

  double eyeOf(double side) =>
      shut && !open ? 0 : (1 - blink) * (1 - archOf(side));

  Pose copy({
    double? yaw,
    double? lean,
    double? sway,
    double? roll,
    ArmPose? armR,
    ArmPose? armL,
    LegPose? legR,
    LegPose? legL,
    double? up,
    double? stretch,
    double? flop,
    double? tip,
    double? fly,
    double? wing,
    bool? shut,
    bool? open,
    double? blink,
    double? smile,
    Offset? gaze,
    double? faceUp,
    double? glad,
    double? laugh,
    double? wow,
    double? wink,
    double? blush,
    double? yawn,
    double? sparkle,
    double? stars,
    double? tune,
    double? snooze,
    double? snoozeOut,
    double? glow,
    double? quirk,
    double? nearFrom,
    double? groundYaw,
    Held? held,
    double? grin,
    double? blushR,
    double? blushL,
    List<double>? ground,
    List<Free>? free,
    double? inBed,
    Ahead? ahead,
  }) => Pose(
    yaw: yaw ?? this.yaw,
    lean: lean ?? this.lean,
    sway: sway ?? this.sway,
    roll: roll ?? this.roll,
    armR: armR ?? this.armR,
    armL: armL ?? this.armL,
    legR: legR ?? this.legR,
    legL: legL ?? this.legL,
    up: up ?? this.up,
    stretch: stretch ?? this.stretch,
    flop: flop ?? this.flop,
    tip: tip ?? this.tip,
    fly: fly ?? this.fly,
    wing: wing ?? this.wing,
    shut: shut ?? this.shut,
    open: open ?? this.open,
    blink: blink ?? this.blink,
    smile: smile ?? this.smile,
    gaze: gaze ?? this.gaze,
    faceUp: faceUp ?? this.faceUp,
    glad: glad ?? this.glad,
    laugh: laugh ?? this.laugh,
    wow: wow ?? this.wow,
    wink: wink ?? this.wink,
    blush: blush ?? this.blush,
    yawn: yawn ?? this.yawn,
    sparkle: sparkle ?? this.sparkle,
    stars: stars ?? this.stars,
    tune: tune ?? this.tune,
    snooze: snooze ?? this.snooze,
    snoozeOut: snoozeOut ?? this.snoozeOut,
    glow: glow ?? this.glow,
    quirk: quirk ?? this.quirk,
    nearFrom: nearFrom ?? this.nearFrom,
    leaf: leaf,
    drift: drift,
    ground: ground ?? this.ground,
    groundYaw: groundYaw ?? this.groundYaw,
    held: held ?? this.held,
    grin: grin ?? this.grin,
    blushR: blushR ?? this.blushR,
    blushL: blushL ?? this.blushL,
    free: free ?? this.free,
    inBed: inBed ?? this.inBed,
    ahead: ahead ?? this.ahead,
  );

  Pose at(double yaw) => copy(yaw: yaw);

  /// The same pose with left and right exchanged, in the same view.
  Pose get mirror => Pose(
    yaw: yaw,
    lean: lean,
    sway: sway,
    roll: -roll,
    armR: armL,
    armL: armR,
    legR: legL,
    legL: legR,
    up: up,
    stretch: stretch,
    flop: -flop,
    tip: tip,
    fly: fly,
    wing: wing,
    shut: shut,
    open: open,
    blink: blink,
    smile: smile,
    gaze: Offset(-gaze.dx, gaze.dy),
    faceUp: faceUp,
    glad: glad,
    laugh: laugh,
    wow: wow,
    wink: -wink,
    blush: blush,
    yawn: yawn,
    sparkle: sparkle,
    stars: stars,
    tune: tune,
    snooze: snooze,
    snoozeOut: snoozeOut,
    glow: glow,
    quirk: quirk,
    nearFrom: nearFrom,
    leaf: leaf,
    drift: drift,
    ground: ground,
    groundYaw: groundYaw,
    held: switch (held) {
      null => null,
      Held(:final tool, :final hand, :final tip, :final flow) => Held(
        tool,
        hand: -hand,
        tip: tip,
        flow: flow,
      ),
    },
    grin: grin,
    blushR: blushL,
    blushL: blushR,
    free: free,
    inBed: inBed,
    ahead: switch (ahead) {
      null => null,
      Ahead(:final hand, :final out, :final point, :final glint) => Ahead(
        -hand,
        out,
        point: point,
        glint: glint,
      ),
    },
  );

  /// The pose at [t] between this pose and [o]. The face is that of this one.
  Pose blend(Pose o, double t) {
    LegPose leg(LegPose a, LegPose b) => LegPose(
      swing: mix(a.swing, b.swing, t),
      knee: mix(a.knee, b.knee, t),
      cross: mix(a.cross, b.cross, t),
      turn: mix(a.turn, b.turn, t),
    );
    return Pose(
      yaw: mix(yaw, o.yaw, t),
      lean: mix(lean, o.lean, t),
      sway: mix(sway, o.sway, t),
      roll: mix(roll, o.roll, t),
      armR: mixArm(armR, o.armR, t),
      armL: mixArm(armL, o.armL, t),
      legR: leg(legR, o.legR),
      legL: leg(legL, o.legL),
      up: mix(up, o.up, t),
      stretch: mix(stretch, o.stretch, t),
      flop: mix(flop, o.flop, t),
      tip: mix(tip, o.tip, t),
      fly: mix(fly, o.fly, t),
      wing: mix(wing, o.wing, t),
      shut: shut,
      open: open,
      blink: blink,
      smile: smile,
      gaze: gaze,
      faceUp: faceUp,
      glad: glad,
      laugh: laugh,
      wow: wow,
      wink: wink,
      blush: blush,
      yawn: yawn,
      sparkle: sparkle,
      stars: stars,
      tune: tune,
      snooze: snooze,
      snoozeOut: snoozeOut,
      glow: glow,
      quirk: quirk,
      nearFrom: nearFrom,
      leaf: leaf,
      drift: drift,
      ground: ground,
      groundYaw: groundYaw,
      held: held,
      grin: grin,
      blushR: blushR,
      blushL: blushL,
      free: free,
      inBed: mix(inBed, o.inBed, t),
      ahead: ahead,
    );
  }

  /// The face turns to the viewer a little more than the body.
  double get face => -14 * sinD(yaw);

  /// The lean as it shows on the screen, for the body and for the top part.
  double get tilt => lean * sinD(yaw) - roll * cosD(yaw);
  double get topTilt => tilt + sway * sinD(yaw) + flop * cosD(yaw);
}

const double walkYaw = 44;
const double frontYaw = 10;
const Offset stand = Offset(200, 350);

/// Starts a character: its line colour, its scale and its hop from [stand].
void beginBody(Canvas canvas, double size, Color line, Pose p) {
  ink = lineOf(line);
  _lineScale = lineWeight * _castSize / size;
  canvas
    ..save()
    ..translate(stand.dx, stand.dy - p.up * size)
    ..scale(size / math.sqrt(p.stretch), size * p.stretch)
    ..translate(-stand.dx, -stand.dy);
}

/// Draws ground parts inside [beginBody]: the hop and the stretch of [p] do not
/// move them.
void onGround(Canvas canvas, Pose p, void Function() draw) {
  canvas
    ..save()
    ..translate(stand.dx, stand.dy)
    ..scale(math.sqrt(p.stretch), 1 / p.stretch)
    ..translate(-stand.dx, p.up - stand.dy);
  draw();
  canvas.restore();
}

/// The most turn at which the ground parts do not touch the body in the view.
const double _apart = 36;

/// True if the near ground parts go before all arms, so that each arm and tool
/// covers them. In a larger turn they go between the body and the near arm.
bool groundFirst(Pose p) => (p.groundYaw ?? p.yaw).abs() <= _apart;

/// The last drawing of parts that change only with a turn, such as the plants
/// on the ground. The body breathes on each frame, but they do not.
class Kept {
  (double, List<double>?, Skin, int)? _of;
  Picture? _picture;

  /// Draws with [draw], or once more the picture of the same [yaw] and [grown].
  void show(
    Canvas canvas,
    double yaw,
    List<double>? grown,
    void Function(Canvas canvas) draw,
  ) {
    if (grown != null && grown.every((g) => g <= 0)) return;
    final of = _of;
    if (of == null ||
        of.$1 != yaw ||
        !listEquals(of.$2, grown) ||
        of.$3 != skin ||
        of.$4 != boil) {
      final recorder = PictureRecorder();
      draw(Canvas(recorder));
      _picture?.dispose();
      _picture = recorder.endRecording();
      _of = (yaw, grown, skin, boil);
    }
    canvas.drawPicture(_picture!);
  }
}

/// Draws a ground part that comes out of the ground at [foot], its lowest point,
/// in the direction of its top [up]. Above 1 [grown] makes it tall and thin.
void outOfGround(
  Canvas canvas,
  double grown,
  Offset foot,
  Offset up,
  void Function() draw,
) {
  if (grown <= 0) return;
  if (grown == 1) return draw();
  final Offset(:dx, :dy) = foot;
  final sunk = up * math.max(1 - grown, 0);
  final tall = math.max<double>(grown, 1);
  final high = up.distance;
  canvas
    ..save()
    ..clipRect(Rect.fromLTRB(dx - 2 * high, dy - 2 * high, dx + 2 * high, dy))
    ..translate(dx - sunk.dx, dy - sunk.dy)
    ..scale(1 / math.sqrt(tall), tall)
    ..translate(-dx, -dy);
  draw();
  canvas.restore();
}

/// Draws a companion of [p] with its middle at [at].
void drawCompanion(Canvas canvas, Pose p, Offset at, void Function() draw) {
  if (p.company == 0) return;
  if (p.company == 1) return draw();
  canvas
    ..save()
    ..translate(at.dx, at.dy)
    ..scale(p.company)
    ..translate(-at.dx, -at.dy);
  draw();
  canvas.restore();
}

/// The place of the body point [q] for [onGround], with the hop of [p].
Offset fromBody(Pose p, Offset q) =>
    stand +
    Offset(
      (q.dx - stand.dx) / math.sqrt(p.stretch),
      (q.dy - stand.dy) * p.stretch - p.up,
    );

/// The joints of a pose in body space. Index 0 = right side, 1 = left side.
class Bones {
  Bones(this.rise);

  /// The body height above the stand height.
  final double rise;
  final List<V3> shoulder = [];
  final List<V3> elbow = [];
  final List<V3> wrist = [];
  final List<V3> hip = [];
  final List<V3> knee = [];
  final List<V3> ankle = [];

  /// The toe-down angle of each foot.
  final List<double> toe = [];
}

// In the hammock the shoulders go in by this share, so that a wide body hides
// its elbows and none shows past a post.
const double _bedTuck = 0.5;

/// Puts the bones of [p] on the skeleton [k]. Each joint limit is here.
Bones solve(Skel k, Pose p) {
  final half = k.leg / 2;
  final thigh = <V3>[];
  final shin = <V3>[];
  final toe = <double>[];
  // In a crouch both knees bend and the feet stay flat.
  final flat = p.up > 0
      ? standKnee
      : math.max(standKnee, math.min(p.legR.knee, p.legL.knee));
  for (final (i, l) in [p.legR, p.legL].indexed) {
    final sw = l.swing.clamp(-hipMax, hipMax);
    final kn = l.knee.clamp(0, kneeMax);
    final cr = l.cross.clamp(-crossMax, crossMax);
    final x = sinD(cr) * (i == 0 ? 1 : -1);
    final c = cosD(cr);
    V3 dir(double a) => V3(x, -cosD(a) * c, sinD(a) * c) * half;
    thigh.add(dir(sw + kn / 2));
    shin.add(dir(sw - kn / 2));
    toe.add(0.3 * (math.max(kn - flat, 0) - sw));
  }
  // The body rests on the leg that reaches down most.
  double reach(int i) => -(thigh[i].y + shin[i].y);
  final hipY = math.max(reach(0), reach(1));
  final b = Bones(hipY - k.leg * cosD(standKnee / 2));
  for (var i = 0; i < 2; i++) {
    final side = i == 0 ? -1.0 : 1.0;
    final hip = V3(side * k.hipX, hipY, k.hipZ);
    b.hip.add(hip);
    b.knee.add(hip + thigh[i]);
    b.ankle.add(hip + thigh[i] + shin[i]);
    b.toe.add(toe[i]);
    // The shoulder leans with the body round the form origin.
    final h = k.shoulderY - k.base;
    final y = k.base + b.rise;
    final up = h * cosD(p.lean);
    final c = cosD(p.roll);
    final r = sinD(p.roll);
    final x = side * k.shoulderX * (1 - _bedTuck * p.landed);
    final sh = V3(x * c - up * r, y + up * c + x * r, h * sinD(p.lean));
    final a = i == 0 ? p.armR : p.armL;
    final sw = a.swing.clamp(-swingBack, swingFront);
    final li = a.lift.clamp(0.0, liftMax);
    final be = a.bend.clamp(0.0, bendMax);
    final u = V3(side * sinD(li), -cosD(li) * cosD(sw), cosD(li) * sinD(sw));
    // The elbow bends to the front when the arm hangs, up when it is lifted.
    final to = V3(0, sinD(li), math.max(cosD(li), 0));
    final w = to - u * to.dot(u);
    final f = u * cosD(be) + w * (sinD(be) / w.length);
    b.shoulder.add(sh);
    b.elbow.add(sh + u * k.arm.l1);
    b.wrist.add(sh + u * k.arm.l1 + f * k.arm.l2);
  }
  return b;
}

// The near arm is all before the body from this turn on.
final double _nearTo = sinD(walkYaw);

/// 0 = arm [i] is behind the body, 1 = it is before the body.
double armOut(Pose p, int i) {
  final side = i == 0 ? 1 : -1;
  final sn = side * sinD(p.yaw);
  final from = sinD(p.nearFrom);
  final ahead = p.ahead;
  final out = ((sn - from) / (_nearTo - from)).clamp(0.0, 1.0);
  return ahead?.hand == -side ? math.max(out, ahead!.out) : out;
}

/// The arms: with [front] those before the body, else those behind it.
///
/// The body covers the shoulders in the front and back views. On the way to a
/// side view the near arm comes out from the hand to the shoulder, and the far
/// arm slides behind the body. [grow] draws what grows from arm 0 or 1, on top
/// of that arm. [cover] is the seen part of the body, over a far arm in front.
void drawArms(
  Canvas canvas,
  Offset root,
  Pose p,
  Skel k,
  Bones b,
  Color fill,
  Color shade,
  Path body, {
  required bool front,
  void Function(int, ArmView)? grow,
  Path? cover,
}) {
  final held = p.held;
  if (held != null && held.hand.abs() < 1 && !front) {
    final [r, l] = [for (final v in b.wrist) project(v, p.yaw, root).$1];
    drawHeld(canvas, p, Offset.lerp(r, l, (held.hand + 1) / 2)!, k.size);
  }
  for (var i = 0; i < 2; i++) {
    final (s, depth) = project(b.shoulder[i], p.yaw, root);
    final d = depth / k.shoulderX;
    final x = (s.dx - root.dx) / k.shoulderX;
    final points = p.ahead?.hand == (i == 0 ? -1 : 1);
    var arm = ArmView(
      s,
      project(b.elbow[i], p.yaw, root).$1,
      project(b.wrist[i], p.yaw, root).$1,
      points ? k.arm.near(p.ahead!.point) : k.arm,
      limbShade(x, d),
    );
    final out = armOut(p, i);
    final here = front ? out > 0 : out < 1;
    final tuck = here && d < 0 ? arm.tuck(body) : 0.0;
    if (d < 0) arm = arm.move(-x.sign * tuck * _tuckWay);
    void limb() {
      if (!here || tuck == 1) return;
      if (d < 0 && grow == null && !arm.peeks(body, x.sign)) return;
      final far = front && d < 0;
      if (far) {
        canvas
          ..save()
          ..clipPath(minus(Path()..addRect(_everywhere), cover ?? body));
      }
      if (front && out < 1) {
        _drawPart(canvas, arm, out, body, fill, shade);
      } else {
        if (front) castShade(canvas, body, arm.shape(), 3, shade);
        arm.draw(canvas, fill, shade);
      }
      if (far) canvas.restore();
      grow?.call(i, arm);
      if (front && points) {
        _drawPoint(canvas, arm, p.ahead!, fill, shade);
      }
    }

    if (held?.hand != (i == 0 ? -1 : 1) || front != out > 0) {
      limb();
      continue;
    }
    // The hand is round the handle of the can and behind the pouch.
    if (held!.tool == Tool.pouch) limb();
    drawHeld(canvas, p, arm.w, k.size);
    if (held.tool == Tool.can) limb();
  }
}

const Rect _everywhere = Rect.fromLTRB(-999, -999, 999, 999);

const double _handSize = 13;
const double _glintSize = 8;
const double _glintTurn = 40;
const Color _glintFill = Color(0xFFFFD54A);

/// The round end of the [arm] that points at the viewer, before the rest of the
/// arm, and the star of [a] beside it.
void _drawPoint(Canvas canvas, ArmView arm, Ahead a, Color fill, Color shade) {
  if (a.point > 0) {
    final r = arm.spec.w2;
    final hand = Path()..addOval(Rect.fromCircle(center: arm.w, radius: r));
    tone(canvas, hand, fill, shade: crescent(hand, r * 0.4), shadeColor: shade);
    rim(canvas, hand, scale: smoothstep(0, 0.6, a.point));
  }
  if (a.glint <= 0 || a.glint >= 1) return;
  final at = arm.w + Offset(a.hand * _handSize * 1.95, -_handSize * 0.3);
  final size = math.sin(a.glint * math.pi);
  canvas
    ..save()
    ..translate(at.dx, at.dy)
    ..rotate(rad(_glintTurn * (a.glint - 0.5)));
  final star = glint(Offset.zero, _glintSize * size, 1);
  tone(canvas, star, _glintFill, shade: crescent(star, 2));
  rim(canvas, star, scale: 0.6 * size);
  canvas.restore();
}

/// The share [out] of [arm], from the hand, before the [body].
void _drawPart(
  Canvas canvas,
  ArmView arm,
  double out,
  Path body,
  Color fill,
  Color shade,
) {
  final part = arm.cut(arm.partFrom(body, out));
  canvas
    ..save()
    ..clipPath(arm.shape().shift(toLight * -3));
  castShade(canvas, body, part.shape(), 3, shade);
  // The round end has a line only on the body.
  canvas
    ..restore()
    ..save()
    ..clipPath(arm.shape(line: true))
    ..clipPath(body);
  part.draw(canvas, fill, shade);
  canvas
    ..restore()
    ..save()
    ..clipPath(part.shape());
  arm.draw(canvas, fill, shade);
  canvas.restore();
}

// The back of the body hides more of the feet than the front.
const double _backTuck = 4;

/// The sole, the depth and the outline of each foot.
List<(Offset, double, Path)> feetOf(Offset root, Pose p, Skel k, Bones b) {
  final tuck = Offset(0, -_backTuck * math.max(0, -cosD(p.yaw)));
  return [
    for (final (i, leg) in [p.legR, p.legL].indexed)
      () {
        final yaw = p.yaw + leg.turn;
        final (ankle, depth) = project(b.ankle[i], p.yaw, root);
        // The oval is in front of the ankle.
        final toe = V3(0, 0, k.foot.width * 0.2);
        final (sole, ahead) = project(toe, yaw, ankle + tuck);
        final path = footPath(sole, b.toe[i] * sinD(yaw), k.foot, yaw);
        return (sole, depth + ahead, path);
      }(),
  ];
}

/// The feet, the far one first.
void drawFeet(
  Canvas canvas,
  Offset root,
  Pose p,
  Skel k,
  Bones b,
  Color fill,
  Color shade,
) {
  if (p.company == 0) return;
  final at = feetOf(root, p, k, b);
  for (final i in at[0].$2 <= at[1].$2 ? const [0, 1] : const [1, 0]) {
    final side = i == 0 ? -1 : 1;
    final dark = limbShade(side * cosD(p.yaw), -side * sinD(p.yaw));
    _drawFoot(canvas, at[i].$3, k.foot, fill, shade, dark);
  }
}

const double walkSwing = 42;
const double walkKnee = 48;
const double walkCross = 22.5;

/// The body travel for each walk drawing, so that a support foot stays.
double strideOf(Skel k) =>
    k.leg * cosD(walkKnee / 2) * sinD(walkSwing) * cosD(walkCross);

/// The drawings of a character by name. [wave] is the raised arm, [jump] the
/// height of a jump.
///
/// `r0` to `r315` are `rest` and `w0` to `w315` are `c1` from 8 sides.
Map<String, Pose> castPoses(
  double restYaw,
  ArmPose hang,
  ArmPose wave, {
  double jump = 26,
}) {
  final rest = Pose(yaw: restYaw, lean: -4, sway: 10, armR: hang, armL: hang);
  final front = rest.at(frontYaw);
  Pose waveBy(double bend, double sway) => front.copy(
    roll: 4,
    sway: sway,
    shut: true,
    open: true,
    armL: ArmPose(lift: wave.lift, bend: wave.bend + bend),
  );
  // Contact: right leg in front, each arm opposite to the leg of its side.
  final c1 = Pose(
    lean: 7,
    sway: -11,
    legR: const LegPose(swing: walkSwing, knee: walkKnee, cross: walkCross),
    legL: const LegPose(swing: -walkSwing, knee: walkKnee, cross: walkCross),
    armR: ArmPose(swing: -25, lift: hang.lift, bend: hang.bend),
    armL: ArmPose(swing: 35, lift: hang.lift, bend: hang.bend * 2),
  );
  // Pass: the body is above the right foot, the left foot is in the air.
  final p1 = Pose(
    lean: 4,
    sway: 4,
    legR: LegPose(
      knee: 2 * deg(math.acos(cosD(standKnee / 2) / cosD(walkCross))),
      cross: walkCross,
    ),
    legL: const LegPose(swing: 42, knee: 66, cross: walkCross),
    armR: hang,
    armL: hang,
  );
  Pose both(
    double knee,
    ArmPose arm, {
    double sway = 10,
    double stretch = 1,
    double up = 0,
  }) => Pose(
    yaw: restYaw,
    lean: rest.lean,
    sway: sway,
    armR: arm,
    armL: arm,
    legR: LegPose(knee: knee),
    legL: LegPose(knee: knee),
    up: up,
    stretch: stretch,
    open: true,
  );
  final half = ArmPose(
    lift: mix(hang.lift, wave.lift, 0.4),
    bend: mix(hang.bend, wave.bend, 0.4),
  );
  // The body tilts to its right side, away from the raised arm and foot.
  final groove = Pose(
    yaw: restYaw,
    roll: 7,
    flop: 8,
    armR: half,
    armL: wave,
    legL: const LegPose(swing: 8, knee: 118),
    shut: true,
    open: true,
  );
  return {
    'crouch': both(
      112,
      ArmPose(swing: -25, lift: hang.lift, bend: hang.bend),
      sway: 14,
      stretch: 0.95,
    ),
    'rise': both(standKnee, half, sway: 2, stretch: 1.04),
    'air': both(108, wave, sway: 6, up: jump),
    'land': both(110, half, sway: 18, stretch: 0.95),
    'dip': both(106, half).copy(shut: true),
    'grooveA': groove,
    'grooveB': groove.mirror,
    'rest': rest,
    'blink': rest.copy(shut: true),
    'front': front,
    'waveA': waveBy(0, 8),
    'waveB': waveBy(30, 14),
    'c1': c1,
    'p1': p1,
    'c2': c1.mirror,
    'p2': p1.mirror,
    't1': rest.at(walkYaw).blend(front, 1 / 3),
    't2': rest.at(walkYaw).blend(front, 2 / 3),
    ..._round('r', rest),
    ..._round('w', c1),
  };
}

Map<String, Pose> _round(String name, Pose p) => {
  for (var a = 0; a < 360; a += 45) '$name$a': p.at(Form.wrap(a.toDouble())),
};

/// The drawings of a body with no arms and no feet. It moves by hops.
Map<String, Pose> hopPoses(double restYaw) {
  final rest = Pose(yaw: restYaw);
  final hi = Pose(
    yaw: restYaw,
    roll: 9,
    flop: 9,
    up: 5,
    stretch: 1.05,
    shut: true,
    open: true,
  );
  final groove = Pose(
    yaw: restYaw,
    roll: 12,
    flop: 10,
    stretch: 1.04,
    shut: true,
    open: true,
  );
  return {
    'grooveA': groove,
    'grooveB': groove.mirror,
    'rest': rest,
    'blink': rest.copy(shut: true),
    'front': rest.at(0),
    'side': rest.at(90),
    'back': rest.at(180),
    'crouch': const Pose(lean: 5, sway: 6, stretch: 0.84),
    'rise': const Pose(lean: 9, sway: -16, up: 13, stretch: 1.1),
    'air': const Pose(lean: 3, sway: -4, up: 27, stretch: 1.02),
    'land': const Pose(lean: -3, sway: 16, stretch: 0.88),
    'dip': Pose(yaw: restYaw, stretch: 0.9, shut: true, open: true),
    'hiA': hi,
    'hiB': hi.mirror,
    ..._round('r', rest),
  };
}

/// The app face at rest: the place of each part and its colours.
class Face {
  const Face({
    required this.eye,
    required this.eyeAt,
    required this.mouth,
    required this.mouthY,
    required this.blush,
    required this.blushAt,
    required this.bead,
    required this.glow,
    required this.inside,
    required this.tongue,
    this.lash = false,
  });

  /// The eye width, and the mouth scale as a share of it.
  final double eye;
  final double mouth;
  final double mouthY;

  /// The angle from the face middle and the height.
  final (double, double) eyeAt;
  final (double, double) blushAt;
  final Size blush;
  final Color bead;
  final Color glow;
  final Color inside;
  final Color tongue;

  /// The heavy upper eye line of the grown stages, from stage 3.
  final bool lash;

  void draw(Canvas canvas, Form f, Pose p) {
    for (final side in const [1.0, -1.0]) {
      final (a, y) = blushAt;
      drawBlush(
        canvas,
        f,
        side * a + p.face,
        y + p.faceUp,
        blush.width,
        blush.height,
        red: math.max(p.blush, side > 0 ? p.blushL : p.blushR),
      );
      if (p.warm > 0) {
        drawBlushLines(
          canvas,
          f,
          side * a + p.face,
          y + p.faceUp,
          blush.width,
          p.warm,
        );
      }
      drawEye(
        canvas,
        f,
        side * eyeAt.$1 + p.face,
        eyeAt.$2 + p.faceUp,
        eye * (1 + _wowGrowth * p.wow),
        side,
        bead: bead,
        glow: glow,
        open: p.eyeOf(side),
        arch: p.archOf(side),
        laugh: math.max(p.laugh * 2 - 1, 0),
        gaze: p.gaze,
        star: p.sparkle,
        lash: lash,
      );
    }
    drawMouth(
      canvas,
      f,
      p.face,
      mouthY + p.faceUp,
      eye * mouth / 176,
      open: p.mouth,
      wow: p.wow,
      yawn: p.yawn,
      inside: inside,
      tongue: tongue,
    );
  }
}

const double _yawnWide = 0.7;
const double _yawnHigh = 1.3;
const double _yawnTongue = 100;

Path _wider(Path mouth, double yawn) {
  final x = 1 + _yawnWide * yawn;
  final y = 1 + _yawnHigh * yawn;
  return mouth.transform(
    Float64List.fromList([
      x, 0, 0, 0, 0, y, 0, 0, 0, 0, 1, 0, 130 - 130 * x, 60 - 60 * y, 0, 1, //
    ]),
  );
}

/// The mouth of the app face, centred at [a], [y]. [k] is its scale.
///
/// The shape is in the mouth units of the app: 260 wide, corners at y 60.
/// [yawn] makes it larger, mostly in its height.
void drawMouth(
  Canvas canvas,
  Form f,
  double a,
  double y,
  double k, {
  required double open,
  required Color inside,
  required Color tongue,
  double wow = 0,
  double yawn = 0,
}) {
  final (c, wide) = f.facing(a, y, 260 * k, math.max(cosD(f.rel(a)), 0));
  if (wide < _faceLine) return;
  double part(double rest, double happy, double round) =>
      mix(mix(rest, happy, open), round, wow);
  final corner = part(30, 30, 85);
  final lip = part(106, 90, -10);
  final floor = part(83, 166, 135);
  final sideX = part(180, 216, 185);
  final sideY = part(83, 158, 125);
  final shape = Path()
    ..moveTo(corner, 60)
    ..quadraticBezierTo(130, lip, 260 - corner, 60)
    ..quadraticBezierTo(sideX, sideY, 130, floor)
    ..quadraticBezierTo(260 - sideX, sideY, corner, 60)
    ..close();
  final cavity = yawn == 0 ? shape : _wider(shape, yawn);
  canvas
    ..save()
    ..translate(c.dx, c.dy)
    ..rotate(rad(f.tilt))
    ..scale(k * wide, k)
    ..translate(-130, -60);
  final drawn = skin == Skin.pencil;
  drawn
      ? strokeMouth(canvas, cavity, inside, ink)
      : canvas.drawPath(cavity, Paint()..color = inside);
  if (open > _tongueFrom || yawn > _tongueFrom) {
    canvas
      ..save()
      ..clipPath(cavity)
      ..translate(0, floor - 166 + _yawnTongue * yawn)
      ..drawPath(
        Path()
          ..moveTo(82, 148)
          ..quadraticBezierTo(130, 118, 178, 148)
          ..quadraticBezierTo(154, 164, 130, 164)
          ..quadraticBezierTo(106, 164, 82, 148)
          ..close(),
        Paint()..color = tongue,
      )
      ..restore();
  }
  if (!drawn) canvas.drawPath(cavity, _line(32));
  canvas.restore();
}
