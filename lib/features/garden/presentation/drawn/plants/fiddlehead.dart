import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/animation.dart';

import 'package:seed_app/features/garden/presentation/drawn/plants/plant_brush.dart';

const Color _frond = Color(0xFF7CC04A);
const Color _frondLit = Color(0xFFBCE58A);
const Color _page = Color(0xFFD6F0A8);
const Color _pinna = Color(0xFF4F9A3C);
const Color _cover = Color(0xFF3E7D37);

const Offset _spine = Offset(0, -32);
const double _pageHeight = 27;
const double _turnPeriod = 3.6;
const double _turnSeconds = 1.2;

/// A fern that unrolls and opens like a book.
class Fiddlehead extends PlantArt {
  const Fiddlehead();

  @override
  List<double> get heights => const [20, 36, 54, 66];

  @override
  List<double> get reaches => const [13, 30, 34, 34];

  @override
  void paint(PlantBrush brush, int stage) {
    for (final (foot, top, radius, side) in switch (stage) {
      1 => const [(0.0, Offset(-2, -11), 7.0, 1.0)],
      2 => const [
        (-3.0, Offset(-15, -18), 7.0, -1.0),
        (3.0, Offset(13, -14), 6.5, 1.0),
        (0.0, Offset(-2, -26), 8.5, 1.0),
      ],
      3 => const [
        (-4.0, Offset(-17, -27), 8.0, -1.0),
        (4.0, Offset(17, -23), 7.5, 1.0),
        (0.0, Offset(-3, -42), 10.5, 1.0),
      ],
      _ => const [
        (-4.0, Offset(-20, -14), 7.0, -1.0),
        (4.0, Offset(20, -12), 6.5, 1.0),
      ],
    }) {
      _paintCrosier(brush, Offset(foot, 0), top, radius, side);
    }
    if (stage < 4) return;
    brush.stem(_spine, 3.4);
    for (final side in const [-1.0, 1.0]) {
      brush.canvas
        ..save()
        ..translate(_spine.dx, _spine.dy)
        ..scale(side, 1);
      brush
        ..inked(_pagePath.shift(const Offset(1, 3)), _cover)
        ..inked(_pagePath, _page);
      _paintPinnae(brush);
      brush.canvas.restore();
    }
    brush.inkedStroke(
      line(_spine, _spine - const Offset(0, _pageHeight - 1)),
      _pinna,
      2,
    );
  }

  /// The right page, from the foot of the spine at the origin.
  static final Path _pagePath = Path()
    ..moveTo(0, 0)
    ..quadraticBezierTo(13, -9, 27, -4)
    ..quadraticBezierTo(30, -8, 27, -11)
    ..quadraticBezierTo(30, -15, 27, -18)
    ..quadraticBezierTo(30, -22, 27, -25)
    ..quadraticBezierTo(30, -29, 26, -31)
    ..quadraticBezierTo(13, -36, 0, -_pageHeight)
    ..close();

  static final Path _pinnae = () {
    final rows = Path();
    for (var row = 0; row < 4; row++) {
      final base = Offset(2, -4.0 - row * 6.2);
      rows.addPath(leafPath(base, 1.33, 21, 3.6), Offset.zero);
    }
    return rows;
  }();

  /// The leaflets, in rows like the lines of a page.
  void _paintPinnae(PlantBrush brush) => brush.fill(_pinnae, _pinna);

  /// A young frond: a stalk that ends in a coil.
  void _paintCrosier(
    PlantBrush brush,
    Offset foot,
    Offset top,
    double radius,
    double side,
  ) {
    final width = radius * 0.4;
    final centre = top + Offset(side * radius, 0);
    final frond = Path()
      ..moveTo(foot.dx, foot.dy)
      ..quadraticBezierTo(top.dx, top.dy * 0.5, top.dx, top.dy);
    final (turns, steps) = const (1.55, 26);
    for (var i = 1; i <= steps; i++) {
      final share = i / steps;
      final angle = share * turns * 2 * math.pi;
      final reach = radius * (1 - share * 0.86);
      final at =
          centre + Offset(-side * math.cos(angle), -math.sin(angle)) * reach;
      frond.lineTo(at.dx, at.dy);
    }
    brush
      ..inkedStroke(frond, _frond, width)
      ..stroke(frond, _frondLit, width * 0.35);
  }

  @override
  void paintFront(PlantBrush brush, PlantMoment moment) {
    if (!brush.fresh) return;
    final t = recurring(moment.time, _turnPeriod, _turnSeconds);
    if (t == null) return;
    final swing = math.cos(math.pi * Curves.easeInOut.transform(t));
    brush.canvas
      ..save()
      ..translate(_spine.dx, _spine.dy - 4 * (1 - swing.abs()))
      ..scale(swing, 1);
    brush.inked(_pagePath, _page);
    _paintPinnae(brush);
    brush.canvas.restore();
  }
}
