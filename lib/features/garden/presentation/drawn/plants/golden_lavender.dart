import 'dart:math' as math;
import 'dart:ui';

import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/plant_brush.dart';

const Color _sage = Color(0xFF8FA98A);
const Color _sageLit = Color(0xFFB3C7A6);
const Color _gold = Color(0xFFF6B91C);
const Color _goldLit = Color(0xFFFFEE9C);
const Color _goldWarm = Color(0xFFFFCB3D);
const Color _lilac = Color(0xFFC3A4F5);
const Color _bud = Color(0xFFB9BE78);
final Shader _haloLight = glowLight(const Color(0xFFFFE27A));
const Color _glint = Color(0xFFFFFDEB);

const int _fullStems = 5;

/// Height and width of each row of florets, from the lowest.
const List<(double, double)> _whorls = [
  (2, 4.6),
  (-6, 5.4),
  (-11.6, 5),
  (-16.8, 4),
  (-21.6, 2.4),
];
const double _glintPeriod = 4.9;

class GoldenLavender extends PlantArt {
  const GoldenLavender();

  @override
  List<double> get heights => const [13, 20, 48, 75];

  @override
  List<double> get reaches => const [14, 20, 22, 38];

  static double _angleOf(int stem) => stem * 0.25;

  /// The foot of the spike on [stem], counted from the middle.
  static Offset _tipOf(int stem, {required bool full}) => along(
    Offset(stem * 1.2, -4),
    _angleOf(stem),
    (full ? 43 : 32) - stem.abs() * 3,
  );

  @override
  void paint(PlantBrush brush, int stage) {
    final full = stage == 4;
    if (stage > 2) {
      final stems = full ? _fullStems : 5;
      // The outer stems first, so that the middle one stands in front.
      final order = [for (var i = 0; i < stems; i++) i - stems ~/ 2]
        ..sort((a, b) => b.abs().compareTo(a.abs()));
      for (final i in order) {
        final tip = _tipOf(i, full: full);
        brush
          ..inkedStroke(line(Offset(i * 1.2, -4), tip), _sage, 1.2)
          ..at(
            tip,
            () => full ? _paintSpike(brush) : _paintBuds(brush),
            angle: _angleOf(i),
          );
      }
    }
    final leaves = const [5, 7, 7, 7][stage - 1];
    for (var i = 0; i < leaves; i++) {
      final spread = i / (leaves - 1) * 2 - 1;
      brush.leaf(
        Offset(spread * 3, 0),
        spread * 1.05,
        const [12.0, 19.0, 22.0, 24.0][stage - 1] * (1 - spread.abs() * 0.15),
        stage == 1 ? 3 : 4.2,
        i.isEven ? _sage : _sageLit,
        i.isEven ? _sageLit : _sage,
      );
    }
  }

  void _paintBuds(PlantBrush brush) {
    for (var row = 0; row < 3; row++) {
      brush.inkedOval(Offset(0, -4.0 * row), 5.0 - row, 5, _bud);
    }
  }

  /// Whorls of round florets with the bare stem between them.
  void _paintSpike(PlantBrush brush) {
    brush.inkedStroke(line(Offset.zero, const Offset(0, -22)), _sage, 0.6);
    for (final (row, (height, width)) in _whorls.indexed) {
      Offset at(double side) =>
          Offset(side * width / 2, height + side.abs() * 0.9);
      final florets = Path();
      for (final side in const [-1.0, 0.0, 1.0]) {
        florets.addOval(
          Rect.fromCenter(center: at(side), width: 3.4, height: 4.4),
        );
      }
      brush
        ..stroke(florets, plantOutline, 1.8)
        ..fill(florets, row.isEven ? _gold : _goldWarm);
      for (final side in const [-1.0, 0.0, 1.0]) {
        brush.oval(at(side) - const Offset(0.4, 0.8), 1.3, 1.7, _goldLit);
      }
    }
    brush
      ..oval(const Offset(0, -25.8), 4.6, 6, plantOutline)
      ..oval(const Offset(0, -26), 2.8, 4.2, _lilac);
  }

  @override
  void paintBehind(PlantBrush brush, PlantMoment moment) {
    if (!brush.fresh) return;
    brush.canvas.glow(
      const Offset(0, -46),
      moment.dark ? const Size(100, 84) : const Size(84, 72),
      _haloLight,
      moment.dark ? 0.6 : 0.8,
    );
  }

  @override
  void paintFront(PlantBrush brush, PlantMoment moment) {
    if (!brush.fresh) return;
    final way = (moment.time / _glintPeriod + 0.7) % 1 * _fullStems;
    final stem = way.floor() - _fullStems ~/ 2;
    final size = 8.5 * math.sin(math.pi * (way % 1));
    final centre = along(_tipOf(stem, full: true), _angleOf(stem), 14);
    final glint = starPath(centre, size);
    brush.canvas
      ..stroke(glint, plantOutline, 2)
      ..drawPath(glint, Paint()..color = _glint);
  }
}
