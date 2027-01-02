import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import 'package:seed_app/features/mascot/presentation/drawn/face_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart';

/// Rest positions of the shared rig for one stage, in design units.
///
/// [shoulder] is the screen-right one; the left one mirrors it. A stage
/// with [armLength] 0 has no visible arms. [faceSize] sets the mouth and
/// the line weight, [eyeSize] the eyes alone.
typedef MascotRig = ({
  Offset pivot,
  Offset face,
  Offset top,
  Offset shoulder,
  double armLength,
  double armRest,
  double footX,
  double faceSize,
  double eyeSize,
  double eyeGap,
});

/// A rounded body: [top] and [bottom] on the centre line, widest at [mid].
typedef MascotBody = ({
  double top,
  double mid,
  double bottom,
  double halfWidth,
});

/// Upright marks on the back: middles from the face anchor and lengths, as
/// shares of the body half width. A length of 0 is a dot.
typedef MascotBack = ({
  Color color,
  double width,
  List<(double x, double y, double length)> marks,
});

/// [point] near 0.35 gives a seed tip, near 0.6 a round dome.
Path bodyPath(MascotBody body, {double point = 0.35}) {
  const x = DrawnMascotPainter.designSize / 2;
  final (:top, :mid, :bottom, halfWidth: w) = body;
  final upper = top + (mid - top) * 0.49;
  final lower = mid + (bottom - mid) * 0.67;
  return Path()
    ..moveTo(x, top)
    ..cubicTo(x + w * point, top + 1, x + w, upper, x + w, mid)
    ..cubicTo(x + w, lower, x + w * 0.58, bottom, x, bottom)
    ..cubicTo(x - w * 0.58, bottom, x - w, lower, x - w, mid)
    ..cubicTo(x - w, upper, x - w * point, top + 1, x, top)
    ..close();
}

/// The single shade shape of a part: a crescent on its lower right.
Path shadeOf(Path part, [Offset lit = const Offset(-3.5, -5)]) =>
    Path.combine(PathOperation.difference, part, part.shift(lit));

/// One species of the code-drawn generation ("v3"), in a 100 x 100 design
/// box that scales to fit. A stage is a parameter set, not a new drawing.
abstract class DrawnMascotPainter extends CustomPainter {
  const DrawnMascotPainter({
    required this.stage,
    required this.pose,
    this.grounded = true,
  });

  /// Off leaves out the feet and all that grows on the ground beside them.
  final bool grounded;

  /// 1 to [stageCount].
  final int stage;
  final MascotPose pose;

  static const int stageCount = 4;
  static const double designSize = 100;
  static const double groundY = 96;
  static const double outlineWidth = 1.5;

  /// The finer line around the small companions (the fish, the bird).
  static const double fineWidth = 0.9;
  static const double seedShadeAlpha = 0.3;

  static const Color _blush = Color(0x59FC9078);
  static const Color _blushLine = Color(0xB3E8705A);

  /// How far the heavy side of the line reaches past a shape.
  static const Offset inkShift = Offset(0.5, 0.65);
  static const double _detailWidth = 0.9;
  static const double _tintInk = 0.78;
  static const double _armlessLean = -0.06;
  static const double _gazeTurn = 1.8;
  static const double _restBlush = 0.9;
  static const double _mouthScale = 0.5;
  static const double _mouthDrop = 62;
  static const double _chinDrop = 62;
  static const double _speechGap = 2;
  static const Offset _kickReach = Offset(2.5, -5);
  static const double _kickTurn = 0.5;
  static const double _stride = 7;
  static const double _nearSide = 0.2;
  static const double _pointSide = -1;
  static const double _pointAngle = -0.3;
  static const double _pointShort = 0.5;
  static const double _pointHand = 5.4;
  static const double _pointHandFrom = 2.5;
  static const double _extraBlush = 0.8;
  static const double _pointStar = 3.4;
  static const Offset _pointStarAt = Offset(-11.5, -4);
  static const double _tipDrop = 4.5;
  static const double _tipFlat = 0.14;
  static const double _groundTilt = 0.07;
  static const double _pieceLife = 0.6;
  static const double _pieceEdge = 0.2;
  static const Color _zColor = Color(0xFFFFFBF5);
  static const Offset _zFrom = Offset(17, -13);
  static const Offset _zReach = Offset(20, -36);
  static const double _zCeiling = 9;
  static const double _zWidth = 1.7;
  static const double _zDrift = 2;
  static const List<double> _zSizes = [0.7, 0.85, 1];

  static const int _noteCount = 3;
  static const Offset _noteHead = Offset(-1.4, 2.6);
  static const double _noteTurn = 0.2;

  static final Path _noteStem = Path()
    ..moveTo(0.2, 2.6)
    ..lineTo(0.2, -4)
    ..quadraticBezierTo(0.8, -2, 3, -1.4);

  static final Path _z = Path()
    ..moveTo(-3, -3.5)
    ..lineTo(3, -3.5)
    ..lineTo(-3, 3.5)
    ..lineTo(3, 3.5);

  // Places around the face, in half widths of the body.
  static const List<Offset> _starSpots = [
    Offset(-1.45, -0.75),
    Offset(1.4, -1.05),
    Offset(-1.6, 0.35),
    Offset(0.75, -1.6),
    Offset(1.65, -0.1),
    Offset(-0.85, -1.5),
  ];
  static const List<double> _starSizes = [3.2, 2.4, 2.2, 2.8, 3, 2.4];
  static const double _starEdge = 11;
  static const double _starLife = 0.5;
  static const double _starTurn = 0.35;
  static const Color _gold = Color(0xFFFFD54A);

  static const Offset _glowCentre = Offset(50, 52);
  static const double _glowReach = 64;
  static const double _glowEdge = 0.18;
  static const double _glowTurn = 0.7;
  static const int _rayCount = 12;
  static const double _glowAlpha = 0.9;
  static const double _glowTint = 0.5;
  static const List<double> _glowStops = [0.3, 1];

  static final Path _rays = () {
    final path = Path();
    for (var i = 0; i < _rayCount; i++) {
      path
        ..moveTo(0, 0)
        ..arcTo(
          Rect.fromCircle(center: Offset.zero, radius: _glowReach),
          i * 2 * math.pi / _rayCount,
          math.pi / _rayCount,
          false,
        )
        ..close();
    }
    return path;
  }();

  MascotRig get rig;

  double get mouthLine =>
      rig.face.dy + _mouthDrop * rig.faceSize / FacePainter.eyeWidth;

  /// Just below the open mouth, in design units.
  double get chin =>
      mouthLine + _chinDrop * rig.faceSize / FacePainter.eyeWidth;

  /// Level with the mouth and just outside the body, in design units.
  Offset get speechPoint {
    final slice = Path()
      ..addRect(Rect.fromLTWH(0, mouthLine, designSize, outlineWidth));
    final edge = Path.combine(PathOperation.intersect, bodyOutline, slice);
    return Offset(edge.getBounds().right + _speechGap, mouthLine);
  }

  /// The right edge of the head and its companions, in design units.
  double get headRight => bodyOutline.getBounds().right;

  MascotBody get body;
  Path get bodyOutline;

  /// The crown that can hang over what holds the body, with its line.
  Path? get crownArea => null;

  /// [piece] with the room that the line around it takes.
  static Path withLine(Path piece) {
    final Rect(:center, :width, :height) = piece.getBounds();
    final line = outlineWidth + inkShift.distance * 2;
    final grown = Matrix4.translationValues(center.dx, center.dy, 0)
      ..scaleByDouble(1 + line / width, 1 + line / height, 1, 1)
      ..translateByDouble(-center.dx, -center.dy, 0, 1);
    return piece.transform(grown.storage);
  }

  /// Leaves only [crown], without the part that the body hides.
  void clipToCrown(Canvas canvas, Path crown) {
    final place = bodyTransform.storage;
    final area = crown.transform(place);
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(area.getBounds())
      ..addPath(bodyOutline, Offset.zero, matrix4: place);
    // A soft edge would show as a seam where the crown meets itself.
    canvas
      ..clipPath(area, doAntiAlias: false)
      ..clipPath(outside, doAntiAlias: false);
  }

  Color get outline;

  /// The light theme colour of the species, for [paintGlow].
  Color get glowColor;
  FacePalette get facePalette;
  MascotBack get back;

  /// Paints what stands on the ground and does not move with the body.
  void paintGround(Canvas canvas);

  /// Paints the body and what grows from it, inside the body transform.
  void paintBody(Canvas canvas);

  /// Paints loose pieces in front of the mascot, such as falling petals.
  void paintFront(Canvas canvas) {}

  // A stage with no arms leans its body where the others raise an arm.
  double get _lean =>
      pose.lean +
      (rig.armLength == 0 ? (pose.armR - pose.armL) * _armlessLean : 0);

  double get _widthScale => 1 - pose.squash * 0.6;

  /// Places the body and what grows from it for [pose]; the feet stay.
  Matrix4 get bodyTransform {
    final pivot = rig.pivot;
    final sink = pose.sink * math.max(groundY - body.bottom, 0);
    return Matrix4.translationValues(pivot.dx, pivot.dy + sink, 0)
      ..rotateZ(_lean)
      ..scaleByDouble(_widthScale, 1 + pose.squash, 1, 1)
      ..translateByDouble(-pivot.dx, -pivot.dy, 0, 1);
  }

  double get mirror => pose.mirrored ? -1 : 1;

  /// How wide a pair beside the middle stands: 1 facing us, 0 edge on.
  double get across => math.sqrt(1 - pose.slide * pose.slide);

  // The way the face points along the canvas, -1..1.
  double get _forwards => pose.away ? -pose.slide : pose.slide;

  /// Whether a turn has brought the arm on [canvasSide] in front of the
  /// body.
  bool isNear(double canvasSide) => -canvasSide * pose.slide > _nearSide;

  // The swings of a pair meet edge on, where left and right change places.
  ({Offset shoulder, double angle}) _arm(double side) {
    final middle = (pose.armL + pose.armR) / 2;
    final raise = middle + side * (pose.armR - pose.armL) / 2 * across;
    final out = math.sin(rig.armRest + raise) * across;
    final angle = math.atan2(
      out + side * math.sin(raise) * _forwards,
      math.cos(rig.armRest * across + raise),
    );
    return (
      shoulder: _shoulder(side * across),
      angle: angle + (_pointAngle - angle) * _pointOf(side),
    );
  }

  // Only the screen-left arm points, across from the eye that winks.
  double _pointOf(double side) => side == _pointSide ? pose.point : 0;

  /// The colour of the arms and feet.
  Color get limb;

  /// How much the cheek on [side] reddens by itself, 0..1; null while both
  /// cheeks redden as one.
  double? blushOn(double side) => null;

  /// Where the parts beside the middle stand round the body: 1 is as drawn
  /// and -1 is the other side.
  double get swivel => across * (pose.away ? -mirror : mirror);

  static Offset swivelled(Offset point, double swivel) =>
      Offset(designSize / 2 + (point.dx - designSize / 2) * swivel, point.dy);

  /// Takes [reach] round with the body, from [depth] towards the viewer.
  Offset turnedReach(Offset reach, double depth) =>
      Offset(reach.dx * swivel + depth * _forwards, reach.dy);

  /// As [turnedReach] for a point of the design box.
  Offset turned(Offset point, [double depth = 0]) =>
      swivelled(point, swivel) + Offset(depth * _forwards, 0);

  // How near a part drawn on [side] has come: -1 far, 0 beside, 1 near.
  double _nearness(double side) => -side * mirror * _forwards;

  /// A part drawn on [bodySide] is behind the body (-1), beside it (0) or in
  /// front (1).
  int layerOf(double bodySide) {
    final nearness = _nearness(bodySide);
    return nearness.abs() < _nearSide ? 0 : nearness.sign.toInt();
  }

  /// Takes a mark on a dome round with the body. [x] is its rest place from
  /// the middle and [reach] the half width of the dome at that height. The
  /// back has the same marks, so one comes in as another goes out.
  ({double x, double narrow}) roundDome(double x, double reach) {
    final rest = math.asin(x / reach);
    final angle = rest * mirror + math.asin(pose.slide);
    final facing = math.cos(angle);
    return (
      x: reach * math.sin(angle) * facing.sign,
      narrow: math.min(1, facing.abs() / math.cos(rest)),
    );
  }

  // Halfway from the face to the bottom, so the face never wiggles.
  double get _hipLine => (rig.face.dy + body.bottom) / 2;

  /// Shears the body below the hip line by the pose's hips, inside
  /// [bodyTransform]; the bottom moves the most.
  Matrix4 get hipTransform {
    final shear = pose.hips / (rig.pivot.dy - _hipLine);
    return Matrix4.identity()
      ..setEntry(0, 1, shear)
      ..setEntry(0, 3, -shear * _hipLine);
  }

  Offset _shoulder(double side) =>
      Offset(designSize / 2 + side * rig.shoulder.dx, rig.shoulder.dy);

  /// Rig joints for [pose], for geometry checks and cosmetic anchors.
  MascotJoints get joints {
    final transform = bodyTransform;
    Offset inBody(Offset point) => MatrixUtils.transformPoint(transform, point);
    Offset hand(double side) {
      final (:shoulder, :angle) = _arm(side);
      final direction = Offset(side * math.sin(angle), math.cos(angle));
      final reach = 1 - _pointShort * _pointOf(side);
      return inBody(shoulder + direction * rig.armLength * reach);
    }

    return (
      faceAnchor: inBody(rig.face),
      topAnchor: inBody(rig.top),
      handL: hand(-1),
      handR: hand(1),
      footL: _foot(-1, pose.kickL),
      footR: _foot(1, pose.kickR),
    );
  }

  Offset _foot(double side, double kick) =>
      Offset(designSize / 2 + side * rig.footX * across, groundY) +
      _kickReach.scale(side * kick * across, kick) +
      Offset(kick * _stride * _forwards, 0);

  /// The outer bounds of both eyes for [pose], before the body transform.
  List<Rect> get eyeBounds {
    final scale =
        rig.eyeSize /
        FacePainter.eyeWidth *
        (1 + FacePainter.wowGrowth * pose.wow);
    final centre = rig.face + pose.gaze * _gazeTurn;
    return [
      for (final side in const [-1.0, 1.0])
        Rect.fromCenter(
          center: centre + Offset(side * rig.eyeGap / 2, 0),
          width: FacePainter.eyeExtent.width * scale,
          height: FacePainter.eyeExtent.height * scale,
        ),
    ];
  }

  Paint fill(Color color) => Paint()..color = color;

  Paint line(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Paint get outlinePaint => line(outline, outlineWidth);

  /// A heavier line on the shade side, as a brush gives. Call it before
  /// the fill, which hides the half that falls inside the shape.
  void weigh(Canvas canvas, Path path, [double width = outlineWidth]) {
    // The light stays where it is on the screen however the part turns.
    final m = canvas.getTransform();
    final det = m[0] * m[5] - m[4] * m[1];
    if (det == 0) return;
    final k = math.sqrt(det.abs()) / det;
    canvas
      ..save()
      ..translate(
        (m[5] * inkShift.dx - m[4] * inkShift.dy) * k,
        (m[0] * inkShift.dy - m[1] * inkShift.dx) * k,
      )
      ..drawPath(path, line(outline, width))
      ..restore();
  }

  /// The line around a shape of [color]: a dark tone of the shape itself.
  Paint ink(Color color, [double width = outlineWidth]) =>
      line(Color.lerp(color, outline, _tintInk)!, width);

  /// A filled shape with the outline.
  void part(
    Canvas canvas,
    Path path,
    Color color, [
    double width = outlineWidth,
  ]) {
    weigh(canvas, path, width);
    canvas
      ..drawPath(path, fill(color))
      ..drawPath(path, ink(color, width));
  }

  /// Open strokes (stems, twigs, coral) with the outline around them.
  void branch(Canvas canvas, Path path, Color color, double width) {
    weigh(canvas, path, width + outlineWidth * 2);
    canvas
      ..drawPath(path, ink(color, width + outlineWidth * 2))
      ..drawPath(path, line(color, width));
  }

  /// Thin marks inside a shape, lighter than the outline.
  Paint detail(Color color, [double width = _detailWidth]) =>
      line(color, width);

  Rect oval(Offset centre, double width, double height) =>
      Rect.fromCenter(center: centre, width: width, height: height);

  /// The single highlight shape of a part.
  void paintHighlight(Canvas canvas, Offset centre, Color color) {
    canvas
      ..save()
      ..translate(centre.dx, centre.dy)
      ..rotate(-0.75)
      ..drawOval(oval(Offset.zero, 9, 4.6), fill(color))
      ..restore();
  }

  void paintBodyHighlight(Canvas canvas, Color color) => paintHighlight(
    canvas,
    Offset(
      designSize / 2 - body.halfWidth * 0.4,
      body.top + (body.mid - body.top) * 0.38,
    ),
    color,
  );

  /// Runs [draw] once per foot, mirrored, with the origin on the ground. The
  /// pose can lift each foot up and out; the far foot comes first.
  void paintFeet(Canvas canvas, VoidCallback draw) {
    final kicks = [(-1.0, pose.kickL), (1.0, pose.kickR)];
    for (final (side, kick) in isNear(-1) ? kicks.reversed : kicks) {
      final foot = _foot(side, kick);
      canvas
        ..save()
        ..translate(foot.dx, foot.dy)
        ..scale(side, 1)
        ..rotate(-_kickTurn * kick);
      draw();
      canvas.restore();
    }
  }

  /// Runs [draw] from the foot of each side; `place` turns a point with depth.
  void paintSides(
    Canvas canvas,
    void Function(double side, Offset Function(Offset, double) place) draw, {
    required bool inFront,
  }) {
    for (final side in const [-1.0, 1.0]) {
      if ((layerOf(side) == 1) != inFront) continue;
      canvas
        ..save()
        ..translate(designSize / 2 + side * rig.footX, groundY)
        ..scale(side, 1);
      draw(side, (point, depth) {
        final x = rig.footX + point.dx;
        // A nearer point is lower on the screen.
        final drop = x * _nearness(side) * _groundTilt;
        final reach = turnedReach(Offset(side * x, point.dy), side * depth);
        return Offset(side * reach.dx - rig.footX, reach.dy + drop);
      });
      canvas.restore();
    }
  }

  /// Runs [draw] once per arm, mirrored, with the origin on the shoulder
  /// and the arm along +y, for the arms behind the body or [inFront] of it.
  void paintArms(Canvas canvas, VoidCallback draw, {bool inFront = false}) {
    if (rig.armLength == 0) return;
    for (final side in const [-1.0, 1.0]) {
      final point = _pointOf(side);
      if ((isNear(side) || point > 0) != inFront) continue;
      final (:shoulder, :angle) = _arm(side);
      // An arm that comes at the viewer looks short, with a round hand.
      canvas
        ..save()
        ..translate(shoulder.dx, shoulder.dy)
        ..scale(side, 1)
        ..rotate(-angle)
        ..scale(1, 1 - _pointShort * point);
      draw();
      if (point > 0) {
        canvas
          ..scale(1, 1 / (1 - _pointShort * point))
          ..translate(0, rig.armLength * (1 - _pointShort * point));
        final radius = _pointHandFrom + (_pointHand - _pointHandFrom) * point;
        final hand = Rect.fromCircle(
          center: Offset(0, -radius * (1 - point)),
          radius: radius,
        );
        part(canvas, Path()..addOval(hand), limb);
      }
      canvas.restore();
    }
  }

  /// Keeps the light of a symmetric shape on one side when the scene flips.
  void paintLight(Canvas canvas, VoidCallback draw) {
    canvas
      ..save()
      ..translate(designSize / 2, 0)
      ..scale(mirror, 1)
      ..translate(-designSize / 2, 0);
    draw();
    canvas.restore();
  }

  /// Runs [draw] rotated by [share] of the pose's sway about [root], which
  /// is the top anchor by default.
  void paintTop(
    Canvas canvas,
    VoidCallback draw, {
    Offset? root,
    double share = 1,
  }) {
    canvas
      ..save()
      ..transform(topTransform(root: root, share: share).storage);
    draw();
    canvas.restore();
  }

  /// How [paintTop] places what it draws.
  Matrix4 topTransform({Offset? root, double share = 1}) {
    final pivot = root ?? rig.top;
    return Matrix4.translationValues(pivot.dx, pivot.dy, 0)
      ..rotateZ(pose.topSway * share)
      ..translateByDouble(0, _tipDrop * pose.tip, 0, 1)
      ..scaleByDouble(1, 1 - _tipFlat * pose.tip, 1, 1)
      ..translateByDouble(-pivot.dx, -pivot.dy, 0, 1);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / designSize;
    canvas
      ..save()
      ..translate(
        (size.width - designSize * scale) / 2,
        (size.height - designSize * scale) / 2,
      )
      ..scale(scale);
    paintGlow(canvas, pose.glow, glowColor);
    if (grounded) paintGround(canvas);
    canvas
      ..save()
      ..transform(bodyTransform.storage);
    if (pose.hips == 0) {
      paintBody(canvas);
    } else {
      _paintWiggle(canvas);
    }
    if (pose.slide != 0) _slideRound(canvas);
    pose.away ? _paintBack(canvas) : _paintFace(canvas);
    canvas.restore();
    paintFront(canvas);
    _paintSnooze(canvas);
    _paintTune(canvas);
    _paintStars(canvas);
    _paintPointStar(canvas);
    canvas.restore();
  }

  /// Runs [draw] for each of [count] loose pieces in the air, one after the
  /// other, with its own progress; a piece grows in and shrinks out. Each
  /// one lasts for [life] as a share of the whole.
  void paintPieces(
    Canvas canvas,
    int count,
    double progress, {
    required Offset Function(int index, double t) at,
    required void Function(int index, double t) draw,
    double life = _pieceLife,
  }) {
    for (var i = 0; i < count; i++) {
      final delay = (1 - life) * i / math.max(count - 1, 1);
      final t = (progress - delay) / life;
      if (t <= 0 || t >= 1) continue;
      final centre = at(i, t);
      canvas
        ..save()
        ..translate(centre.dx, centre.dy)
        ..scale(math.min(math.min(t, 1 - t) / _pieceEdge, 1));
      draw(i, t);
      canvas.restore();
    }
  }

  // Rises from beside the face on the given side of the mascot.
  Offset _floatAt(double side, double t) {
    final from = rig.face + _zFrom.scale(side, 1);
    final to = Offset(
      from.dx + side * _zReach.dx,
      math.max(from.dy + _zReach.dy, _zCeiling),
    );
    return Offset.lerp(from, to, t)! +
        Offset(_zDrift * math.sin(t * 2 * math.pi), 0);
  }

  void _paintSnooze(Canvas canvas) => paintPieces(
    canvas,
    _zSizes.length,
    pose.snooze,
    at: (_, t) => _floatAt(1, t),
    draw: (i, _) {
      canvas.scale(_zSizes[i] * mirror, _zSizes[i]);
      branch(canvas, _z, _zColor, _zWidth);
    },
  );

  void _paintTune(Canvas canvas) => paintNotes(
    canvas,
    pose.tune,
    (i, t) => _floatAt(i.isEven ? mirror : -mirror, t),
  );

  /// Notes of a tune that leave one after the other from [at].
  void paintNotes(
    Canvas canvas,
    double progress,
    Offset Function(int index, double t) at,
  ) => paintPieces(
    canvas,
    _noteCount,
    progress,
    at: at,
    draw: (_, t) {
      canvas
        ..scale(mirror, 1)
        ..rotate(_noteTurn * math.sin(t * 4 * math.pi));
      final head = oval(_noteHead, 4.2, 3.2);
      canvas
        ..drawPath(_noteStem, line(outline, _zWidth + outlineWidth * 2))
        ..drawOval(head, line(outline, outlineWidth * 2))
        ..drawPath(_noteStem, line(_zColor, _zWidth))
        ..drawOval(head, fill(_zColor));
    },
  );

  void _paintStars(Canvas canvas) => paintPieces(
    canvas,
    _starSpots.length,
    pose.stars,
    life: _starLife,
    at: (i, _) {
      final spot = rig.face + _starSpots[i] * body.halfWidth;
      return Offset(
        spot.dx.clamp(_starEdge, designSize - _starEdge),
        math.max(spot.dy, _starEdge),
      );
    },
    draw: (i, t) {
      canvas.rotate(_starTurn * (t - 0.5));
      part(
        canvas,
        FacePainter.glint(Offset.zero, _starSizes[i], 1),
        _gold,
        fineWidth,
      );
    },
  );

  // The hand that points glints while the eye is shut.
  void _paintPointStar(Canvas canvas) {
    final size = _pointStar * math.min(pose.point, pose.wink);
    if (size <= 0 || rig.armLength == 0) return;
    final at = joints.handL + _pointStarAt;
    canvas
      ..save()
      ..translate(at.dx, at.dy);
    part(canvas, FacePainter.glint(Offset.zero, size, 1), _gold, fineWidth);
    canvas.restore();
  }

  /// A soft disc with slow rays in [color]; it fades and grows in, then out,
  /// as [progress] runs 0..1.
  static void paintGlow(Canvas canvas, double progress, Color color) {
    if (progress <= 0 || progress >= 1) return;
    final amount = math.min(math.min(progress, 1 - progress) / _glowEdge, 1);
    final bounds = Rect.fromCircle(center: Offset.zero, radius: _glowReach);
    Paint light(Color color, double alpha) => Paint()
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: alpha * amount),
          color.withValues(alpha: 0),
        ],
        stops: _glowStops,
      ).createShader(bounds);
    final pale = Color.lerp(const Color(0xFFFFFFFF), color, _glowTint)!;
    canvas
      ..save()
      ..translate(_glowCentre.dx, _glowCentre.dy)
      ..scale(0.7 + 0.3 * amount)
      ..rotate(_glowTurn * progress)
      ..drawOval(bounds, light(pale, _glowAlpha))
      ..drawPath(_rays, light(color, 1))
      ..restore();
  }

  // The body is round, so what is on it moves sideways and narrows.
  void _slideRound(Canvas canvas) {
    final x = rig.face.dx;
    canvas
      ..clipPath(bodyOutline)
      ..translate(x + pose.slide * body.halfWidth, 0)
      ..scale(across, 1)
      ..translate(-x, 0);
  }

  // Two passes split at the hip line; hard clip edges share no pixel.
  void _paintWiggle(Canvas canvas) {
    const reach = designSize * 2;
    canvas
      ..save()
      ..clipRect(
        Rect.fromLTRB(-reach, _hipLine, reach, reach),
        doAntiAlias: false,
      )
      ..transform(hipTransform.storage);
    paintBody(canvas);
    canvas
      ..restore()
      ..save()
      ..clipRect(
        Rect.fromLTRB(-reach, -reach, reach, _hipLine),
        doAntiAlias: false,
      );
    paintBody(canvas);
    canvas.restore();
  }

  void _paintBack(Canvas canvas) {
    final paint = line(back.color, back.width);
    final unit = body.halfWidth;
    for (final (x, y, length) in back.marks) {
      final middle = rig.face + Offset(x, y) * unit;
      final reach = Offset(0, length * unit / 2);
      canvas.drawLine(middle - reach, middle + reach, paint);
    }
  }

  void _paintFace(Canvas canvas) {
    final turn = pose.gaze * _gazeTurn;
    canvas.translate(rig.face.dx + turn.dx, rig.face.dy + turn.dy);
    final blushShare = [pose.smile, pose.wink, _restBlush].reduce(math.max);
    // A smile pushes the cheeks up.
    final warm = [pose.smile, pose.wink, pose.glad].reduce(math.max);
    final cheekY = 5.5 - warm * 0.8;
    for (final side in const [-1.0, 1.0]) {
      final cheek = Offset(side * (rig.eyeGap / 2 + 1.5), cheekY);
      final own = blushOn(side);
      final red = blushShare + _extraBlush * (own ?? 0);
      final hatch = [pose.smile, pose.wink, own ?? pose.glad].reduce(math.max);
      canvas.drawOval(
        oval(cheek, 6.5, 4),
        fill(_blush.withValues(alpha: _blush.a * red)),
      );
      if (hatch == 0) continue;
      // The hatch shows with a smile or a wink only, never at rest.
      final stroke = detail(
        _blushLine.withValues(alpha: _blushLine.a * hatch),
        0.55,
      );
      for (final dx in const [-1.5, 0.0, 1.5]) {
        canvas.drawLine(
          cheek + Offset(dx + 0.5, -1.1),
          cheek + Offset(dx - 0.5, 1.1),
          stroke,
        );
      }
    }
    final faceScale = rig.eyeSize / FacePainter.eyeWidth;
    final faceShare = rig.faceSize / rig.eyeSize;
    canvas.scale(faceScale);
    // A young face stays plain; lashes come with the grown stages.
    FacePainter(facePalette, lash: stage >= 3).paint(
      canvas,
      pose,
      eyeGap: rig.eyeGap / faceScale,
      mouthDrop: _mouthDrop * faceShare,
      mouthScale: _mouthScale * faceShare,
      lineScale: faceShare,
    );
  }

  @override
  bool shouldRepaint(DrawnMascotPainter oldDelegate) =>
      oldDelegate.stage != stage ||
      !identical(oldDelegate.pose, pose) ||
      oldDelegate.grounded != grounded;
}
