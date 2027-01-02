import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/rendering.dart';

import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/face_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gestures.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart';

typedef _Leaf = ({double angle, double length, double width});
typedef _Hem = ({double waist, double toeHeight});

/// Sprout: Seed, Sprout, Sapling, Tree.
class SproutPainter extends DrawnMascotPainter {
  const SproutPainter({
    required super.stage,
    super.pose = const MascotPose(),
    super.grounded,
  });

  static const Color _body = Color(0xFFB57A54);
  static const Color _bodyShade = Color(0xFF9A5F42);
  static const Color _bodyLight = Color(0xFFD9A47C);
  static const Color _limb = Color(0xFFA2664A);
  static const Color _leaf = Color(0xFF82B85A);
  static const Color _leafShade = Color(0xFF62993F);
  static const Color _petal = Color(0xFFF8A9C8);
  static const Color _pollen = Color(0xFFFFE08A);

  static const FacePalette _facePalette = FacePalette(
    line: Color(0xFF300C00),
    bead: Color(0xFF321406),
    glow: Color(0xFF7FB350),
    mouthInside: Color(0xFF2A0E04),
    tongue: Color(0xFFFC9078),
  );

  static const double _x = DrawnMascotPainter.designSize / 2;
  static const double _up = -math.pi / 2;
  static const double _stemWidth = 2.4;
  static const double _twigWidth = 3.2;
  static const Size _roundFoot = Size(15, 11.5);

  static const double _leafFlutter = 0.3;
  static const double _blossomJiggle = 1.2;
  static const Offset _petalFall = Offset(9, 46);
  static const double _petalSwing = 5;

  static const double _toeWidth = 0.7;
  static const double _toeSpread = 0.66;
  static const double _leafDepth = 0.5;
  static const double _shadeSide = 0.3;

  static const List<MascotRig> _rigs = [
    (
      pivot: Offset(50, 96),
      face: Offset(50, 79.5),
      top: Offset(50, 56.5),
      shoulder: Offset(16, 80),
      armLength: 0,
      armRest: 0.62,
      footX: 7,
      faceSize: 8.25,
      eyeSize: 6.16,
      eyeGap: 14.9,
    ),
    (
      pivot: Offset(50, 90),
      face: Offset(50, 70),
      top: Offset(50, 40.5),
      shoulder: Offset(19, 69),
      armLength: 14,
      armRest: 0.62,
      footX: 9.5,
      faceSize: 9.375,
      eyeSize: 6.5,
      eyeGap: 16.2,
    ),
    (
      pivot: Offset(50, 90),
      face: Offset(50, 61),
      top: Offset(50, 36.5),
      shoulder: Offset(18, 64),
      armLength: 16,
      armRest: 0.95,
      footX: 10.5,
      faceSize: 9.375,
      eyeSize: 6.25,
      eyeGap: 14.5,
    ),
    (
      pivot: Offset(50, 90),
      face: Offset(50, 62),
      top: Offset(50, 32),
      shoulder: Offset(20.5, 66),
      armLength: 16,
      armRest: 0.95,
      footX: 11.5,
      faceSize: 9.75,
      eyeSize: 6.24,
      eyeGap: 15.3,
    ),
  ];

  // Every stage is wider and taller than the one before it. Stages 1 and
  // 2 are seeds; stages 3 and 4 are trunks.
  static const List<MascotBody> _bodies = [
    (top: 56, mid: 79, bottom: 96, halfWidth: 18),
    (top: 40, mid: 70, bottom: 90, halfWidth: 20.5),
    (top: 36, mid: 62, bottom: 90, halfWidth: 21.5),
    (top: 30, mid: 62, bottom: 90, halfWidth: 27.5),
  ];

  // The sapling's hem is almost straight; the tree's flares into root toes.
  static const List<_Hem> _hems = [
    (waist: 0.91, toeHeight: 0),
    (waist: 0.8, toeHeight: 8),
  ];

  static final List<Path> _bodyPaths = [
    bodyPath(_bodies[0]),
    bodyPath(_bodies[1]),
    _trunkPath(_bodies[2], _hems[0]),
    _treeAt(1, 0),
  ];

  static final List<Path> _bodyShades = _bodyPaths.map(shadeOf).toList();

  static const Color _bird = Color(0xFF8CC6EE);
  static const Color _birdPale = Color(0xFFFFF3DC);
  static const Color _beak = Color(0xFFFFD166);
  static const Offset _perch = Offset(83, 16.5);
  static const Offset _birdLift = Offset(-2, -9);
  static const double _birdCycle = 12;
  static const double _birdFlight = 2.2;
  static const double _birdArc = 7;
  // Where the bird sits from the hand, and how it hops with a chirp.
  static const Offset _birdSeatAt = Offset(-3.5, -4.6);
  static const double _birdTurnAt = 0.75;
  static const double _chirpLong = 0.24;
  static const double _chirpHop = 2.2;
  static const double _songSeconds = 1.35;
  static const Offset _songFrom = Offset(-6, -4);
  static const Offset _songRise = Offset(-9, -15);
  static const double _birdFlap = 28;
  static const double _wingLine = 0.45;
  static const Color _birdDeep = Color(0xFF5E9FDB);
  static const Offset _shoulder = Offset(0.4, -0.9);
  static const Offset _farWing = Offset(-1.1, -0.5);
  static const double _wingUp = -1.35;
  static const double _wingDown = 0.5;
  static const double _wingFolded = 0.42;
  static const double _wingFoldedSize = 0.72;

  static final Path _birdBody = Path()
    ..addOval(Rect.fromCenter(center: Offset.zero, width: 8.4, height: 8));

  static final Path _birdBelly = Path.combine(
    PathOperation.intersect,
    _birdBody,
    Path()..addOval(
      Rect.fromCenter(center: const Offset(-1.6, 2.6), width: 6, height: 5.4),
    ),
  );

  static final Path _birdBeak = Path()
    ..moveTo(-3.6, -1.4)
    ..lineTo(-6.6, -0.4)
    ..lineTo(-3.6, 0.6)
    ..close();

  static final Path _birdTail = Path()
    ..moveTo(2.6, -0.2)
    ..quadraticBezierTo(5.2, -1.2, 8, -3)
    ..lineTo(6.9, -0.9)
    ..lineTo(8.4, 0.2)
    ..quadraticBezierTo(5.6, 1.2, 3.2, 2.4)
    ..close();

  // Root at the shoulder, tip along +x, three feather ends on the rear edge.
  static final Path _birdWing = Path()
    ..moveTo(-0.9, 0.2)
    ..quadraticBezierTo(2.6, -2.9, 6.8, -0.9)
    ..quadraticBezierTo(6.1, 0.7, 4.7, 0.5)
    ..quadraticBezierTo(4.5, 1.9, 2.9, 1.5)
    ..quadraticBezierTo(2.3, 2.6, 0.8, 2)
    ..quadraticBezierTo(-0.6, 1.8, -0.9, 0.2)
    ..close();
  static final Path _birdWingBar = Path()
    ..moveTo(0.4, 0.5)
    ..quadraticBezierTo(2.8, -1, 5.4, -0.4);

  // The root toes stand on four sides, so a turn never leaves a gap.
  static Path _treeAt(double across, double slide) => _trunkPath(
    _bodies[3],
    _hems[1],
    [-across, slide, across, if (slide != 0) -slide],
  );

  // A domed top, straight sides and a flared hem, with root toes if any.
  static Path _trunkPath(
    MascotBody body,
    _Hem hem, [
    List<double> toes = const [],
  ]) {
    const x = _x;
    final (:top, :mid, bottom: toeTip, halfWidth: w) = body;
    final s = w * hem.waist;
    final bottom = toeTip - hem.toeHeight / 2;
    final trunk = Path()
      ..moveTo(x, top)
      ..cubicTo(x + s * 0.55, top, x + s, top + s * 0.45, x + s, top + s)
      ..cubicTo(x + s * 0.93, mid, x + s * 0.98, bottom - 9, x + w, bottom - 3)
      ..cubicTo(x + w * 0.9, bottom, x + w * 0.4, bottom, x, bottom)
      ..cubicTo(x - w * 0.4, bottom, x - w * 0.9, bottom, x - w, bottom - 3)
      ..cubicTo(x - s * 0.98, bottom - 9, x - s * 0.93, mid, x - s, top + s)
      ..cubicTo(x - s, top + s * 0.45, x - s * 0.55, top, x, top)
      ..close();
    return toes.fold(
      trunk,
      (path, side) => Path.combine(
        PathOperation.union,
        path,
        Path()..addOval(
          Rect.fromCenter(
            center: Offset(x + side * w * _toeSpread, bottom),
            width: w * _toeWidth,
            height: hem.toeHeight,
          ),
        ),
      ),
    );
  }

  // The tree's canopy replaces the stem, so it has no tip and no leaves.
  static const List<Offset?> _stemTips = [
    Offset(50.4, 52.5),
    Offset(50.6, 32),
    Offset(50, 30),
    null,
  ];

  static const List<List<_Leaf>> _leaves = [
    [(angle: -0.9, length: 8, width: 3.4)],
    [
      (angle: -2.5, length: 16.5, width: 6.2),
      (angle: -0.8, length: 19.5, width: 7.2),
    ],
    [
      (angle: _up - 1.3, length: 17, width: 5.2),
      (angle: _up + 1.3, length: 17, width: 5.2),
      (angle: _up - 0.65, length: 20, width: 5.6),
      (angle: _up + 0.65, length: 20, width: 5.6),
      (angle: _up, length: 22, width: 5.8),
    ],
    [],
  ];

  static const List<(double, double, double)> _canopyLobes = [
    (0, 24, 20),
    (-23, 32, 15),
    (23, 32, 15),
    (-14, 16, 13),
    (14, 16, 13),
  ];

  // In front of the canopy and behind it; at rest the middle hides them.
  static const List<(double, double, double)> _innerLobes = [
    (-23, 32, 11.5),
    (23, 32, 11.5),
    (-14, 16, 11.5),
    (14, 16, 11.5),
  ];

  static const double _canopyShadeTop = 18;
  static const double _canopyWidth = DrawnMascotPainter.designSize;

  static final Path _canopy = _canopyAt(1, 0);

  static Path _canopyAt(double across, double slide) =>
      [
        for (final (x, y, r) in _canopyLobes) (x * across, y, r),
        if (slide != 0)
          for (final (x, y, r) in _innerLobes) (x * slide, y, r),
      ].fold(
        Path(),
        (path, lobe) => Path.combine(
          PathOperation.union,
          path,
          Path()..addOval(
            Rect.fromCircle(
              center: Offset(_x + lobe.$1, lobe.$2),
              radius: lobe.$3,
            ),
          ),
        ),
      );

  static final Path _canopyShade = _canopyShadeOf(_canopy);

  // The upper lobes would only catch a stray sliver of shade.
  static Path _canopyShadeOf(Path canopy) => Path.combine(
    PathOperation.intersect,
    shadeOf(canopy),
    Path()..addRect(
      const Rect.fromLTRB(0, _canopyShadeTop, _canopyWidth, _canopyWidth),
    ),
  );

  static final Path _flower = [for (var i = 0; i < 5; i++) i].fold(
    Path(),
    (path, i) => Path.combine(
      PathOperation.union,
      path,
      Path()..addOval(
        Rect.fromCircle(
          center: Offset.fromDirection(_up + i * 2 * math.pi / 5, 2),
          radius: 1.9,
        ),
      ),
    ),
  );

  // From the middle, with the half width of the canopy at that height.
  static const List<({double x, double y, double reach})> _blossoms = [
    (x: -26, y: 33, reach: 38),
    (x: -8, y: 14, reach: 27),
    (x: 12, y: 26, reach: 37),
    (x: 27, y: 35, reach: 38),
  ];

  static final Path _foot = Path()
    ..addOval(
      Rect.fromCenter(
        center: Offset(0, -_roundFoot.height / 2),
        width: _roundFoot.width,
        height: _roundFoot.height,
      ),
    );

  @override
  Color get limb => _limb;

  @override
  MascotRig get rig => _rigs[stage - 1];

  @override
  MascotBody get body => _bodies[stage - 1];

  @override
  Path get bodyOutline => _bodyPaths[stage - 1];

  @override
  Path? get crownArea => stage < 4
      ? null
      : DrawnMascotPainter.withLine(
          _turnedCanopy,
        ).transform(topTransform().storage);

  @override
  double get headRight =>
      stage == 4 ? _perch.dx + _birdTail.getBounds().right : super.headRight;

  @override
  Color get outline => const Color(0xFF3A1408);

  @override
  Color get glowColor => const Color(0xFF81C784);

  @override
  FacePalette get facePalette => _facePalette;

  @override
  MascotBack get back => const (
    color: _bodyShade,
    width: 1.8,
    marks: [
      (-0.34, 0.08, 0.36),
      (0.02, -0.1, 0.5),
      (0.36, 0.16, 0.3),
      (0.04, 0.5, 0.2),
    ],
  );

  @override
  void paintGround(Canvas canvas) {
    if (stage == 1) return;
    paintFeet(canvas, () => part(canvas, _foot, _limb));
  }

  @override
  void paintBody(Canvas canvas) {
    final turning = stage == 4 && pose.slide != 0;
    final path = turning ? _treeAt(across, pose.slide) : bodyOutline;
    final shade = turning ? shadeOf(path) : _bodyShades[stage - 1];
    paintArms(canvas, () => _paintArm(canvas));
    paintTop(canvas, () => _paintStem(canvas));
    weigh(canvas, path);
    canvas.drawPath(path, fill(_body));
    paintLight(canvas, () {
      canvas.drawPath(
        shade,
        fill(
          stage == 1
              ? _bodyShade.withValues(alpha: DrawnMascotPainter.seedShadeAlpha)
              : _bodyShade,
        ),
      );
      if (stage < 4) paintBodyHighlight(canvas, _bodyLight);
    });
    canvas.drawPath(path, ink(_body));
    paintArms(canvas, () => _paintArm(canvas), inFront: true);
    if (stage == 4) paintTop(canvas, () => _paintCanopy(canvas));
  }

  // How far each leaf turns from rest; neighbours turn opposite ways.
  double _flutter(int index) =>
      (index.isEven ? 1 : -1) *
      math.sin(pose.quirk * math.pi) *
      math.sin(pose.quirk * 2 * math.pi * rustleShakes);

  ({Offset centre, double narrow}) _blossomAt(int index, Path canopy) {
    final (x: home, :y, :reach) = _blossoms[index];
    final (:x, :narrow) = roundDome(home, reach);
    final girth = canopy.getBounds().width / _canopy.getBounds().width;
    return (centre: Offset(_x + x * girth, y), narrow: narrow);
  }

  Path get _turnedCanopy =>
      pose.slide == 0 ? _canopy : _canopyAt(across, pose.slide);

  // Only the tree lets petals go: a small sprout would seem to lose leaves.
  @override
  void paintFront(Canvas canvas) {
    if (stage < 4) return;
    if (_birdSeat > 0) _paintVisit(canvas);
    if (pose.quirk == 0) return;
    final canopy = _turnedCanopy;
    paintPieces(
      canvas,
      _blossoms.length,
      pose.quirk,
      at: (i, t) {
        final from = _blossomAt(i, canopy).centre;
        return from +
            _petalFall.scale(from.dx < 50 ? -t : t, t) +
            Offset(_petalSwing * math.sin(t * 2 * math.pi), 0);
      },
      draw: (i, t) {
        canvas.rotate(math.sin(t * 2 * math.pi) + i);
        part(canvas, Path()..addOval(oval(Offset.zero, 6.4, 4.2)), _petal);
      },
    );
  }

  void _paintArm(Canvas canvas) {
    final length = rig.armLength;
    if (stage == 2) {
      part(
        canvas,
        Path()..addOval(oval(Offset(0, length / 2), 7.8, length)),
        _limb,
      );
      return;
    }
    branch(
      canvas,
      Path()
        ..moveTo(0, 0)
        ..lineTo(0, length),
      _limb,
      _twigWidth,
    );
    _paintLeaf(canvas, Offset(0, length - 3.5), (
      angle: -0.25,
      length: 8.5,
      width: 3.6,
    ));
  }

  void _paintStem(Canvas canvas) {
    final rest = _stemTips[stage - 1];
    if (rest == null) return;
    final tip = turned(rest);
    final top = rig.top;
    final bend = top.dx - 0.6 * swivel;
    final stem = Path()
      ..moveTo(top.dx, top.dy + 1.5)
      ..quadraticBezierTo(bend, (top.dy + tip.dy) / 2, tip.dx, tip.dy);
    const around = _stemWidth + DrawnMascotPainter.outlineWidth * 2;
    weigh(canvas, stem, around);
    canvas.drawPath(stem, ink(_leafShade, around));
    for (final layer in const [-1, 0, 1]) {
      for (final (i, (:angle, :length, :width)) in _leaves[stage - 1].indexed) {
        final rest = Offset.fromDirection(angle, length);
        if (layerOf(rest.dx.roundToDouble().sign) != layer) continue;
        // The pairs stand across each other, so a turn never flattens all.
        final depth = i ~/ 2 == 0 ? _leafDepth : -_leafDepth;
        final blade = turnedReach(rest, rest.dx * depth);
        final leaf = (
          angle: blade.direction,
          length: blade.distance,
          width: width,
        );
        _paintLeaf(canvas, tip, leaf, _leafFlutter * _flutter(i) * swivel);
      }
    }
    canvas.drawPath(stem, line(_leafShade, _stemWidth));
  }

  void _paintLeaf(Canvas canvas, Offset from, _Leaf leaf, [double turn = 0]) {
    final length = leaf.length;
    final width = leaf.width;
    final lower = Path()
      ..moveTo(length, 0)
      ..cubicTo(length, width * 1.1, length * 0.3, width * 1.25, 0, 0);
    final blade = Path()
      ..moveTo(0, 0)
      ..cubicTo(length * 0.3, -width * 1.25, length, -width * 1.1, length, 0)
      ..extendWithPath(lower, Offset.zero);
    final shade = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(length / 2, -width * 0.2, length, 0)
      ..extendWithPath(lower, Offset.zero);
    final below =
        math.cos(leaf.angle) - math.sin(leaf.angle) * mirror * _shadeSide;
    canvas
      ..save()
      ..translate(from.dx, from.dy)
      ..rotate(leaf.angle + turn)
      // The light comes from above, a little from the left of the screen.
      ..scale(1, below < 0 ? -1 : 1);
    weigh(canvas, blade);
    canvas
      ..drawPath(blade, fill(_leaf))
      ..drawPath(shade, fill(_leafShade))
      ..drawPath(blade, ink(_leaf))
      ..restore();
  }

  void _paintCanopy(Canvas canvas) {
    final visiting = _birdSeat > 0;
    final flying = _birdFlying;
    if (!flying && !visiting) _paintBird(canvas);
    final canopy = _turnedCanopy;
    final shade = pose.slide == 0 ? _canopyShade : _canopyShadeOf(canopy);
    weigh(canvas, canopy);
    canvas.drawPath(canopy, fill(_leaf));
    paintLight(canvas, () => canvas.drawPath(shade, fill(_leafShade)));
    canvas.drawPath(canopy, ink(_leaf));
    for (var i = 0; i < _blossoms.length; i++) {
      final (:centre, :narrow) = _blossomAt(i, canopy);
      final spot = centre + Offset(0, _blossomJiggle * _flutter(i));
      final turned = Matrix4.translationValues(spot.dx, spot.dy, 0)
        ..scaleByDouble(narrow, 1, 1, 1);
      part(canvas, _flower.transform(turned.storage), _petal);
      canvas.drawOval(oval(spot, 2.2 * narrow, 2.2), fill(_pollen));
    }
    if (flying && !visiting) _paintBird(canvas);
  }

  // How far the bird is across the canopy in this cycle; under 0 it sits.
  double get _birdCross =>
      (pose.swim % _birdCycle - (_birdCycle - _birdFlight)) / _birdFlight;

  // Off its perch for a hop, or while the tree turns below it.
  double get _birdUp =>
      math.max(math.min(pose.hide, 2 - pose.hide), pose.slide.abs());

  // How far the bird has come from the canopy to the arm for a perch.
  double get _birdSeat {
    if (pose.visit <= 0 || pose.visit >= 1) return 0;
    final t = pose.visit * perchSeconds;
    double ease(double from, double to) =>
        Curves.easeInOut.transform(((t - from) / (to - from)).clamp(0.0, 1.0));
    return ease(perchOff, perchOn) * (1 - ease(perchUp, perchHome));
  }

  bool get _birdFlying =>
      _birdCross > 0 || _birdUp > 0 || (_birdSeat > 0 && _birdSeat < 1);

  // The bird on its way to the arm, on it and back, over the whole tree.
  void _paintVisit(Canvas canvas) {
    final seat = _birdSeat;
    final t = pose.visit * perchSeconds;
    final hop = perchChirps.fold<double>(
      0,
      (hop, at) =>
          hop + math.sin(math.pi * ((t - at) / _chirpLong).clamp(0.0, 1.0)),
    );
    final (:spot, :from) = _birdHome;
    final top = rig.top;
    final sway = Matrix4.translationValues(top.dx, top.dy, 0)
      ..rotateZ(pose.topSway)
      ..translateByDouble(-top.dx, -top.dy, 0, 1);
    final home = MatrixUtils.transformPoint(
      bodyTransform.multiplied(sway),
      spot,
    );
    final arm = joints.handR + _birdSeatAt;
    final at =
        Offset.lerp(home, arm, seat)! -
        Offset(0, _birdArc * math.sin(math.pi * seat) + _chirpHop * hop);
    final turn = ((seat - _birdTurnAt) / (1 - _birdTurnAt)).clamp(0.0, 1.0);
    _paintBird(canvas, at: at, facing: from + (1 - from) * turn);
    paintNotes(
      canvas,
      (t - perchChirps.first) / _songSeconds,
      (_, rise) => at + _songFrom + _songRise * rise,
    );
  }

  // Where the bird is on the canopy, and the side that it came from.
  ({Offset spot, double from}) get _birdHome {
    final from =
        ((pose.swim / _birdCycle).floor().isEven ? 1.0 : -1.0) * mirror;
    final cross = Curves.easeInOut.transform(_birdCross.clamp(0.0, 1.0));
    final side = from * (1 - 2 * cross);
    final bob = _birdFlying ? 0 : math.sin(pose.swim * 2.4).abs() * 0.9;
    return (
      spot: Offset(
        50 + (_perch.dx - 50) * side + _birdLift.dx * side.sign * _birdUp,
        _perch.dy -
            bob -
            _birdArc * math.sin(math.pi * cross) +
            _birdLift.dy * _birdUp,
      ),
      from: from,
    );
  }

  // The grown tree is a home: a small bird sits at one side of the canopy,
  // then crosses to the other side. A turn of the tree does not move it.
  void _paintBird(Canvas canvas, {Offset? at, double? facing}) {
    final (:spot, :from) = _birdHome;
    final place = at ?? spot;
    canvas
      ..save()
      ..translate(place.dx, place.dy)
      ..scale(facing ?? from, 1);
    const fine = DrawnMascotPainter.fineWidth;
    final flying = _birdFlying;
    final beat = (1 + math.sin(pose.swim * _birdFlap)) / 2;
    final angle = flying ? _wingUp + (_wingDown - _wingUp) * beat : _wingFolded;
    if (flying) _paintWing(canvas, _shoulder + _farWing, angle, 1);
    part(canvas, _birdTail, _birdDeep, _wingLine);
    part(canvas, _birdBody, _bird, fine);
    canvas.drawPath(_birdBelly, fill(_birdPale));
    part(canvas, _birdBeak, _beak, fine);
    canvas.drawCircle(const Offset(-1.6, -1.3), 0.8, fill(outline));
    _paintWing(canvas, _shoulder, angle, flying ? 1 : _wingFoldedSize);
    canvas.restore();
  }

  void _paintWing(Canvas canvas, Offset root, double angle, double size) {
    canvas
      ..save()
      ..translate(root.dx, root.dy)
      ..rotate(angle)
      ..scale(size);
    part(canvas, _birdWing, _birdDeep, _wingLine);
    canvas
      ..drawPath(_birdWingBar, line(_bird, 0.7))
      ..restore();
  }
}
