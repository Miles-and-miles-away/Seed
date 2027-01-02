// Fungi, stage 2: a cream stem body under a red cap with white spots.
import 'dart:math' as math;
import 'dart:ui';

import 'effects.dart';
import 'kit.dart';
import 'skin.dart';
import 'tools.dart';
import 'wet.dart';

part 'fungi1.dart';
part 'fungi3.dart';
part 'fungi4.dart';

const Color _line = Color(0xFF3C240C);
const Color _stem = Color(0xFFF7E6C4);
const Color _shade = Color(0xFFE6CC9E);
const Color _cap = Color(0xFFE5483A);
const Color _capShade = Color(0xFFC4332B);
const Color _spot = Color(0xFFFFF3DC);
const Color _spotShade = Color(0xFFF2CDB4);
const Color _bead = Color(0xFF4A2A11);
const Color _glow = Color(0xFFFF9C8C);
const Color _mouthIn = Color(0xFF2A1506);
const Color _tongue = Color(0xFFF2A08C);

const Skel fungiSkel = Skel(
  base: 33,
  shoulderX: 36,
  shoulderY: 53,
  hipX: 16.4,
  hipZ: -6,
  leg: 42,
  arm: ArmSpec(11, 11, 5.3, 5.6, 7.3),
  foot: Size(25, 19),
);
// The eye width is from the app rig at this body size.
const Face _face = Face(
  eye: 12.9,
  eyeAt: (18, 16),
  mouth: 0.68,
  mouthY: 10.4,
  blush: Size(22, 13),
  blushAt: (22, 5.4),
  bead: _bead,
  glow: _glow,
  inside: _mouthIn,
  tongue: _tongue,
);
// The stem gets narrow under the cap.
const List<Sec> _secs = [
  Sec(0, 44, 42, 39),
  Sec(22, 42, 40, 37),
  Sec(38, 31, 30, 28),
  Sec(52, 25, 24, 23),
];
// The cap from its rim up. The rim rolls in.
const double _rimY = 36;
const List<Sec> _dome = [
  Sec(0, 47, 45, 46),
  Sec(9, 52, 50, 51),
  Sec(26, 46, 43, 45),
  Sec(38, 35, 33, 34),
  Sec(46, 22, 21, 22),
  Sec(51, 11, 11, 11),
];
const double _bandTop = 8;
// Cap spots, fixed on the dome: angle, height, width, height.
const List<List<double>> _spots = [
  [-38, 25, 20, 14],
  [8, 33, 17, 13],
  [-82, 17, 15, 11],
  [50, 19, 16, 11],
  [-14, 45, 14, 14],
  [98, 31, 17, 13],
  [140, 20, 16, 11],
  [-128, 28, 19, 13],
  [-172, 18, 15, 11],
  [170, 43, 15, 14],
  [76, 45, 14, 14],
  [-104, 44, 15, 14],
];

/// The back of the stem: short upright lines, as in the app.
const List<Mark> fungiBack = [
  (137, -0.3, 0.07, 0.3), (159, -0.02, 0.07, 0.22), //
  (181, -0.16, 0.07, 0.42), (202, -0.36, 0.07, 0.24), (223, -0.1, 0.07, 0.32),
];

/// The named drawings.
final Map<String, Pose> fungiPoses = castPoses(
  34,
  const ArmPose(lift: 35, bend: 15),
  const ArmPose(lift: 85, bend: 25),
);

/// The stem and the cap of the pose.
Form stemForm(Pose p) => Form(
  _secs,
  origin: stand + Offset(0, -(fungiSkel.base + solve(fungiSkel, p).rise)),
  yaw: p.yaw,
  tilt: p.tilt,
  capBot: 24,
);

Form capForm(Pose p) => Form(
  _dome,
  origin: stemForm(p).pt(0, _rimY, 0),
  yaw: p.yaw,
  tilt: _capTilt(p),
  k: _capPitch(p),
  capTop: 4,
);

// At the front a tip back lowers the eye of the viewer, and from the side it
// tilts the cap on the screen.
double _capTilt(Pose p) =>
    p.topTilt + deg(math.atan2(-sinD(p.tip) * sinD(p.yaw), cosD(p.tip)));
double _capPitch(Pose p) => pitch * cosD(p.tip) - sinD(p.tip) * cosD(p.yaw);

// About 4 film pixels. A spot fades out before it gets this thin.
const double _thin = 1.7;

void _drawCap(
  Canvas canvas,
  Form cap,
  Path dome,
  Path shade,
  List<List<double>> spots, {
  double band = _bandTop,
  double line = 1,
}) {
  tone(
    canvas,
    dome,
    _cap,
    marks: () {
      if (skin == Skin.brush) {
        for (final [a, y, w, h] in spots) {
          final (path, wide) = cap.disc(a, y, w, h);
          final alpha = smoothstep(_thin, _thin * 2, wide);
          if (alpha > 0) wetSpot(canvas, path, alpha);
        }
        return;
      }
      final l = cap.aLeft(4) - 14;
      final r = cap.aRight(4) + 14;
      final hi = <List<double>>[];
      final lo = <List<double>>[];
      for (var i = 0; i <= 20; i++) {
        hi.add([mix(l, r, i / 20), band]);
        lo.add([mix(l, r, i / 20), 0]);
      }
      mark(canvas, cap.patch([...hi, ...lo.reversed]), _capShade);
      if (skin == Skin.cut) capCuts(canvas, cap, band);
      if (!soft && skin != Skin.cut) mark(canvas, shade, _capShade);
      final marks = [for (final [a, y, w, h] in spots) cap.disc(a, y, w, h)];
      void draw(Color color) {
        for (final (path, wide) in marks) {
          final alpha = smoothstep(_thin, _thin * 2, wide);
          if (alpha == 0) continue;
          mark(canvas, path, color, alpha);
        }
      }

      draw(_spot);
      if (soft || skin == Skin.cut) return;
      canvas.clipPath(shade);
      draw(_spotShade);
    },
  );
  rim(canvas, dome, scale: line);
}

void _drawStem(Canvas canvas, Form s, Path body, Face face) => tone(
  canvas,
  body,
  _stem,
  shade: s.shade(),
  shadeColor: _shade,
  marks: () {
    if (skin == Skin.cut) carve(canvas, s, face);
    if (skin == Skin.brush) return;
    drawMarks(canvas, s, backMarksOn(s, face.mouthY, fungiBack), _shade);
  },
);

// The spores of the app: the end of each one from the middle of the rim, and its
// radius, for a cap of the half width [_sporeCap].
const List<(double, double, double)> _spores = [
  (-40, 4, 2.6), (41, -10, 3), (-35, -22, 2.2), (36, 13, 2.3), //
  (-42, -11, 3.1), (42, 3, 2.5), (-34, 17, 2), (33, -25, 2.3),
  (-27, 10, 2.8), (28, 8, 2.2),
];
const double _sporeCap = 30;
const double _sporeLife = 0.8;
const double _sporeFrom = 0.45;
const double _sporeLip = 4;

/// The part of `quirk` at which the cap lets the spores go.
const double sporePuffAt = 0.24;

/// The cloud leaves from under the rim, fast at first, then it floats.
void _drawSpores(Canvas canvas, Pose p, Skel k, Form s, Form cap) {
  final rim0 = stand - Offset(0, k.base + (cap.origin - s.origin).distance);
  final wide = cap.secs.first.rx;
  final unit = design / k.size;
  onGround(
    canvas,
    p,
    () => drawPieces(
      canvas,
      _spores.length,
      (p.quirk - sporePuffAt) / (1 - sporePuffAt),
      life: _sporeLife,
      at: (i, t) {
        final (x, y, _) = _spores[i];
        final from = Offset(wide * _sporeFrom * x.sign, _sporeLip);
        final to = Offset(x * wide / _sporeCap, y * unit);
        return rim0 + Offset.lerp(from, to, 1 - math.pow(1 - t, 3).toDouble())!;
      },
      draw: (i, _) {
        final spore = Path()
          ..addOval(
            Rect.fromCircle(center: Offset.zero, radius: _spores[i].$3 * unit),
          );
        tone(canvas, spore, _spot, shade: crescent(spore, 2));
        rim(canvas, spore, scale: 0.6);
      },
    ),
  );
}

void drawFungi(Canvas canvas, Pose p) {
  const root = stand;
  final b = solve(fungiSkel, p);
  beginBody(canvas, fungiSkel.size, _line, p);
  final s = stemForm(p);
  final cap = capForm(p);
  final o = s.outline();
  drawArms(canvas, root, p, fungiSkel, b, _stem, _shade, o.path, front: false);
  drawFeet(canvas, root, p, fungiSkel, b, _stem, _shade);
  _drawStem(canvas, s, o.path, _face);
  // The cap puts a hard shade on the stem, under the face and the near arm.
  final dome = cap.outline();
  castShade(canvas, o.path, dome.path, 14, _shade);
  _face.draw(canvas, s, p);
  rim(canvas, o.path);
  void near() => drawArms(
    canvas,
    root,
    p,
    fungiSkel,
    b,
    _stem,
    _shade,
    o.path, //
    front: true,
    cover: p.ahead == null ? null : minus(o.path, dome.path),
  );
  if (p.ahead == null) near();
  _drawSpores(canvas, p, fungiSkel, s, cap);
  _drawCap(canvas, cap, dome.path, cap.shade(under: 0.2, bare: true), _spots);
  if (p.ahead != null) near();
  canvas.restore();
}

/// Only the cap, to go over the rim of the hammock.
void drawFungiCrown(Canvas canvas, Pose p) {
  beginBody(canvas, fungiSkel.sizeOf(p), _line, p);
  final cap = capForm(p);
  _drawCap(
    canvas,
    cap,
    cap.outline().path,
    cap.shade(under: 0.2, bare: true),
    _spots,
  );
  canvas.restore();
}
