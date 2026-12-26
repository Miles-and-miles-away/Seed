import 'package:flutter/rendering.dart';

import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';

const Color _picket = Color(0xFFFFF8EA);
const Color _rail = Color(0xFFEBDDC2);
const Color _picketLine = Color(0xFF9A8663);
const Color _driftwood = Color(0xFFCBB08A);
const Color _rope = Color(0xFFE9D3A2);
const Color _ropeLine = Color(0xFF8C7048);
const Color _log = Color(0xFF9A6B45);
const Color _nightLog = Color(0xFFC79570);
const Color _logCut = Color(0xFFD9AE7C);
const Color _logLine = Color(0xFF4E3521);

const double _height = 25;
const double _picketGap = 16;
const double _postGap = 40;

/// The fence of a biome, with [unit] pixels to a design unit.
void paintFence(
  Canvas canvas,
  Biome? biome, {
  required Offset from,
  required Offset to,
  required double unit,
  required bool dark,
}) {
  final gap = switch (biome) {
    Biome.coast || Biome.forest => _postGap,
    Biome.meadow || null => _picketGap,
  };
  final run = (to - from) / unit;
  final spans = (run.distance / gap).ceil();
  final feet = [for (var i = 0; i <= spans; i++) run * (i / spans)];
  canvas
    ..save()
    ..translate(from.dx, from.dy)
    ..scale(unit);
  switch (biome) {
    case Biome.coast:
      _paintRope(canvas, feet);
    case Biome.forest:
      _paintLogs(canvas, feet, dark ? _nightLog : _log);
    case Biome.meadow || null:
      _paintPickets(canvas, feet);
  }
  canvas.restore();
}

void _paintRails(
  Canvas canvas,
  List<Offset> feet,
  List<double> levels,
  Color color,
  Color outline,
  double width,
) {
  for (final level in levels) {
    final lift = Offset(0, -_height * level);
    final (from, to) = (feet.first + lift, feet.last + lift);
    canvas.inkedStroke(
      Path()
        ..moveTo(from.dx, from.dy)
        ..lineTo(to.dx, to.dy),
      color,
      width,
      outline,
    );
  }
}

void _paintPickets(Canvas canvas, List<Offset> feet) {
  const width = 7.0;
  _paintRails(canvas, feet, const [0.35, 0.72], _rail, _picketLine, 4);
  for (final foot in feet) {
    final picket = Path()
      ..moveTo(foot.dx - width / 2, foot.dy)
      ..relativeLineTo(0, -_height * 0.86)
      ..relativeLineTo(width / 2, -_height * 0.16)
      ..relativeLineTo(width / 2, _height * 0.16)
      ..relativeLineTo(0, _height * 0.86)
      ..close();
    canvas
      ..drawPath(picket, Paint()..color = _picket)
      ..stroke(picket, _picketLine, 1.2);
  }
}

void _paintPost(
  Canvas canvas,
  Offset foot,
  double width,
  double height,
  (Color, Color, Color) colors,
) {
  final (side, top, outline) = colors;
  final post = Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          foot.dx - width / 2,
          foot.dy - height,
          foot.dx + width / 2,
          foot.dy + 1,
        ),
        Radius.circular(width * 0.35),
      ),
    );
  canvas
    ..inked(post, side, outline)
    ..oval(foot - Offset(0, height - 2), width * 0.8, 2.6, top);
}

void _paintRope(Canvas canvas, List<Offset> feet) {
  final rope = Path();
  for (var i = 1; i < feet.length; i++) {
    final lift = const Offset(0, -_height * 0.72);
    final (from, to) = (feet[i - 1] + lift, feet[i] + lift);
    final dip = Offset.lerp(from, to, 0.5)! + const Offset(0, 11);
    rope
      ..moveTo(from.dx, from.dy)
      ..quadraticBezierTo(dip.dx, dip.dy, to.dx, to.dy);
  }
  for (final foot in feet) {
    _paintPost(canvas, foot, 7, _height * 0.95, const (
      _driftwood,
      _picket,
      _ropeLine,
    ));
  }
  canvas.inkedStroke(rope, _rope, 2.4, _ropeLine);
}

void _paintLogs(Canvas canvas, List<Offset> feet, Color log) {
  _paintRails(canvas, feet, const [0.36, 0.7], log, _logLine, 4);
  for (final foot in feet) {
    _paintPost(canvas, foot, 8.5, _height, (log, _logCut, _logLine));
  }
}
