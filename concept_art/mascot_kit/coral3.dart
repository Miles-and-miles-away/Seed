// Coral, stage 3: a larger round body, a branching crown and one fish.
part of 'coral.dart';

const Skel coral3Skel = Skel(
  base: 48,
  shoulderX: 50,
  shoulderY: 68,
  hipX: 24,
  hipZ: -8,
  leg: 60,
  arm: ArmSpec.fin(14.5, 14.5, 12, 2.8),
  foot: Size(29, 22.5),
  size: 1.64,
  bedSize: 0.95,
);
const Face _face3 = Face(
  eye: 14.6,
  eyeAt: (20.5, 22),
  mouth: 0.72,
  mouthY: 14.5,
  blush: Size(23.5, 13.5),
  blushAt: (24.6, 10),
  bead: _bead,
  glow: _glow,
  inside: _mouthIn,
  tongue: _tongue,
  lash: true,
);
// Half an ellipse up and half an ellipse down.
const List<Sec> _secs3 = [Sec(0, 62, 58, 55), Sec(1, 62, 58, 55)];

// The crown: a tall centre stalk with 3 forks, and 4 low stalks with 1 fork.
// The forks go all round, so each view shows some at both sides.
const ArmSpec _twig = ArmSpec(1, 1, 5, 4.6, 4.8);
typedef Prong = (V3, V3, V3);

V3 _reefAt(double a, double out, double y) =>
    V3(out * sinD(a), y, out * cosD(a));

final List<List<Prong>> _reef = [
  [
    (_reefAt(0, 0, -6), _reefAt(0, 0, 26), _reefAt(0, 0, 57)),
    for (final (a, y) in const [(50.0, 17.0), (170.0, 3.0), (285.0, 9.0)])
      (_reefAt(a, 0, y), _reefAt(a, 13, y + 11), _reefAt(a, 21, y + 28)),
  ],
  for (final a in const [65.0, 155.0, 245.0, 335.0])
    [
      (_reefAt(a, 4, -6), _reefAt(a, 21, 9), _reefAt(a, 32, 29)),
      (_reefAt(a, 16, 5), _reefAt(a, 29, 7), _reefAt(a, 41, 11)),
    ],
];

// The fish: its place beside the crown, its size and its eye.
const Color _fish = Color(0xFFFFD166);
const Color _fishShade = Color(0xFFEBA83C);
const double _fishThick = 6.5;

/// The half length of the body of a fish: its mouth is there.
const double fishLong = 13;

/// The fish of each stage, from the ground point.
const Map<String, List<Offset>> shoals = {
  'coral3': [Offset(-74, -144)],
  'coral4': [Offset(-87, -148), Offset(86, -172)],
};

final Map<String, Pose> coral3Poses = castPoses(
  24,
  const ArmPose(lift: 50),
  const ArmPose(lift: 110, bend: 15),
);

Form coral3Form(Pose p) => Form(
  _secs3,
  origin: stand + Offset(0, -(coral3Skel.base + solve(coral3Skel, p).rise)),
  yaw: p.yaw,
  tilt: p.tilt,
  capTop: 65,
  capBot: 35,
  rounded: true,
);

typedef _At = Offset Function(V3);

/// The screen place of a point that grows from the middle of the crown.
_At _crownAt(Form s, Pose p) {
  final b = s.pt(0, s.top - 5, 0);
  return (v) => b + rot(project(v, p.yaw, Offset.zero).$1, p.topTilt);
}

void _drawStalk(Canvas canvas, List<Prong> stalk, _At at, ArmSpec twig) {
  drawLimbs(
    canvas,
    [for (final v in stalk) ArmView(at(v.$1), at(v.$2), at(v.$3), twig, 0)],
    _coral,
    shadeOf(_coral),
  );
  for (final v in stalk) {
    speck(canvas, at(v.$3), 2.6, _coralTip);
  }
}

void _drawReef(Canvas canvas, Form s, Pose p) {
  double depth(List<Prong> v) => project(v.first.$3, p.yaw, stand).$2;
  final near = [..._reef]..sort((a, b) => depth(a).compareTo(depth(b)));
  for (final stalk in near) {
    _drawStalk(canvas, stalk, _crownAt(s, p), _twig);
  }
}

// A body that jumps or dances leaves the fish in their place.
double _fishRise(Pose p, Bones b) => p.fly > 1 || p.drift != null ? 0 : b.rise;

/// The place of the middle of the blush on [side], for [onGround].
Offset cheekOf(String who, Pose p, double side) {
  final (f, face) = who == 'coral3'
      ? (coral3Form(p), _face3)
      : (coral4Form(p), _face4);
  final (a, y) = face.blushAt;
  return fromBody(p, f.on(side * a + p.face, y));
}

/// The fish of [who]. With [front] only those that swim before the body.
void _drawFishes(
  Canvas canvas,
  Pose p,
  String who,
  Bones b, {
  required bool front,
}) => onGround(canvas, p, () {
  for (final (i, place) in shoals[who]!.indexed) {
    final free = p.free?[i];
    if ((free?.before(p.yaw) ?? false) != front) continue;
    final (:by, :turn) = p.drift?[i] ?? (by: Offset.zero, turn: 0.0);
    final rise = Offset(0, -_fishRise(p, b));
    final at = free?.on(p.yaw) ?? stand + place + by + rise;
    drawCompanion(
      canvas,
      p,
      at,
      () => _drawFish(canvas, at, free?.turn ?? turn),
    );
  }
  if (front) drawSongs(canvas, p, drawHeart);
});

/// A fish round [c]. It has its own life: it keeps its place and its way at each
/// yaw, or it moves by its own drift.
void _drawFish(Canvas canvas, Offset c, double turn) {
  final way = cosD(turn);
  final wide = Offset(fishLong * way, _fishThick * sinD(turn));
  Offset at(double x, double y) => c + Offset(x * way, y);
  final tail = smooth(
    [at(-8, 0), at(-23, -10.5), at(-20, 0), at(-23, 10.5)],
    corners: const {0, 1, 3},
  );
  final body = smooth([
    for (var a = 0; a < 360; a += 45)
      c + Offset(wide.distance * cosD(a * 1.0), 9 * sinD(a * 1.0)),
  ]);
  for (final part in [tail, body]) {
    tone(
      canvas,
      part,
      _fish,
      shade: crescent(part, 3.5),
      shadeColor: _fishShade,
    );
    rim(canvas, part, scale: 0.8);
  }
  for (final (x, share) in eyesAt(6, 3.4, turn)) {
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(x, -1.8),
        width: 4.6 * share,
        height: 4.6,
      ),
      Paint()..color = ink,
    );
  }
}

void drawCoral3(Canvas canvas, Pose p) {
  const root = stand;
  const k = coral3Skel;
  final b = solve(k, p);
  beginBody(canvas, k.sizeOf(p), _line, p);
  final s = coral3Form(p);
  final o = s.outline();
  _drawFishes(canvas, p, 'coral3', b, front: false);
  drawArms(canvas, root, p, k, b, _body, _shade, o.path, front: false);
  drawFeet(canvas, root, p, k, b, _body, _shade);
  _drawReef(canvas, s, p);
  _drawBody(canvas, s, o.path, crescent(o.path, 14), -18, _face3);
  if (!bold) rim(canvas, o.path);
  _face3.draw(canvas, s, p);
  if (bold) rim(canvas, o.path);
  drawArms(canvas, root, p, k, b, _body, _shade, o.path, front: true);
  _drawFishes(canvas, p, 'coral3', b, front: true);
  canvas.restore();
}
