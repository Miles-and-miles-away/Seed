import 'dart:math' as math;
import 'dart:ui' as ui show Gradient;

import 'package:flutter/rendering.dart';

/// Line weight of plants and tools in design units, as on the mascots.
const double gardenOutlineWidth = 1.5;
const Color plantOutline = Color(0xFF2E3A1C);
const Color toolOutline = Color(0xFF23404A);
const Color waterColor = Color(0xFF58B9E8);
const Color waterLitColor = Color(0xFFC9EDFB);
const Color goldColor = Color(0xFFF6B91C);
const Color goldLitColor = Color(0xFFFFEE9C);
const Color goldGlintColor = Color(0xFFFFFDEB);

/// The light that sweeps a magic drop: clear at both ends.
const List<Color> rainbowGlintColors = [
  Color(0x00FF6B6B),
  Color(0x99FF6B6B),
  Color(0x99FFD93D),
  Color(0x996BCB77),
  Color(0x994D96FF),
  Color(0x99B983FF),
  Color(0x00B983FF),
];
const Color glowColor = Color(0xFFFFF6C9);

/// Flat fills with one thin dark outline, the look of the drawn mascots.
extension GardenInk on Canvas {
  void inked(Path path, Color color, [Color outline = plantOutline]) {
    drawPath(path, Paint()..color = color);
    drawPath(path, _stroke(outline, gardenOutlineWidth));
  }

  /// An open stroke with the outline around it.
  void inkedStroke(
    Path path,
    Color color,
    double width, [
    Color outline = plantOutline,
  ]) {
    drawPath(path, _stroke(outline, width + gardenOutlineWidth * 2));
    drawPath(path, _stroke(color, width));
  }

  void stroke(Path path, Color color, double width) =>
      drawPath(path, _stroke(color, width));

  void oval(Offset centre, double width, double height, Color color) =>
      drawOval(
        Rect.fromCenter(center: centre, width: width, height: height),
        Paint()..color = color,
      );

  /// Light that fades to nothing at the edge of [size].
  void glow(Offset centre, Size size, Shader light, double strength) {
    save();
    translate(centre.dx, centre.dy);
    scale(size.width / 2, size.height / 2);
    drawCircle(
      Offset.zero,
      1,
      Paint()
        ..shader = light
        ..color = plantOutline.withValues(alpha: strength),
    );
    restore();
  }
}

extension ShadedColor on Color {
  /// This colour in the light of the colour [light].
  Color shadedBy(Color light) => Color.from(
    alpha: a,
    red: r * light.r,
    green: g * light.g,
    blue: b * light.b,
  );
}

/// The light for [GardenInk.glow].
Shader glowLight(Color color) => ui.Gradient.radial(Offset.zero, 1, [
  color.withValues(alpha: 0.75),
  color.withValues(alpha: 0),
]);

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// The point at [distance] from [from], with [angle] 0 up and + to the right.
Offset along(Offset from, double angle, double distance) =>
    from + Offset(math.sin(angle), -math.cos(angle)) * distance;

/// A star with four points, [size] from its centre to each.
Path starPath(Offset centre, double size) {
  final (:dx, :dy) = (dx: centre.dx, dy: centre.dy);
  final star = Path()..moveTo(dx, dy - size);
  for (final (x, y) in const [(1, 0), (0, 1), (-1, 0), (0, -1)]) {
    star.quadraticBezierTo(dx, dy, dx + x * size, dy + y * size);
  }
  return star;
}
