import 'package:flutter/rendering.dart';

import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/plant_brush.dart';

const Color _wood = Color(0xFFC98F5A);
const Color _woodLit = Color(0xFFE2B27C);
const Color _woodDeep = Color(0xFF9A683E);
const Color _inside = Color(0xFF6A4630);
const Color _stripe = Color(0xFFE8604F);
const Color _stripeBack = Color(0xFFFFF6E6);
const Color _sign = Color(0xFFFFEFC8);
const Color _seed = Color(0xFF9C6638);
const Color _shade = Color(0x33203010);
final Shader _lampLight = glowLight(const Color(0xFFFFD27A));
const List<Color> _jars = [
  Color(0xFFFFC933),
  Color(0xFF8CCB57),
  Color(0xFFE8847A),
];

/// Where the front of the hut stands, just behind the centre of the paths.
const Offset _tile = Offset(-1.45, -1.45);
const Rect _bounds = Rect.fromLTRB(-46, -98, 46, 6);

/// The part of the screen that means the shop hut.
Rect shopHutRect(GardenView view) {
  final foot = view.project(_tile);
  final unit = view.designScale;
  return Rect.fromLTRB(
    foot.dx + _bounds.left * unit,
    foot.dy + _bounds.top * unit,
    foot.dx + _bounds.right * unit,
    foot.dy + _bounds.bottom * unit,
  );
}

void _inHut(Canvas canvas, GardenView view, void Function() paint) {
  final foot = view.project(_tile);
  canvas
    ..save()
    ..translate(foot.dx, foot.dy)
    ..scale(view.designScale);
  paint();
  canvas.restore();
}

/// A market stall with a striped awning and a seed on its sign.
void paintShopHut(Canvas canvas, GardenView view) =>
    _inHut(canvas, view, () => _paintHut(PlantBrush(canvas)));

/// The lamp of the stall, to go over the dusk.
void paintHutLight(Canvas canvas, GardenView view) => _inHut(canvas, view, () {
  canvas.glow(const Offset(0, -38), const Size(130, 84), _lampLight, 0.9);
});

Path _box(double left, double top, double right, double bottom) =>
    Path()..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(left, top, right, bottom),
        const Radius.circular(2.5),
      ),
    );

void _paintHut(PlantBrush brush) {
  brush
    ..oval(const Offset(0, 1), 100, 22, _shade)
    ..inked(_box(-35, -58, 35, 0), _inside);
  for (final x in const [-35.0, 35.0]) {
    brush.inked(_box(x - 3.5, -62, x + 3.5, 3), _woodDeep);
  }
  _paintJars(brush);
  brush
    ..inked(_box(-38, -21, 38, 3), _wood)
    ..stroke(
      Path()
        ..moveTo(-13, -17)
        ..lineTo(-13, 0)
        ..moveTo(13, -17)
        ..lineTo(13, 0),
      _woodDeep,
      1.4,
    )
    ..inked(_box(-42, -26, 42, -19), _woodLit);
  _paintAwning(brush);
  _paintSign(brush);
}

void _paintJars(PlantBrush brush) {
  for (final (i, color) in _jars.indexed) {
    final x = (i - 1) * 21.0;
    brush
      ..inked(_box(x - 6, -39, x + 6, -25), color)
      ..inked(_box(x - 7, -42, x + 7, -38), _sign);
  }
}

void _paintAwning(PlantBrush brush) {
  const stripes = 7;
  const top = -74.0;
  const bottom = -52.0;
  const upper = 76.0 / stripes;
  const lower = 92.0 / stripes;
  double upperX(int i) => (i - stripes / 2) * upper;
  double lowerX(int i) => (i - stripes / 2) * lower;
  final outline = Path();
  final red = Path();
  for (var i = 0; i < stripes; i++) {
    final stripe = Path()
      ..moveTo(upperX(i), top)
      ..lineTo(upperX(i + 1), top)
      ..lineTo(lowerX(i + 1), bottom)
      ..arcToPoint(
        Offset(lowerX(i), bottom),
        radius: const Radius.circular(lower / 2),
      )
      ..close();
    outline.addPath(stripe, Offset.zero);
    if (i.isEven) red.addPath(stripe, Offset.zero);
  }
  brush
    ..inkedCluster(outline, _stripeBack)
    ..fill(red, _stripe);
}

void _paintSign(PlantBrush brush) {
  const centre = Offset(0, -83);
  brush
    ..inkedOval(centre, 28, 26, _sign)
    ..inked(leafPath(centre + const Offset(0, 9), 0, 14, 9), _seed)
    ..leaf(centre + const Offset(0, -4), -0.9, 8, 5, leafLit)
    ..leaf(centre + const Offset(0, -4), 0.9, 8, 5);
}
