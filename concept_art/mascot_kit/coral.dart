// Coral, stage 2: a round lilac body, a teal belly band, one coral tuft.
import 'dart:ui';

import 'effects.dart';
import 'kit.dart';
import 'skin.dart';
import 'tools.dart';
import 'wet.dart';

part 'coral1.dart';
part 'coral3.dart';
part 'coral4.dart';

const Color _line = Color(0xFF262058);
const Color _body = Color(0xFFB3A4F5);
const Color _shade = Color(0xFF9685E3);
const Color _light = Color(0xFFDDD5FD);
const Color _band = Color(0xFF6FD6DC);
const Color _bandShade = Color(0xFF48B9C4);
const Color _coral = Color(0xFFFF8F6E);
const Color _coralTip = Color(0xFFFFD0BC);
const Color _bead = Color(0xFF1C3464);
const Color _glow = Color(0xFF6FD0E0);
const Color _mouthIn = Color(0xFF2A1238);
const Color _tongue = Color(0xFFFF9C9C);

// The arm is a fin: wide at the body, with a soft point.
const Skel coralSkel = Skel(
  base: 43,
  shoulderX: 48,
  shoulderY: 62,
  hipX: 22.5,
  hipZ: -8,
  leg: 58,
  arm: ArmSpec.fin(13, 13, 11, 2.8),
  foot: Size(28, 21.5),
  bedSize: 0.96,
);
// The eye width is from the app rig at this body size.
const Face _face = Face(
  eye: 15.6,
  eyeAt: (20.5, 20),
  mouth: 0.695,
  mouthY: 12.4,
  blush: Size(25, 14.5),
  blushAt: (24.6, 8),
  bead: _bead,
  glow: _glow,
  inside: _mouthIn,
  tongue: _tongue,
);
// A ball, a little wider than high.
const List<Sec> _secs = [
  Sec(0, 58, 54, 51),
  Sec(14, 60, 56, 53),
  Sec(30, 57, 53, 50),
  Sec(44, 47, 44, 41),
  Sec(54, 33, 31, 29),
  Sec(59, 21, 20, 19),
  Sec(61.5, 10, 10, 9),
];
// The tuft: a stalk with 3 round lobes. Points 5 and 9 are the notches.
const List<List<double>> _tuft = [
  [-5.5, 0],
  [-5, 10],
  [-15, 17],
  [-18, 26],
  [-11, 30],
  [-6.5, 23],
  [-6.5, 33],
  [0, 38],
  [6.5, 33],
  [6.5, 23],
  [11, 30],
  [18, 26],
  [15, 17],
  [5, 10],
  [5.5, 0],
];
const List<List<double>> _tips = [
  [-12.5, 24.5],
  [0, 31.5],
  [12.5, 24.5],
];

/// The back: soft dots, as in the app.
const List<Mark> coralBack = [
  (136, 0.06, 0.12, 0.12), (158, -0.2, 0.1, 0.1), (181, 0.24, 0.13, 0.13), //
  (203, -0.18, 0.12, 0.12), (224, 0.08, 0.1, 0.1),
];

/// The named drawings.
final Map<String, Pose> coralPoses = castPoses(
  24,
  const ArmPose(lift: 50),
  const ArmPose(lift: 110, bend: 15),
);

void _drawTuft(Canvas canvas, Form s, Pose p) {
  final b = s.pt(0, s.top - 5, 0);
  final fx = 0.7 + 0.3 * cosD(p.yaw).abs();
  Offset at(List<double> q) => b + rot(Offset(q[0] * fx, -q[1]), p.topTilt);
  final path = Contour(
    [for (final q in _tuft) at(q)],
    corners: const {5, 9},
  ).path;
  if (skin == Skin.brush) inkUnder(canvas, path, 3);
  tone(
    canvas,
    path,
    _coral,
    shade: crescent(path, 3),
    marks: () {
      for (final q in _tips) {
        speck(canvas, at(q), 2.8, _coralTip);
      }
    },
  );
  if (skin != Skin.brush) rim(canvas, path, scale: 0.8);
}

/// The body of the pose.
Form coralForm(Pose p) => Form(
  _secs,
  origin: stand + Offset(0, -(coralSkel.base + solve(coralSkel, p).rise)),
  yaw: p.yaw,
  tilt: p.tilt,
  capTop: 0.5,
  capBot: 30,
  rounded: true,
);

// The body and its belly band, all below a scalloped edge at height [y].
void _drawBody(
  Canvas canvas,
  Form s,
  Path body,
  Path shade,
  double y,
  Face face,
) {
  final edge = [
    for (var a = s.aLeft(y + 6); a <= s.aRight(y + 6); a += 2)
      s.on(a, y + 9 * sinD(a * 4 + 90).abs()),
  ];
  final band = Path()
    ..addPolygon([
      ...edge,
      edge.last + const Offset(40, 90),
      edge.first + const Offset(-40, 90),
    ], true);
  tone(
    canvas,
    body,
    _body,
    shade: shade,
    shadeColor: _shade,
    marks: () {
      final dots = backMarksOn(s, face.mouthY, coralBack);
      if (skin == Skin.brush) return wetMarks(canvas, s, dots);
      skin == Skin.cut ? carve(canvas, s, face) : s.sheen(canvas, _light);
      drawMarks(canvas, s, dots, _shade);
      if (skin == Skin.pencil) return mark(canvas, band, _band);
      final low = band.getBounds().intersect(body.getBounds());
      canvas.drawPath(band, fillOf(_band, low, toLight));
      if (skin == Skin.cut) return wavePads(canvas, s, y);
      if (soft) return;
      canvas.clipPath(band);
      mark(canvas, shade, _bandShade);
    },
  );
}

void drawCoral(Canvas canvas, Pose p) {
  const root = stand;
  final b = solve(coralSkel, p);
  beginBody(canvas, coralSkel.sizeOf(p), _line, p);
  final s = coralForm(p);
  final o = s.outline();
  drawArms(canvas, root, p, coralSkel, b, _body, _shade, o.path, front: false);
  drawFeet(canvas, root, p, coralSkel, b, _body, _shade);
  _drawTuft(canvas, s, p);
  _drawBody(canvas, s, o.path, s.shade(), -14, _face);
  if (!bold) rim(canvas, o.path);
  _face.draw(canvas, s, p);
  if (bold) rim(canvas, o.path);
  drawArms(canvas, root, p, coralSkel, b, _body, _shade, o.path, front: true);
  canvas.restore();
}
