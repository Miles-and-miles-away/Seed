// Coral, stage 1: a low round body with a short crown of tentacles.
part of 'coral.dart';

const double coral1Size = 1.25;
const double _base1 = 41;
// Half an ellipse up and half an ellipse down.
const List<Sec> _secs1 = [Sec(0, 60, 56.4, 53.1), Sec(1, 60, 56.4, 53.1)];
const Face _face1 = Face(
  eye: 18.5,
  eyeAt: (24, 12),
  mouth: 0.67,
  mouthY: 3.5,
  blush: Size(22, 12.5),
  blushAt: (29, -3),
  bead: _bead,
  glow: _glow,
  inside: _mouthIn,
  tongue: _tongue,
);
// The tentacles, from the crown middle: one in the centre, 4 round it.
const ArmSpec _tentacle = ArmSpec(9, 9, 5.4, 5.4, 5.4);
const List<V3> _crown = [
  V3(0, 24, 0),
  V3(13, 14, 0),
  V3(-13, 14, 0),
  V3(0, 14, 13),
  V3(0, 14, -13),
];

final Map<String, Pose> coral1Poses = hopPoses(24);

Form coral1Form(Pose p) => Form(
  _secs1,
  origin: stand + const Offset(0, -_base1),
  yaw: p.yaw,
  tilt: p.tilt,
  capTop: 50.8,
  capBot: _base1,
  rounded: true,
);

void _drawCrown(Canvas canvas, Form s, Pose p) {
  final b = s.pt(0, s.top - 4, 0);
  final arms = [for (final v in _crown) project(v, p.yaw, Offset.zero)]
    ..sort((a, b) => a.$2.compareTo(b.$2));
  for (final (d, _) in arms) {
    final at = b + rot(d * 0.3, p.topTilt);
    final tip = b + rot(d, p.topTilt);
    ArmView(
      at,
      Offset.lerp(at, tip, 0.5)!,
      tip,
      _tentacle,
      0,
    ).draw(canvas, _coral, shadeOf(_coral));
    speck(canvas, tip, 2.8, _coralTip);
  }
}

void drawCoral1(Canvas canvas, Pose p) {
  beginBody(canvas, coral1Size, _line, p);
  final s = coral1Form(p);
  final o = s.outline();
  holdInMouth(canvas, p, s, _face1, coral1Size, front: false);
  _drawCrown(canvas, s, p);
  _drawBody(canvas, s, o.path, crescent(o.path, 16), -25, _face1);
  if (!bold) rim(canvas, o.path);
  _face1.draw(canvas, s, p);
  if (bold) rim(canvas, o.path);
  holdInMouth(canvas, p, s, _face1, coral1Size, front: true);
  canvas.restore();
}
