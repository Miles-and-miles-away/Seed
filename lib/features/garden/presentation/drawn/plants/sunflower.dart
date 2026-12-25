import 'dart:math' as math;
import 'dart:ui';

import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/plant_brush.dart';

const Color _petalBack = Color(0xFFF5A623);
const Color _disc = Color(0xFF7B4A26);
const Color _discLit = Color(0xFF9C6638);

class Sunflower extends PlantArt {
  const Sunflower();

  @override
  List<double> get heights => const [18, 38, 60, 88];

  @override
  List<double> get reaches => const [14, 20, 22, 25];

  @override
  void paint(PlantBrush brush, int stage) {
    final height = const [7.0, 26.0, 46.0, 63.0][stage - 1];
    final top = Offset(0, -height);
    brush.stem(top, const [2.0, 2.6, 3.2, 4.6][stage - 1]);
    if (stage == 1) {
      brush
        ..leaf(top, -1.1, 12, 6, leafLit)
        ..leaf(top, 1.1, 12, 6, leafLit);
      return;
    }
    final spread = stage == 4 ? 1.25 : 1.0;
    for (final (share, side, length) in [
      (0.22, 1.0, 19.0),
      (0.34, -1.0, 19.0),
      if (stage > 2) (0.55, 1.0, 16.0),
      if (stage > 2) (0.66, -1.0, 15.0),
    ]) {
      brush.leaf(
        Offset(1, -height * share),
        side * 1.15,
        length * spread,
        9 * spread,
      );
    }
    if (stage == 2) {
      brush
        ..leaf(top, -0.75, 13, 7, leafLit)
        ..leaf(top, 0.75, 13, 7, leafLit)
        ..leaf(top, 0, 11, 5, leafLit);
      return;
    }
    if (stage == 3) {
      for (final angle in const [-0.5, 0.5, 0.0]) {
        brush.inked(leafPath(top, angle, 16, 6), pollenYellow);
      }
      for (final angle in const [-0.95, 0.95, -0.35, 0.35]) {
        brush.inked(leafPath(top, angle, 12, 6), leafLit);
      }
      return;
    }
    const petals = 13;
    for (final (reach, turn, color) in const [
      (24.5, 0.5, _petalBack),
      (23.0, 0.0, pollenYellow),
    ]) {
      for (var i = 0; i < petals; i++) {
        final angle = (i + turn) * 2 * math.pi / petals;
        brush.inked(leafPath(along(top, angle, 6), angle, reach - 6, 6), color);
      }
    }
    brush
      ..inkedOval(top, 21, 21, _disc)
      ..oval(top + const Offset(-1.8, -2), 10.5, 8.8, _discLit);
  }
}
