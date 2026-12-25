import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/plant_brush.dart';

const Color _blade = Color(0xFF6FAE4C);
const List<Color> _daisies = [
  Color(0xFFFFFBF2),
  Color(0xFFFFC2D4),
  Color(0xFFFFE08A),
];
const Color _rock = Color(0xFFB9BFC4);
const Color _rockLit = Color(0xFFDDE2E4);
const Color _coral = Color(0xFFFF8E80);
const Color _shell = Color(0xFFFFD3C4);
const Color _shellLine = Color(0xFFE59A88);
const Color _starfish = Color(0xFFFFA648);
const Color _starfishLit = Color(0xFFFFD79A);
const Color _stone = Color(0xFF98A08F);
const Color _moss = Color(0xFF86B45C);
const Color _fern = Color(0xFF7DB859);
const Color _fernDeep = Color(0xFF3F7A3A);
const Color _bark = Color(0xFF8F6240);
const Color _barkLit = Color(0xFFB28257);
const Color _cut = Color(0xFFE3BD8C);
const Color _cap = Color(0xFFD9583F);
const Color _trunk = Color(0xFF8A5F3E);
const List<(Color, Color)> _crowns = [
  (Color(0xFF6DB05A), Color(0xFF93CB74)),
  (Color(0xFF57A06A), Color(0xFF82C08C)),
  (Color(0xFF84B84E), Color(0xFFABD674)),
];

/// Something small that lies at the rim of a biome. [index] varies it.
void paintDecor(Canvas canvas, Biome? biome, int index) {
  final brush = PlantBrush(canvas);
  final things = switch (biome) {
    Biome.coast => const [_paintRocks, _paintCoral, _paintShell, _paintStar],
    Biome.forest => const [_paintFern, _paintLog, _paintStone, _paintToadstool],
    Biome.meadow || null => const [_paintTuft],
  };
  things[index % things.length](brush, index);
}

void _paintTuft(PlantBrush brush, int index) {
  final blades = Path();
  for (final lean in const [-0.7, 0.0, 0.7]) {
    blades
      ..moveTo(lean * 3, 0)
      ..lineTo(lean * 8, -7.2);
  }
  brush.stroke(blades, _blade, 2.1);
  if (index.isEven) return;
  brush.blossom(
    const Offset(9, -3),
    petals: _daisies[index ~/ 2 % _daisies.length],
    scale: 0.8,
  );
}

void _paintBoulder(PlantBrush brush, Offset at, double size, Color color) {
  final rock = Path()
    ..moveTo(at.dx - size, at.dy)
    ..cubicTo(
      at.dx - size * 1.1,
      at.dy - size * 1.1,
      at.dx + size * 0.5,
      at.dy - size * 1.5,
      at.dx + size,
      at.dy,
    )
    ..quadraticBezierTo(at.dx, at.dy + size * 0.35, at.dx - size, at.dy)
    ..close();
  brush.inked(rock, color);
}

void _paintRocks(PlantBrush brush, int index) {
  _paintBoulder(brush, const Offset(-4, 0), 9, _rock);
  brush.oval(const Offset(-6, -6), 6, 3, _rockLit);
  _paintBoulder(brush, const Offset(8, 2), 5.5, _rockLit);
}

void _paintCoral(PlantBrush brush, int index) => brush.inkedStroke(
  Path()
    ..moveTo(0, 2)
    ..lineTo(0, -13)
    ..moveTo(0, -3)
    ..quadraticBezierTo(-7, -4, -7, -11)
    ..moveTo(0, -5)
    ..quadraticBezierTo(7, -5, 7, -14)
    ..moveTo(6, -7)
    ..lineTo(11, -9),
  _coral,
  3.4,
);

void _paintShell(PlantBrush brush, int index) {
  final fan = Path()..moveTo(0, 3);
  const ribs = 5;
  for (var i = 0; i < ribs; i++) {
    final outer = along(const Offset(0, 3), (i - 2) * 0.48, 14);
    fan.quadraticBezierTo(outer.dx, outer.dy, outer.dx * 0.95 + 1, outer.dy);
  }
  fan.close();
  brush.inked(fan, _shell);
  for (var i = 0; i < 3; i++) {
    brush.stroke(
      line(const Offset(0, 2), along(const Offset(0, 3), (i - 1) * 0.5, 9)),
      _shellLine,
      1.1,
    );
  }
}

void _paintStar(PlantBrush brush, int index) {
  final star = Path();
  for (var i = 0; i < 5; i++) {
    star.addPath(
      leafPath(Offset.zero, i * 2 * math.pi / 5 + 0.2, 10, 6.5),
      Offset.zero,
    );
  }
  brush.canvas
    ..save()
    ..scale(1, 0.75);
  brush
    ..inkedCluster(star, _starfish)
    ..oval(const Offset(0, -0.5), 5, 5, _starfishLit);
  brush.canvas.restore();
}

void _paintFern(PlantBrush brush, int index) {
  for (final angle in const [-1.15, 1.15, -0.55, 0.55, 0.0]) {
    brush.leaf(Offset.zero, angle, 17, 5, _fern, _fernDeep);
  }
}

void _paintStone(PlantBrush brush, int index) {
  _paintBoulder(brush, Offset.zero, 9, _stone);
  brush.oval(const Offset(-1.5, -7), 10, 5, _moss);
}

void _paintLog(PlantBrush brush, int index) {
  brush
    ..inked(
      Path()..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(-19, -10, 17, 2),
          const Radius.circular(6),
        ),
      ),
      _bark,
    )
    ..stroke(
      Path()
        ..moveTo(-12, -6.5)
        ..lineTo(2, -6.5)
        ..moveTo(-8, -2.5)
        ..lineTo(7, -2.5),
      _barkLit,
      1.5,
    )
    ..oval(const Offset(-7, -9.6), 14, 4, _moss)
    ..inkedOval(const Offset(15, -4), 8, 12, _cut)
    ..inkedOval(const Offset(15, -4), 2, 4, _barkLit);
}

void _paintToadstool(PlantBrush brush, int index) {
  for (final (at, size) in const [(Offset(-3, 1), 1.0), (Offset(6, 2), 0.7)]) {
    brush.at(at, scale: size, () {
      brush
        ..inked(
          Path()..addRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTRB(-2.4, -8, 2.4, 1),
              const Radius.circular(2),
            ),
          ),
          blossomWhite,
        )
        ..inked(
          Path()
            ..moveTo(-8, -6)
            ..cubicTo(-7, -16, 7, -16, 8, -6)
            ..close(),
          _cap,
        )
        ..oval(const Offset(-3, -9.5), 2.6, 2.2, blossomWhite)
        ..oval(const Offset(2.6, -10.5), 2.6, 2.2, blossomWhite);
    });
  }
}

/// A round tree in the clearing. [index] varies it.
void paintTree(Canvas canvas, int index) {
  final (crown, lit) = _crowns[index % _crowns.length];
  final brush = PlantBrush(canvas)
    ..oval(const Offset(0, 1), 42, 13, _blade)
    ..inked(
      Path()..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(-4.5, -24, 4.5, 2),
          const Radius.circular(3),
        ),
      ),
      _trunk,
    );
  final leaves = Path();
  for (final (x, y, r) in const [
    (0.0, -52.0, 20.0),
    (-15.0, -38.0, 16.0),
    (15.0, -38.0, 16.0),
    (0.0, -35.0, 17.0),
  ]) {
    leaves.addOval(Rect.fromCircle(center: Offset(x, y), radius: r));
  }
  brush
    ..inkedCluster(leaves, crown)
    ..oval(const Offset(-6, -57), 17, 13, lit)
    ..oval(const Offset(-19, -42), 9, 8, lit);
}
