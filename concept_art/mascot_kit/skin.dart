// The styles that a character can wear. The kit asks here for each paint.
import 'dart:math' as math;
import 'dart:ui';
import 'kit.dart';
import 'pencil.dart';
import 'strokes.dart';

enum Skin { ink, gradient, pencil, flat, cut, brush, grove }

Skin skin = Skin.ink;

/// The drawing number of the pencil lines. A new number moves them a little.
int boil = 0;

/// The time in seconds, for the petals that fall.
double clock = 1.1;

/// Where the body was some seconds ago, seen from where it is now.
Offset Function(double ago) moved = _still;
Offset _still(double ago) => Offset.zero;

/// The ink of the brush line and the eyes.
const Color brushInk = Color(0xFF613A22);

const Color _violet = Color(0xFF9566E2);
const Color _cream = Color(0xFFFFF3D6);
const Color gradientInk = Color(0xFF2A1240);

/// No line, and a gradient in each part.
bool get soft => skin == Skin.gradient || skin == Skin.grove;

/// A dark body with a cream face.
bool get dusky => skin == Skin.flat;

/// The outline is so wide that it goes over the face at the edge.
bool get bold => skin == Skin.cut || skin == Skin.brush;

const Color paper = Color(0xFFF8EBD6);
const Map<int, Color> _night = {
  0xFFB57A54: Color(0xFF3F2745),
  0xFFB3A4F5: Color(0xFF2D2A63),
  0xFFF7E6C4: Color(0xFF4A2434),
};
const Map<int, Color> _block = {
  0xFFB57A54: Color(0xFFC58D58),
  0xFFB3A4F5: Color(0xFFB1A4F0),
  0xFFF7E6C4: Color(0xFFF6E5C1),
};
const Color _pine = Color(0xFF1F2C2A);
const Color _navy = Color(0xFF1B2444);
const Color _soot = Color(0xFF331A17);
bool isBody(Color c) => _night.containsKey(c.toARGB32());

/// The line colour of a character with the kit line [c].
Color lineOf(Color c) => switch (skin) {
  Skin.ink => c,
  Skin.gradient => gradientInk,
  Skin.pencil => Color.lerp(c, const Color(0xFF8A8A99), 0.3)!,
  Skin.flat => const Color(0xFF2A1830),
  Skin.brush => brushInk,
  Skin.grove => const Color(0xFF2B1A20),
  Skin.cut => switch (c.toARGB32()) {
    0xFF3A1408 => _pine,
    0xFF262058 => _navy,
    _ => _soot,
  },
};

const Map<int, Color> _flatInks = {
  0xFFF7CDB2: Color(0xFF331523),
  0xFFE27F76: Color(0xFFA83A44),
  0xFF9A5F42: Color(0xFF2A1830),
  0xFF9685E3: Color(0xFF1D1A47),
  0xFFE6CC9E: Color(0xFF331523),
  0xFFD9A47C: Color(0xFF6A4A70),
  0xFFDDD5FD: Color(0xFF5B57A6),
  0xFFFFF8E6: Color(0xFF7A4A5C),
  0xFF82B85A: Color(0xFFEA7F98),
  0xFF62993F: Color(0xFFC4527A),
  0xFFF8A9C8: Color(0xFFFFE3DC),
  0xFFFFE08A: Color(0xFFF2B544),
  0xFF8CC6EE: Color(0xFF4FA3C7),
  0xFF5E9FDB: Color(0xFF2F6F9E),
  0xFFFFD166: Color(0xFFF4B740),
  0xFFEBA83C: Color(0xFFD9862B),
  0xFF6FD6DC: Color(0xFF35B0AC),
  0xFF48B9C4: Color(0xFF217F86),
  0xFFFF8F6E: Color(0xFFF56B55),
  0xFFFFD0BC: Color(0xFFFFC9B4),
  0xFF5DBB6E: Color(0xFF2E8F7C),
  0xFFE5483A: Color(0xFFE2504A),
  0xFFC4332B: Color(0xFFAE2F47),
  0xFFFFF3DC: Color(0xFFFFE6CC),
  0xFFF2CDB4: Color(0xFFE9A79A),
  0xFFF8A398: Color(0xFFE2504A),
};
const Map<int, Color> _cutInks = {
  0xFFF7CDB2: Color(0xFF331A17),
  0xFFE27F76: Color(0xFFC8412E),
  0xFF9A5F42: Color(0xFF1F2C2A),
  0xFF9685E3: Color(0xFF1B2444),
  0xFFE6CC9E: Color(0xFF331A17),
  0xFFD9A47C: paper,
  0xFFDDD5FD: paper,
  0xFFFFF8E6: paper,
  0xFF82B85A: Color(0xFF71B05E),
  0xFF62993F: Color(0xFF1F2C2A),
  0xFFF8A9C8: paper,
  0xFFFFE08A: Color(0xFFD9692F),
  0xFF8CC6EE: Color(0xFFD9692F),
  0xFF5E9FDB: Color(0xFFD9692F),
  0xFFFFD166: Color(0xFFFDC860),
  0xFFEBA83C: Color(0xFF1B2444),
  0xFF6FD6DC: Color(0xFF65C7C6),
  0xFF48B9C4: Color(0xFF3E9A98),
  0xFFFF8F6E: Color(0xFFF88361),
  0xFFFFD0BC: paper,
  0xFF5DBB6E: Color(0xFF3E9A98),
  0xFFE5483A: Color(0xFFDC4835),
  0xFFC4332B: Color(0xFF331A17),
  0xFFFFF3DC: paper,
  0xFFF2CDB4: paper,
  0xFFF8A398: Color(0xFFEF8B78),
};
const Map<int, Color> _washInks = {
  0xFFB57A54: Color(0xFFD9883A),
  0xFFB3A4F5: Color(0xFF8A74E0),
  0xFFF7E6C4: Color(0xFFF2CB8C),
  0xFFF7CDB2: Color(0xFFE8967A),
  0xFFE27F76: Color(0xFFD8352F),
  0xFF9A5F42: Color(0xFFB8603A),
  0xFF9685E3: Color(0xFF5E63C8),
  0xFFE6CC9E: Color(0xFFD98A5A),
  0xFFD9A47C: Color(0xCCFFFFFF),
  0xFFDDD5FD: Color(0xCCFFFFFF),
  0xFFFFF8E6: Color(0xCCFFFFFF),
  0xFF82B85A: Color(0xFFE8607F),
  0xFF62993F: Color(0xFFE8607F),
  0xFFF8A9C8: Color(0xFFFFD9D2),
  0xFFFFE08A: Color(0xFFE9A02E),
  0xFFFFD166: Color(0xFFE9A02E),
  0xFF6FD6DC: Color(0x9935B8BC),
  0xFF48B9C4: Color(0x552BA3B0),
  0xFFFF8F6E: Color(0xFFEE5A3C),
  0xFFFFD0BC: Color(0x99FFFFFF),
  0xFF5DBB6E: Color(0xFF2F9A78),
  0xFFE5483A: Color(0xFFDC2A22),
  0xFFC4332B: Color(0x55A81C2C),
  0xFFFFF3DC: Color(0xFFFFF6E8),
  0xFFF2CDB4: Color(0xFFF7D9CC),
  0xFFF8A398: Color(0xFFD8352F),
};

const Map<int, (Color, Color)> _groveEnds = {
  0xFFB57A54: (Color(0xFFC98D5D), Color(0xFF945A43)),
  0xFF82B85A: (Color(0xFFB8D859), Color(0xFF4B7148)),
  0xFF62993F: (Color(0xFF739B40), Color(0xFF466F45)),
  0xFFB3A4F5: (Color(0xFFC4B4FE), Color(0xFF7A6EBC)),
  0xFF6FD6DC: (Color(0xFF90E6DA), Color(0xFF4A979F)),
  0xFFFF8F6E: (Color(0xFFFEB985), Color(0xFFC9574F)),
  0xFFFFD166: (Color(0xFFFFE4B4), Color(0xFFE9994C)),
  0xFF5DBB6E: (Color(0xFF98CF5E), Color(0xFF3D7B60)),
  0xFFF7E6C4: (Color(0xFFFFF7E9), Color(0xFFDBB08A)),
  0xFFE5483A: (Color(0xFFFF663B), Color(0xFF933045)),
  0xFFF8A9C8: (Color(0xFFFFC8A6), Color(0xFFE7886F)),
  0xFF8CC6EE: (Color(0xFF9ED6EA), Color(0xFF5D92B7)),
  0xFF5E9FDB: (Color(0xFF66A9D4), Color(0xFF41749E)),
  0xFFFFF3DC: (Color(0xFFFFFEFA), Color(0xFFEED0A8)),
  0xFFF8A398: (Color(0xFFFFB799), Color(0xFFC46F66)),
};
const Map<int, Color> _groveFlats = {
  0xFFF7CDB2: Color(0xFFDDAA8B),
  0xFFE27F76: Color(0xFFC2675E),
  0xFF9A5F42: Color(0xFF8B5246),
  0xFF9685E3: Color(0xFF7567B6),
  0xFFE6CC9E: Color(0xFFD9A781),
  0xFFD9A47C: Color(0x00000000),
  0xFFDDD5FD: Color(0x00000000),
  0xFFFFF8E6: Color(0x00000000),
  0xFF48B9C4: Color(0xFF4999A0),
  0xFFFFD0BC: Color(0xFFF9CD9C),
  0xFFEBA83C: Color(0xFFE08548),
  0xFFC4332B: Color(0xFF962C47),
  0xFFFFE08A: Color(0xFFEB9F76),
};

/// The hands of the grove style, one accent for each body.
Color? handOf(Color c) => skin != Skin.grove
    ? null
    : const {
        0xFFB57A54: Color(0xFFE79A48),
        0xFFB3A4F5: Color(0xFF6FA9A0),
        0xFFF7E6C4: Color(0xFFC95B3C),
      }[c.toARGB32()];

/// The light and the deep end of each colour in the gradient style.
const Map<int, (Color, Color)> _ends = {
  0xFFB3A4F5: (Color(0xFFD8C0FE), Color(0xFF7F62CB)),
  0xFF6FD6DC: (Color(0xFF9CFFEB), Color(0xFF2B9DC5)),
  0xFFFF8F6E: (Color(0xFFFDB076), Color(0xFFFC675F)),
  0xFFFFD166: (Color(0xFFFFF0A2), Color(0xFFFFA04D)),
  0xFF5DBB6E: (Color(0xFF94E275), Color(0xFF068C82)),
  0xFFB57A54: (Color(0xFFE3AB68), Color(0xFF8B3B44)),
  0xFF82B85A: (Color(0xFFC1DD56), Color(0xFF009270)),
  0xFF62993F: (Color(0xFF81C247), Color(0xFF02725F)),
  0xFFF8A9C8: (Color(0xFFFFD5DF), Color(0xFFF06DA2)),
  0xFF8CC6EE: (Color(0xFFB8F1F9), Color(0xFF4A8EE8)),
  0xFF5E9FDB: (Color(0xFF83C6F9), Color(0xFF2F64C8)),
  0xFFF7E6C4: (Color(0xFFFFFFFB), Color(0xFFEFB58C)),
  0xFFE5483A: (Color(0xFFF7863B), Color(0xFFB80059)),
  0xFFFFF3DC: (Color(0xFFFFFFFD), Color(0xFFFFDAB1)),
  0xFFF8A398: (Color(0xFFFFCEB2), Color(0xFFE96181)),
};

/// The flat colours of the marks and the shades in the gradient style.
const Map<int, Color> _flats = {
  0xFF9685E3: Color(0xFF8867D0),
  0xFFDDD5FD: Color(0xFFD6C1FA),
  0xFF48B9C4: Color(0xFF3BA9C5),
  0xFFFFD0BC: Color(0xFFFFD4AE),
  0xFFEBA83C: Color(0xFFF38E40),
  0xFF9A5F42: Color(0xFF994F4B),
  0xFFD9A47C: Color(0xFFE4B180),
  0xFFE6CC9E: Color(0xFFEDB793),
  0xFFC4332B: Color(0xFFC01656),
  0xFFF2CDB4: Color(0xFFF8C8AA),
};

(Color, Color) _endsOf(Color c) {
  final known = (skin == Skin.grove ? _groveEnds : _ends)[c.toARGB32()];
  if (known != null) return known;
  final h = HSL.of(c);
  return (h.moved(-12, 0.1), h.moved(24, -0.16));
}

class HSL {
  HSL(this.h, this.s, this.l);
  factory HSL.of(Color c) {
    final hi = math.max(c.r, math.max(c.g, c.b));
    final lo = math.min(c.r, math.min(c.g, c.b));
    final d = hi - lo;
    final l = (hi + lo) / 2;
    if (d == 0) return HSL(0, 0, l);
    final h = hi == c.r
        ? ((c.g - c.b) / d) % 6
        : (hi == c.g ? (c.b - c.r) / d + 2 : (c.r - c.g) / d + 4);
    return HSL(h * 60, d / (1 - (2 * l - 1).abs()), l);
  }
  final double h;
  final double s;
  final double l;
  Color moved(double turn, double up) {
    final q = (l + up).clamp(0.0, 1.0);
    final a = s * math.min(q, 1 - q);
    double f(double n) {
      final k = (n + (h + turn) / 30) % 12;
      return q - a * math.max(-1, math.min(math.min(k - 3, 9 - k), 1));
    }

    return Color.from(alpha: 1, red: f(0), green: f(8), blue: f(4));
  }
}

const Color _bark = Color(0xFFC98350);

/// The pencil strokes make a colour dull, so each pencil is stronger.
Color strong(Color c) {
  if (skin == Skin.pencil && c.toARGB32() == 0xFFB57A54) return _bark;
  final l = c.computeLuminance();
  double up(double v) => (v + 0.1 * (v - l) - 0.02).clamp(0.0, 1.0);
  return Color.from(alpha: 1, red: up(c.r), green: up(c.g), blue: up(c.b));
}

/// The flat colour of a mark in this skin.
Color tint(Color c) => switch (skin) {
  Skin.ink => c,
  Skin.gradient =>
    _flats[c.toARGB32()] ??
        (_ends.containsKey(c.toARGB32())
            ? Color.lerp(_endsOf(c).$1, _endsOf(c).$2, 0.4)!
            : c),
  Skin.pencil => strong(c),
  Skin.flat => _night[c.toARGB32()] ?? _flatInks[c.toARGB32()] ?? c,
  Skin.cut => _block[c.toARGB32()] ?? _cutInks[c.toARGB32()] ?? c,
  Skin.brush => _washInks[c.toARGB32()] ?? c,
  Skin.grove =>
    _groveFlats[c.toARGB32()] ??
        (_groveEnds.containsKey(c.toARGB32())
            ? Color.lerp(_endsOf(c).$1, _endsOf(c).$2, 0.4)!
            : c),
};

/// The paint of a part or a large mark that fills [box].
Paint fillOf(Color c, Rect box, Offset toLight, {double dark = 0}) {
  if (!soft) return Paint()..color = tint(c);
  final (lit, deep) = _endsOf(c);
  final reach =
      toLight *
      (box.width * toLight.dx.abs() / 2 + box.height * toLight.dy.abs() / 2);
  return Paint()
    ..shader = Gradient.linear(
      box.center + reach,
      box.center - reach,
      [
        Color.lerp(lit, deep, 1.1 * dark)!,
        Color.lerp(lit, deep, 0.45 + 0.5 * dark)!,
        Color.lerp(deep, gradientInk, 0.25 * dark)!,
      ],
      const [0, 0.5, 1],
    );
}

/// The limbs of the coral grow out of the violet of the body.
Paint limbOf(Color c, Rect box, Offset toLight, double dark) {
  if (skin != Skin.gradient || c.toARGB32() != 0xFFFF8F6E) {
    return fillOf(c, box, toLight, dark: dark);
  }
  final (lit, deep) = _endsOf(c);
  return Paint()
    ..shader = Gradient.linear(
      Offset(0, box.bottom),
      Offset(0, box.top),
      [_violet, deep, lit],
      const [0.12, 0.6, 1],
    );
}

Paint rimLight(Color c) =>
    Paint()..color = Color.lerp(_endsOf(c).$1, _cream, 0.55)!;

/// The shade colours and the colour that each one makes darker.
const Map<int, Color> _pressed = {
  0xFF9685E3: Color(0xFFB3A4F5),
  0xFF48B9C4: Color(0xFF6FD6DC),
  0xFFC4332B: Color(0xFFE5483A),
  0xFF9A5F42: Color(0xFFB57A54),
  0xFFE6CC9E: Color(0xFFF7E6C4),
  0xFFF2CDB4: Color(0xFFF1E3DA),
};

/// A mark in its own pencil. A shade is the pencil of its part again.
void crayon(Canvas canvas, Path path, Color color, double alpha) {
  final box = path.getBounds();
  final same = _pressed[color.toARGB32()];
  if (box.isEmpty) return;
  alpha < 1
      ? canvas.saveLayer(box, Paint()..color = Color.fromRGBO(0, 0, 0, alpha))
      : canvas.save();
  same != null
      ? shadeAgain(canvas, path, strong(same))
      : shadeMark(canvas, path, strong(color));
  canvas.restore();
}

/// The blush: a few soft strokes of a pink pencil.
void rouge(Canvas canvas, Path path, double red) {
  final c = Color.lerp(const Color(0xFFFF8A78), const Color(0xFFF0503E), red)!;
  rougeOn(canvas, path, c, 1);
}

/// The light and the dark dabs of the flat style on the lobe at [at].
void dabs(Canvas canvas, Offset at, double r) {
  void dab(double x, double y, double w, Color c) {
    final a = at + Offset(x, y) * r;
    final k = w * r;
    canvas.drawPath(
      Path()
        ..moveTo(a.dx - k, a.dy + k * 0.4)
        ..quadraticBezierTo(
          a.dx - k * 0.2,
          a.dy - k * 0.9,
          a.dx + k,
          a.dy + k * 0.5,
        )
        ..quadraticBezierTo(a.dx, a.dy - k * 0.15, a.dx - k, a.dy + k * 0.4),
      Paint()..color = c,
    );
  }

  const pale = Color(0xFFFBC0C9);
  const deep = Color(0xFFC4527A);
  dab(-0.32, -0.5, 0.26, pale);
  dab(0.2, -0.62, 0.18, pale);
  dab(-0.5, 0.02, 0.16, pale);
  dab(0.3, 0.12, 0.22, deep);
}

double _hash(num n) {
  final v = math.sin(n * 127.1 + 11.7) * 43758.5453;
  return v - v.floorToDouble();
}

double _wave(Offset q, double s) =>
    math.sin(q.dx * 0.13 + s) * math.sin(q.dy * 0.11 + s * 1.7);

/// The width of the cut border: thick, and never even.
double knife(double w, Offset q) => w * 2.35 * (1 + 0.28 * _wave(q * 1.4, 0.8));

/// One cut of the knife through [at]: a point at each end.
void _cut(Canvas canvas, List<Offset> at, double wide, Color c) {
  if (wide < 0.15) return;
  final n = at.length - 1;
  final l = <Offset>[];
  final r = <Offset>[];
  for (var i = 0; i <= n; i++) {
    final way = at[math.min(i + 1, n)] - at[math.max(i - 1, 0)];
    if (way.distance == 0) return;
    final t = i / n;
    final w = wide / 2 * math.sin(math.pi * math.pow(t, 0.75));
    final out = Offset(-way.dy, way.dx) / way.distance * w;
    l.add(at[i] + out);
    r.add(at[i] - out);
  }
  canvas.drawPath(
    Path()..addPolygon([...l, ...r.reversed], true),
    Paint()..color = c,
  );
}

double _lightAt(double rel) => lightDir.x * sinD(rel) + lightDir.z * cosD(rel);

/// The cuts that run down [f]: paper in the light, ink in the shade. They are
/// on the surface, so they turn with it. The face stays clear.
void grain(Canvas canvas, Form f, Face face) {
  final wide = f.secs.map((s) => s.rx).reduce(math.max);
  final n = (wide * 0.95).round();
  final high = f.top - f.bottom;
  final brow = face.eyeAt.$2 + face.eye * 0.95;
  final chin = face.mouthY - face.eye * 0.75;
  for (var i = 0; i < n; i++) {
    final a = 360 * (i + 0.5 * _hash(i)) / n;
    final rel = f.rel(a);
    if (rel.abs() > 100) continue;
    final light = _lightAt(rel);
    final h = _hash(i + 40);
    final g = _hash(i + 90);
    final dark = 3.3 * (1 - smoothstep(-0.32, 0.36, light));
    final pale = 2.6 * smoothstep(0.42, 0.66, light);
    void line(double y0, double y1, double ink0) {
      if (y1 - y0 < 4) return;
      final at = [
        for (var k = 0; k <= 8; k++)
          if (mix(y0, y1, k / 8) case final y when f.sees(a, y)) f.on(a, y),
      ];
      if (at.length < 4) return;
      _cut(canvas, at, math.max(dark, ink0) * (0.7 + 0.5 * g), ink);
      if (ink0 == 0) _cut(canvas, at, pale * (0.7 + 0.6 * h), paper);
    }

    if (Form.wrap(a).abs() < 54) {
      line(brow + 3 * h, brow + (f.top - brow) * (0.45 + 0.5 * g), 0.9);
      line(f.bottom + high * 0.02, chin - 3 - 5 * h, 1.5);
    } else if (h > 0.55) {
      final y = f.bottom + high * (0.3 + 0.35 * g);
      line(f.bottom + high * 0.05 * h, y - 2, 0);
      line(y + 3, f.top - high * (0.05 + 0.1 * g), 0);
    } else {
      line(f.bottom + high * 0.12 * g, f.top - high * (0.05 + 0.2 * h), 0);
    }
  }
}

/// The few cuts that make a smooth form round: ink wedges from the edge into the
/// low shade side, and one or two gouges at the edge in the light.
void carve(Canvas canvas, Form f, Face face) {
  final high = f.top - f.bottom;
  final low = f.bottom + high * 0.1;
  final chin = face.mouthY - face.eye * 1.35;
  for (var i = 0; i < 5; i++) {
    final t = i / 4;
    final y = mix(low, chin, t);
    final edge = f.aRight(y);
    final len = mix(62, 44, t) * (0.85 + 0.3 * _hash(i + 3));
    _wedge(
      canvas,
      [
        for (var k = 0; k <= 8; k++)
          f.on(edge - len * k / 8, y + high * 0.02 * k / 8),
      ],
      high * 0.055,
      ink,
    );
  }
  for (final (into, y0, y1, w) in const [
    (17.0, 0.34, 0.8, 0.05), (30.0, 0.56, 0.84, 0.032), //
  ]) {
    _cut(
      canvas,
      [
        for (var k = 0; k <= 10; k++)
          if (f.bottom + high * mix(y0, y1, k / 10) case final y)
            f.on(f.aLeft(y) + into, y),
      ],
      high * w,
      paper,
    );
  }
}

/// A cut that is wide at its first point and ends in a sharp tip.
void _wedge(Canvas canvas, List<Offset> at, double wide, Color c) {
  final n = at.length - 1;
  final l = <Offset>[];
  final r = <Offset>[];
  for (var i = 0; i <= n; i++) {
    final way = at[math.min(i + 1, n)] - at[math.max(i - 1, 0)];
    if (way.distance == 0) return;
    final out = Offset(-way.dy, way.dx) / way.distance;
    final w = out * (wide / 2 * math.pow(1 - i / n, 0.8));
    l.add(at[i] + w);
    r.add(at[i] - w);
  }
  canvas.drawPath(
    Path()..addPolygon([...l, ...r.reversed], true),
    Paint()..color = c,
  );
}

/// The cap: wedges that rise from the dark rim, long in the shade and gone in
/// the light, and three gouges at the edge in the light.
void capCuts(Canvas canvas, Form cap, double band) {
  final high = cap.top;
  final wide = cap.secs.first.rx;
  final n = (wide * 0.17).clamp(5, 11).round();
  for (var i = 0; i < n; i++) {
    final rel = mix(84, 2, i / (n - 1));
    final a = rel - cap.yaw;
    final len =
        high * mix(0.62, 0.1, i / (n - 1)) * (0.8 + 0.4 * _hash(i + 17));
    _wedge(
      canvas,
      [for (var k = 0; k <= 8; k++) cap.on(a, band * 0.6 + len * k / 8)],
      wide * 0.075 * cosD(rel).clamp(0.45, 1),
      ink,
    );
  }
  for (final (rel, y0, y1, w) in const [
    (-62.0, 0.3, 0.72, 0.06), (-46.0, 0.52, 0.86, 0.05), //
    (-74.0, 0.24, 0.46, 0.04),
  ]) {
    _cut(
      canvas,
      [
        for (var k = 0; k <= 8; k++)
          cap.on(rel - cap.yaw, high * mix(y0, y1, k / 8)),
      ],
      wide * w,
      paper,
    );
  }
}

/// The pine pad as a wave: one on each scallop of the belly band.
void wavePads(Canvas canvas, Form f, double y) {
  final low = f.bottom;
  for (final (row, up) in [(0.0, y + 5), (22.5, mix(y, low, 0.42))]) {
    for (var c = row; c < 360; c += 45) {
      if (f.rel(c).abs() > 100) continue;
      Offset on(double a, double h) => f.on(f.clampA(c + a, up + h), up + h);
      canvas.drawPath(
        smooth([
          for (final (a, h) in const [
            (-19.0, -5.0), (-13.0, 0.5), (-5.0, 3.5), (5.0, 3.5), //
            (13.0, 0.5), (19.0, -5.0), (8.0, -3.0), (-8.0, -3.0),
          ])
            on(a, h),
        ]),
        Paint()..color = ink,
      );
      for (var i = -2; i <= 2; i++) {
        final foot = -1.5 - 0.5 * i * i;
        final tip = 7 - 1.1 * i * i;
        final at = [
          for (var k = 0; k <= 4; k++)
            on(i * (5.0 + k * 0.45), mix(foot, tip, k / 4)),
        ];
        final seen = cosD(f.rel(c + i * 6)).clamp(0.0, 1.0);
        _cut(canvas, at, 2.6 * seen, paper);
      }
    }
  }
}

/// A dark pine pad on the lobe at [at]. The spikes break out over its top.
void tuft(Canvas canvas, Offset at, double r, Color dark, double lean) {
  canvas
    ..save()
    ..translate(at.dx, at.dy)
    ..rotate(lean * 0.6)
    ..scale(r)
    ..drawPath(
      Path()
        ..moveTo(-0.98, 0.42)
        ..cubicTo(-0.94, -0.1, -0.5, -0.4, 0, -0.4)
        ..cubicTo(0.5, -0.4, 0.94, -0.1, 0.98, 0.42)
        ..cubicTo(0.7, 0.3, 0.35, 0.44, 0, 0.44)
        ..cubicTo(-0.35, 0.44, -0.7, 0.3, -0.98, 0.42),
      Paint()..color = dark,
    );
  for (var i = -2; i <= 2; i++) {
    final way = Offset.fromDirection(-math.pi / 2 + i * 0.36);
    final foot = Offset(i * 0.27, 0.24 + i * i * 0.012);
    final len = 0.84 - i.abs() * 0.1;
    _cut(
      canvas,
      [
        for (var k = 0; k <= 6; k++)
          foot + way * (len * k / 6) + Offset(i * 0.012 * k * k / 6, 0),
      ],
      0.19,
      paper,
    );
  }
  canvas.restore();
}

Paint _wet(Color c, double alpha, double wide) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = wide
  ..color = c.withValues(alpha: alpha);

void glaze(
  Canvas canvas,
  Offset at,
  double r,
  double turn,
  Color c,
  double alpha, [
  BlendMode mode = BlendMode.srcOver,
]) {
  final path = _blob(at, r, turn);
  canvas
    ..drawPath(
      path,
      Paint()
        ..blendMode = mode
        ..shader = Gradient.radial(
          at,
          r * 1.1,
          [c.withValues(alpha: alpha * 0.15), c.withValues(alpha: alpha)],
          const [0.15, 1],
        ),
    )
    ..drawPath(path, _wet(c, alpha * 0.9, 0.8));
}

Path _blob(Offset at, double r, double turn) => smooth([
  for (var i = 0; i < 9; i++)
    at +
        Offset.fromDirection(
          i * math.pi * 2 / 9 + turn,
          r * (1 + 0.13 * math.sin(i * 2.4 + turn * 5)),
        ),
]);

/// One of the 4 strokes of the brush along the shade side of a part: the wet
/// body of the stroke, then the dry hairs next to it.
(List<(double, Offset, Offset)>, List<double>) brushLine(
  List<(double, Offset, Offset)> at,
  List<double> w,
  Offset mid,
  int pass,
  double unit,
) {
  final inner = pass == 0 ? 0.0 : (1.6 + pass * 1.7) * unit;
  return (
    [
      for (final (f, c, way) in at)
        (f, c + (mid - c) / math.max((mid - c).distance, 1) * inner, way),
    ],
    [
      for (final (i, v) in w.indexed)
        if ((v / unit - 1.3) / 2.1 case final s)
          if (_wave(
                (at[i].$2 - mid) * (pass == 0 ? 0.8 : 0.36),
                pass * 0.5 + 0.9,
              )
              case final n)
            if (pass == 0)
              unit * 4.6 * smoothstep(0.4, 1, s) * (0.85 + 0.5 * n)
            else
              unit *
                  (1.5 - pass * 0.25) *
                  smoothstep(0.55, 0.95, s) *
                  smoothstep(0.1 + pass * 0.08, 0.6, n),
    ],
  );
}

Path _petalPath(double r) => Path()
  ..moveTo(-r * 1.4, 0)
  ..cubicTo(-r, -r * 1.4, r, -r * 1.3, r * 1.4, -r * 0.35)
  ..lineTo(r, 0)
  ..lineTo(r * 1.4, r * 0.35)
  ..cubicTo(r, r * 1.3, -r, r * 1.2, -r * 1.4, 0);

const int _petals = 8;
const double _loosen = 0.6;
const double _lie = 0.9;

/// The petals that fall from [crown] to the ground, one by one. Each fall has
/// its own start, side, speed and swing. A loose petal does not walk along.
void fallingPetals(Canvas canvas, Rect crown, {required bool front}) {
  final c = tint(const Color(0xFF82B85A));
  for (var i = 0; i < _petals; i++) {
    final period = 6.6 + 2.2 * _hash(i + 0.3);
    final turns = clock / period + (i + 0.7 * _hash(i + 0.6)) / _petals;
    final n = turns.floor();
    final id = i * 7.3 + n * 3.1;
    double any(num k) => _hash(id + k * 0.37);
    if ((any(1) < 0.6) != front) continue;
    final age = (turns - n) * period - 0.8 * any(2);
    final fall = 3.8 + 1.4 * any(3);
    if (age <= 0 || age >= _loosen + fall + _lie) continue;
    final t = ((age - _loosen) / fall).clamp(0.0, 1.0);
    final side = any(4) < 0.5 ? -1.0 : 1.0;
    final out = 0.5 + 0.45 * any(5);
    final x = crown.center.dx + side * out * crown.width / 2;
    final y = crown.top + crown.height * (0.42 + 0.33 * any(6));
    final ground = stand.dy + (front ? 5 + 9 * any(7) : -4 - 9 * any(7));
    final beat = (2.1 + 0.8 * any(8)) * math.max(age - _loosen, 0) + 6 * any(9);
    final loose = smoothstep(0, 0.2, t) * (1 - smoothstep(0.88, 1, t));
    final way = side * 16 * t + 10 * (any(10) - 0.5) * t;
    final swing = (9 + 7 * any(11)) * loose;
    final at =
        Offset(
          x + way + swing * math.sin(beat),
          y +
              (ground - y) * (t - 0.12 * math.sin(math.pi * t)) -
              swing * 0.3 * math.cos(2 * beat),
        ) +
        moved(math.max(age - _loosen, 0));
    final show =
        smoothstep(0, _loosen, age) *
        (1 - smoothstep(_loosen + fall + 0.2, _loosen + fall + _lie, age));
    final petal = _petalPath(4.2 + 2.2 * any(12));
    final flat = smoothstep(0.88, 1, t);
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..scale(1, 1 - 0.5 * flat)
      ..rotate(6 * any(13) + 0.7 * math.sin(beat + 0.8) * loose + 1.6 * t)
      ..scale(1, 1 - 0.32 * loose * (1 + math.sin(beat * 1.3)))
      ..drawPath(petal, Paint()..color = c.withValues(alpha: 0.6 * show))
      ..drawPath(petal, _wet(c, 0.75 * show, 0.6))
      ..restore();
  }
}
