import 'dart:math' as math;

import 'package:flutter/rendering.dart';

/// Line weight of plants and tools in design units, as on the mascots.
const double gardenOutlineWidth = 1.5;
const Color plantOutline = Color(0xFF2E3A1C);
const Color toolOutline = Color(0xFF23404A);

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
}

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// The point at [distance] from [from], with [angle] 0 up and + to the right.
Offset along(Offset from, double angle, double distance) =>
    from + Offset(math.sin(angle), -math.cos(angle)) * distance;
