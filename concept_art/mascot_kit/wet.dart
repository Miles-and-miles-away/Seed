// The wet look that all characters share: mixed colours in a clean edge.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'kit.dart';
import 'skin.dart';

const _violet = Color(0xFF7A5CD8);
const pbrushInk = Color(0xFFDC5FAE);
const _blue = Color(0xFF3F74D6);
const _teal = Color(0xFF1FA9B0);
const _coral = Color(0xFFEE5B45);
const _gold = Color(0xFFF0A62A);

double hashAt(num n) {
  final v = math.sin(n * 91.7 + 4.3) * 24634.6345;
  return v - v.floorToDouble();
}

Color deepOf(Color c) => Color.lerp(c, const Color(0xFF2A1250), 0.38)!;

/// The grain of the paper: specks that take pigment away.
final Shader paperGrain = () {
  final r = PictureRecorder();
  final c = Canvas(r);
  for (var i = 0; i < 9000; i++) {
    c.drawCircle(
      Offset(hashAt(i) * 256, hashAt(i + 0.37) * 256),
      0.35 + 0.8 * hashAt(i + 0.71),
      Paint()..color = Color.fromRGBO(0, 0, 0, 0.15 + 0.55 * hashAt(i + 0.13)),
    );
  }
  final img = r.endRecording().toImageSync(256, 256);
  final m = Float64List(16)
    ..[0] = 0.5
    ..[5] = 0.5
    ..[10] = 1
    ..[15] = 1;
  return ImageShader(img, TileMode.repeated, TileMode.repeated, m);
}();

/// All contours of [path] as one shape.
Path oneShape(Path path) {
  var all = Path();
  for (final m in path.computeMetrics()) {
    final part = m.extractPath(0, m.length)..close();
    try {
      all = Path.combine(PathOperation.union, all, part);
      // ignore: avoid_catching_errors
    } on StateError {
      all.addPath(part, Offset.zero);
    }
  }
  return all;
}

/// [path] by a free hand: the edge goes [amp] in and out, and [grow] wider.
Path byHand(Path path, double amp, num seed, {double grow = 0}) {
  final all = Path();
  for (final m in path.computeMetrics()) {
    if (m.length < 6) continue;
    final n = (m.length / 5).round().clamp(10, 120);
    all.addPath(
      smooth([
        for (var i = 0; i < n; i++)
          if (m.getTangentForOffset(m.length * i / n) case final t?)
            if (i / n * math.pi * 2 case final w)
              t.position +
                  Offset(t.vector.dy, -t.vector.dx) *
                      (grow +
                          amp *
                              (0.5 * math.sin(w * 3 + seed * 2.3) +
                                  0.35 * math.sin(w * 8 + seed * 5.1) +
                                  0.25 * math.sin(w * 17 + seed * 1.7))),
      ]),
      Offset.zero,
    );
  }
  return all;
}

/// How the wet paint moves: [flow] is the walk speed (1 = right), [slosh] is the
/// swing of the water, and [wet] is the time of the slow drift. 0 = dry.
double flow = 0;
double slosh = 0;
double wet = 0;

/// -1 for a contour that goes clockwise on the screen, or 1.
double windOf(PathMetric m) {
  var area = 0.0;
  Offset? a;
  for (var i = 0; i <= 24; i++) {
    final b = m.getTangentForOffset(m.length * i / 24)?.position;
    if (a != null && b != null) area += a.dx * b.dy - b.dx * a.dy;
    a = b;
  }
  return area > 0 ? -1 : 1;
}

double wobble(Offset q) =>
    0.5 * math.sin(q.dx * 0.15 + q.dy * 0.11) +
    0.35 * math.sin(q.dy * 0.42 - q.dx * 0.28 + 1) +
    0.15 * math.sin(q.dx * 0.7 + q.dy * 0.6 + 2);

/// Like [byHand], but the wobble stays at its place when the part moves.
Path heldHand(Path path, double amp, {double fine = 1, double grow = 0}) {
  final all = Path();
  final mid = path.getBounds().center;
  for (final m in path.computeMetrics()) {
    if (m.length < 6) continue;
    final n = (m.length / 5).round().clamp(10, 120);
    final side = windOf(m);
    all.addPath(
      smooth([
        for (var i = 0; i < n; i++)
          if (m.getTangentForOffset(m.length * i / n) case final t?)
            t.position +
                Offset(t.vector.dy, -t.vector.dx) *
                    (side * (amp * wobble((t.position - mid) * fine) - grow)),
      ]),
      Offset.zero,
    );
  }
  return all;
}

typedef Drop = (Offset, double, Color, double);

/// One wash that dries on the paper: pigment gathers at the edge, wet [drops]
/// run into it, the grain shows, and [bare] paper stays white.
void pool(
  Canvas canvas,
  Path path,
  Color c, {
  double alpha = 0.5,
  double edge = 0.55,
  double wide = 5,
  List<Drop> drops = const [],
  Path? bare,
  double grain = 0.35,
}) {
  final box = path.getBounds().inflate(30);
  canvas
    ..saveLayer(box, Paint()..blendMode = BlendMode.multiply)
    ..drawPath(path, Paint()..color = c.withValues(alpha: alpha))
    ..save()
    ..clipPath(path);
  for (final (at, r, color, a) in drops) {
    canvas.drawCircle(
      at,
      r,
      Paint()
        ..color = color.withValues(alpha: a)
        ..blendMode = BlendMode.srcATop
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.42),
    );
  }
  canvas
    ..drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = wide * 1.6
        ..color = c.withValues(alpha: edge * 0.7)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, wide * 0.55),
    )
    ..drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = deepOf(c).withValues(alpha: edge * 0.75),
    )
    ..restore();
  if (bare != null) {
    canvas.drawPath(bare, Paint()..blendMode = BlendMode.dstOut);
  }
  canvas
    ..saveLayer(
      box,
      Paint()
        ..blendMode = BlendMode.dstOut
        ..color = Color.fromRGBO(0, 0, 0, grain),
    )
    ..drawRect(box, Paint()..shader = paperGrain)
    ..restore()
    ..restore();
}

/// Back marks that water lifts out of the paint.
void wetMarks(Canvas canvas, Form f, List<Mark> marks) {
  for (final (a, y, w, h) in marks) {
    final (path, wide) = f.disc(a, y, w, h);
    final alpha = smoothstep(0.1, 0.5, wide / math.min(w, h));
    if (alpha == 0) continue;
    final paint = Paint()
      ..color = _white.withValues(alpha: 0.6 * alpha)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.7);
    canvas.drawPath(heldHand(path, 0.6, grow: 1.4), paint);
  }
}

/// A colour that runs into a body: its place and size as shares of the box.
typedef Run = (double, double, double, Color, double);

/// The paint of a body: the first wash, its strength and what runs into it.
typedef Mix = ({Color base, double alpha, List<Run> runs, bool shine});

const Color _white = Color(0xFFFFFFFF);
const Color _peach = Color(0xFFF58A6A);
const Map<int, Mix> _mixes = {
  0xFFB3A4F5: (
    base: Color(0xFF9A84EC),
    alpha: 0.5,
    shine: true,
    runs: [
      (0.02, 0.35, 0.26, pbrushInk, 0.7),
      (0.36, 0.0, 0.2, _peach, 0.65),
      (0.95, 0.3, 0.2, _blue, 0.6),
      (0.98, 0.8, 0.24, _violet, 0.8),
      (0.12, 0.9, 0.24, _blue, 0.7),
      (0.5, 1.05, 0.26, _teal, 0.9),
      (0.62, 0.45, 0.2, _white, 0.35),
    ],
  ),
  // The cap: gold in the light, rose and plum away from it.
  0xFFE5483A: (
    base: Color(0xFFEA4A3C),
    alpha: 0.7,
    shine: false,
    runs: [
      (0.05, 0.6, 0.17, pbrushInk, 0.7),
      (0.36, 0.0, 0.17, _gold, 0.75),
      (0.92, 0.35, 0.13, Color(0xFFD63A7A), 0.7),
      (0.97, 0.85, 0.15, _violet, 0.75),
      (0.3, 1.05, 0.15, Color(0xFFD63A7A), 0.7),
      (0.66, 1.05, 0.15, Color(0xFFB0307A), 0.6),
      (0.58, 0.4, 0.13, _white, 0.25),
      (0.22, 0.34, 0.075, _white, 0.6),
    ],
  ),
  // The stem: cream, with the rose of the cap and the green of the moss.
  0xFFF7E6C4: (
    base: Color(0xFFF2C078),
    alpha: 0.54,
    shine: false,
    runs: [
      (0.02, 0.45, 0.24, Color(0xFFF08A9A), 0.6),
      (0.95, 0.45, 0.2, _peach, 0.6),
      (0.98, 0.85, 0.24, _violet, 0.5),
      (0.1, 0.95, 0.22, Color(0xFF9FC46A), 0.6),
      (0.5, 1.05, 0.26, Color(0xFF6FBF8A), 0.7),
      (0.55, 0.55, 0.22, _white, 0.45),
    ],
  ),
  // The trunk: amber, with the rose of the crown and the green of the ground.
  0xFFB57A54: (
    base: Color(0xFFD9883A),
    alpha: 0.74,
    shine: false,
    runs: [
      (0.06, 0.35, 0.17, Color(0xFFF0869A), 0.55),
      (0.5, 0.0, 0.2, pbrushInk, 0.4),
      (0.88, 0.4, 0.18, Color(0xFFD8553A), 0.6),
      (0.95, 0.9, 0.24, _violet, 0.6),
      (0.1, 0.92, 0.22, _gold, 0.7),
      (0.45, 1.03, 0.22, Color(0xFF7DB45A), 0.75),
      (0.5, 0.5, 0.18, _white, 0.4),
    ],
  ),
};
// The colour that runs into each small part. A part with no entry gets pink.
const Map<int, Color> _seconds = {
  0xFFFF8F6E: pbrushInk,
  0xFFFFD166: _coral,
  0xFF6FD6DC: _blue,
  0xFF5DBB6E: _blue,
  0xFF8CC6EE: _violet,
  0xFF5E9FDB: _violet,
  0xFF82B85A: _violet,
  0xFF62993F: _violet,
  0xFFF7E6C4: Color(0xFFF08A9A),
  0xFFB57A54: Color(0xFFD8557A),
  0xFFC79A78: Color(0xFF7FC08A),
};

/// The paint of each part, small or large.
void wetPart(Canvas canvas, Path raw, Color fill, {bool loose = false}) {
  final path = oneShape(raw);
  final box = path.getBounds();
  final size = box.shortestSide;
  if (size < 1) return;
  final body = _mixes[fill.toARGB32()];
  if (fill.toARGB32() == 0xFF6FD6DC) {
    canvas.drawPath(path.shift(toLight * -3.4), Paint()..color = brushInk);
  }
  canvas.drawPath(path, Paint()..color = _white);
  if (body != null && box.longestSide > 70) {
    final wash = loose
        ? byHand(raw, 1.6, 1, grow: 1.4)
        : heldHand(path, 1.2, fine: 0.5, grow: 1);
    if (!loose) canvas.drawPath(wash, Paint()..color = _white);
    return _wetBody(canvas, wash, box, body);
  }
  final c = switch (fill.toARGB32()) {
    0xFFB3A4F5 => _violet,
    0xFFF7E6C4 => const Color(0xFFEDB56A),
    0xFFC79A78 => const Color(0xFFD9B06A),
    _ => tint(fill).withValues(alpha: 1),
  };
  pool(
    canvas,
    path,
    c,
    alpha: 0.52,
    edge: 0.2,
    wide: 3,
    drops: [
      (
        box.bottomCenter,
        box.longestSide * 0.4,
        _seconds[fill.toARGB32()] ?? pbrushInk,
        0.75,
      ),
      (box.topLeft, size * 0.4, _white, 0.45),
    ],
  );
}

void _wetBody(Canvas canvas, Path wash, Rect box, Mix body) {
  final w = box.width;
  final h = box.height;
  Offset at(double x, double y) => box.topLeft + Offset(w * x, h * y);
  final shine = smooth([
    for (var i = 0; i < 10; i++)
      at(0.2, 0.24) +
          rot(
            Offset.fromDirection(i * math.pi / 5).scale(
              w * 0.075 * (0.85 + 0.3 * hashAt(i)),
              h * 0.05 * (0.85 + 0.3 * hashAt(i + 5)),
            ),
            -35,
          ),
  ]);
  pool(
    canvas,
    wash,
    body.base,
    alpha: body.alpha,
    edge: 0.45,
    drops: [
      for (final (i, (x, y, r, c, a)) in body.runs.indexed)
        (
          at(
            x +
                0.07 * slosh -
                0.05 * flow +
                0.045 * math.sin(i * 2) * math.sin(wet),
            y + 0.04 * math.sin(i * 1.7 + 1) * math.sin(wet * 2),
          ),
          w * r,
          c,
          a,
        ),
    ],
    bare: body.shine ? shine : null,
  );
}

/// The line of a very small part: one hard shadow of ink on the shaded side.
void inkUnder(Canvas canvas, Path path, double reach) =>
    canvas.drawPath(path.shift(toLight * -reach), Paint()..color = brushInk);

/// The white spots of a cap: bare paper with a little pigment at the edge.
void wetSpot(Canvas canvas, Path path, double alpha) {
  final box = path.getBounds();
  final size = box.longestSide;
  canvas
    ..saveLayer(null, Paint()..color = brushInk.withValues(alpha: alpha))
    ..drawPath(path, Paint()..color = _white);
  pool(
    canvas,
    path,
    const Color(0xFFF2B49A),
    alpha: 0.1,
    edge: 0.4,
    wide: 1.6,
    grain: 0.2,
    drops: [(box.bottomRight, size * 0.45, pbrushInk, 0.3)],
  );
  canvas.restore();
}

/// The crown of the tree: the colours mix inside the edge, and a few thin
/// washes still run past it.
void wetCrown(Canvas canvas, Path crown, List<(Offset, double)> lobes) {
  final box = crown.getBounds();
  final mid = box.center;
  final w = box.width;
  const rose = Color(0xFFE8607F);
  Offset at(double x, double y) => box.topLeft + Offset(w * x, box.height * y);
  for (final (i, (c, r)) in lobes.indexed) {
    glaze(canvas, c + (c - mid) * 0.08, r * 1.12, i * 1.7, rose, 0.13);
  }
  canvas.drawPath(crown, Paint()..color = _white);
  pool(
    canvas,
    heldHand(crown, 1.2, fine: 0.5, grow: 1),
    rose,
    alpha: 0.52,
    edge: 0.4,
    drops: [
      for (final (i, (x, y, r, c, a)) in const <Run>[
        (0.04, 0.5, 0.2, pbrushInk, 0.6),
        (0.32, 0.02, 0.19, _peach, 0.75),
        (0.9, 0.3, 0.17, _violet, 0.55),
        (0.96, 0.8, 0.2, _violet, 0.75),
        (0.12, 0.98, 0.17, Color(0xFFC23C8C), 0.7),
        (0.55, 1.03, 0.2, Color(0xFFC23C8C), 0.7),
        (0.55, 0.42, 0.18, _white, 0.35),
      ].indexed)
        (
          at(
            x +
                0.06 * slosh -
                0.04 * flow +
                0.04 * math.sin(i * 2) * math.sin(wet),
            y + 0.04 * math.sin(i * 1.7 + 1) * math.sin(wet * 2),
          ),
          w * r,
          c,
          a,
        ),
    ],
  );
  for (final (i, (c, r)) in lobes.indexed) {
    final out = c - mid;
    final low = -(out.dx * toLight.dx + out.dy * toLight.dy);
    glaze(
      canvas,
      c - out * 0.05,
      r * 0.8,
      i * 2.9 + 1,
      low > 10 ? const Color(0xFFC23C8C) : rose,
      0.1,
    );
  }
}
