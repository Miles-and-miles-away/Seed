// Fungi, stage 4: a wide cap, baby mushrooms on a thread network.
part of 'fungi.dart';

const Skel fungi4Skel = Skel(
  base: 38,
  shoulderX: 39.5,
  shoulderY: 60,
  hipX: 18.5,
  hipZ: -6,
  leg: 48,
  arm: ArmSpec(13.5, 13.5, 5.8, 6.1, 8),
  foot: Size(29, 22),
  size: 1.5,
  bedSize: 0.86,
);
const Face _face4 = Face(
  eye: 12.4,
  eyeAt: (16.3, 23),
  mouth: 0.72,
  mouthY: 17.2,
  blush: Size(21, 12),
  blushAt: (20, 12.4),
  bead: _bead,
  glow: _glow,
  inside: _mouthIn,
  tongue: _tongue,
  lash: true,
);
const List<Sec> _secs4 = [
  Sec(0, 47.5, 45.5, 42.5),
  Sec(22, 47, 45, 42),
  Sec(44, 41, 39.5, 37),
  Sec(62, 34, 33, 31),
  Sec(76, 30, 29, 27.5),
];
const double _rimY4 = 45;
// The most open cap: wider than stage 3, with a flatter crown.
const List<Sec> _dome4 = [Sec(15, 75.5, 73, 74), Sec(16, 75.5, 73, 74)];
const List<List<double>> _spots4 = [
  [-34, 29, 23, 16],
  [4, 24, 20, 12],
  [-6, 49, 20, 19],
  [36, 36, 23, 18],
  [-70, 24, 18, 12],
  [70, 23, 18, 12],
  [104, 39, 21, 17],
  [138, 24, 20, 13],
  [176, 38, 22, 18],
  [-148, 23, 18, 12],
  [-110, 37, 22, 17],
  [62, 55, 19, 19],
  [140, 55, 19, 19],
  [-142, 54, 20, 19],
  [-70, 54, 20, 19],
];

/// The baby mushrooms: the angle and the way out from the body, the size, and
/// the turn of the face from that of the body.
const List<(double, double, double, double)> babies4 = [
  (70, 84, 2.35, 12), (105, 111, 2, -14), //
  (250, 84, 2.55, -10), (290, 111, 1.75, 16),
];
// The threads of the network on the ground, from the feet out past the
// babies: each point is an angle and a way out.
const List<List<(double, double)>> _network = [
  [(90, 0), (90, 45), (73, 84), (69, 116)],
  [(90, 0), (90, 45), (105, 110), (108, 130)],
  [(92, 56), (110, 72), (120, 92)],
  [(270, 0), (270, 45), (253, 84), (249, 116)],
  [(270, 0), (270, 45), (289, 110), (292, 130)],
  [(268, 56), (250, 72), (240, 92)],
];
// The threads pass under the feet, not in front of them.
const double _threadUp = 5;
const double _threadOut = 130;

final Map<String, Pose> fungi4Poses = castPoses(
  34,
  const ArmPose(lift: 42, bend: 15),
  const ArmPose(lift: 72, bend: 25),
);

Form stem4Form(Pose p) => Form(
  _secs4,
  origin: stand + Offset(0, -(fungi4Skel.base + solve(fungi4Skel, p).rise)),
  yaw: p.yaw,
  tilt: p.tilt,
  capBot: 28,
);

Form cap4Form(Pose p) =>
    _wideCap(p, _dome4, stem4Form(p).pt(0, _rimY4, 0), capBot: 15);

// Points on a smooth line through [pts].
List<Offset> _curve(List<Offset> pts) {
  final line = smooth(pts, closed: false).computeMetrics().single;
  return [
    for (var i = 0; i <= 24; i++)
      line.getTangentForOffset(line.length * i / 24)!.position,
  ];
}

List<Sec> _scaled(List<Sec> secs, double k) => [
  for (final s in secs) Sec(s.y * k, s.rx * k, s.rf * k, s.rb * k),
];

// A baby in its own units: the stem, the cap and the cap spots.
const List<Sec> _babyStem = [Sec(2, 3.3, 3.2, 3), Sec(8, 2.6, 2.5, 2.4)];
const List<Sec> _babyDome = [Sec(2, 6.4, 6.2, 6.3), Sec(2.1, 6.4, 6.2, 6.3)];
const double _babyRim = 5.6;
const List<List<double>> _babySpots = [
  [-32, 5, 3, 2.3], [38, 4.2, 3, 2.1], [102, 5.2, 3, 2.3], //
  [170, 4.2, 3, 2.1], [240, 5.4, 3, 2.3],
];
const double _babyEye = 3.2;
// The lowest point under the foot, and the height of the whole baby.
const double _babyLow = 2.7;
const double _babyHigh = 18;

Form _babyBody(Offset foot, double k, double yaw) =>
    Form(_scaled(_babyStem, k), origin: foot, yaw: yaw, capBot: 2 * k);

/// One baby mushroom of size [k] on the ground point [foot].
void _drawBaby(Canvas canvas, Offset foot, double k, double yaw) {
  final s = _babyBody(foot, k, yaw);
  final stem = s.outline().path;
  final cap = Form(
    _scaled(_babyDome, k),
    origin: s.pt(0, _babyRim * k, 0),
    yaw: yaw,
    capTop: 6 * k,
    capBot: 2 * k,
  );
  final dome = cap.outline().path;
  if (skin == Skin.brush) inkUnder(canvas, stem, k * 0.8);
  tone(canvas, stem, _stem, shade: s.shade(), shadeColor: _shade);
  castShade(canvas, stem, dome, k, _shade);
  drawMarks(canvas, s, [
    for (final a in const [-26.0, 26.0]) (a, 3.4 * k, _babyEye, _babyEye),
  ], dusky ? paper : ink);
  if (skin != Skin.brush) rim(canvas, stem, scale: 0.8);
  _drawCap(
    canvas,
    cap,
    dome,
    cap.shade(under: 0.2, crown: 0.96, bare: true),
    [
      for (final [a, y, w, h] in _babySpots) [a, y * k, w * k, h * k],
    ],
    band: 1.2 * k,
    line: skin == Skin.brush ? 0.55 : 0.8,
  );
}

V3 _groundAt(double a, double out, [double up = 0]) =>
    V3(out * sinD(a), up, out * cosD(a));

/// The babies go round with the body. With [front] they are the near ones.
void _drawBabies(Canvas canvas, Pose p, {required bool front}) {
  final yaw = p.groundYaw ?? p.yaw;
  final near = [
    for (final (i, (a, out, k, turn)) in babies4.indexed)
      (project(_groundAt(a, out), yaw, stand), k, turn, p.grown(i + 1)),
  ]..sort((a, b) => a.$1.$2.compareTo(b.$1.$2));
  for (final ((foot, d), k, turn, grown) in near) {
    if (d > 0 != front) continue;
    outOfGround(
      canvas,
      grown,
      foot + Offset(0, _babyLow * k),
      Offset(0, -_babyHigh * k),
      () => _drawBaby(canvas, foot, k, yaw + turn),
    );
  }
}

/// The threads lie on the ground, so the feet and the body cover them. They
/// have no height, so they go in to the feet.
void _drawNetwork(Canvas canvas, Pose p) {
  final grown = p.grown(0);
  final threads = <_Thread>[];
  for (final t in _network) {
    final from = t.first.$2;
    final to = t.last.$2;
    final share = (_threadOut * grown - from) / (to - from);
    if (share <= 0) continue;
    final line = _curve([
      for (final (a, out) in t)
        project(_groundAt(a, out, _threadUp), p.groundYaw ?? p.yaw, stand).$1,
    ]);
    final whole = _Thread(line);
    threads.add(
      share >= 1
          ? whole
          : _Thread([
              for (var i = 0; i < line.length; i++)
                whole.at(share * i / (line.length - 1)),
            ]),
    );
  }
  if (threads.isNotEmpty) drawLimbs(canvas, threads, _spot, _shade);
}

final Kept _far = Kept();
final Kept _near = Kept();

void drawFungi4Crown(Canvas canvas, Pose p) => _drawWideCrown(
  canvas,
  p,
  fungi4Skel,
  stem4Form(p),
  cap4Form(p),
  _spots4, //
);

void drawFungi4(Canvas canvas, Pose p) => _drawWide(
  canvas,
  p,
  fungi4Skel,
  stem4Form(p),
  cap4Form(p),
  _face4,
  _spots4,
  behind: () {
    _far.show(canvas, p.groundYaw ?? p.yaw, p.ground, (canvas) {
      _drawNetwork(canvas, p);
      _drawBabies(canvas, p, front: false);
    });
  },
  before: () => _near.show(
    canvas,
    p.groundYaw ?? p.yaw,
    p.ground,
    (canvas) => _drawBabies(canvas, p, front: true),
  ),
);
