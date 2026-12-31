import 'dart:math' as math;
import 'dart:ui';

import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/plant_brush.dart';

const Color _berry = Color(0xFFE8433F);
const Color _unripe = Color(0xFFE4EDB4);
const Color _seed = Color(0xFFFFD98A);

const Offset _ripeningBerry = Offset(0, -13);
const double _ripePeriod = 9;

class Strawberry extends PlantArt {
  const Strawberry();

  @override
  List<double> get heights => const [16, 26, 38, 40];

  @override
  List<double> get reaches => const [14, 20, 30, 30];

  @override
  void paint(PlantBrush brush, int stage) {
    if (stage == 1) {
      _paintTrefoil(brush, 0, 7, 8);
      return;
    }
    if (stage == 2) {
      _paintTrefoil(brush, -0.95, 13, 9);
      _paintTrefoil(brush, 0.95, 13, 9);
      _paintTrefoil(brush, 0, 15, 10);
      return;
    }
    brush.inkedOval(const Offset(0, -12), 40, 26, leafDeep);
    for (final (angle, reach, size) in const [
      (-1.2, 17.0, 12.0),
      (1.2, 17.0, 12.0),
      (-0.62, 22.0, 12.0),
      (0.62, 22.0, 12.0),
      (0.0, 21.0, 13.0),
    ]) {
      _paintTrefoil(brush, angle, reach, size);
    }
    if (stage == 3) {
      brush
        ..blossom(const Offset(-14, -23))
        ..blossom(const Offset(15, -21))
        ..blossom(const Offset(1, -11));
      return;
    }
    brush.blossom(const Offset(13, -30));
    _paintBerry(brush, const Offset(-16, -16), 0.2, _berry);
    _paintBerry(brush, const Offset(16, -15), -0.2, _berry);
  }

  /// The middle berry grows, ripens and makes room for the next one.
  @override
  void paintFront(PlantBrush brush, PlantMoment moment) {
    final age = brush.fresh ? (moment.time / _ripePeriod + 0.7) % 1 : 0.7;
    final ripe = ((age - 0.2) / 0.4).clamp(0.0, 1.0);
    final size = math.min(1, math.min(age / 0.12, (1 - age) / 0.02));
    _paintBerry(
      brush,
      _ripeningBerry,
      0.05,
      Color.lerp(_unripe, _berry, ripe)!,
      size.toDouble(),
    );
  }

  void _paintTrefoil(
    PlantBrush brush,
    double angle,
    double reach,
    double size,
  ) {
    final heart = along(Offset.zero, angle, reach);
    brush.inkedStroke(line(Offset.zero, heart), stemGreen, 1.4);
    for (final turn in const [-1.35, 1.35, 0.0]) {
      brush.leaf(
        heart,
        angle + turn,
        size,
        size * 0.72,
        turn == 0 ? leafLit : leafGreen,
      );
    }
  }

  static final Path _shape = Path()
    ..moveTo(0, 13)
    ..cubicTo(-4, 11.5, -7.4, 5, -6, 1.6)
    ..cubicTo(-4.6, -1.4, 4.6, -1.4, 6, 1.6)
    ..cubicTo(7.4, 5, 4, 11.5, 0, 13)
    ..close();
  static final List<Path> _calyx = [
    for (final angle in const [-1.5, 1.5, 0.0])
      leafPath(const Offset(0, -0.5), angle, 5.5, 3),
  ];

  void _paintBerry(
    PlantBrush brush,
    Offset top,
    double tilt,
    Color color, [
    double scale = 1,
  ]) => brush.at(top, angle: tilt, scale: scale, () {
    brush.inked(_shape, color);
    for (final seed in const [
      Offset(-2.8, 4.2),
      Offset(2.8, 4.2),
      Offset(0, 6.8),
      Offset(-1.6, 9.2),
      Offset(2, 9),
    ]) {
      brush.oval(seed, 1.1, 1.6, _seed);
    }
    for (final leaf in _calyx) {
      brush.inked(leaf, leafLit);
    }
  });
}
