// Seed, stage 4: a tree with root toes, a leafy canopy with blossoms, a bird.
part of 'seed.dart';

const Skel seed4Skel = Skel(
  base: 44,
  shoulderX: 44,
  shoulderY: 70,
  hipX: 24,
  hipZ: -8,
  leg: 56,
  arm: ArmSpec(20, 20, 5, 4.4, 4.8),
  foot: Size(36, 28),
  size: 1.58,
  bedSize: 0.92,
);
const Face _face4 = Face(
  eye: 12.9,
  eyeAt: (19.5, 31),
  mouth: 0.75,
  mouthY: 24,
  blush: Size(20, 11),
  blushAt: (24, 19.5),
  bead: _bead,
  glow: _glow,
  inside: _mouthIn,
  tongue: _tongue,
  lash: true,
);
// A trunk with a waist and a wide hem.
const List<Sec> _secs4 = [
  Sec(-14, 62, 58.3, 54.6),
  Sec(-9, 60, 56.4, 52.8),
  Sec(1, 55, 51.7, 48.4),
  Sec(16, 51, 48, 45),
  Sec(38, 49, 46, 43),
  Sec(50, 49, 46, 43),
  Sec(51, 49, 46, 43),
];
// The root toes: their angles on the hem and their half size.
const List<double> _toes = [0, 45, 90, 135, 180, 225, 270, 315];
const Size _toe = Size(19, 9);

const Color _petal = Color(0xFFF8A9C8);
const Color _pollen = Color(0xFFFFE08A);
const Color _bird = Color(0xFF8CC6EE);
const Color _birdPale = Color(0xFFFFF3DC);
const Color _birdDeep = Color(0xFF5E9FDB);
const Color _beak = Color(0xFFFFD166);

V3 _ringAt(double a, double out, double y) =>
    V3(out * sinD(a), y, out * cosD(a));

// The lobes of the canopy, from the top of the trunk: a large one in the
// middle, 6 low ones and 5 high ones round it.
final List<(V3, double)> _lobes = [
  (const V3(0, 12, 0), 42),
  for (var a = 30.0; a < 360; a += 60) (_ringAt(a, 46, -3), 30),
  for (var a = 18.0; a < 360; a += 72) (_ringAt(a, 29, 26), 26),
];
const int _low = 1;
const int _high = 7;

/// The blossoms: the lobe under each, and the rise of its place on that lobe.
/// Each is on the outer side of its lobe, so it goes round at full width.
const List<(int, double)> blossoms4 = [
  (_low, -12), (_low + 1, -2), (_low + 2, 18), (_low + 3, -10), //
  (_low + 4, 22), (_low + 5, 8), (_high, 12), (_high + 1, 26), //
  (_high + 2, 34), (_high + 3, 20), (_high + 4, 40),
];
// The bird sits on the top line here, to the right on the screen at each yaw.
const double _perch = 33;
const double _birdSize = 2.3;
const double _beakOpen = 2.4;
// The place of the bird in the air, from the ground point.
const Offset _birdAir = Offset(32, -201);
// Its place beside the canopy, where a jump does not reach it.
const Offset _birdSide = Offset(84, -200);

final Map<String, Pose> seed4Poses = castPoses(
  30,
  const ArmPose(lift: 50, bend: 10),
  const ArmPose(lift: 100, bend: 20),
  jump: 22,
);

/// The canopy covers the place of a sheen, so the trunk has none.
Form seed4Form(Pose p) => Form(
  _secs4,
  origin: stand + Offset(0, -(seed4Skel.base + solve(seed4Skel, p).rise)),
  yaw: p.yaw,
  tilt: p.tilt,
  capTop: 47,
  capBot: 8,
);

// A toe gets small behind the hem, so it does not cut the side outline.
double _toeSize(double a) => smoothstep(-0.75, 0, cosD(a));

/// The trunk and its root toes as one shape.
Path trunk4Path(Form s, Pose p) {
  final toes = Path();
  for (final a in _toes) {
    final size = _toeSize(a + p.yaw) * 2;
    if (size == 0) continue;
    toes.addOval(
      Rect.fromCenter(
        center: s.on(a, s.secs.first.y - 1, -_toe.width * 0.5),
        width: _toe.width * size,
        height: _toe.height * size,
      ),
    );
  }
  return Path.combine(PathOperation.union, s.outline().path, toes);
}

const double _ruffle = 1.6;

// The way of lobe [i] in a rustle. The big lobe in the middle does not move.
V3 _ruffled(Pose p, int i) => i < _low
    ? _lobes[i].$1
    : _lobes[i].$1 + const V3(0, _ruffle, 0) * _shiver(p, i);

// The place of [v], from the top of the trunk, on the screen.
Offset _canopyPt(Form s, Pose p, V3 v) =>
    s.pt(0, s.top, 0) + rot(project(v, p.yaw, Offset.zero).$1, p.topTilt);

/// The place of a blossom, its side and up ways on the surface of the canopy,
/// and its width share. The share is below 0 on the far side.
(Offset, Offset, Offset, double) blossomAt(Form s, Pose p, (int, double) b) {
  final lobe = _ruffled(p, b.$1);
  final r = _lobes[b.$1].$2;
  final a = deg(math.atan2(lobe.x, lobe.z));
  final rise = b.$2;
  Offset flat(V3 d) => rot(project(d, p.yaw, Offset.zero).$1, p.topTilt);
  final u = flat(_ringAt(a + 90, 1, 0));
  final v = flat(_ringAt(a, sinD(rise), -cosD(rise)));
  final wide = (u.dx * v.dy - u.dy * v.dx) / math.max(u.distance, v.distance);
  final way = _ringAt(a, cosD(rise), sinD(rise));
  return (_canopyPt(s, p, lobe + way * r), u, v, wide);
}

// A blossom fades out between these width shares, about 8 to 4 film pixels.
const double _thinFlower = 0.1;

final Path _flower = puff([
  for (var i = 0; i < 5; i++) (polar(72.0 * i - 90, 4.6), 4.2),
]);

void _drawBlossom(Canvas canvas, (Offset, Offset, Offset, double) at) {
  final (c, u, v, wide) = at;
  final alpha = smoothstep(_thinFlower, _thinFlower * 2, wide);
  if (alpha == 0) return;
  final flat = Float64List.fromList([
    u.dx, u.dy, 0, 0, v.dx, v.dy, 0, 0, 0, 0, 1, 0, c.dx, c.dy, 0, 1, //
  ]);
  final flower = _flower.transform(flat);
  final pollen = Path()
    ..addOval(Rect.fromCircle(center: Offset.zero, radius: 2.6));
  // Most skins blend inside the blossom, so they need their own layer.
  alpha == 1 && skin == Skin.ink
      ? canvas.save()
      : canvas.saveLayer(null, Paint()..color = ink.withValues(alpha: alpha));
  if (skin == Skin.brush) inkUnder(canvas, flower, 2.6);
  tone(canvas, flower, _petal, shade: crescent(flower, 2.2 * wide));
  if (skin != Skin.brush) {
    rim(canvas, flower, scale: 0.6 * smoothstep(0, 0.5, wide));
  }
  mark(canvas, pollen.transform(flat), _pollen);
  canvas.restore();
}

/// The bird on the point [seat]. It looks to the right at each yaw, and [turn]
/// degrees from there when it moves by itself.
void _drawBird(
  Canvas canvas,
  Offset seat,
  double wing,
  double turn, [
  double beak = 0,
]) {
  final c = seat + const Offset(0, -2.8 * _birdSize);
  final way = cosD(turn);
  Offset at(double x, double y) => c + Offset(x * way, y) * _birdSize;
  Path oval(double x, double y, double rx, double ry) => smooth([
    for (var a = 0.0; a < 360; a += 45)
      c + Offset(x * way + rx * cosD(a), y + ry * sinD(a)) * _birdSize,
  ]);
  void part(Path path, Color fill, [void Function()? marks]) {
    tone(canvas, path, fill, shade: crescent(path, 2.6), marks: marks);
    rim(canvas, path, scale: 0.55);
  }

  final body = oval(0, 0, 4.4, 4.1);
  part(
    smooth(
      [at(-2.4, -0.6), at(-8.6, -3), at(-7.4, -0.6), at(-8.6, 1), at(-2.4, 2)],
      corners: const {0, 1, 2, 3, 4},
    ),
    _birdDeep,
  );
  for (final way in beak == 0 ? const [0.0] : const [1.0, -1.0]) {
    final tip = at(8, -0.3 + way * _beakOpen * beak);
    part(
      smooth([at(3, -2.4), tip, at(3, 1.4)], corners: const {0, 1, 2}),
      _beak,
    );
  }
  part(body, _bird);
  mark(
    canvas,
    Path.combine(PathOperation.intersect, body, oval(1.8, 2.8, 3, 2.7)),
    _birdPale,
  );
  for (final (x, share) in eyesAt(1.8, 2.6, turn)) {
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(x, -1.2) * _birdSize,
        width: 3.4 * share,
        height: 3.4,
      ),
      Paint()..color = ink,
    );
  }
  const root = Offset(-0.2, 0.3);
  Offset feather(double x, double y) {
    final q = root + rot(Offset(x, y) - root, wing);
    return at(q.dx, q.dy);
  }

  part(
    smooth(
      [
        feather(-0.2, 0.3),
        feather(-2.6, -0.8),
        feather(-6, 1.4),
        feather(-2.6, 2),
      ],
      corners: const {2},
    ),
    _birdDeep,
  );
}

/// The place of the bird for [onGround]: its perch, or a fixed place in the air.
Offset bird4(Form s, Pose p, Path canopy) => p.fly > 1
    ? stand + Offset.lerp(_birdAir, _birdSide, p.fly - 1)!
    : Offset.lerp(fromBody(p, perch4(s, p, canopy)), stand + _birdAir, p.fly)! +
          (p.drift?.first.by ?? Offset.zero);

/// The place of the bird on the top line of the [canopy]. At [side] -1 it is the
/// seat on the other side.
Offset perch4(Form s, Pose p, Path canopy, [double side = 1]) {
  final x = (s.pt(0, s.top, 0) + rot(Offset(side * _perch, -40), p.topTilt)).dx;
  var y = canopy.getBounds().top;
  while (!canopy.contains(Offset(x, y))) {
    y += 4;
  }
  for (var step = 2.0; step > 0.02; step /= 2) {
    if (canopy.contains(Offset(x, y - step))) y -= step;
  }
  return Offset(x, y);
}

List<(Offset, double)> lobes4(Form s, Pose p) => [
  for (final (i, (_, r)) in _lobes.indexed)
    (_canopyPt(s, p, _ruffled(p, i)), r),
];
Path canopy4Path(Form s, Pose p) => puff(lobes4(s, p));

void _drawCanopy(Canvas canvas, Form s, Pose p, Path body) {
  final lobes = lobes4(s, p);
  final canopy = canopy4Path(s, p);
  final lit = Paint()..color = tint(_leaf);
  castShade(canvas, body, canopy, 9, _shade);
  final free = p.free?.first;
  final turn = p.drift?.first.turn ?? 0;
  if (free == null) {
    final bird = bird4(s, p, canopy);
    onGround(
      canvas,
      p,
      () => drawCompanion(
        canvas,
        p,
        bird,
        () => _drawBird(canvas, bird, p.wing, turn),
      ),
    );
  } else if (!free.before(p.yaw)) {
    _drawFree(canvas, p, free);
  }
  if (skin == Skin.brush) {
    wetCrown(canvas, canopy, lobes);
    rim(canvas, canopy);
    for (final b in blossoms4) {
      _drawBlossom(canvas, blossomAt(s, p, b));
    }
    return;
  }
  tone(
    canvas,
    canopy,
    skin == Skin.pencil ? _leaf : _leafShade,
    marks: () {
      for (final (i, (at, r)) in lobes.indexed) {
        if (skin == Skin.pencil) {
          final ball = Path()..addOval(Rect.fromCircle(center: at, radius: r));
          shadePart(canvas, ball, _leaf, dark: i < _high ? 0.35 : 0);
          continue;
        }
        if (soft) {
          final box = Rect.fromCircle(center: at, radius: r);
          final dark = skin == Skin.grove && i < _high ? 0.4 : 0.0;
          canvas.drawCircle(at, r, fillOf(_leaf, box, toLight, dark: dark));
          continue;
        }
        canvas.drawCircle(at + toLight * 14, r, lit);
        if (i >= _high) canvas.drawCircle(at, r, lit);
      }
      if (skin == Skin.cut || skin == Skin.flat) {
        final mid = canopy.getBounds().center;
        for (final (i, (at, r)) in lobes.indexed.skip(_low)) {
          final V3(:x, :z) = _lobes[i].$1;
          final front =
              (z * cosD(p.yaw) - x * sinD(p.yaw)) / V3(x, 0, z).length;
          final big =
              r *
              0.85 *
              (skin == Skin.cut
                  ? smoothstep(-0.2, 0.3, front)
                  : smoothstep(0.05, 0.6, front));
          if (big == 0) continue;
          skin == Skin.cut
              ? tuft(canvas, at, big, ink, (at.dx - mid.dx) / 95)
              : dabs(canvas, at, big);
        }
      }
      for (final b in blossoms4) {
        _drawBlossom(canvas, blossomAt(s, p, b));
      }
    },
  );
  rim(canvas, canopy);
}

void _drawFree(Canvas canvas, Pose p, Free f) => onGround(canvas, p, () {
  final at = f.on(p.yaw);
  drawCompanion(
    canvas,
    p,
    at,
    () => _drawBird(canvas, at, f.wing, f.turn, f.beak),
  );
  drawSongs(canvas, p);
});

const Offset _petalFall = Offset(9, 46);
const Size _petalSize = Size(6.4, 4.2);
const double _petalSwing = 5;

/// One petal for each blossom. They leave the tree at rest, not its shake.
void _drawPetals(Canvas canvas, Pose p) {
  final calm = Pose(yaw: p.yaw);
  final s = seed4Form(calm);
  const k = design / 1.58;
  drawPieces(
    canvas,
    blossoms4.length,
    p.quirk,
    at: (i, t) {
      final from = blossomAt(s, calm, blossoms4[i]).$1;
      final fall = _petalFall.scale(from.dx < stand.dx ? -t : t, t);
      final swing = _petalSwing * math.sin(t * 2 * math.pi);
      return from + (fall + Offset(swing, 0)) * k;
    },
    draw: (i, t) {
      canvas.rotate(math.sin(t * 2 * math.pi) + i);
      final petal = Path()
        ..addOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: _petalSize.width * k,
            height: _petalSize.height * k,
          ),
        );
      tone(canvas, petal, _petal, shade: crescent(petal, 2.2));
      rim(canvas, petal, scale: 0.6);
    },
  );
}

void drawSeed4(Canvas canvas, Pose p) {
  const root = stand;
  const k = seed4Skel;
  final b = solve(k, p);
  beginBody(canvas, k.sizeOf(p), _line, p);
  final s = seed4Form(p);
  final o = trunk4Path(s, p);
  void arms({required bool front}) => drawArms(
    canvas,
    root,
    p,
    k,
    b,
    _body,
    _shade,
    o, //
    front: front,
    grow: (i, arm) => _leafOnTwig(canvas, p, b, i, arm),
  );
  void petals({required bool front}) {
    if (skin != Skin.brush) return;
    final calm = Pose(yaw: p.yaw);
    final crown = canopy4Path(seed4Form(calm), calm);
    onGround(
      canvas,
      p,
      () => fallingPetals(canvas, crown.getBounds(), front: front),
    );
  }

  petals(front: false);
  arms(front: false);
  drawFeet(canvas, root, p, k, b, _body, _shade);
  tone(
    canvas,
    o,
    _body,
    shade: crescent(o, 12),
    shadeColor: _shade,
    marks: () => _drawBack(canvas, s, _face4),
  );
  rim(canvas, o);
  _drawCanopy(canvas, s, p, o);
  _face4.draw(canvas, s, p);
  arms(front: true);
  if (p.free?.first case final free? when free.before(p.yaw)) {
    _drawFree(canvas, p, free);
  }
  onGround(canvas, p, () => _drawPetals(canvas, p));
  petals(front: true);
  canvas.restore();
}

/// Only the canopy, to go over the rim of the hammock. It throws no shade there.
void drawSeed4Crown(Canvas canvas, Pose p) {
  beginBody(canvas, seed4Skel.sizeOf(p), _line, p);
  _drawCanopy(canvas, seed4Form(p), p, Path());
  canvas.restore();
}
