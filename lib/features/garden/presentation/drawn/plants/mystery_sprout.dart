import 'dart:ui';

import 'package:seed_app/features/garden/presentation/drawn/plants/plant_brush.dart';

const Color _bud = Color(0xFFC3BBD6);
const Color _budLit = Color(0xFFE2DDEE);
const Color _mark = Color(0xFF5B5075);

/// A closed bud with a question mark, for a plant that this version of the
/// app does not know. It never grows.
class MysterySprout extends PlantArt {
  const MysterySprout();

  @override
  List<double> get heights => const [44, 44, 44, 44];

  @override
  List<double> get reaches => const [16, 16, 16, 16];

  @override
  void paint(PlantBrush brush, int stage) => brush
    ..stem(const Offset(0, -14), 3.4)
    ..leaf(const Offset(0, -4), -0.9, 14, 7, leafLit)
    ..leaf(const Offset(0, -4), 0.9, 14, 7)
    ..inked(_budPath, _bud)
    ..oval(const Offset(-5, -31), 5, 9, _budLit)
    ..stroke(_hook, _mark, 3)
    ..oval(const Offset(0, -17.5), 3.6, 3.6, _mark);

  static final Path _budPath = Path()
    ..moveTo(0, -12)
    ..cubicTo(-17, -13, -15, -33, 0, -43)
    ..cubicTo(15, -33, 17, -13, 0, -12)
    ..close();

  static final Path _hook = Path()
    ..moveTo(-4.4, -29)
    ..cubicTo(-4.4, -36, 5, -36, 4.6, -29.5)
    ..cubicTo(4.4, -26, 0, -26.5, 0, -22);
}
