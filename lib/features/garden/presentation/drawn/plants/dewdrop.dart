import 'dart:math' as math;
import 'dart:ui';

import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/plant_brush.dart';

const Color _blade = Color(0xFF5FA98B);
const Color _bladeLit = Color(0xFF86C7A9);
const Color _drop = Color(0xFF3FA9EE);
const Color _dropLit = Color(0xFFCDEEFF);
const Color _petal = Color(0xFFF4FBFF);
const Color _ripple = Color(0xFFBFE8FA);

/// Where the bow of each stem begins, and where its flower hangs.
const List<(Offset, Offset)> _flowers = [
  (Offset(-14, -53), Offset(-27, -44)),
  (Offset(14, -47), Offset(27, -38)),
  (Offset(-5, -65), Offset(8, -60)),
];
const double _dropPeriod = 3.6;
const double _dropSeconds = 1.8;
const double _fallShare = 0.34;

/// A snowdrop that flowers in drops of water.
class Dewdrop extends PlantArt {
  const Dewdrop();

  @override
  List<double> get heights => const [17, 31, 57, 74];

  @override
  List<double> get reaches => const [13, 20, 32, 40];

  static final Path _dropPath = Path()
    ..moveTo(0, 0)
    ..cubicTo(1.6, 5, 6.6, 8, 6.6, 13)
    ..arcToPoint(const Offset(-6.6, 13), radius: const Radius.circular(6.6))
    ..cubicTo(-6.6, 8, -1.6, 5, 0, 0)
    ..close();

  @override
  void paint(PlantBrush brush, int stage) {
    if (stage > 2) {
      final share = stage == 4 ? 1.0 : 0.78;
      for (final (bow, hang) in _flowers) {
        final (top, tip) = (bow * share, hang * share);
        brush.inkedStroke(
          Path()
            ..moveTo(0, -2)
            ..quadraticBezierTo(top.dx * 0.4, top.dy * 0.7, top.dx, top.dy)
            ..arcToPoint(
              Offset(tip.dx, top.dy),
              radius: Radius.circular((tip.dx - top.dx).abs() / 2),
              clockwise: tip.dx > top.dx,
            )
            ..lineTo(tip.dx, tip.dy),
          stemGreen,
          1.8,
        );
        brush.at(
          tip,
          () => stage == 4 ? _paintFlower(brush) : _paintBud(brush),
        );
      }
    }
    for (final (angle, length) in switch (stage) {
      1 => const [(-0.55, 13.0), (0.55, 15.0)],
      2 => const [(-0.75, 22.0), (0.75, 23.0), (-0.2, 31.0), (0.3, 28.0)],
      _ => const [(-0.95, 23.0), (0.95, 23.0), (-0.42, 28.0), (0.42, 28.0)],
    }) {
      brush.leaf(
        Offset(angle * 3, 0),
        angle,
        length,
        stage == 1 ? 4 : 5,
        angle < 0 ? _blade : _bladeLit,
        angle < 0 ? _bladeLit : _blade,
      );
      if (stage < 3 && angle > 0) {
        final bead = along(Offset(angle * 3, 0), angle, length);
        brush
          ..inkedOval(bead, 6.5, 6.5, _drop)
          ..oval(bead - const Offset(1, 1.2), 2, 2, _dropLit);
      }
    }
  }

  void _paintBud(PlantBrush brush) => brush
    ..inked(leafPath(const Offset(0, -1), math.pi, 13, 7), _petal)
    ..inkedOval(Offset.zero, 6, 5, leafLit);

  void _paintFlower(PlantBrush brush) {
    for (final side in const [-1, 1]) {
      brush.inked(leafPath(Offset.zero, math.pi - side * 0.85, 15, 7), _petal);
    }
    _paintDrop(brush);
    brush.inkedOval(Offset.zero, 7, 6, leafLit);
  }

  void _paintDrop(PlantBrush brush) => brush
    ..inked(_dropPath, _drop)
    ..oval(const Offset(-2.4, 13), 2.6, 4.4, _dropLit);

  @override
  void paintFront(PlantBrush brush, PlantMoment moment) {
    if (!brush.fresh) return;
    final t = recurring(moment.time, _dropPeriod, _dropSeconds);
    if (t == null) return;
    final from = _flowers.first.$2 + const Offset(0, 6);
    final soil = Offset(from.dx, 3);
    if (t < _fallShare) {
      final fall = t / _fallShare;
      brush.at(
        Offset.lerp(from, soil - const Offset(0, 16), fall * fall)!,
        scale: 0.8,
        () => _paintDrop(brush),
      );
      return;
    }
    final spread = (t - _fallShare) / (1 - _fallShare);
    for (final late in const [0.0, 0.3]) {
      final ring = spread - late;
      if (ring <= 0) continue;
      brush.stroke(
        Path()..addOval(
          Rect.fromCenter(center: soil, width: 28 * ring, height: 11 * ring),
        ),
        _ripple.withValues(alpha: 1 - spread),
        1.6,
      );
    }
  }
}
