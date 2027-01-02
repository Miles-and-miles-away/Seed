// Seed, stage 2: a brown teardrop seed with a sprout of 2 leaves.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'effects.dart';
import 'kit.dart';
import 'pencil.dart';
import 'skin.dart';
import 'strokes.dart';
import 'tools.dart';
import 'wet.dart';

part 'seed1.dart';
part 'seed3.dart';
part 'seed4.dart';

const Color _line = Color(0xFF3A1408);
const Color _body = Color(0xFFB57A54);
const Color _light = Color(0xFFD9A47C);
const Color _shade = Color(0xFF9A5F42);
const Color _leaf = Color(0xFF82B85A);
const Color _leafShade = Color(0xFF62993F);
const Color _bead = Color(0xFF321406);
const Color _glow = Color(0xFF7FB350);
const Color _mouthIn = Color(0xFF2A0E04);
const Color _tongue = Color(0xFFFC9078);

const Skel seedSkel = Skel(
  base: 44,
  shoulderX: 41,
  shoulderY: 82,
  hipX: 21,
  hipZ: -8,
  leg: 54,
  arm: ArmSpec(15.5, 15.5, 6.4, 6.7, 8.7),
  foot: Size(33, 25.5),
  size: 1.52,
);
// The eye width is from the app rig at this body size.
const Face _face = Face(
  eye: 13.9,
  eyeAt: (21, 24),
  mouth: 0.72,
  mouthY: 16.7,
  blush: Size(22, 12),
  blushAt: (25, 12),
  bead: _bead,
  glow: _glow,
  inside: _mouthIn,
  tongue: _tongue,
);
// The egg of the app: wide and low, with a narrow round top.
const List<Sec> _secs = [
  Sec(0, 51, 48, 45),
  Sec(20, 50, 47, 44),
  Sec(40, 46, 44, 41),
  Sec(58, 39, 37, 35),
  Sec(74, 29, 28, 26),
  Sec(86, 17, 17, 16),
  Sec(96, 4.5, 4.5, 4.5),
];

/// The named drawings.
final Map<String, Pose> seedPoses = castPoses(
  30,
  const ArmPose(lift: 30, bend: 15),
  const ArmPose(lift: 110, bend: 30),
);

// A leaf that points to the light within this sine has less shade.
const double _leafLit = 0.4;

void _leafAt(
  Canvas canvas,
  Offset b,
  Offset d,
  double w, [
  double line = 0.75,
]) {
  final len = d.distance;
  final u = unit(d);
  final side = dot(normal(u), toLight);
  final n = normal(u) * (side < 0 ? 1.0 : -1.0);
  final lit = 1 - math.min(side.abs() / _leafLit, 1.0);
  final low = [
    b + u * (len * 0.3) + n * (w * 0.85),
    b + u * (len * 0.7) + n * w,
  ];
  final tip = b + u * len;
  final c = Contour(
    [
      b,
      ...low,
      tip,
      b + u * (len * 0.7) - n * w,
      b + u * (len * 0.3) - n * (w * 0.85),
    ],
    corners: const {0},
  );
  tone(
    canvas,
    c.path,
    _leaf,
    shade: smooth([b, ...low, tip + n * 4, tip]).shift(n * (w * 1.25 * lit)),
    shadeColor: _leafShade,
  );
  rim(canvas, c.path, scale: line);
}

// A leaf: its way from the stem in body space, and its width.
typedef _Leaf = (V3, double);
const List<_Leaf> _pair = [(V3(40, 26, -12), 15.5), (V3(-38, 22, 12), 14.5)];

const double _shakes = 5;
const double _flutter = 17;

/// How far leaf [i] is from its rest, -1 to 1. Neighbours go opposite ways.
double _shiver(Pose p, int i) =>
    (i.isEven ? 1 : -1) *
    math.sin(p.quirk * math.pi) *
    math.sin(p.quirk * 2 * math.pi * _shakes);

// The leaves in the order of [leaves].
void _sprout(Canvas canvas, Form s, Pose p, double high, List<_Leaf> leaves) {
  final turn = p.topTilt;
  final b = s.pt(0, s.top - 4, 0);
  final t = b + rot(Offset(0, -high), turn);
  final n = rot(const Offset(1, 0), turn);
  final stem = Path()
    ..addPolygon([b - n * 4.6, t - n * 3, t + n * 3, b + n * 4.6], true);
  if (skin == Skin.brush) {
    inkUnder(canvas, stem, 2);
    tone(canvas, stem, _leafShade);
  } else {
    mark(canvas, stem, _leafShade);
  }
  final drawn = skin == Skin.pencil;
  final lead = drawn ? lineFor(_leafShade) : null;
  final k = drawn ? 0.5 : 1.0;
  penPts(canvas, [b - n * 4.6, t - n * 3], [1.6 * k, 1.4 * k], color: lead);
  penPts(canvas, [b + n * 4.6, t + n * 3], [2.6 * k, 2.2 * k], color: lead);
  final c = cosD(p.yaw);
  final sn = sinD(p.yaw);
  // A leaf that points at the viewer keeps most of its length.
  final lone = leaves.length == 1;
  void leaf(_Leaf l) {
    final (V3(:x, :y, :z), w) = l;
    final way = turn + _flutter * _shiver(p, x > 0 ? 0 : 1);
    final d = Offset(x * c + z * sn, -y + pitch * (z * c - x * sn));
    final len = Offset(x, y).distance * 0.62;
    _leafAt(
      canvas,
      t + (lone ? rot(Offset(-0.15 * d.dx, 4), way) : n * x.sign),
      rot(d.distance < len ? unit(d) * len : d, way),
      w,
      skin == Skin.brush ? 0.55 : 0.75,
    );
  }

  leaves.forEach(leaf);
}

/// The marks of the back: the angle, then the height above the mouth and the
/// length as shares of the body half width.
const List<(double, double, double)> backMarks = [
  (134, 0.05, 0.36), (163, 0.35, 0.5), (182, -0.25, 0.24), //
  (202, 0.2, 0.34), (228, 0, 0.42),
];
const double _markWide = 3.6;

void _drawBack(Canvas canvas, Form s, Face face) {
  if (skin == Skin.cut) grain(canvas, s, face);
  if (skin == Skin.brush) return;
  final unit = s.sec(face.mouthY).rx;
  for (final (a, up, len) in backMarks) {
    final y = face.mouthY + up * unit;
    final (path, wide) = s.disc(a, y, _markWide, len * unit);
    final alpha = smoothstep(0.1, 0.5, wide / _markWide);
    mark(canvas, path, _shade, alpha);
  }
}

/// The body of the pose.
Form seedForm(Pose p) => Form(
  _secs,
  origin: stand + Offset(0, -(seedSkel.base + solve(seedSkel, p).rise)),
  yaw: p.yaw,
  tilt: p.tilt,
  capTop: 1.5,
  capBot: 28,
  rounded: true,
);

void drawSeed(Canvas canvas, Pose p) {
  const root = stand;
  final b = solve(seedSkel, p);
  beginBody(canvas, seedSkel.size, _line, p);
  final s = seedForm(p);
  final o = s.outline();
  drawArms(canvas, root, p, seedSkel, b, _body, _shade, o.path, front: false);
  drawFeet(canvas, root, p, seedSkel, b, _body, _shade);
  // The leaf on the far side first.
  final far = sinD(p.yaw) >= 0 ? _pair : _pair.reversed.toList();
  _sprout(canvas, s, p, 20, far);
  tone(
    canvas,
    o.path,
    _body,
    shade: s.shade(),
    shadeColor: _shade,
    marks: () => _drawBack(canvas, s, _face),
  );
  s.sheen(canvas, _light);
  if (!bold) rim(canvas, o.path);
  _face.draw(canvas, s, p);
  if (bold) rim(canvas, o.path);
  drawArms(canvas, root, p, seedSkel, b, _body, _shade, o.path, front: true);
  canvas.restore();
}
