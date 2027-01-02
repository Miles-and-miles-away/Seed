// Seed, stage 3: a tall trunk with a low hem, 5 leaves and twig arms.
part of 'seed.dart';

const Skel seed3Skel = Skel(
  base: 44,
  shoulderX: 38,
  shoulderY: 76,
  hipX: 22,
  hipZ: -8,
  leg: 56,
  arm: ArmSpec(19, 19, 4.6, 4, 4.4),
  foot: Size(35, 27),
  size: 1.58,
  bedSize: 0.95,
);
const Face _face3 = Face(
  eye: 12.5,
  eyeAt: (20.4, 43),
  mouth: 0.75,
  mouthY: 36.1,
  blush: Size(20, 11),
  blushAt: (25, 32),
  bead: _bead,
  glow: _glow,
  inside: _mouthIn,
  tongue: _tongue,
  lash: true,
);
// Almost straight sides from a hem that flares a little to a round top.
const List<Sec> _secs3 = [
  Sec(-18, 50, 47, 44),
  Sec(-13, 48.6, 45.8, 43),
  Sec(-3, 45.5, 43, 40.5),
  Sec(18, 43.8, 41.5, 39),
  Sec(40, 43, 40.5, 38),
  Sec(54, 42, 39.5, 37),
  Sec(55, 42, 39.5, 37),
];
// The leaves of the tuft: 1 in the centre, behind 2 low and 2 higher ones.
const _Leaf _centre = (V3(0, 48, 0), 12.5);
const List<_Leaf> _ring = [
  (V3(37, 11, -15), 11.5),
  (V3(-37, 11, 15), 11.5),
  (V3(26, 36, 17), 12),
  (V3(-26, 36, -17), 12),
];
const double _twigLeaf = 20;
const double _twigLeafWide = 8.5;

final Map<String, Pose> seed3Poses = castPoses(
  30,
  const ArmPose(lift: 50, bend: 10),
  const ArmPose(lift: 110, bend: 25),
);

Form seed3Form(Pose p) => Form(
  _secs3,
  origin: stand + Offset(0, -(seed3Skel.base + solve(seed3Skel, p).rise)),
  yaw: p.yaw,
  tilt: p.tilt,
  capTop: 45,
  capBot: 10,
  rounded: true,
);

/// The leaf near hand [i]: its root on the upper side of the twig and its way.
///
/// It points up. On a low arm it goes out, on a high arm back to the body.
(Offset, Offset) twigLeaf(Pose p, Bones b, int i, ArmView arm) {
  final f = b.wrist[i] - b.elbow[i];
  final side = i == 0 ? -1.0 : 1.0;
  final n = f * (1 / f.length);
  final way = V3(-side * n.y, side * n.x + 0.8, 0);
  final d = project(way * (_twigLeaf / way.length), p.yaw, Offset.zero).$1;
  final u = rot(unit(d), p.leaf + _flutter * _shiver(p, i));
  final len = math.max(d.distance, _twigLeaf * 0.62);
  return (arm.at(0.84) + u * (arm.spec.w2 / 2), u * len);
}

void _leafOnTwig(Canvas canvas, Pose p, Bones b, int i, ArmView arm) {
  final (root, way) = twigLeaf(p, b, i, arm);
  _leafAt(canvas, root, way, _twigLeafWide);
}

void drawSeed3(Canvas canvas, Pose p) {
  const root = stand;
  const k = seed3Skel;
  final b = solve(k, p);
  beginBody(canvas, k.sizeOf(p), _line, p);
  final s = seed3Form(p);
  final o = s.outline();
  void arms({required bool front}) => drawArms(
    canvas,
    root,
    p,
    k,
    b,
    _body,
    _shade,
    o.path, //
    front: front,
    grow: (i, arm) => _leafOnTwig(canvas, p, b, i, arm),
  );
  arms(front: false);
  drawFeet(canvas, root, p, k, b, _body, _shade);
  double depth(_Leaf l) => project(l.$1, p.yaw, root).$2;
  final far = [..._ring]..sort((a, b) => depth(a).compareTo(depth(b)));
  _sprout(canvas, s, p, 17, [_centre, ...far]);
  tone(
    canvas,
    o.path,
    _body,
    shade: crescent(o.path, 13),
    shadeColor: _shade,
    marks: () => _drawBack(canvas, s, _face3),
  );
  s.sheen(canvas, _light);
  if (!bold) rim(canvas, o.path);
  _face3.draw(canvas, s, p);
  if (bold) rim(canvas, o.path);
  arms(front: true);
  canvas.restore();
}
