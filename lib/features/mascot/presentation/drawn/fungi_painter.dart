import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/rendering.dart';

import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/face_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gestures.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart';

typedef _Cap = ({
  double top,
  double rim,
  double halfWidth,
  double lip,
  double gills,
});
typedef _Baby = ({double x, double depth, double size});

/// Fungi: Spore, Cap, Colony, Network.
class FungiPainter extends DrawnMascotPainter {
  const FungiPainter({
    required super.stage,
    super.pose = const MascotPose(),
    super.grounded,
  });

  static const Color _stem = Color(0xFFF7E6C4);
  static const Color _stemShade = Color(0xFFE6CC9E);
  static const Color _stemLight = Color(0xFFFFF8E6);
  static const Color _limb = Color(0xFFEDD6AB);
  static const Color _cap = Color(0xFFE5483A);
  static const Color _capShade = Color(0xFFC4332B);
  static const Color _capLight = Color(0xFFF8A398);
  static const Color _pale = Color(0xFFFFF3DC);
  static const Color _paleShade = Color(0xFFE6CC9E);

  static const FacePalette _facePalette = FacePalette(
    line: Color(0xFF3C240C),
    bead: Color(0xFF4A2A11),
    glow: Color(0xFFFF9C8C),
    mouthInside: Color(0xFF2A1506),
    tongue: Color(0xFFF2A08C),
  );

  static const double _x = DrawnMascotPainter.designSize / 2;
  static const double _hyphaWidth = 1.8;
  static const double _threadWidth = 1.6;
  static const double _gillLineWidth = 0.8;
  static const double _gillInset = 2;
  static const double _babyEye = 0.75;
  static const double _babySlide = 2.2;
  static const double _sporeOutline = 0.7;
  static const Size _footSize = Size(13, 10);

  static const List<MascotRig> _rigs = [
    (
      pivot: Offset(50, 96),
      face: Offset(50, 79.2),
      top: Offset(50, 63.5),
      shoulder: Offset(16, 82),
      armLength: 0,
      armRest: 0.62,
      footX: 7,
      faceSize: 7.875,
      eyeSize: 6.09,
      eyeGap: 13.1,
    ),
    (
      pivot: Offset(50, 90),
      face: Offset(50, 71.2),
      top: Offset(50, 54),
      shoulder: Offset(19, 75),
      armLength: 11,
      armRest: 0.62,
      footX: 9,
      faceSize: 8.25,
      eyeSize: 6.05,
      eyeGap: 13.4,
    ),
    (
      pivot: Offset(50, 90),
      face: Offset(50, 68.2),
      top: Offset(50, 49),
      shoulder: Offset(20.5, 72.5),
      armLength: 12.5,
      armRest: 0.7,
      footX: 10,
      faceSize: 8.625,
      eyeSize: 5.98,
      eyeGap: 13.9,
    ),
    (
      pivot: Offset(50, 90),
      face: Offset(50, 64.2),
      top: Offset(50, 44),
      shoulder: Offset(21, 72),
      armLength: 14,
      armRest: 0.95,
      footX: 11,
      faceSize: 9,
      eyeSize: 6,
      eyeGap: 14.6,
    ),
  ];

  // The body is the spore, then the stem. Every stage is wider and taller
  // than the one before it.
  static const List<MascotBody> _bodies = [
    (top: 63, mid: 80.5, bottom: 96, halfWidth: 18.5),
    (top: 49, mid: 73, bottom: 90, halfWidth: 20),
    (top: 44, mid: 71, bottom: 90, halfWidth: 21.5),
    (top: 39, mid: 70, bottom: 90, halfWidth: 22),
  ];

  static const List<_Cap?> _caps = [
    null,
    (top: 36, rim: 54, halfWidth: 23.5, lip: 3, gills: 6),
    (top: 23, rim: 49, halfWidth: 33, lip: 3.5, gills: 8),
    (top: 14, rim: 44, halfWidth: 39, lip: 4, gills: 9),
  ];

  // Cap spots: x and radius as shares of the cap half width, y as a share
  // of the cap height.
  static const List<(double, double, double)> _spots = [
    (-0.76, 0.62, 0.09),
    (-0.38, 0.38, 0.13),
    (0.02, 0.52, 0.12),
    (0.12, 0.16, 0.1),
    (0.44, 0.38, 0.13),
    (0.76, 0.6, 0.08),
  ];

  // Spores: where each one ends, as x from the centre line in design units
  // and y from the rim, then its radius.
  static const List<(double, double, double)> _spores = [
    (-40, 4, 2.6),
    (41, -10, 3),
    (-35, -22, 2.2),
    (36, 13, 2.3),
    (-42, -11, 3.1),
    (42, 3, 2.5),
    (-34, 17, 2),
    (33, -25, 2.3),
    (-27, 10, 2.8),
    (28, 8, 2.2),
  ];

  static const double _sporeLife = 0.8;
  static const double _sporeFrom = 0.45;
  static const double _spotFlatten = 0.4;

  static const List<double> _gillLines = [0.55, 0.8, 1.05];
  static const List<double> _armWidths = [0, 7, 7.5, 8];

  // The young carry the cap spots of the grown one, in units of their size.
  static const List<(double, double, double)> _babySpots = [
    (-2.6, -9.6, 1.1),
    (1.4, -11, 1.2),
    (3.7, -8.5, 0.8),
  ];
  static const double _babyCapHalf = 6;
  static const double _babyRim = 6.5;
  static const double _babyCapHeight = 6.75;

  // Offsets from a foot, towards the outside.
  static const List<_Baby> _babies = [
    (x: 29.5, depth: 10, size: 0.8),
    (x: 17, depth: -8, size: 1.25),
  ];

  static final List<Path> _stemPaths = [
    for (final body in _bodies) bodyPath(body, point: 0.6),
  ];

  static final List<Path> _stemShades = _stemPaths.map(shadeOf).toList();

  static final List<Path?> _capPaths = [
    for (final cap in _caps)
      if (cap == null) null else _capPath(cap),
  ];

  static final List<Path?> _capShades = [
    for (final path in _capPaths)
      if (path == null) null else shadeOf(path),
  ];

  // The cap hides the top of the stem, so the eyes keep clear of its hem.
  static final List<Path> _bodyOutlines = [
    for (final (index, stem) in _stemPaths.indexed)
      switch (_capPaths[index]) {
        null => stem,
        final cap => Path.combine(PathOperation.difference, stem, cap),
      },
  ];

  // A dome with a hem that bows up in the middle to show the gills.
  static Path _capPath(_Cap cap) {
    final w = cap.halfWidth;
    final shoulder = cap.rim - (cap.rim - cap.top) * 0.62;
    final hem = cap.rim + cap.lip;
    final corner = cap.lip * 1.5;
    return Path()
      ..moveTo(_x - w, cap.rim)
      ..cubicTo(_x - w, shoulder, _x - w * 0.5, cap.top, _x, cap.top)
      ..cubicTo(_x + w * 0.5, cap.top, _x + w, shoulder, _x + w, cap.rim)
      ..quadraticBezierTo(_x + w, hem, _x + w - corner, hem)
      ..quadraticBezierTo(_x, cap.rim - cap.lip, _x - w + corner, hem)
      ..quadraticBezierTo(_x - w, hem, _x - w, cap.rim)
      ..close();
  }

  // The spore's first thread; the network of stage 4 grows from it.
  static const List<(Offset point, double depth)> _hypha = [
    (Offset(50, 65), 0),
    (Offset(49, 58), 3),
    (Offset(53, 54.5), 5),
    (Offset(56, 56.5), 3),
    (Offset(58, 58), 1.5),
    (Offset(56.5, 60.5), -1),
    (Offset(54.8, 59.3), 0),
  ];

  static final Path _foot = Path()
    ..addOval(
      Rect.fromCenter(
        center: Offset(0, -_footSize.height / 2),
        width: _footSize.width,
        height: _footSize.height,
      ),
    );

  @override
  Color get limb => _limb;

  @override
  MascotRig get rig => _rigs[stage - 1];

  @override
  MascotBody get body => _bodies[stage - 1];

  @override
  Path get bodyOutline => _bodyOutlines[stage - 1];

  @override
  Path? get crownArea {
    final cap = _caps[stage - 1];
    if (cap == null) return null;
    final area = Path();
    for (final piece in [_capPaths[stage - 1]!, _gills(cap)]) {
      area.addPath(DrawnMascotPainter.withLine(piece), Offset.zero);
    }
    return area.transform(topTransform().storage);
  }

  @override
  double get headRight =>
      _capPaths[stage - 1]?.getBounds().right ?? super.headRight;

  @override
  Color get outline => const Color(0xFF3C240C);

  @override
  Color get glowColor => AppColors.speciesThemeSeeds['fungi']!;

  @override
  FacePalette get facePalette => _facePalette;

  @override
  MascotBack get back => const (
    color: _stemShade,
    width: 1.8,
    marks: [(-0.34, 0.3, 0.3), (0.02, 0.12, 0.44), (0.36, 0.34, 0.24)],
  );

  @override
  void paintGround(Canvas canvas) {
    if (stage == 1) return;
    _paintYoung(canvas, inFront: false);
    paintFeet(canvas, () => part(canvas, _foot, _limb));
  }

  // The network goes round with the body: one side passes in front of it.
  void _paintYoung(Canvas canvas, {required bool inFront}) {
    if (stage < 4) return;
    paintSides(canvas, inFront: inFront, (side, place) {
      final root = place(const Offset(4, -3), 0);
      final bend = place(const Offset(16, -6), -21);
      final end = place(const Offset(31, -3), 10);
      final thread = Path()
        ..moveTo(root.dx, root.dy)
        ..quadraticBezierTo(bend.dx, bend.dy, end.dx, end.dy);
      branch(canvas, thread, _pale, _threadWidth);
      for (final (:x, :depth, :size) in _babies) {
        _paintBaby(canvas, place(Offset(x, 0), depth), size, side);
      }
    });
  }

  void _paintHypha(Canvas canvas) {
    final [a, b, c, d, e, f, g] = [
      for (final (point, depth) in _hypha) turned(point, depth),
    ];
    final curl = Path()
      ..moveTo(a.dx, a.dy)
      ..cubicTo(b.dx, b.dy, c.dx, c.dy, d.dx, d.dy)
      ..cubicTo(e.dx, e.dy, f.dx, f.dy, g.dx, g.dy);
    branch(canvas, curl, _capLight, _hyphaWidth);
  }

  @override
  void paintBody(Canvas canvas) {
    final index = stage - 1;
    final stem = _stemPaths[index];
    final cap = _caps[index];
    final length = rig.armLength;
    void arm() => part(
      canvas,
      Path()..addOval(oval(Offset(0, length / 2), _armWidths[index], length)),
      _limb,
    );
    paintArms(canvas, arm);
    paintTop(
      canvas,
      () => cap == null ? _paintHypha(canvas) : _paintGills(canvas, cap),
    );
    weigh(canvas, stem);
    canvas.drawPath(stem, fill(_stem));
    paintLight(canvas, () {
      // The spore shows a trace of the cap colour along its lower rim.
      canvas.drawPath(
        _stemShades[index],
        fill(
          cap == null
              ? _capLight.withValues(alpha: DrawnMascotPainter.seedShadeAlpha)
              : _stemShade,
        ),
      );
      if (cap == null) paintBodyHighlight(canvas, _stemLight);
    });
    canvas.drawPath(stem, ink(_stem));
    paintArms(canvas, arm, inFront: true);
    if (cap != null) paintTop(canvas, () => _paintCap(canvas, cap));
  }

  // The cloud leaves from under the rim, fast at first, then it floats.
  @override
  void paintFront(Canvas canvas) {
    final cap = _caps[stage - 1];
    if (cap == null) return;
    if (grounded) _paintYoung(canvas, inFront: true);
    paintPieces(
      canvas,
      _spores.length,
      (pose.quirk - sporePuffAt) / (1 - sporePuffAt),
      life: _sporeLife,
      at: (i, t) {
        final (x, y, _) = _spores[i];
        final from = Offset(cap.halfWidth * _sporeFrom * x.sign, cap.lip);
        final drift = Curves.easeOutCubic.transform(t);
        return Offset(_x, cap.rim) + Offset.lerp(from, Offset(x, y), drift)!;
      },
      draw: (i, _) {
        final radius = _spores[i].$3;
        canvas
          ..drawCircle(Offset.zero, radius, fill(_pale))
          ..drawCircle(Offset.zero, radius, line(outline, _sporeOutline));
      },
    );
  }

  Offset _gillCentre(_Cap cap) => Offset(_x, cap.rim + cap.lip / 2);

  Path _gills(_Cap cap) => Path()
    ..addOval(
      oval(_gillCentre(cap), (cap.halfWidth - _gillInset) * 2, cap.gills * 2),
    );

  void _paintGills(Canvas canvas, _Cap cap) {
    final centre = _gillCentre(cap);
    final gills = _gills(cap);
    weigh(canvas, gills);
    canvas
      ..drawPath(gills, fill(_pale))
      ..save()
      ..clipPath(gills);
    for (final reach in _gillLines) {
      for (final side in const [-1.0, 1.0]) {
        final end = roundDome(side * reach, _gillLines.last).x;
        canvas.drawLine(
          centre - Offset(0, cap.gills),
          centre + Offset(cap.halfWidth * end, cap.gills),
          line(_paleShade, _gillLineWidth),
        );
      }
    }
    canvas
      ..restore()
      ..drawPath(gills, ink(_pale));
  }

  void _paintCap(Canvas canvas, _Cap cap) {
    final index = stage - 1;
    final path = _capPaths[index]!;
    weigh(canvas, path);
    canvas
      ..drawPath(path, fill(_cap))
      ..save();
    if (pose.slide != 0) canvas.clipPath(path);
    // A spot flattens towards the edge of the dome, which gives the cap depth.
    final height = cap.rim - cap.top;
    for (final (home, y, r) in _spots) {
      final up = 1 - y;
      final (:x, :narrow) = roundDome(home, math.sqrt(1 - up * up));
      final out = Offset(cap.halfWidth * x, -height * up);
      final edge = math.min(1, x * x + up * up);
      final size = cap.halfWidth * r * 2;
      canvas
        ..save()
        ..translate(_x + out.dx, cap.rim + out.dy)
        ..scale(narrow, 1)
        ..rotate(out.direction)
        ..drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: size * (1 - _spotFlatten * edge),
            height: size,
          ),
          fill(_pale),
        )
        ..restore();
    }
    canvas.restore();
    paintLight(
      canvas,
      () => canvas.drawPath(_capShades[index]!, fill(_capShade)),
    );
    canvas.drawPath(path, ink(_cap));
  }

  void _paintBaby(Canvas canvas, Offset spot, double s, double side) {
    final x = spot.dx;
    canvas
      ..save()
      ..translate(0, spot.dy);
    part(
      canvas,
      Path()..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(x - 2.6 * s, -8.5 * s, x + 2.6 * s, 0),
          Radius.circular(2.4 * s),
        ),
      ),
      _stem,
    );
    part(
      canvas,
      Path()
        ..moveTo(x - 6 * s, -6.5 * s)
        ..cubicTo(
          x - 6 * s,
          -15.5 * s,
          x + 6 * s,
          -15.5 * s,
          x + 6 * s,
          -6.5 * s,
        )
        ..quadraticBezierTo(x, -5 * s, x - 6 * s, -6.5 * s)
        ..close(),
      _cap,
    );
    for (final (home, dy, r) in _babySpots) {
      final up = (-dy - _babyRim) / _babyCapHeight;
      final reach = _babyCapHalf * math.sqrt(1 - up * up);
      final (x: dx, :narrow) = roundDome(side * home, reach);
      canvas.drawOval(
        oval(Offset(x + side * dx * s, dy * s), r * 2 * s * narrow, r * 2 * s),
        fill(_pale),
      );
    }
    if (!pose.away) {
      final slide = side * pose.slide * _babySlide;
      for (final home in const [-1.5, 1.5]) {
        canvas.drawOval(
          oval(
            Offset(x + (home * across + slide) * s, -3.4 * s),
            _babyEye * 2 * across,
            _babyEye * 2,
          ),
          fill(outline),
        );
      }
    }
    canvas.restore();
  }
}
