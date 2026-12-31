import 'dart:math' as math;
import 'dart:ui';

import 'package:seed_app/features/garden/presentation/drawn/plants/plant_brush.dart';

const Color _sleep = Color(0xFFF7F3E6);

const double dormantHeight = 17;
const double dormantReach = 17;
const double _breathPeriod = 4;

/// Any plant asleep: a bump of soil with the tip of a sprout.
void paintDormant(PlantBrush brush, Color bump, Color lit) {
  PlantBrush(brush.canvas, wither: driestWither, light: brush.light)
    ..leaf(const Offset(0, -6), -0.5, 9, 6, leafLit)
    ..leaf(const Offset(0, -6), 0.45, 10, 6);
  brush
    ..inked(
      Path()
        ..moveTo(-16, 3)
        ..cubicTo(-14, -11, 14, -11, 16, 3)
        ..quadraticBezierTo(0, 8, -16, 3)
        ..close(),
      bump,
    )
    ..oval(const Offset(-5, -3.5), 9, 3.4, lit);
}

final Path _z = Path()
  ..moveTo(-3, -3.4)
  ..lineTo(3, -3.4)
  ..lineTo(-3, 3.4)
  ..lineTo(3, 3.4);

/// The sleeping breath beside the sprout.
void paintSnooze(PlantBrush brush, double time) {
  for (final (at, scale, late) in const [
    (Offset(13, -12), 0.75, 0.0),
    (Offset(20, -20), 1.0, 0.25),
  ]) {
    final bob = math.sin((time / _breathPeriod - late) * 2 * math.pi);
    brush.at(
      at - Offset(0, 1.5 * bob),
      scale: scale,
      () => brush.inkedStroke(_z, _sleep, 1.6),
    );
  }
}
