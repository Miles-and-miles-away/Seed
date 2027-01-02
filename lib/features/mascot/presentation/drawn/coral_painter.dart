import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/rendering.dart';

import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/face_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gestures.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart';

typedef _Branch = ({double angle, double length, int forks, double width});
typedef _Fish = ({Offset centre, double facing});
typedef _Tube = ({
  Offset centre,
  double depth,
  Size size,
  double turn,
  Offset root,
});

/// Coral: Polyp, Colony, Reef, Ecosystem.
class CoralPainter extends DrawnMascotPainter {
  const CoralPainter({
    required super.stage,
    super.pose = const MascotPose(),
    super.grounded,
  });

  static const Color _body = Color(0xFFB3A4F5);
  static const Color _bodyShade = Color(0xFF9685E3);
  static const Color _bodyLight = Color(0xFFDDD5FD);
  static const Color _limb = Color(0xFF9F8EEA);
  static const Color _fringe = Color(0xFF6FD6DC);
  static const Color _fringeShade = Color(0xFF48B9C4);
  static const Color _coral = Color(0xFFFF8F6E);
  static const Color _sponge = Color(0xFFFFD166);
  static const Color _spongeShade = Color(0xFFEBA83C);
  static const Color _grass = Color(0xFF5DBB6E);
  static const Color _coralTip = Color(0xFFFFD0BC);

  static const FacePalette _facePalette = FacePalette(
    line: Color(0xFF1A2348),
    bead: Color(0xFF1C3464),
    glow: Color(0xFF6FD0E0),
    mouthInside: Color(0xFF2A1238),
    tongue: Color(0xFFFF9C9C),
  );

  static const double _x = DrawnMascotPainter.designSize / 2;
  static const double _forkTurn = 0.8;
  static const double _forkAt = 0.5;
  static const double _forkLength = 0.6;
  static const double _fringeHeight = 0.55;
  static const double _grassWidth = 3.6;
  static const double _fishBob = 14;
  static const double _swimLegSeconds = 6;
  static const double _kissSwimSeconds = 0.9;
  static const double _kissTurn = 0.25;
  static const double _kissTurnSeconds = 0.2;
  // The mouth of a fish at a cheek, from the middle of the face.
  static const Offset _kissReach = Offset(9.5, 5);
  static const double _heartSeconds = 1.1;
  static const Offset _heartFrom = Offset(5, -5);
  static const double _heartRise = 9;
  static const double _heartEdge = 0.2;
  static const Color _heart = Color(0xFFF2687A);
  static const double _kissBlushIn = 0.2;
  static const double _kissBlushOut = 0.7;
  static final Path _heartPath = Path()
    ..moveTo(0, 2.6)
    ..cubicTo(-5.4, -1, -2.6, -4.6, 0, -1.8)
    ..cubicTo(2.6, -4.6, 5.4, -1, 0, 2.6)
    ..close();
  static const double _swimTurn = 0.1;
  static const double _hideTurn = 0.25;
  static const double _dartDive = 9;
  static const double _dartDives = 3;
  static const double _reefSway = 0.35;
  static const double _crownDepth = 0.5;
  static const double _edgeOn = 1e-6;
  static const Offset _bubbleRoot = Offset(70, 48);
  static const Size _footSize = Size(13, 10);

  static const List<MascotRig> _rigs = [
    (
      pivot: Offset(50, 96),
      face: Offset(50, 79),
      top: Offset(50, 62.5),
      shoulder: Offset(20, 82),
      armLength: 0,
      armRest: 1,
      footX: 9,
      faceSize: 9.375,
      eyeSize: 7,
      eyeGap: 18.1,
    ),
    (
      pivot: Offset(50, 90),
      face: Offset(50, 68.5),
      top: Offset(50, 50.5),
      shoulder: Offset(23.5, 70),
      armLength: 11,
      armRest: 1,
      footX: 10.5,
      faceSize: 10.125,
      eyeSize: 7.29,
      eyeGap: 19.6,
    ),
    (
      pivot: Offset(50, 90),
      face: Offset(50, 65.5),
      top: Offset(50, 44.5),
      shoulder: Offset(26, 67.5),
      armLength: 13,
      armRest: 1.05,
      footX: 11.5,
      faceSize: 10.5,
      eyeSize: 7.28,
      eyeGap: 21.1,
    ),
    (
      pivot: Offset(50, 90),
      face: Offset(50, 62.5),
      top: Offset(50, 38.5),
      shoulder: Offset(28.5, 65),
      armLength: 14,
      armRest: 1.1,
      footX: 12.5,
      faceSize: 10.875,
      eyeSize: 7.25,
      eyeGap: 22.4,
    ),
  ];

  // Every stage is wider and taller than the one before it.
  static const List<MascotBody> _bodies = [
    (top: 62, mid: 81, bottom: 96, halfWidth: 22),
    (top: 50, mid: 71, bottom: 90, halfWidth: 25),
    (top: 44, mid: 68, bottom: 90, halfWidth: 27.5),
    (top: 38, mid: 65, bottom: 90, halfWidth: 30),
  ];

  static final List<Path> _bodyPaths = [
    for (final body in _bodies) bodyPath(body, point: 0.6),
  ];

  // The polyp is small, so its shade is a thinner crescent.
  static final List<Path> _bodyShades = [
    shadeOf(_bodyPaths.first, const Offset(-2, -3)),
    ..._bodyPaths.skip(1).map(shadeOf),
  ];

  // Angle from the front, half width and height of each lobe of the fringe.
  static final List<(double, double, double)> _scallops = [
    for (final (x, width, height) in const [
      (-0.62, 0.42, 1.0),
      (0.05, 0.36, 0.62),
      (0.66, 0.4, 0.9),
    ])
      (math.asin(x), width / math.sqrt(1 - x * x), height),
    (math.pi / 2, 0.5, 0.75),
  ];

  // A scalloped fringe of the second colour along the base of the body.
  static Path _fringeAt(int index, double slide, double mirror) {
    final body = _bodies[index];
    final w = body.halfWidth;
    final h = (body.bottom - body.mid) * _fringeHeight;
    final lobes = Path();
    for (final (rest, width, height) in _scallops) {
      final angle = rest * mirror + math.asin(slide);
      final facing = math.cos(angle);
      if (facing.abs() < _edgeOn) continue;
      lobes.addOval(
        Rect.fromCenter(
          center: Offset(_x + w * math.sin(angle) * facing.sign, body.bottom),
          width: w * width * facing.abs() * 2,
          height: h * height * 2,
        ),
      );
    }
    return Path.combine(PathOperation.intersect, _bodyPaths[index], lobes);
  }

  static final Map<double, List<Path>> _restFringes = {
    for (final mirror in const [1.0, -1.0])
      mirror: [
        for (var index = 0; index < _bodies.length; index++)
          _fringeAt(index, 0, mirror),
      ],
  };

  static const List<List<_Branch>> _crowns = [
    [
      (angle: -0.75, length: 5.5, forks: 0, width: 4.2),
      (angle: 0.75, length: 5.5, forks: 0, width: 4.2),
      (angle: 0, length: 7.5, forks: 0, width: 4.2),
    ],
    [(angle: 0, length: 15, forks: 1, width: 5)],
    [
      (angle: -0.8, length: 14, forks: 1, width: 4.4),
      (angle: 0.8, length: 14, forks: 1, width: 4.4),
      (angle: 0, length: 22, forks: 2, width: 4.4),
    ],
    [
      (angle: -0.75, length: 13, forks: 1, width: 4.6),
      (angle: 0.75, length: 13, forks: 1, width: 4.6),
      (angle: 0, length: 25, forks: 2, width: 4.6),
    ],
  ];

  static const List<double> _finWidths = [0, 8, 9, 10];

  static const List<List<_Fish>> _shoals = [
    [],
    [],
    [(centre: Offset(18, 30), facing: -1)],
    [(centre: Offset(90, 11), facing: 1), (centre: Offset(10, 23), facing: -1)],
  ];

  static final Path _fishBody = Path()
    ..addOval(Rect.fromCenter(center: Offset.zero, width: 10, height: 6.6));

  static final Path _fishTail = Path()
    ..moveTo(3.5, 0)
    ..lineTo(8.5, -3.4)
    ..lineTo(8.5, 3.4)
    ..close();

  // Root, bend and tip of each blade, from a foot, and the depth.
  static const List<List<(Offset, double)>> _seaGrass = [
    [(Offset(8, -3), 4), (Offset(8, -15), 5), (Offset(18, -20), 10)],
    [(Offset(14, -3), -4), (Offset(15, -10), -5), (Offset(27, -12), -12)],
  ];

  // The stage 4 reef garden: tube sponges and a bubble coral beside the
  // branching coral, so the crown is a soft mass of several kinds.
  static const List<_Tube> _tubes = [
    (
      centre: Offset(28, 37),
      depth: 6,
      size: Size(10, 24),
      turn: -0.45,
      root: Offset(33, 48),
    ),
    (
      centre: Offset(21, 45.5),
      depth: -6,
      size: Size(8.5, 14),
      turn: -0.9,
      root: Offset(26, 50),
    ),
  ];

  static const List<({Offset centre, double depth, double radius})>
  _bubbleLobes = [
    (centre: Offset(70, 40), depth: 0, radius: 8.5),
    (centre: Offset(79, 46), depth: -6, radius: 6.5),
    (centre: Offset(77.5, 33), depth: 6, radius: 5.5),
  ];

  Iterable<Path> get _bubbleCircles => _bubbleLobes.map(
    (lobe) => Path()
      ..addOval(
        Rect.fromCircle(
          center: turned(lobe.centre, lobe.depth),
          radius: lobe.radius,
        ),
      ),
  );

  ({Path shape, Path shade}) get _bubbles {
    final shape = _bubbleCircles.fold(
      Path(),
      (path, circle) => Path.combine(PathOperation.union, path, circle),
    );
    return (shape: shape, shade: shadeOf(shape, Offset(-3.5 * mirror, -5)));
  }

  // Only a turn needs new shapes; at rest there is one per side and light.
  static final Map<(double, double), ({Path shape, Path shade})> _restBubbles =
      {};

  // Adds a stalk with [forks] levels of side prongs; angle 0 points up.
  void _fork(
    Path path,
    Offset from,
    double angle,
    double length,
    int forks,
    List<Offset> tips, [
    double depth = _crownDepth,
  ]) {
    final rest = Offset(math.sin(angle), -math.cos(angle)) * length;
    final reach = turnedReach(rest, rest.dx * depth);
    final to = from + reach;
    path
      ..moveTo(from.dx, from.dy)
      ..lineTo(to.dx, to.dy);
    tips.add(to);
    if (forks == 0) return;
    for (final turn in const [-_forkTurn, _forkTurn]) {
      _fork(
        path,
        from + reach * _forkAt,
        angle + turn,
        length * _forkLength,
        forks - 1,
        tips,
        -depth,
      );
    }
  }

  @override
  Color get limb => _limb;

  @override
  MascotRig get rig => _rigs[stage - 1];

  @override
  MascotBody get body => _bodies[stage - 1];

  @override
  Path get bodyOutline => _bodyPaths[stage - 1];

  @override
  Path? get crownArea {
    if (stage < 4) return null;
    final area = Path();
    void add(Path piece, Matrix4 place) => area.addPath(
      DrawnMascotPainter.withLine(piece),
      Offset.zero,
      matrix4: place.storage,
    );
    for (final tube in _tubes) {
      final root = turned(tube.root, tube.depth);
      add(
        _tubeShape(tube),
        topTransform(root: root, share: _reefSway)..multiply(_tubePlace(tube)),
      );
    }
    final sway = topTransform(root: turned(_bubbleRoot), share: _reefSway);
    for (final bubble in _bubbleCircles) {
      add(bubble, sway);
    }
    return area;
  }

  @override
  double get headRight => _shoals[stage - 1].fold(
    super.headRight,
    (edge, fish) =>
        math.max(edge, fish.centre.dx + _fishTail.getBounds().right),
  );

  @override
  Color get outline => const Color(0xFF262058);

  @override
  Color get glowColor => AppColors.speciesThemeSeeds['coral']!;

  @override
  FacePalette get facePalette => _facePalette;

  @override
  MascotBack get back => const (
    color: _bodyShade,
    width: 3.6,
    marks: [
      (-0.36, -0.06, 0),
      (0, -0.24, 0),
      (0.36, -0.06, 0),
      (-0.18, 0.2, 0),
      (0.18, 0.2, 0),
    ],
  );

  // Swims to the mirrored spot and back, turning at each end. A dart adds
  // one quick round trip, so it ends where the swim would be.
  _Fish _swimming(_Fish fish) {
    final legs = pose.swim / _swimLegSeconds + 2 * pose.quirk;
    final dives = math.sin(pose.quirk * math.pi * _dartDives);
    final leg = legs - legs.floor();
    final outbound = legs.floor().isEven;
    final far = Offset(
      DrawnMascotPainter.designSize - fish.centre.dx,
      fish.centre.dy,
    );
    final (from, to) = outbound ? (fish.centre, far) : (far, fish.centre);
    final turn = ((leg - 1 + _swimTurn) / _swimTurn).clamp(0.0, 1.0);
    return (
      centre:
          Offset.lerp(from, to, Curves.easeInOut.transform(leg))! +
          Offset(0, _dartDive * dives * dives),
      facing:
          (outbound ? fish.facing : -fish.facing) * math.cos(math.pi * turn),
    );
  }

  /// Where each fish is for [pose]: swimming, or hiding behind the body.
  /// The fish swim on their own, so a turn of the mascot does not move them.
  List<({Offset centre, double facing})> get shoal {
    final den = Offset(DrawnMascotPainter.designSize / 2, body.mid);
    return [
      for (final home in _shoals[stage - 1])
        _unmirrored(_hiding(_swimming(home), den, pose.hide)),
    ];
  }

  _Fish _unmirrored(_Fish fish) => (
    centre: DrawnMascotPainter.swivelled(fish.centre, mirror),
    facing: fish.facing * mirror,
  );

  // Head first to the den and back out, turning near each end of the trip.
  static _Fish _hiding(_Fish fish, Offset den, double hide) {
    final toward = fish.centre.dx > den.dx ? 1.0 : -1.0;
    final heading = hide <= 1 ? toward : -toward;
    final turn = (math.min(hide, 2 - hide) / _hideTurn).clamp(0.0, 1.0);
    return (
      centre: Offset.lerp(fish.centre, den, hide <= 1 ? hide : 2 - hide)!,
      facing: fish.facing + (heading - fish.facing) * turn,
    );
  }

  double get _kissTime => pose.visit * kissSeconds;

  bool get _kissing => pose.visit > 0 && pose.visit < 1;

  // The cheek that the fish at [index] kisses: the one on its home side.
  double _kissSide(int index) =>
      (_shoals[stage - 1][index].centre.dx - 50).sign * mirror;

  // How near the fish at [index] is to its cheek, 0..1.
  double _kissNear(int index) {
    if (!_kissing) return 0;
    final at = kissAt[index];
    final (t, swim) = (_kissTime, _kissSwimSeconds);
    return Curves.easeInOut.transform(
      math
          .min((t - at) / swim + 1, (at + kissLong - t) / swim + 1)
          .clamp(0.0, 1.0),
    );
  }

  @override
  double? blushOn(double side) {
    if (!_kissing) return null;
    var red = 0.0;
    for (var i = 0; i < _shoals[stage - 1].length; i++) {
      if (_kissSide(i) != side) continue;
      final (since, left) = (_kissTime - kissAt[i], kissSeconds - _kissTime);
      red = math
          .min(since / _kissBlushIn, left / _kissBlushOut)
          .clamp(0.0, 1.0);
    }
    return red;
  }

  void _paintFish(Canvas canvas, _Fish fish, [double size = 1]) {
    const fishLine = DrawnMascotPainter.fineWidth;
    canvas
      ..save()
      ..translate(fish.centre.dx, fish.centre.dy + pose.topSway * _fishBob)
      ..scale(fish.facing * size, size);
    part(canvas, _fishTail, _sponge, fishLine);
    part(canvas, _fishBody, _sponge, fishLine);
    canvas
      ..drawCircle(const Offset(-2.4, -0.8), 0.9, fill(outline))
      ..restore();
  }

  // Each fish swims head first to a cheek, and a heart rises from the kiss.
  void _paintKisses(Canvas canvas) {
    final face = joints.faceAnchor;
    final fishes = shoal;
    for (var i = 0; i < fishes.length; i++) {
      final near = _kissNear(i);
      final side = _kissSide(i);
      final cheek = face + _kissReach.scale(side, 1);
      if (near > 0) {
        final home = fishes[i];
        final double turn = math.min(near / _kissTurn, 1);
        final since = _kissTime - kissAt[i] - kissLong;
        final away = (since / _kissTurnSeconds).clamp(0.0, 1.0);
        final heading = side * math.cos(math.pi * away);
        _paintFish(canvas, (
          centre: Offset.lerp(
            home.centre,
            cheek + Offset(side * _fishBody.getBounds().right, 0),
            near,
          )!,
          facing: home.facing + (heading - home.facing) * turn,
        ), grounded ? 1 : turn);
      }
      final rise = (_kissTime - kissAt[i]) / _heartSeconds;
      if (rise <= 0 || rise >= 1) continue;
      final at =
          cheek + _heartFrom.scale(side, 1) - Offset(0, _heartRise * rise);
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..scale(math.min(math.min(rise, 1 - rise) / _heartEdge, 1));
      part(canvas, _heartPath, _heart, DrawnMascotPainter.fineWidth);
      canvas.restore();
    }
  }

  @override
  void paintGround(Canvas canvas) {
    final fishes = shoal;
    for (var i = 0; i < fishes.length; i++) {
      if (_kissNear(i) == 0) _paintFish(canvas, fishes[i]);
    }
    if (stage == 1) return;
    _paintSeaGrass(canvas, inFront: false);
    paintFeet(
      canvas,
      () => part(
        canvas,
        Path()..addOval(
          oval(
            Offset(0, -_footSize.height / 2),
            _footSize.width,
            _footSize.height,
          ),
        ),
        _limb,
      ),
    );
  }

  @override
  void paintFront(Canvas canvas) {
    if (grounded) _paintSeaGrass(canvas, inFront: true);
    if (_kissing) _paintKisses(canvas);
  }

  void _paintSeaGrass(Canvas canvas, {required bool inFront}) {
    if (stage < 4) return;
    paintSides(canvas, inFront: inFront, (side, place) {
      final blades = Path();
      for (final blade in _seaGrass) {
        final [root, bend, tip] = [
          for (final (point, depth) in blade) place(point, depth),
        ];
        blades
          ..moveTo(root.dx, root.dy)
          ..quadraticBezierTo(bend.dx, bend.dy, tip.dx, tip.dy);
      }
      branch(canvas, blades, _grass, _grassWidth);
    });
  }

  @override
  void paintBody(Canvas canvas) {
    final path = bodyOutline;
    final length = rig.armLength;
    void arm() => part(
      canvas,
      Path()
        ..addOval(oval(Offset(0, length / 2), _finWidths[stage - 1], length)),
      _limb,
    );
    paintArms(canvas, arm);
    _paintGarden(canvas, -1);
    paintTop(
      canvas,
      () => _paintCrown(canvas),
      share: stage < 3 ? 1 : _reefSway,
    );
    _paintGarden(canvas, 0);
    weigh(canvas, path);
    canvas.drawPath(path, fill(_body));
    paintLight(
      canvas,
      () => canvas.drawPath(
        _bodyShades[stage - 1],
        fill(
          stage == 1
              ? _bodyShade.withValues(alpha: DrawnMascotPainter.seedShadeAlpha)
              : _bodyShade,
        ),
      ),
    );
    canvas.drawPath(
      pose.slide == 0
          ? _restFringes[mirror]![stage - 1]
          : _fringeAt(stage - 1, pose.slide, mirror),
      fill(_fringe),
    );
    paintLight(canvas, () => paintBodyHighlight(canvas, _bodyLight));
    canvas.drawPath(path, ink(_body));
    _paintGarden(canvas, 1);
    paintArms(canvas, arm, inFront: true);
  }

  // The branches behind the middle one come first.
  void _paintCrown(Canvas canvas) {
    for (final layer in const [-1, 0, 1]) {
      for (final shape in _crowns[stage - 1]) {
        if (layerOf(shape.angle.sign) != layer) continue;
        final stalk = Path();
        final tips = <Offset>[];
        _fork(
          stalk,
          rig.top + const Offset(0, 2),
          shape.angle,
          shape.length,
          shape.forks,
          tips,
        );
        branch(canvas, stalk, _coral, shape.width);
        for (final tip in tips) {
          canvas.drawCircle(tip, shape.width * 0.3, fill(_coralTip));
        }
      }
    }
  }

  // Each piece sways a little about its own root on the body.
  void _paintGarden(Canvas canvas, int layer) {
    if (stage < 4) return;
    if (layerOf(-1) == layer) {
      for (final tube in _tubes) {
        paintTop(
          canvas,
          () => _paintTube(canvas, tube),
          root: turned(tube.root, tube.depth),
          share: _reefSway,
        );
      }
    }
    if (layerOf(1) != layer) return;
    final bubbles = pose.slide == 0
        ? _restBubbles[(swivel, mirror)] ??= _bubbles
        : _bubbles;
    paintTop(
      canvas,
      () {
        weigh(canvas, bubbles.shape);
        canvas
          ..drawPath(bubbles.shape, fill(_fringe))
          ..drawPath(bubbles.shade, fill(_fringeShade))
          ..drawPath(bubbles.shape, ink(_fringe));
      },
      root: turned(_bubbleRoot),
      share: _reefSway,
    );
  }

  static Path _tubeShape(_Tube tube) {
    final Size(:width, :height) = tube.size;
    return Path()..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: width, height: height),
        Radius.circular(width / 2),
      ),
    );
  }

  Matrix4 _tubePlace(_Tube tube) {
    final spot = turned(tube.centre, tube.depth);
    return Matrix4.translationValues(spot.dx, spot.dy, 0)
      ..rotateZ(tube.turn * swivel);
  }

  void _paintTube(Canvas canvas, _Tube tube) {
    final size = tube.size;
    canvas
      ..save()
      ..transform(_tubePlace(tube).storage);
    part(canvas, _tubeShape(tube), _sponge);
    canvas
      ..drawOval(
        oval(
          Offset(0, size.width * 0.42 - size.height / 2),
          size.width * 0.5,
          size.width * 0.28,
        ),
        fill(_spongeShade),
      )
      ..restore();
  }
}
