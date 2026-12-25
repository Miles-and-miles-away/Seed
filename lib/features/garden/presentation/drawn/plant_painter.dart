import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';

const Color _leaf = Color(0xFF6DB33F);
const Color _leafLit = Color(0xFF8CCB57);
const Color _leafDeep = Color(0xFF4C9138);
const Color _stem = Color(0xFF5DA03A);
const Color _mound = Color(0xFF7A5236);
const Color _wetMound = Color(0xFF472C1C);

const Color _petal = Color(0xFFFFC933);
const Color _petalBack = Color(0xFFF5A623);
const Color _disc = Color(0xFF7B4A26);
const Color _discLit = Color(0xFF9C6638);

const Color _sage = Color(0xFF86AE74);
const Color _sageLit = Color(0xFFA2C48F);
const Color _spike = Color(0xFF9A7BD8);
const Color _spikeLit = Color(0xFFBFA6EF);
const Color _spikeBud = Color(0xFFA9B98C);

const Color _berry = Color(0xFFE8433F);
const Color _berrySeed = Color(0xFFFFD98A);
const Color _blossom = Color(0xFFFFFBF2);
const Color _blossomEye = Color(0xFFFFC933);

typedef PlantLook = ({
  /// Height of the picture per stage in design units, for the space above
  /// a plant and for taps on it.
  List<double> heights,

  /// How far a plant reaches to each side for a tap.
  double reach,
  void Function(Canvas canvas, int stage) paint,
});

const PlantLook _sunflowerLook = (
  heights: [18, 38, 60, 88],
  reach: 22,
  paint: _paintSunflower,
);
const PlantLook _lavenderLook = (
  heights: [16, 30, 46, 62],
  reach: 30,
  paint: _paintLavender,
);
const PlantLook _strawberryLook = (
  heights: [16, 26, 38, 40],
  reach: 18,
  paint: _paintStrawberry,
);

/// The drawing of each kind. A kind without its own borrows another's.
PlantLook plantLook(PlantKind kind) => switch (kind) {
  PlantKind.sunflower => _sunflowerLook,
  PlantKind.lavender => _lavenderLook,
  PlantKind.strawberry => _strawberryLook,
  PlantKind.pinwheel ||
  PlantKind.lantern ||
  PlantKind.trumpet => _sunflowerLook,
  PlantKind.dandelion ||
  PlantKind.dewdrop ||
  PlantKind.fiddlehead => _lavenderLook,
  PlantKind.gourd || PlantKind.twinVine => _strawberryLook,
};

/// Paints one plant with the origin where it leaves the soil, in the
/// design units of the drawn mascots.
void paintPlant(Canvas canvas, PlantKind kind, int stage, {bool wet = false}) {
  canvas.oval(const Offset(0, 1), 24, 9, wet ? _wetMound : _mound);
  plantLook(kind).paint(canvas, stage);
}

Path _leafPath(Offset base, double angle, double length, double width) {
  final tip = along(base, angle, length);
  Offset side(double share, double offset) =>
      along(along(base, angle, length * share), angle + math.pi / 2, offset);
  final right = side(0.42, width);
  final left = side(0.42, -width);
  return Path()
    ..moveTo(base.dx, base.dy)
    ..quadraticBezierTo(right.dx, right.dy, tip.dx, tip.dy)
    ..quadraticBezierTo(left.dx, left.dy, base.dx, base.dy)
    ..close();
}

void _paintLeaf(
  Canvas canvas,
  Offset base,
  double angle,
  double length,
  double width, [
  Color color = _leaf,
  Color vein = _leafDeep,
]) {
  final tip = along(base, angle, length * 0.7);
  canvas
    ..inked(_leafPath(base, angle, length, width), color)
    ..stroke(
      Path()
        ..moveTo(base.dx, base.dy)
        ..lineTo(tip.dx, tip.dy),
      vein,
      1,
    );
}

void _paintSunflower(Canvas canvas, int stage) {
  final height = const [7.0, 26.0, 46.0, 63.0][stage - 1];
  final top = Offset(0, -height);
  canvas.inkedStroke(
    Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(2.5, -height / 2, 0, -height),
    _stem,
    const [2.0, 2.6, 3.2, 4.6][stage - 1],
  );
  if (stage == 1) {
    _paintLeaf(canvas, top, -1.1, 12, 6, _leafLit);
    _paintLeaf(canvas, top, 1.1, 12, 6, _leafLit);
    return;
  }
  final spread = stage == 4 ? 1.25 : 1.0;
  for (final (share, side, length) in [
    (0.22, 1.0, 19.0),
    (0.34, -1.0, 19.0),
    if (stage > 2) (0.55, 1.0, 16.0),
    if (stage > 2) (0.66, -1.0, 15.0),
  ]) {
    _paintLeaf(
      canvas,
      Offset(1, -height * share),
      side * 1.15,
      length * spread,
      9 * spread,
    );
  }
  if (stage == 2) {
    _paintLeaf(canvas, top, -0.75, 13, 7, _leafLit);
    _paintLeaf(canvas, top, 0.75, 13, 7, _leafLit);
    _paintLeaf(canvas, top, 0, 11, 5, _leafLit);
    return;
  }
  if (stage == 3) {
    for (final angle in const [-0.5, 0.5, 0.0]) {
      canvas.inked(_leafPath(top, angle, 16, 6), _petal);
    }
    for (final angle in const [-0.95, 0.95, -0.35, 0.35]) {
      canvas.inked(_leafPath(top, angle, 12, 6), _leafLit);
    }
    return;
  }
  const petals = 13;
  for (final (reach, turn, color) in const [
    (24.5, 0.5, _petalBack),
    (23.0, 0.0, _petal),
  ]) {
    for (var i = 0; i < petals; i++) {
      final angle = (i + turn) * 2 * math.pi / petals;
      canvas.inked(_leafPath(along(top, angle, 6), angle, reach - 6, 6), color);
    }
  }
  canvas
    ..inked(Path()..addOval(Rect.fromCircle(center: top, radius: 10.5)), _disc)
    ..oval(top + const Offset(-1.8, -2), 10.5, 8.8, _discLit);
}

void _paintLavender(Canvas canvas, int stage) {
  final leafLength = const [12.0, 21.0, 22.0, 24.0][stage - 1];
  final leaves = const [3, 7, 7, 7][stage - 1];
  if (stage > 2) {
    final stems = stage == 3 ? 5 : 7;
    final reach = stage == 3 ? 27.0 : 37.0;
    // The outer stems first, so that the middle one stands in front.
    final order = [for (var i = 0; i < stems; i++) i - stems ~/ 2]
      ..sort((a, b) => b.abs().compareTo(a.abs()));
    for (final i in order) {
      final angle = i * (stage == 3 ? 0.24 : 0.21);
      final length = reach - i.abs() * 2.5;
      final tip = along(Offset(i * 1.2, -4), angle, length);
      canvas.inkedStroke(
        Path()
          ..moveTo(i * 1.2, -4)
          ..lineTo(tip.dx, tip.dy),
        _sage,
        1.4,
      );
      _paintSpike(canvas, tip, angle, full: stage == 4);
    }
  }
  for (var i = 0; i < leaves; i++) {
    final spread = i / (leaves - 1) * 2 - 1;
    _paintLeaf(
      canvas,
      Offset(spread * 3, 0),
      spread * 1.05,
      leafLength * (1 - spread.abs() * 0.15),
      stage == 1 ? 3.5 : 4.2,
      i.isEven ? _sage : _sageLit,
      i.isEven ? _sageLit : _sage,
    );
  }
}

void _paintSpike(
  Canvas canvas,
  Offset base,
  double angle, {
  required bool full,
}) {
  canvas
    ..save()
    ..translate(base.dx, base.dy)
    ..rotate(angle);
  final whorls = full ? 4 : 3;
  final width = full ? 8.6 : 6.0;
  final step = full ? 4.4 : 3.4;
  final spike = Path();
  for (var i = 0; i < whorls; i++) {
    spike.addOval(
      Rect.fromCenter(
        center: Offset(0, -i * step),
        width: width * (1 - i * 0.17),
        height: step + 2.4,
      ),
    );
  }
  canvas
    ..stroke(spike, plantOutline, gardenOutlineWidth * 2)
    ..drawPath(spike, Paint()..color = full ? _spike : _spikeBud);
  for (var i = 0; i < whorls; i++) {
    canvas.oval(
      Offset(-width * 0.12, -i * step - 0.8),
      width * (0.5 - i * 0.08),
      2,
      full ? _spikeLit : _spike,
    );
  }
  canvas.restore();
}

void _paintStrawberry(Canvas canvas, int stage) {
  if (stage == 1) {
    _paintTrefoil(canvas, 0, 7, 8);
    return;
  }
  if (stage == 2) {
    _paintTrefoil(canvas, -0.95, 13, 9);
    _paintTrefoil(canvas, 0.95, 13, 9);
    _paintTrefoil(canvas, 0, 15, 10);
    return;
  }
  canvas.inked(
    Path()..addOval(const Rect.fromLTRB(-20, -25, 20, 1)),
    _leafDeep,
  );
  for (final (angle, reach, size) in const [
    (-1.2, 17.0, 12.0),
    (1.2, 17.0, 12.0),
    (-0.62, 22.0, 12.0),
    (0.62, 22.0, 12.0),
    (0.0, 21.0, 13.0),
  ]) {
    _paintTrefoil(canvas, angle, reach, size);
  }
  if (stage == 3) {
    _paintBlossom(canvas, const Offset(-14, -23));
    _paintBlossom(canvas, const Offset(15, -21));
    _paintBlossom(canvas, const Offset(1, -11));
  }
  if (stage == 4) {
    _paintBlossom(canvas, const Offset(13, -30));
    _paintBerry(canvas, const Offset(-16, -16), 0.2);
    _paintBerry(canvas, const Offset(16, -15), -0.2);
    _paintBerry(canvas, const Offset(0, -13), 0.05);
  }
}

void _paintTrefoil(Canvas canvas, double angle, double reach, double size) {
  final heart = along(Offset.zero, angle, reach);
  canvas.inkedStroke(
    Path()
      ..moveTo(0, 0)
      ..lineTo(heart.dx, heart.dy),
    _stem,
    1.4,
  );
  for (final turn in const [-1.35, 1.35, 0.0]) {
    _paintLeaf(
      canvas,
      heart,
      angle + turn,
      size,
      size * 0.72,
      turn == 0 ? _leafLit : _leaf,
    );
  }
}

void _paintBlossom(Canvas canvas, Offset centre) {
  final petals = Path();
  for (var i = 0; i < 5; i++) {
    petals.addOval(
      Rect.fromCircle(
        center: along(centre, i * 2 * math.pi / 5, 3.3),
        radius: 2.7,
      ),
    );
  }
  canvas
    ..stroke(petals, plantOutline, gardenOutlineWidth * 2)
    ..drawPath(petals, Paint()..color = _blossom)
    ..oval(centre, 4, 4, _blossomEye);
}

void _paintBerry(Canvas canvas, Offset top, double tilt) {
  canvas
    ..save()
    ..translate(top.dx, top.dy)
    ..rotate(tilt)
    ..inked(
      Path()
        ..moveTo(0, 13)
        ..cubicTo(-4, 11.5, -7.4, 5, -6, 1.6)
        ..cubicTo(-4.6, -1.4, 4.6, -1.4, 6, 1.6)
        ..cubicTo(7.4, 5, 4, 11.5, 0, 13)
        ..close(),
      _berry,
    );
  for (final seed in const [
    Offset(-2.8, 4.2),
    Offset(2.8, 4.2),
    Offset(0, 6.8),
    Offset(-1.6, 9.2),
    Offset(2, 9),
  ]) {
    canvas.oval(seed, 1.1, 1.6, _berrySeed);
  }
  for (final angle in const [-1.5, 1.5, 0.0]) {
    canvas.inked(_leafPath(const Offset(0, -0.5), angle, 5.5, 3), _leafLit);
  }
  canvas.restore();
}

/// A plant on its own, such as a seed's portrait in the tray. All stages
/// of a kind share one scale, so that a portrait shows the growth.
class PlantPortrait extends CustomPainter {
  const PlantPortrait(this.kind, this.stage);

  final PlantKind kind;
  final int stage;

  static const double _margin = 6;
  static const double _minSpan = 66;

  @override
  void paint(Canvas canvas, Size size) {
    final height = plantLook(kind).heights.last + _margin * 2;
    // Low, wide plants fit by width.
    final scale = size.height / math.max(height, _minSpan);
    canvas
      ..save()
      ..translate(size.width / 2, size.height - _margin * scale)
      ..scale(scale);
    paintPlant(canvas, kind, stage);
    canvas.restore();
  }

  @override
  bool shouldRepaint(PlantPortrait oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.stage != stage;
}
