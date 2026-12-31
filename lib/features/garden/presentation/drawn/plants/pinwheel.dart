import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/animation.dart';

import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/plant_brush.dart';

const Color _arrow = Color(0xFF2FBF71);
const Color _arrowLit = Color(0xFF8BE8AE);
const Color _bud = Color(0xFF63D092);

const Offset _head = Offset(0, -58);
const double _third = 2 * math.pi / 3;
const double _turnPeriod = 3.5;
const double _turnSeconds = 1.1;

/// Its petals are the three arrows of the recycling loop.
class Pinwheel extends PlantArt {
  const Pinwheel();

  @override
  List<double> get heights => const [19, 38, 60, 82];

  @override
  List<double> get reaches => const [13, 19, 19, 24];

  static final Path _petal = _arrowPath();
  static final Path _shine = Path()
    ..addArc(Rect.fromCircle(center: Offset.zero, radius: 15.8), -1.2, 0.7);

  static Path _arrowPath() {
    Offset polar(double radius, double angle) =>
        Offset(math.cos(angle), math.sin(angle)) * radius;
    final (from, neck, tip) = const (-1.55, -0.34, 0.5);
    final (inner, outer) = const (9.5, 18.5);
    final notch = polar(14, from + 0.3);
    final wingOut = polar(outer + 5.5, neck);
    final wingIn = polar(inner - 5.0, neck);
    final point = polar(14.5, tip);
    final start = polar(outer, from);
    return Path()
      ..moveTo(start.dx, start.dy)
      ..arcTo(
        Rect.fromCircle(center: Offset.zero, radius: outer),
        from,
        neck - from,
        false,
      )
      ..lineTo(wingOut.dx, wingOut.dy)
      ..lineTo(point.dx, point.dy)
      ..lineTo(wingIn.dx, wingIn.dy)
      ..arcTo(
        Rect.fromCircle(center: Offset.zero, radius: inner),
        neck,
        from - neck,
        false,
      )
      ..lineTo(notch.dx, notch.dy)
      ..close();
  }

  @override
  void paint(PlantBrush brush, int stage) {
    final height = const [8.0, 24.0, 44.0, 58.0][stage - 1];
    final top = Offset(0, -height);
    brush.stem(top, const [2.0, 2.6, 3.2, 4.0][stage - 1]);
    if (stage == 1) {
      _paintWhorl(brush, top, 11);
      return;
    }
    for (final (share, side) in [(0.2, 1.0), if (stage > 2) (0.42, -1.0)]) {
      brush.leaf(Offset(1, -height * share), side * 1.0, 19, 8);
    }
    if (stage == 2) _paintWhorl(brush, top, 15);
    if (stage == 3) {
      brush
        ..inked(leafPath(top + const Offset(0, 3), 0, 20, 13), _bud)
        ..stroke(
          Path()
            ..moveTo(-4, -45)
            ..quadraticBezierTo(6, -49, 3, -57)
            ..moveTo(1, -42)
            ..quadraticBezierTo(8, -46, 6, -51),
          _arrow,
          2,
        );
      for (final angle in const [-0.9, 0.9]) {
        brush.inked(leafPath(top + const Offset(0, 3), angle, 9, 5), leafLit);
      }
    }
  }

  /// Three leaves that lean one way, as the petals will.
  void _paintWhorl(PlantBrush brush, Offset top, double length) {
    for (final angle in const [-1.25, 1.55, 0.2]) {
      final tip = along(top, angle, length);
      final belly = along(top, angle - 0.75, length * 0.85);
      final back = along(top, angle + 0.25, length * 0.5);
      brush.inked(
        Path()
          ..moveTo(top.dx, top.dy)
          ..quadraticBezierTo(belly.dx, belly.dy, tip.dx, tip.dy)
          ..quadraticBezierTo(back.dx, back.dy, top.dx, top.dy)
          ..close(),
        _bud,
      );
    }
  }

  @override
  void paintFront(PlantBrush brush, PlantMoment moment) {
    final turn = brush.fresh
        ? recurring(moment.time, _turnPeriod, _turnSeconds) ?? 0
        : 0.0;
    brush.at(_head, angle: _third * Curves.easeInOutBack.transform(turn), () {
      for (var i = 0; i < 3; i++) {
        brush.at(Offset.zero, angle: i * _third, () {
          brush
            ..inked(_petal, _arrow)
            ..stroke(_shine, _arrowLit, 2.2);
        });
      }
      brush.inkedOval(Offset.zero, 9, 9, pollenYellow);
    });
  }
}
