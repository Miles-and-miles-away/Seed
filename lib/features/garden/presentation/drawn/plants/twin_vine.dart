import 'dart:math' as math;
import 'dart:ui';

import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/plant_brush.dart';

const Color _lime = Color(0xFFA9D94F);
const Color _pine = Color(0xFF2F9A6B);
const Color _pineLit = Color(0xFF57BE8E);
const Color _heart = Color(0xFFFF8FB0);
const Color _heartLit = Color(0xFFFFC9D8);
const Color _rose = Color(0xFFFF9DBB);

const double _swing = 7.5;
const double _halfTwist = 15;
const double _beatPeriod = 2.4;

/// Two vines that hold each other up and join in a heart.
class TwinVine extends PlantArt {
  const TwinVine();

  @override
  List<double> get heights => const [18, 36, 57, 78];

  @override
  List<double> get reaches => const [14, 19, 24, 21];

  static final Path _leftHalf = Path()
    ..moveTo(0, 0)
    ..cubicTo(-24, -14, -19, -35, -6, -33)
    ..quadraticBezierTo(-1, -31, 0, -24);
  static final Path _rightHalf = Path()
    ..moveTo(0, 0)
    ..cubicTo(24, -14, 19, -35, 6, -33)
    ..quadraticBezierTo(1, -31, 0, -24);
  static final Path _inside = Path()
    ..addPath(_leftHalf, Offset.zero)
    ..addPath(_rightHalf, Offset.zero);

  static const List<double> _twists = [0, 1, 2.2, 3];

  @override
  void paint(PlantBrush brush, int stage) {
    final twists = _twists[stage - 1];
    final top = -twists * _halfTwist;
    if (stage > 1) {
      for (var i = 0; i < twists.ceil(); i++) {
        final side = i.isEven ? 1.0 : -1.0;
        final base = Offset(side * _swing, -(i + 0.5) * _halfTwist);
        if (base.dy < top) break;
        brush
          ..leaf(base, side * 1.1, 12, 7, _lime, leafGreen)
          ..leaf(-base.scale(1, -1), -side * 1.1, 12, 7, _pineLit, _pine);
      }
      _paintBraid(brush, twists);
    }
    if (stage < 4) {
      // The free tips curl apart until they find each other.
      final reach = const [12.0, 17.0, 20.0][stage - 1];
      final phase = math.sin(twists * math.pi) * _swing;
      for (final (side, color) in const [(-1.0, _pine), (1.0, _lime)]) {
        final from = Offset(side * phase.abs(), top);
        brush
          ..inkedStroke(
            Path()
              ..moveTo(from.dx, from.dy)
              ..cubicTo(
                side * reach * 0.8,
                top - reach * 0.4,
                side * reach * 0.9,
                top - reach,
                side * reach * 0.3,
                top - reach * 0.85,
              ),
            color,
            stage == 1 ? 2.2 : 3,
          )
          ..leaf(
            from + Offset(side * reach * 0.45, -reach * 0.35),
            side * 1.2,
            stage == 1 ? 9 : 11,
            6,
            side < 0 ? _pineLit : _lime,
            side < 0 ? _pine : leafGreen,
          );
      }
    }
    if (stage == 3) {
      brush
        ..blossom(const Offset(8, -10), petals: _rose, scale: 0.85)
        ..blossom(const Offset(-8, -24), scale: 0.85);
    }
    if (stage == 4) {
      brush
        ..blossom(const Offset(9, -8), petals: _rose)
        ..blossom(const Offset(-9, -23))
        ..blossom(const Offset(9, -38), petals: _rose);
    }
  }

  void _paintBraid(PlantBrush brush, double twists) {
    Path strand(double side, double from, double to) {
      final path = Path();
      const steps = 8;
      for (var i = 0; i <= steps; i++) {
        final t = from + (to - from) * i / steps;
        final x = side * _swing * math.sin(t * math.pi);
        i == 0
            ? path.moveTo(x, -t * _halfTwist)
            : path.lineTo(x, -t * _halfTwist);
      }
      return path;
    }

    // Each piece holds one crossing, and the vine on top alternates.
    for (var i = 0; i - 0.5 < twists; i++) {
      final from = i == 0 ? 0.0 : i - 0.5;
      final to = math.min(twists, i + 0.5);
      final pieces = [(1.0, _lime), (-1.0, _pine)];
      for (final (side, color) in i.isEven ? pieces : pieces.reversed) {
        final piece = strand(side, from, to);
        brush.canvas.drawPath(
          piece,
          Paint()
            ..color = plantOutline
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4 + gardenOutlineWidth * 2,
        );
        brush.stroke(piece, color, 4);
      }
    }
  }

  @override
  void paintFront(PlantBrush brush, PlantMoment moment) {
    final beat = brush.fresh
        ? math.pow(math.sin(moment.time / _beatPeriod * math.pi), 8)
        : 0;
    brush.at(Offset(0, -_twists.last * _halfTwist), scale: 1 + 0.1 * beat, () {
      brush
        ..fill(_inside, _heart)
        ..oval(const Offset(-7.5, -24), 6, 7, _heartLit)
        ..inkedStroke(_leftHalf, _pine, 3.4)
        ..inkedStroke(_rightHalf, _lime, 3.4);
    });
  }
}
