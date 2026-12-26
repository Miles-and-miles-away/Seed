import 'dart:math' as math;
import 'dart:ui';

import 'package:seed_app/features/garden/presentation/drawn/plants/plant_brush.dart';

const Color _rind = Color(0xFFE9B863);
const Color _rindLit = Color(0xFFF9DFA0);
const Color _young = Color(0xFFBEDB7C);
const Color _youngLit = Color(0xFFDDEFAE);
const Color _cord = Color(0xFFD9483F);
const Color _cork = Color(0xFFB07A48);

const Offset _bottle = Offset(7, 1);
const Offset _corkSeat = Offset(7, -41);
const double _popPeriod = 3.8;
const double _popSeconds = 0.9;

/// A calabash, the bottle that people reuse.
class Gourd extends PlantArt {
  const Gourd();

  @override
  List<double> get heights => const [20, 27, 36, 50];

  @override
  List<double> get reaches => const [15, 31, 33, 31];

  /// A round belly, a waist and a neck, standing on the origin.
  static final Path _shape = Path()
    ..moveTo(0, 0)
    ..cubicTo(-19, 0, -18, -20, -7, -24)
    ..cubicTo(-12, -30, -9, -36, -4, -38)
    ..lineTo(-3.4, -42)
    ..lineTo(3.4, -42)
    ..lineTo(4, -38)
    ..cubicTo(9, -36, 12, -30, 7, -24)
    ..cubicTo(18, -20, 19, 0, 0, 0)
    ..close();
  static final Path _corkShape = Path()
    ..moveTo(-3.4, 1)
    ..lineTo(-4.4, -6)
    ..lineTo(4.4, -6)
    ..lineTo(3.4, 1)
    ..close();

  @override
  void paint(PlantBrush brush, int stage) {
    if (stage == 1) {
      const top = Offset(0, -5);
      const curl = Offset(0, -12);
      _paintTendril(brush, curl, -0.25);
      brush
        ..stem(curl, 1.1, leafLit)
        ..stem(top, 2.4)
        ..leaf(top, -1.15, 14, 13, leafLit)
        ..leaf(top, 1.15, 14, 13, leafLit);
      return;
    }
    brush.inkedStroke(
      Path()
        ..moveTo(0, 0)
        ..cubicTo(-4, -20, -22, -26, -22, -12)
        ..moveTo(0, 0)
        ..cubicTo(2, -16, 18, -24, 22, -10),
      stemGreen,
      2.2,
    );
    _paintLeaf(brush, const Offset(-3, -10), -0.35, stage == 2 ? 15 : 20);
    if (stage == 2) {
      _paintLeaf(brush, const Offset(-20, -10), -1, 11);
      _paintLeaf(brush, const Offset(18, -10), 1.1, 13);
      _paintTendril(brush, const Offset(8, -18), -0.3);
      return;
    }
    _paintLeaf(brush, const Offset(-14, -15), -1, 16);
    _paintLeaf(brush, const Offset(19, -13), 0.9, 15);
    _paintTendril(brush, const Offset(20, -14));
    if (stage == 3) {
      _paintGourd(brush, const Offset(5, 1), 0.55, _young, _youngLit);
      brush.blossom(const Offset(-9, -26), scale: 1.25);
      return;
    }
    _paintGourd(brush, const Offset(-15, 2), 0.52, _young, _youngLit);
    _paintGourd(brush, _bottle, 1, _rind, _rindLit);
    brush
      ..inkedStroke(
        Path()
          ..moveTo(0, -23)
          ..quadraticBezierTo(7, -20.5, 14, -23),
        _cord,
        2.6,
      )
      ..inkedStroke(
        Path()
          ..moveTo(10, -21)
          ..lineTo(9, -13)
          ..moveTo(10, -21)
          ..lineTo(14, -14.5),
        _cord,
        1.6,
      );
  }

  /// A round leaf with a notch at its stalk.
  void _paintLeaf(PlantBrush brush, Offset base, double angle, double size) =>
      brush.at(base, angle: angle, scale: size / 16, () {
        brush
          ..inked(
            Path()
              ..moveTo(0, 0)
              ..cubicTo(6, 5, 13, -2, 10, -9)
              ..quadraticBezierTo(7, -14, 0, -17)
              ..quadraticBezierTo(-7, -14, -10, -9)
              ..cubicTo(-13, -2, -6, 5, 0, 0)
              ..close(),
            leafGreen,
          )
          ..stroke(
            Path()
              ..moveTo(0, 0)
              ..lineTo(0, -11)
              ..moveTo(0, -3)
              ..lineTo(5, -7)
              ..moveTo(0, -3)
              ..lineTo(-5, -7),
            leafDeep,
            1,
          );
      });

  void _paintTendril(PlantBrush brush, Offset foot, [double angle = 0]) =>
      brush.at(
        foot,
        angle: angle,
        () => brush.inkedStroke(
          Path()
            ..cubicTo(4, -10, 12, -6, 8, -1)
            ..quadraticBezierTo(5, 1, 5, -3),
          leafLit,
          1.1,
        ),
      );

  void _paintGourd(
    PlantBrush brush,
    Offset foot,
    double scale,
    Color color,
    Color lit,
  ) => brush.at(foot, scale: scale, () {
    brush
      ..inked(_shape, color)
      ..at(
        const Offset(-6.5, -13.5),
        angle: 0.35,
        () => brush.oval(Offset.zero, 5, 10, lit),
      )
      ..oval(const Offset(-3.6, -31), 3.4, 5.4, lit);
  });

  @override
  void paintFront(PlantBrush brush, PlantMoment moment) {
    final t = brush.fresh
        ? recurring(moment.time, _popPeriod, _popSeconds) ?? 0
        : 0.0;
    final hop = math.sin(math.pi * t);
    brush.at(
      _corkSeat - Offset(0, 7 * hop),
      angle: 0.35 * math.sin(2 * math.pi * t),
      () => brush.inked(_corkShape, _cork),
    );
  }
}
