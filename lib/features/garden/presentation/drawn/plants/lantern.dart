import 'dart:math' as math;
import 'dart:ui';

import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/plant_brush.dart';

const Color _paper = Color(0xFFFF8A2B);
const Color _rib = Color(0xFFD9601A);
const Color _unripe = Color(0xFFB5D66B);
const Color _unripeRib = Color(0xFF86AE45);
final Shader _haloLight = glowLight(const Color(0xFFFFC04D));
const Color _core = Color(0xFFFFF3A8);

/// Where the stalk of each pod leaves the stem, and where its pod hangs.
const List<(Offset, Offset)> _pods = [
  (Offset(-12.6, -34), Offset(-23, -33)),
  (Offset(-2, -61), Offset(-1, -52)),
  (Offset(19, -62), Offset(22, -51)),
];
const double _podHeight = 21;
const double _haloSize = 42;
const double _nightHaloSize = 60;
const double _glowPeriod = 3.6;

/// Physalis: paper lanterns that light up.
class Lantern extends PlantArt {
  const Lantern();

  @override
  List<double> get heights => const [17, 36, 58, 68];

  @override
  List<double> get reaches => const [14, 19, 26, 35];

  static final Path _arch = Path()
    ..moveTo(0, 0)
    ..cubicTo(-22, -34, -12, -72, 19, -62);
  static final Path _pod = Path()
    ..moveTo(0, 0)
    ..cubicTo(8, 0, 12, 7, 9, 13)
    ..quadraticBezierTo(6, 17.5, 0, _podHeight)
    ..quadraticBezierTo(-6, 17.5, -9, 13)
    ..cubicTo(-12, 7, -8, 0, 0, 0)
    ..close();
  static final Path _ribs = Path()
    ..moveTo(-1.5, 1.5)
    ..quadraticBezierTo(-7, 10, -1, 18.5)
    ..moveTo(1.5, 1.5)
    ..quadraticBezierTo(7, 10, 1, 18.5);

  @override
  void paint(PlantBrush brush, int stage) {
    if (stage == 1) {
      _paintShoot(brush, const Offset(9, -15), 0.42);
      brush
        ..leaf(const Offset(-1, -4), -1.25, 13, 8)
        ..leaf(const Offset(-2, -11), -0.5, 11, 7, leafLit);
      return;
    }
    if (stage == 2) {
      _paintShoot(brush, const Offset(15, -29), 0.62);
      brush
        ..leaf(const Offset(-1, -4), 1.25, 16, 10)
        ..leaf(const Offset(-3, -10), -1.25, 18, 11)
        ..leaf(const Offset(-3, -22), -0.7, 15, 9, leafLit);
      return;
    }
    final full = stage == 4;
    brush.canvas
      ..save()
      ..scale(full ? 1 : 0.85);
    brush.inkedStroke(_arch, stemGreen, 3);
    for (final (from, top) in _pods) {
      brush.inkedStroke(line(from, top), stemGreen, 1.2);
    }
    brush
      ..leaf(const Offset(-4, -8), 1.15, 23, 14)
      ..leaf(const Offset(-6, -12), -1.35, 20, 12, leafLit)
      ..leaf(const Offset(-13, -40), 1.35, 17, 11, leafLit)
      ..leaf(const Offset(-12, -46), -0.75, 17, 11);
    for (final (_, top) in _pods) {
      brush.at(top, scale: full ? 1 : 0.62, () => _paintPod(brush, ripe: full));
    }
    if (!full) brush.blossom(const Offset(9, -66));
    brush.canvas.restore();
  }

  /// A young stem that bows under its first pod.
  void _paintShoot(PlantBrush brush, Offset tip, double pod) => brush
    ..inkedStroke(
      Path()..cubicTo(-6, tip.dy * 0.8, 0, tip.dy * 1.4, tip.dx, tip.dy),
      stemGreen,
      2,
    )
    ..at(tip, scale: pod, () => _paintPod(brush, ripe: false));

  void _paintPod(PlantBrush brush, {required bool ripe}) {
    brush
      ..inked(_pod, ripe ? _paper : _unripe)
      ..stroke(_ribs, ripe ? _rib : _unripeRib, 1.3);
    for (final angle in const [-1.7, 1.7]) {
      brush.inked(leafPath(const Offset(0, 0.5), angle, 7, 3), leafLit);
    }
  }

  static double _glowOf(PlantMoment moment, int pod) =>
      0.7 + 0.3 * math.sin((moment.time / _glowPeriod + pod / 3) * 2 * math.pi);

  @override
  void paintBehind(PlantBrush brush, PlantMoment moment) {
    if (!brush.fresh) return;
    final strength = moment.dark ? 0.9 : 0.6;
    for (final (index, (_, top)) in _pods.indexed) {
      brush.canvas.glow(
        top + const Offset(0, _podHeight / 2),
        Size.square(moment.dark ? _nightHaloSize : _haloSize),
        _haloLight,
        strength * _glowOf(moment, index),
      );
    }
  }

  @override
  void paintFront(PlantBrush brush, PlantMoment moment) {
    if (!brush.fresh) return;
    for (final (index, (_, top)) in _pods.indexed) {
      final glow = _glowOf(moment, index);
      final core = top + const Offset(0, 10.5);
      brush.canvas
        ..oval(core, 11, 13, _core.withValues(alpha: 0.45 * glow))
        ..oval(core, 5.5, 8, _core.withValues(alpha: 0.95 * glow));
    }
  }
}
