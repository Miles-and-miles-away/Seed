import 'dart:math' as math;
import 'dart:ui';

import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/plant_brush.dart';

const Color _petal = Color(0xFFFFD42E);
const Color _petalLit = Color(0xFFFFF08F);
const Color _petalDeep = Color(0xFFF2A81D);
const Color _down = Color(0xFFF9FCFF);
const Color _spoke = Color(0xFF9FB3BE);
const Color _hub = Color(0xFF7C7A45);
const Color _ball = Color(0xA6E6F0F5);

const Offset _clock = Offset(0, -56);

/// How many seeds, how long their stalks are and the size of their tufts.
const List<(int, double, double)> _rings = [(11, 11, 0.65), (20, 17, 1)];

/// The seeds between these angles have flown.
const double _gapFrom = 0.45;
const double _gapTo = 1.45;
const double _flightPeriod = 9;
const double _flightSeconds = 4.6;

/// A wheel with spokes, whose seeds travel without fuel.
class Dandelion extends PlantArt {
  const Dandelion();

  @override
  List<double> get heights => const [13, 24, 58, 79];

  @override
  List<double> get reaches => const [14, 23, 23, 25];

  @override
  void paint(PlantBrush brush, int stage) {
    if (stage > 2) {
      final top = stage == 3 ? const Offset(0, -43) : _clock;
      brush.stem(top, stage == 3 ? 3 : 3.4);
      stage == 3 ? _paintFlower(brush, top) : _paintClock(brush);
    }
    final leaves = stage == 1 ? 3 : 5;
    // The middle leaf stands behind the bud and gives way to the stem.
    for (var i = 0; i < leaves; i++) {
      final spread = i / (leaves - 1) * 2 - 1;
      if (spread == 0 && stage > 2) continue;
      _paintLeaf(
        brush,
        spread * (stage == 1 ? 1.05 : 1.3),
        (stage == 1 ? 14 : 23) * (1 - (spread == 0 ? 0.1 : 0)),
        i.isEven ? leafGreen : leafLit,
      );
    }
    if (stage == 2) {
      const bud = Offset(0, -15);
      brush
        ..inked(leafPath(bud, -0.25, 9, 5), _petal)
        ..inked(leafPath(bud, 0.25, 9, 5), _petal)
        ..inkedOval(bud, 11, 9, leafLit);
    }
  }

  /// The toothed leaf that gives the lion its name.
  void _paintLeaf(PlantBrush brush, double angle, double length, Color color) {
    Offset at(double share, double width) => along(
      along(Offset.zero, angle, length * share),
      angle + math.pi / 2,
      width * length / 23,
    );
    const half = [
      (0.3, 4.6),
      (0.36, 2.0),
      (0.58, 5.4),
      (0.62, 2.4),
      (0.82, 4.4),
    ];
    brush
      ..inked(
        Path()..addPolygon([
          Offset.zero,
          for (final (share, width) in half) at(share, width),
          at(1, 0),
          for (final (share, width) in half.reversed) at(share, -width),
        ], true),
        color,
      )
      ..stroke(line(Offset.zero, at(0.75, 0)), leafDeep, 1);
  }

  void _paintFlower(PlantBrush brush, Offset top) {
    for (final angle in const [-2.3, 2.3]) {
      brush.inked(leafPath(top, angle, 13, 5), leafLit);
    }
    for (final (count, reach, color) in const [
      (15, 15.0, _petalDeep),
      (12, 11.5, _petal),
    ]) {
      final ring = Path();
      for (var i = 0; i < count; i++) {
        final angle = (i + 0.5) * 2 * math.pi / count;
        ring.addPath(leafPath(top, angle, reach, 5), Offset.zero);
      }
      brush.inkedCluster(ring, color);
    }
    brush.oval(top - const Offset(1, 1), 9, 8, _petalLit);
  }

  void _paintClock(PlantBrush brush) {
    brush.oval(_clock, 42, 42, _ball);
    for (final (count, reach, scale) in _rings) {
      for (var i = 0; i < count; i++) {
        final angle = i * 2 * math.pi / count + 0.17;
        final gone = angle > _gapFrom && angle < _gapTo;
        final seat = along(_clock, angle, 5);
        if (gone) {
          brush.oval(seat, 2, 2, _spoke);
          continue;
        }
        brush
          ..stroke(line(_clock, along(_clock, angle, reach)), _spoke, 0.9)
          ..at(
            along(_clock, angle, reach),
            () => _paintTuft(brush),
            angle: angle,
            scale: scale,
          );
      }
    }
    brush.inkedOval(_clock, 7, 7, _hub);
  }

  /// Three hairs that spread from the end of a stalk.
  void _paintTuft(PlantBrush brush) => brush
    ..stroke(_hairs, _spoke, 2.1)
    ..stroke(_hairs, _down, 1);

  static final Path _hairs = Path()
    ..addPath(line(Offset.zero, along(Offset.zero, -0.85, 6)), Offset.zero)
    ..addPath(line(Offset.zero, along(Offset.zero, 0, 7)), Offset.zero)
    ..addPath(line(Offset.zero, along(Offset.zero, 0.85, 6)), Offset.zero);
  static final Path _stalk = line(Offset.zero, const Offset(0, 8));

  @override
  void paintFront(PlantBrush brush, PlantMoment moment) {
    if (!brush.fresh) return;
    for (final (delay, from) in const [(0, 0.6), (1.7, 1.3), (3.4, 0.95)]) {
      final t = recurring(moment.time + delay, _flightPeriod, _flightSeconds);
      if (t == null) continue;
      final start = along(_clock, from, 19);
      final size = math.min(1, math.min(t, 1 - t) * 6).toDouble();
      brush.at(
        start +
            Offset(42 * t * t + 6 * t, -16 * t + 4 * math.sin(t * 3 * math.pi)),
        angle: 0.5 + 0.3 * math.sin(t * 3 * math.pi),
        scale: size * 1.25,
        () {
          brush
            ..stroke(_stalk, _hub, 1.4)
            ..oval(const Offset(0, 8), 2.4, 3.4, _hub);
          _paintTuft(brush);
        },
      );
    }
  }
}
