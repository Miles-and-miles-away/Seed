import 'dart:math' as math;
import 'dart:ui' show PointMode;

import 'package:flutter/animation.dart';
import 'package:flutter/rendering.dart';

import 'package:seed_app/features/garden/presentation/drawn/garden_hut.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/garden_animator.dart';

const Color _cloud = Color(0xFFF2F8FC);
const Color _cloudShade = Color(0xFFCFE2EE);
const Color _blush = Color(0xFFFFC2CF);
const Color _drop = Color(0xFF4FB2EA);
const Color _splash = Color(0xFFBCE6FA);
const List<Color> _bands = [
  Color(0xFFFF7D7D),
  Color(0xFFFFB45C),
  Color(0xFFFFE36E),
  Color(0xFF85D681),
  Color(0xFF74BDF2),
  Color(0xFFB596EE),
];

/// Each cloud's share of the garden's width from the middle, and its size.
const List<(double, double)> _clouds = [
  (-0.42, 0.7),
  (0.42, 0.75),
  (-0.21, 0.95),
  (0.22, 0.85),
  (0, 1.1),
];
const double _cloudHalf = 24;
const double _cloudFoot = 12;
const int _dropCount = 150;
const double _falls = 8;
const double _minUnit = 0.7;
const double _landing = 0.8;
const double _rainFrom = 0.16;
const double _rainUntil = 0.62;
const double _cloudIn = 0.18;
const double _cloudOut = 0.74;
const double _rainbowFrom = 0.6;

double _share(double t, double from, double to) =>
    ((t - from) / (to - from)).clamp(0.0, 1.0);

/// The rainbow after the rain. It goes between the sky and the ground.
class RainbowPainter extends CustomPainter {
  RainbowPainter({required this.view, required this.animator})
    : super(repaint: animator);

  final GardenView view;
  final GardenAnimator animator;

  @override
  void paint(Canvas canvas, Size size) {
    final raining = animator.raining;
    if (raining != null) _paintRainbow(canvas, view, raining);
  }

  @override
  bool shouldRepaint(RainbowPainter oldDelegate) =>
      oldDelegate.view != view || oldDelegate.animator != animator;
}

void _paintRainbow(Canvas canvas, GardenView view, double t) {
  final shown = _share(t, _rainbowFrom, 0.76) * (1 - _share(t, 0.9, 1));
  if (shown == 0) return;
  final ground = view.groundBounds;
  final radius = ground.width * 0.4;
  final band = radius * 0.05;
  final centre = Offset(ground.center.dx, ground.top + radius * 0.62);
  final sweep = math.pi * Curves.easeOut.transform(shown);
  for (final (index, color) in _bands.indexed) {
    canvas.drawArc(
      Rect.fromCircle(center: centre, radius: radius - index * band),
      math.pi,
      sweep,
      false,
      Paint()
        ..color = color.withValues(alpha: 0.65 * shown)
        ..style = PaintingStyle.stroke
        ..strokeWidth = band * 1.1,
    );
  }
}

/// Happy clouds over [area] that rain on the whole garden. [t] runs 0..1.
/// No drop lands in [dry], where the mascot stands.
void paintRain(Canvas canvas, GardenView view, Rect area, Rect dry, double t) {
  final ground = view.groundBounds.intersect(area);
  if (ground.isEmpty) return;
  final hutTop = shopHutRect(view).top;
  final most = math.min(ground.width * 0.055, area.height * 0.06);
  // Smaller clouds leave the sign of the hut in view.
  final radius = math.min(most, math.max((hutTop - area.top) / 2.6, most / 2));
  final sky = Offset(
    ground.center.dx,
    math.max(
      math.min(ground.top - radius * 3, hutTop - radius * 1.6),
      area.top + radius * 1.1,
    ),
  );
  _paintDrops(
    canvas,
    view,
    [
      for (final (away, size) in _clouds)
        (
          foot:
              sky +
              Offset(away * ground.width, _cloudFoot * size * radius / 10),
          half: _cloudHalf * size * radius / 10,
        ),
    ],
    dry,
    t,
  );
  final arrive = 1 - Curves.easeOut.transform(_share(t, 0, _cloudIn));
  final leave = Curves.easeIn.transform(_share(t, _cloudOut, 1));
  final drift = (leave - arrive) * (area.width / 2 + radius * 9);
  for (final (index, (away, size)) in _clouds.indexed) {
    canvas
      ..save()
      ..translate(
        sky.dx + drift + away * ground.width,
        sky.dy + radius * 0.12 * math.sin(t * 6 * math.pi + index * 2),
      )
      ..scale(radius / 10 * size);
    _paintCloud(canvas, smiles: away == 0);
    canvas.restore();
  }
}

final Path _cloudShape = Path()
  ..addOval(Rect.fromCircle(center: Offset.zero, radius: 13))
  ..addOval(Rect.fromCircle(center: const Offset(14, 3), radius: 9))
  ..addOval(Rect.fromCircle(center: const Offset(-14, 2), radius: 10))
  ..addRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTRB(-28, 1, 27, 13),
      const Radius.circular(6),
    ),
  );
final Path _smile = Path()
  ..moveTo(-2.4, 4)
  ..quadraticBezierTo(0, 7, 2.4, 4);

void _paintCloud(Canvas canvas, {required bool smiles}) {
  canvas
    ..stroke(_cloudShape, toolOutline, gardenOutlineWidth * 1.6)
    ..drawPath(_cloudShape, Paint()..color = _cloud)
    ..oval(const Offset(0, 10.6), 48, 2.4, _cloudShade);
  if (!smiles) return;
  canvas
    ..oval(const Offset(-6, 2.6), 2.2, 2.8, toolOutline)
    ..oval(const Offset(6, 2.6), 2.2, 2.8, toolOutline)
    ..oval(const Offset(-9.4, 5.6), 3.4, 2, _blush)
    ..oval(const Offset(9.4, 5.6), 3.4, 2, _blush)
    ..stroke(_smile, toolOutline, 1.2);
}

void _paintDrops(
  Canvas canvas,
  GardenView view,
  List<({Offset foot, double half})> clouds,
  Rect dry,
  double t,
) {
  final world = view.world;
  final unit = math.max(view.designScale, _minUnit);
  final length = 13 * unit;
  final streaks = <Offset>[];
  final rings = Path();
  for (var i = 0; i < _dropCount; i++) {
    final fall = (t * _falls + i * 0.618) % 1;
    final began = t - fall / _falls;
    if (began < _rainFrom || began > _rainUntil) continue;
    final tiles = i.isEven ? world.paths : world.beds;
    final tile =
        tiles[(i * 31 + (t * _falls + i * 0.618).floor() * 7) % tiles.length];
    final land = view.project(
      Offset(tile.x + (i % 5 - 2) * 0.14, tile.y + (i % 3 - 1) * 0.2),
    );
    if (dry.contains(land)) continue;
    if (fall < _landing) {
      final share = fall / _landing;
      final cloud = clouds.reduce(
        (a, b) =>
            (a.foot.dx - land.dx).abs() < (b.foot.dx - land.dx).abs() ? a : b,
      );
      final aside = (land.dx - cloud.foot.dx).clamp(-cloud.half, cloud.half);
      final way = land - cloud.foot - Offset(aside, 0);
      final fallen = share * share;
      final tail = math.max(0, fallen - length / way.distance);
      streaks
        ..add(land - way * (1 - fallen))
        ..add(land - way * (1 - tail.toDouble()));
    } else {
      final spread = (fall - _landing) / (1 - _landing);
      rings.addOval(
        Rect.fromCenter(
          center: land,
          width: 20 * unit * spread,
          height: 10 * unit * spread,
        ),
      );
      for (final side in const [-1, 1]) {
        streaks
          ..add(land + Offset(side * 7 * spread, -8 * spread) * unit)
          ..add(land + Offset(side * 9 * spread, -10 * spread) * unit);
      }
    }
  }
  canvas
    ..drawPoints(
      PointMode.lines,
      streaks,
      Paint()
        ..color = _drop
        ..strokeWidth = 3.2 * unit
        ..strokeCap = StrokeCap.round,
    )
    ..stroke(rings, _splash, 1.5 * unit);
}
