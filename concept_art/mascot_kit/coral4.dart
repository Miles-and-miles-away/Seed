// Coral, stage 4: a reef garden as the crown, sea grass and two fish.
part of 'coral.dart';

const Skel coral4Skel = Skel(
  base: 51,
  shoulderX: 55,
  shoulderY: 71,
  hipX: 26,
  hipZ: -8,
  leg: 62,
  arm: ArmSpec.fin(15.5, 15.5, 13, 2.8),
  foot: Size(31, 24),
  size: 1.64,
  bedSize: 0.85,
);
const Face _face4 = Face(
  eye: 15,
  eyeAt: (19.5, 23),
  mouth: 0.72,
  mouthY: 15,
  blush: Size(24, 14),
  blushAt: (23.6, 10.5),
  bead: _bead,
  glow: _glow,
  inside: _mouthIn,
  tongue: _tongue,
  lash: true,
);
// Half an ellipse up and half an ellipse down.
const List<Sec> _secs4 = [Sec(0, 67.5, 63, 60), Sec(1, 67.5, 63, 60)];

// The garden: branching coral in the middle, tube sponges on the right side
// of the character, a bubble coral on its left side. Neighbours have
// different depths, so a side view shows them apart.
const ArmSpec _branch = ArmSpec(1, 1, 5.8, 5.4, 5.6);
final List<List<Prong>> _branches = [
  [
    (_reefAt(0, 0, -6), _reefAt(0, 0, 26), _reefAt(0, 0, 58)),
    for (final (a, y) in const [(50.0, 20.0), (170.0, 7.0), (290.0, 14.0)])
      (_reefAt(a, 0, y), _reefAt(a, 13, y + 9), _reefAt(a, 22, y + 25)),
  ],
  for (final a in const [45.0, 170.0, 250.0, 335.0])
    [(_reefAt(a, 4, -6), _reefAt(a, 17, 8), _reefAt(a, 26, 26))],
];
const List<(V3, V3, double)> tubes4 = [
  (V3(-20, -8, 5), V3(-38, 30, 14), 10),
  (V3(-24, -12, -8), V3(-50, 8, -18), 8.5),
];
const List<(V3, double)> _bubbles = [
  (V3(30, 5, -14), 17),
  (V3(46, -3, 4), 12.5),
  (V3(39, 23, -20), 11.5),
];

// The blades of sea grass round the body: root, middle and tip. They stand
// clear of the body, so none covers the other when a blade changes its order.
const Color _grass = Color(0xFF5DBB6E);
const ArmSpec _blade = ArmSpec(1, 1, 5, 5.2, 3);
final List<Prong> blades4 = [
  for (final (a, out, high) in const [
    (75.0, 70.0, 37.0), (104.0, 74.0, 28.0), //
    (253.0, 70.0, 39.0), (287.0, 74.0, 27.0),
  ])
    (
      _reefAt(a, out, 3),
      _reefAt(a, out + 7, high * 0.6),
      _reefAt(a, out + 25, high),
    ),
];

final Map<String, Pose> coral4Poses = castPoses(
  24,
  const ArmPose(lift: 50),
  const ArmPose(lift: 110, bend: 15),
);

Form coral4Form(Pose p) => Form(
  _secs4,
  origin: stand + Offset(0, -(coral4Skel.base + solve(coral4Skel, p).rise)),
  yaw: p.yaw,
  tilt: p.tilt,
  capTop: 70,
  capBot: 38,
  rounded: true,
);

// The way to the viewer in body space.
V3 _eyeWay(double yaw) => V3(-sinD(yaw), pitch, cosD(yaw));

/// How far the opening of a tube faces the viewer: 0 = a line, below 0 = away.
double tubeOpen(V3 from, V3 to, double yaw) {
  final axis = to - from;
  return axis.dot(_eyeWay(yaw)) / axis.length;
}

void _drawTube(Canvas canvas, _At at, Pose p, V3 from, V3 to, double w) {
  final a = at(from);
  final b = at(to);
  drawLimbs(
    canvas,
    [ArmView(a, Offset.lerp(a, b, 0.5)!, b, ArmSpec(1, 1, w, w, w), 0)],
    _fish,
    _fishShade,
  );
  // The opening lies across the round end, so the view makes it thin.
  final open = tubeOpen(from, to, p.yaw);
  final axis = to - from;
  final top = at(to + axis * (w * 0.8 / axis.length));
  if (open <= 0) return;
  canvas
    ..save()
    ..translate(top.dx, top.dy)
    ..rotate((b - a).direction);
  final hole = Rect.fromCenter(
    center: Offset.zero,
    width: w * 1.2 * open.clamp(0, 0.4),
    height: w * 1.2,
  );
  final alpha = smoothstep(0.04, 0.16, open);
  skin == Skin.pencil
      ? crayon(canvas, Path()..addOval(hole), _fishShade, alpha)
      : canvas.drawOval(
          hole,
          Paint()..color = tint(_fishShade).withValues(alpha: alpha),
        );
  canvas.restore();
}

/// The garden, the far parts first. The body covers each root.
void _drawGarden(Canvas canvas, Form s, Pose p) {
  final at = _crownAt(s, p);
  void bubbles() {
    final path = puff([for (final (v, r) in _bubbles) (at(v), r)]);
    tone(canvas, path, _band, shade: crescent(path, 6), shadeColor: _bandShade);
    if (skin != Skin.brush) rim(canvas, path);
  }

  double depth(V3 v) => project(v, p.yaw, stand).$2;
  final parts = [
    for (final v in _branches)
      (depth(v.first.$3), () => _drawStalk(canvas, v, at, _branch)),
    for (final (from, to, w) in tubes4)
      (depth(to), () => _drawTube(canvas, at, p, from, to, w)),
    (depth(_bubbles.first.$1), bubbles),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  for (final (_, draw) in parts) {
    draw();
  }
}

/// The sea grass goes round with the body, or it keeps its own yaw. With [front]
/// it is the near half.
void _drawGrass(Canvas canvas, Pose p, {required bool front}) {
  final yaw = p.groundYaw ?? p.yaw;
  final near = [
    for (final (i, (root, mid, tip)) in blades4.indexed)
      (
        i,
        project(root, yaw, stand).$2,
        [
          for (final v in [root, mid, tip]) project(v, yaw, stand).$1,
        ],
      ),
  ]..sort((a, b) => a.$2.compareTo(b.$2));
  for (final (i, d, [root, mid, tip]) in near) {
    if (d > 0 != front) continue;
    final blade = ArmView(root, mid, tip, _blade, 0);
    final box = blade.shape(line: true).getBounds();
    outOfGround(
      canvas,
      p.grown(i),
      Offset(root.dx, box.bottom),
      Offset(tip.dx - root.dx, -box.height),
      () => blade.draw(canvas, _grass, shadeOf(_grass)),
    );
  }
}

final Kept _far = Kept();
final Kept _near = Kept();

void _showGrass(Canvas canvas, Pose p, Kept kept, {required bool front}) =>
    onGround(
      canvas,
      p,
      () => kept.show(
        canvas,
        p.groundYaw ?? p.yaw,
        p.ground,
        (canvas) => _drawGrass(canvas, p, front: front),
      ),
    );

void drawCoral4(Canvas canvas, Pose p) {
  const root = stand;
  const k = coral4Skel;
  final b = solve(k, p);
  beginBody(canvas, k.sizeOf(p), _line, p);
  final s = coral4Form(p);
  final o = s.outline();
  _drawFishes(canvas, p, 'coral4', b, front: false);
  _showGrass(canvas, p, _far, front: false);
  if (groundFirst(p)) _showGrass(canvas, p, _near, front: true);
  drawArms(canvas, root, p, k, b, _body, _shade, o.path, front: false);
  drawFeet(canvas, root, p, k, b, _body, _shade);
  _drawGarden(canvas, s, p);
  if (skin == Skin.brush) {
    wetPart(canvas, o.path, _body, loose: true);
    wetMarks(canvas, s, backMarksOn(s, _face4.mouthY, coralBack));
  } else {
    _drawBody(canvas, s, o.path, crescent(o.path, 15), -20, _face4);
  }
  if (!bold) rim(canvas, o.path);
  _face4.draw(canvas, s, p);
  if (bold) rim(canvas, o.path);
  if (!groundFirst(p)) _showGrass(canvas, p, _near, front: true);
  drawArms(canvas, root, p, k, b, _body, _shade, o.path, front: true);
  _drawFishes(canvas, p, 'coral4', b, front: true);
  canvas.restore();
}
