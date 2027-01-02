// A part that is only shading: separate pencil strokes, no line and no fill.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';
import 'kit.dart';
import 'pencil.dart';
import 'skin.dart';

/// Which places are in a path, and how the round surface there turns.
class Solid {
  Solid(Path path, this.step) : box = path.getBounds() {
    final rows = List.generate(
      (box.height / step).ceil() + 1,
      (_) => <(double, int)>[],
    );
    final cols = List.generate(
      (box.width / step).ceil() + 1,
      (_) => <(double, int)>[],
    );
    void cross(
      List<List<(double, int)>> into,
      double a0,
      double b0,
      double a1,
      double b1,
    ) {
      if (a0 == a1) return;
      final dir = a1 > a0 ? 1 : -1;
      final lo = math.min(a0, a1);
      final hi = math.max(a0, a1);
      for (var i = (lo / step - 0.5).ceil(); (i + 0.5) * step < hi; i++) {
        if (i < 0 || i >= into.length) continue;
        final t = ((i + 0.5) * step - a0) / (a1 - a0);
        into[i].add((b0 + (b1 - b0) * t, dir));
      }
    }

    for (final m in path.computeMetrics()) {
      final n = math.max(8, (m.length / (step * 1.3)).ceil());
      Offset at(int i) =>
          m.getTangentForOffset(m.length * (i % n) / n)!.position - box.topLeft;
      var p = at(0);
      for (var i = 1; i <= n; i++) {
        final q = at(i);
        cross(rows, p.dy, p.dx, q.dy, q.dx);
        cross(cols, p.dx, p.dy, q.dx, q.dy);
        p = q;
      }
    }
    _rows = [for (final r in rows) _spans(r)];
    _cols = [for (final c in cols) _spans(c)];
  }

  final double step;
  final Rect box;
  late final List<List<(double, double)>> _rows;
  late final List<List<(double, double)>> _cols;

  static List<(double, double)> _spans(List<(double, int)> hits) {
    hits.sort((a, b) => a.$1.compareTo(b.$1));
    final out = <(double, double)>[];
    var wind = 0;
    var from = 0.0;
    for (final (x, dir) in hits) {
      if (wind == 0) from = x;
      wind += dir;
      if (wind == 0) out.add((from, x));
    }
    return out;
  }

  static double? _share(List<List<(double, double)>> all, double i, double v) {
    final n = i.floor();
    if (n < 0 || n >= all.length) return null;
    for (final (a, b) in all[n]) {
      if (v >= a && v <= b) return b - a < 1e-6 ? 0 : (v - a) / (b - a) * 2 - 1;
    }
    return null;
  }

  /// From -1 to 1 across and down the form, or null outside it.
  Offset? at(Offset p) {
    final q = p - box.topLeft;
    final x = _share(_rows, q.dy / step, q.dx);
    if (x == null) return null;
    return Offset(x, _share(_cols, q.dx / step, q.dy) ?? 0);
  }
}

const List<double> _lengths = [5, 9, 16, 27];
const int _kinds = 8;
const double _px = 4;
const double _cellW = 32;
const double _cellH = 5;

/// Single strokes: a quick start, a long release, the tooth of the paper.
final Image _marks = () {
  final random = math.Random(5);
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder)..scale(_px);
  double some(double a, double b) => a + (b - a) * random.nextDouble();
  for (final (i, len) in _lengths.indexed) {
    for (var k = 0; k < _kinds; k++) {
      final top = (i * _kinds + k) * _cellH;
      final mid = top + _cellH / 2;
      final bow = some(-0.7, 0.7) * len / 27;
      final hard = some(0.75, 1);
      const n = 36;
      canvas
        ..save()
        ..clipRect(Rect.fromLTWH(0, top, _cellW, _cellH));
      for (var s = 0; s < n; s++) {
        final t = (s + 0.5) / n;
        final p = math.min(1, t * 8) * math.min(1.0, (1 - t) * 4);
        final x = (_cellW - len) / 2 + t * len;
        final y = mid + bow * (1 - math.pow(2 * t - 1, 2)) - bow / 2;
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(x, y),
            width: len / n * 2.4,
            height: 0.5 + 1.25 * p,
          ),
          Paint()..color = Color.fromRGBO(255, 255, 255, 0.62 * p * hard),
        );
      }
      for (var g = 0; g < len * 7; g++) {
        canvas.drawCircle(
          Offset((_cellW - len) / 2 + some(0, len), mid + some(-1.4, 1.4)),
          some(0.1, 0.32),
          Paint()
            ..blendMode = BlendMode.dstOut
            ..color = Color.fromRGBO(0, 0, 0, some(0.3, 0.95)),
        );
      }
      canvas.restore();
    }
  }
  return recorder.endRecording().toImageSync(
    (_cellW * _px).round(),
    (_cellH * _lengths.length * _kinds * _px).round(),
  );
}();

double _hash(int a, int b, int c) {
  final v =
      math.sin(a * 127.1 + b * 311.7 + c * 74.7 + boil * 19.3) * 43758.5453;
  return v - v.floorToDouble();
}

/// One pencil: colour, turn of the hand, gap, and the tone where it starts and
/// where it is full.
typedef Lead = (Color, double, double, double, double, double);

/// The form and the reach of the part on which the marks lie.
Solid? under;
Path? inside;

/// How dark the surface is at [u]: 0 in the light, 1 in the core of the shade.
/// Light from the paper makes the last part before the edge lighter again.
double toneAt(Offset u, double dark) {
  final r = math.min(1, u.distance);
  final n = r == 0
      ? Offset.zero
      : u / u.distance * math.pow(r, 1.05).toDouble();
  final z = math.sqrt(math.max(0, 1 - n.distanceSquared));
  final lit = (n.dx * toLight.dx + n.dy * toLight.dy) * 0.75 + z * 0.66;
  final v = 1 - smoothstep(-0.62, 0.96, lit);
  final far = math.max(u.dx.abs(), u.dy.abs());
  return (v * (1 - 0.42 * smoothstep(0.74, 1, far)) + dark * 0.45).clamp(0, 1);
}

/// Shades [solid] with [leads]. [loose] is how far the ends stray.
void scribble(
  Canvas canvas,
  Solid solid,
  List<Lead> leads,
  double k, {
  Solid? form,
  double dark = 0,
  double loose = 1,
  double Function(Offset u)? tone,
}) {
  final on = form ?? solid;
  final mid = on.box.center;
  final box = solid.box;
  for (final (pass, (color, turn, gap, from, full, most)) in leads.indexed) {
    final way = Offset.fromDirection(-math.pi / 3.2 + turn);
    final side = Offset(-way.dy, way.dx);
    final g = gap * k;
    final reach = box.size.bottomRight(Offset.zero).distance / 2;
    final shift = box.center - mid;
    final row0 = shift.dx * side.dx + shift.dy * side.dy;
    final x0 = shift.dx * way.dx + shift.dy * way.dy;
    final send = <double>[];
    final cut = <double>[];
    final tint = <int>[];

    void stroke(Offset at, double len, double see, int i, int j) {
      var size = 0;
      while (size < 3 && _lengths[size + 1] * k * 0.92 <= len) {
        size++;
      }
      final big = (len / _lengths[size]).clamp(k * 0.7, k * 1.3);
      final kind = (_hash(i, j, pass + 20) * _kinds).floor();
      final angle = way.direction + (_hash(i, j, pass + 30) - 0.5) * 0.12;
      final c = math.cos(angle) * big / _px;
      final s = math.sin(angle) * big / _px;
      const ax = _cellW * _px / 2;
      const ay = _cellH * _px / 2;
      send.addAll([
        c, s, at.dx - c * ax + s * ay, at.dy - s * ax - c * ay, //
      ]);
      final top = (size * _kinds + kind) * _cellH * _px;
      cut.addAll([0, top, _cellW * _px, top + _cellH * _px]);
      tint.add(color.withValues(alpha: see).toARGB32());
    }

    for (var i = ((row0 - reach) / g).floor(); i * g < row0 + reach; i++) {
      final line = mid + side * ((i + _hash(i, 0, pass) * 0.7) * g);
      double? start;
      final first = ((x0 - reach) / solid.step).floor();
      final last = ((x0 + reach) / solid.step).ceil();
      for (var s = first; s <= last; s++) {
        final t = s * solid.step;
        final is_ = solid.at(line + way * t) != null;
        if (is_ && start == null) start = t;
        if ((!is_ || s == last) && start != null) {
          final stray = loose * k;
          var x = start + (_hash(i, s, pass + 3) * 1.5 - 0.5) * stray;
          final end = t - (_hash(i, s, pass + 4) * 1.5 - 0.5) * stray;
          for (var j = 0; x < end; j++) {
            final want = (7 + 13 * _hash(i, j + s * 31, pass + 5)) * k;
            final len = math.min(want, end - x);
            if (len > 1.6 * k) {
              final at = line + way * (x + len / 2);
              final u = on.at(at) ?? solid.at(at) ?? const Offset(0.9, 0.9);
              final v = tone?.call(u) ?? toneAt(u, dark);
              final p = smoothstep(
                from,
                full,
                v + (_hash(i, j, pass) - 0.5) * 0.3,
              );
              if (p > 0.03) stroke(at, len, (p * most).clamp(0, 1), i, j + s);
            }
            x += want * 0.72;
          }
          start = null;
        }
      }
    }
    if (tint.isEmpty) continue;
    canvas.drawRawAtlas(
      _marks,
      Float32List.fromList(send),
      Float32List.fromList(cut),
      Int32List.fromList(tint),
      BlendMode.modulate,
      null,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }
}

double _size(Path path) =>
    (path.getBounds().shortestSide / 75).clamp(0.42, 1.0);

/// The pencils for the colour [c], from the lightest.
List<Lead> _set(Color c) {
  final turn = wayOf(c);
  final pale = HSL.of(c).l > 0.8;
  final h = HSL.of(c).h;
  if (pale && h > 15 && h < 60) {
    return [
      (c, turn, 1.0, -0.6, 0.2, 0.95),
      (darker(c), turn + 0.1, 1.2, -0.05, 0.75, 0.6),
      (darker(darker(c)), turn - 0.16, 1.5, 0.46, 1.05, 0.42),
    ];
  }
  return [
    (lighter(c), turn, 1.05, -0.25, 0.4, pale ? 0.75 : 0.62),
    (c, turn + 0.1, 1.15, 0.1, 0.62, 0.8),
    (darker(c), turn - 0.16, 1.35, 0.46, 1, 0.56),
    (darker(darker(c)), turn + 0.3, 2.1, 0.76, 1.1, 0.26),
  ];
}

/// Bare paper where a part is in front of another part.
void _bare(Canvas canvas, Path path, Color c, double k, [double soft = 1.1]) =>
    canvas.drawPath(
      path,
      Paint()
        ..color = under == null
            ? Color.lerp(const Color(0xFFFFFFFF), lighter(c), 0.3)!
            : Color.lerp(const Color(0xFFFFFFFF), lighter(c), 0.8)!
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          (under == null ? 0.9 : soft) * k,
        ),
    );

/// A part of a character as shading alone.
void shadePart(
  Canvas canvas,
  Path path,
  Color c, {
  double dark = 0,
  void Function()? marks,
}) {
  if (path.getBounds().isEmpty) return;
  final k = _size(path);
  final solid = Solid(path, 1.3 * math.max(k, 0.6));
  final lit = under == null ? path : path.shift(toLight * 7 * k);
  _bare(canvas, lit, c, k);
  rub(canvas, lit, c, k);
  scribble(canvas, solid, _set(c), k, dark: dark);
  if (marks == null) return;
  final form = under;
  final part = inside;
  under = solid;
  inside = path;
  canvas.save();
  marks();
  canvas.restore();
  under = form;
  inside = part;
}

/// The share of [path] on the part below it.
Path _within(Path path) {
  final on = inside;
  if (on == null) return path;
  try {
    return Path.combine(PathOperation.intersect, path, on);
    // ignore: avoid_catching_errors
  } on StateError {
    // The engine cannot combine some thin shapes: they stay whole.
    return path;
  }
}

/// A mark in its own colour on the part below it.
void shadeMark(Canvas canvas, Path path, Color c) {
  final all = _within(path);
  if (all.getBounds().isEmpty) return;
  final k = _size(all);
  final solid = Solid(all, 1.1 * math.max(k, 0.6));
  final light = c.computeLuminance();
  if ((light > 0.45 || light < 0.1) && all.getBounds().longestSide < 14) {
    return canvas.drawPath(
      all,
      Paint()
        ..color = light > 0.85 ? const Color(0xFFFFFEFA) : c
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.7),
    );
  }
  if (light > 0.85) {
    canvas.drawPath(
      all,
      Paint()
        ..color = const Color(0xFFFFFEFA)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 0.7 * k),
    );
    return scribble(canvas, solid, [
      (const Color(0xFFD9BFA6), wayOf(c), 1.5, 0.35, 1.1, 0.4),
    ], k);
  }
  final big = all.getBounds().longestSide > 60;
  _bare(canvas, all, c, k, big ? 3.5 : 1.1);
  scribble(
    canvas,
    solid,
    _set(c),
    k,
    form: big ? under : null,
    loose: big ? 5 : 0.8,
  );
}

/// The same pencil again, harder, with ends that fade out.
void shadeAgain(Canvas canvas, Path path, Color c, [double k = 1]) {
  final all = _within(path);
  if (all.getBounds().isEmpty) return;
  final turn = wayOf(c);
  scribble(
    canvas,
    Solid(all, 1.3),
    [
      (darker(c), turn - 0.1, 1.5, 0, 1, 0.36 * k),
      (darker(darker(c)), turn + 0.2, 2.6, 0, 1, 0.14 * k),
    ],
    math.max(_size(all), 0.7),
    loose: 3,
    tone: (_) => 0.9,
  );
}

/// Single strokes of one pencil that are put where they are needed.
class Strokes {
  final _send = <double>[];
  final _cut = <double>[];
  final _tint = <int>[];

  /// A stroke of [len] at [at] in the direction [angle], [thick] wide.
  void add(Offset at, double angle, double len, double thick, Color c, int i) {
    var size = 0;
    final want = len / thick;
    while (size < 3 && _lengths[size] < want) {
      size++;
    }
    final big = len / _lengths[size];
    final kind = (_hash(i, 7, 20) * _kinds).floor();
    final x = math.cos(angle) * big / _px;
    final y = math.sin(angle) * big / _px;
    const ax = _cellW * _px / 2;
    const ay = _cellH * _px / 2;
    _send.addAll([x, y, at.dx - x * ax + y * ay, at.dy - y * ax - x * ay]);
    final top = (size * _kinds + kind) * _cellH * _px;
    _cut.addAll([0, top, _cellW * _px, top + _cellH * _px]);
    _tint.add(c.toARGB32());
  }

  void draw(Canvas canvas) {
    if (_tint.isEmpty) return;
    canvas.drawRawAtlas(
      _marks,
      Float32List.fromList(_send),
      Float32List.fromList(_cut),
      Int32List.fromList(_tint),
      BlendMode.modulate,
      null,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }
}

/// A line that a pencil draws in short strokes over each other. [w] is its
/// width, and [press] gives the pressure from its start to its end.
void sketch(
  Canvas canvas,
  Path path,
  Color c,
  double w, {
  double alpha = 0.8,
  double Function(double t)? press,
  int passes = 4,
}) {
  final all = Strokes();
  final thick = w * 0.5;
  for (final m in path.computeMetrics()) {
    for (var pass = 0; pass < passes; pass++) {
      final step = thick * 3.2;
      final n = math.max(2, (m.length / step).round());
      for (var i = 0; i < n; i++) {
        final t = (i + 0.2 + 0.6 * _hash(i, pass, 51)) / n;
        final at = m.getTangentForOffset(m.length * t);
        if (at == null) continue;
        final p = press?.call(t) ?? 1;
        if (p < 0.05) continue;
        final v = at.vector;
        final out = Offset(-v.dy, v.dx);
        final off = (_hash(i, pass, 52) - 0.5) * (w - thick) * p;
        final len = math.min(thick * (5 + 4 * _hash(i, pass, 53)), m.length);
        all.add(
          at.position + out * off,
          math.atan2(v.dy, v.dx) + (_hash(i, pass, 54) - 0.5) * 0.16,
          len,
          thick * (0.6 + 0.4 * p),
          c.withValues(alpha: (alpha * (0.45 + 0.55 * p)).clamp(0, 1)),
          i + pass * 97,
        );
      }
    }
  }
  all.draw(canvas);
}

/// The eye of a coloured pencil drawing: no ring and no fill, in eye units.
void strokeEye(
  Canvas canvas,
  Rect all,
  Color bead,
  Color glow,
  Color line,
  double side,
  bool lash,
  Offset look,
  double star,
) {
  final c = all.center;
  final rx = all.width / 2;
  final ry = all.height / 2;
  final oval = Path()..addOval(all);
  final dark = Color.lerp(bead, line, 0.5)!;
  final iris = Color.lerp(bead, glow, 0.5)!;
  final pale = Color.lerp(bead, glow, 0.85)!;
  canvas.drawPath(
    oval,
    Paint()
      ..color = Color.lerp(const Color(0xFFFFFDF8), pale, 0.22)!
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
  );
  const k = 6.4;
  const deep = 0.62;
  scribble(
    canvas,
    Solid(oval, 3),
    [
      (pale, 0.15, 1.1, -1, -0.5, 0.7),
      (iris, -0.05, 1.2, 0.05, 0.75, 0.8),
      (dark, 0.2, 1.35, 0.4, 1, deep),
      (dark, -0.35, 1.9, 0.6, 1.05, deep * 0.8),
    ],
    k,
    loose: 1.4,
    tone: (u) =>
        0.95 - 0.9 * smoothstep(-0.95, 0.45, u.dy) + 0.15 * u.dx * u.dx,
  );
  final pupil = Path()
    ..addOval(
      Rect.fromCenter(
        center: c + look * 0.6 - const Offset(0, 4),
        width: rx * 0.95,
        height: ry * 1.15,
      ),
    );
  scribble(
    canvas,
    Solid(pupil, 3),
    [(dark, 0.1, 1.2, -1, -0.5, deep), (dark, 0.6, 1.8, -1, -0.5, deep * 0.7)],
    k,
    loose: 2,
    tone: (_) => 1,
  );
  for (final (at, r) in [
    (Offset(c.dx - 26, c.dy - 34), 27.0),
    (Offset(c.dx + 27, c.dy + 36), 12.0),
  ]) {
    canvas.drawPath(
      glint(at + look, r, star),
      Paint()
        ..color = const Color(0xFFFFFDF8)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
  }
  // The pencil is heavy on the lid and light or absent below.
  sketch(
    canvas,
    Path()..addArc(all.inflate(1), rad(168), rad(204)),
    dark,
    15,
    alpha: 0.6,
    press: (t) =>
        math.pow(math.sin(math.pi * (0.08 + 0.84 * t)), 0.7).toDouble(),
    passes: 5,
  );
  if (lash) {
    final at = Offset(c.dx + side * rx * 0.95, c.dy - 22);
    for (final (dx, dy) in const [(24.0, -15.0), (20.0, -24.0)]) {
      sketch(
        canvas,
        Path()
          ..moveTo(at.dx - side * 6, at.dy + 3)
          ..lineTo(at.dx + side * dx, at.dy + dy),
        dark,
        9,
        press: (t) => 1 - 0.7 * t,
        passes: 3,
      );
    }
  }
}

/// The mouth of a coloured pencil drawing, in mouth units.
void strokeMouth(Canvas canvas, Path cavity, Color inside, Color line) {
  final box = cavity.getBounds();
  if (box.height > 50) {
    scribble(
      canvas,
      Solid(cavity, 4),
      [(inside, 0.1, 0.9, -1, -0.5, 0.85), (inside, 0.6, 1.1, -1, -0.5, 0.7)],
      6,
      tone: (_) => 1,
    );
  }
  sketch(canvas, cavity, line, 26, alpha: 0.5, passes: 3);
}
