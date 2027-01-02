// Seed, stage 1: a small round seed with one leaf nub.
part of 'seed.dart';

const double seed1Size = 1.25;
const double _base1 = 48;
// The leaf nub: one stem and one small leaf that leans to the left side.
const double _nub = 13;
const List<_Leaf> _bud = [(V3(16, 17, 8), 9)];
const List<Sec> _secs1 = [
  Sec(0, 51, 47.9, 45.1),
  Sec(16.3, 48.4, 45.5, 42.8),
  Sec(29.3, 42.7, 40.1, 37.8),
  Sec(40.4, 35.2, 33.1, 31.2),
  Sec(50.8, 25.4, 23.9, 22.5),
  Sec(58.6, 15.2, 14.3, 13.5),
  Sec(62.5, 8.2, 7.7, 7.3),
  Sec(64.6, 3, 3, 3),
];
const Face _face1 = Face(
  eye: 16.3,
  eyeAt: (24, 5),
  mouth: 0.67,
  mouthY: -3,
  blush: Size(21, 12),
  blushAt: (30, -11),
  bead: _bead,
  glow: _glow,
  inside: _mouthIn,
  tongue: _tongue,
);

final Map<String, Pose> seed1Poses = hopPoses(30);

Form seed1Form(Pose p) => Form(
  _secs1,
  origin: stand + const Offset(0, -_base1),
  yaw: p.yaw,
  tilt: p.tilt,
  capTop: 0.6,
  capBot: _base1,
  rounded: true,
);

void drawSeed1(Canvas canvas, Pose p) {
  beginBody(canvas, seed1Size, _line, p);
  final s = seed1Form(p);
  final o = s.outline();
  holdInMouth(canvas, p, s, _face1, seed1Size, front: false);
  _sprout(canvas, s, p, _nub, _bud);
  tone(
    canvas,
    o.path,
    _body,
    shade: crescent(o.path, 15),
    shadeColor: _shade,
    marks: () => _drawBack(canvas, s, _face1),
  );
  s.sheen(canvas, _light);
  if (!bold) rim(canvas, o.path);
  _face1.draw(canvas, s, p);
  if (bold) rim(canvas, o.path);
  holdInMouth(canvas, p, s, _face1, seed1Size, front: true);
  canvas.restore();
}
