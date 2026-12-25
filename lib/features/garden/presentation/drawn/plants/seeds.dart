import 'dart:math' as math;

import 'package:flutter/material.dart' show IconData, Icons;
import 'package:flutter/painting.dart';

import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/plant_brush.dart';

/// Half the width and height of the largest seed, in design units.
const Size seedReach = Size(20, 23);

const Color _cream = Color(0xFFFFF3D6);
const Color _gleam = Color(0xB3FFFFFF);

/// A seed on its own round the origin.
void paintSeed(PlantBrush brush, PlantKind kind) => switch (kind) {
  PlantKind.sunflower => _paintStripes(brush),
  PlantKind.pinwheel => _paintWings(brush),
  PlantKind.dandelion => _paintTuft(brush),
  PlantKind.strawberry => _paintDots(brush),
  PlantKind.lantern => _paintHusk(brush),
  PlantKind.gourd => _paintShield(brush),
  PlantKind.dewdrop => _paintDrop(brush),
  PlantKind.twinVine => _paintTwins(brush),
  PlantKind.trumpet => _paintHorn(brush),
  PlantKind.fiddlehead => _paintCoil(brush),
  PlantKind.lavender => _paintGold(brush),
};

/// The symbol of the action category, in the ink with the most contrast.
({IconData icon, Color disc, Color ink}) seedMark(PlantKind kind) {
  final (icon, disc) = switch (kind) {
    PlantKind.sunflower => (Icons.wb_sunny, const Color(0xFFE08A00)),
    PlantKind.lavender => (Icons.card_giftcard, const Color(0xFF8A63C9)),
    PlantKind(:final category) => (category!.icon, category.color),
  };
  final light = disc.computeLuminance() + _glare;
  final darkInk = light / (plantOutline.computeLuminance() + _glare);
  final creamInk = (_cream.computeLuminance() + _glare) / light;
  return (
    icon: icon,
    disc: disc,
    ink: darkInk > creamInk ? plantOutline : _cream,
  );
}

/// The light that WCAG adds to both sides of a contrast ratio.
const double _glare = 0.05;

void paintSeedMark(PlantBrush brush, PlantKind kind) {
  const centre = Offset(13, 14);
  const radius = 8.5;
  final (:icon, :disc, :ink) = seedMark(kind);
  final glyph = TextPainter(
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        fontFamily: icon.fontFamily,
        fontSize: radius * 1.4,
        color: ink,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  brush.canvas
    ..drawCircle(centre, radius + gardenOutlineWidth, Paint()..color = _cream)
    ..drawCircle(centre, radius, Paint()..color = disc);
  glyph
    ..paint(brush.canvas, centre - glyph.size.center(Offset.zero))
    ..dispose();
}

/// A drop with its tip at [top], as wide as twice [width] near [bottom].
Path _teardrop(double top, double bottom, double width) => Path()
  ..moveTo(0, top)
  ..cubicTo(width * 0.5, top * 0.6, width, top * 0.1, width, bottom * 0.35)
  ..cubicTo(width, bottom * 1.2, -width, bottom * 1.2, -width, bottom * 0.35)
  ..cubicTo(-width, top * 0.1, -width * 0.5, top * 0.6, 0, top)
  ..close();

void _paintStripes(PlantBrush brush) {
  final shell = _teardrop(-21, 20, 13);
  brush.inked(shell, const Color(0xFF39332F));
  brush.canvas
    ..save()
    ..clipPath(shell);
  for (final bend in const [-15.0, -5.2, 5.2, 15.0]) {
    brush.stroke(
      Path()
        ..moveTo(bend * 0.1, -21)
        ..quadraticBezierTo(bend * 1.5, 2, bend * 0.5, 22),
      _cream,
      2.6,
    );
  }
  brush.canvas.restore();
  brush.canvas.stroke(shell, plantOutline, gardenOutlineWidth);
}

void _paintWings(PlantBrush brush) {
  for (var i = 0; i < 3; i++) {
    brush.at(
      Offset.zero,
      angle: i * 2 * math.pi / 3,
      () => brush
        ..inked(
          Path()
            ..moveTo(-5, -4)
            ..cubicTo(-12, -14, -5, -23, 9, -20)
            ..quadraticBezierTo(13, -12, 5, -3)
            ..close(),
          i.isEven ? const Color(0xFF8BE8AE) : const Color(0xFF63D092),
        )
        ..stroke(
          Path()
            ..moveTo(-2, -6)
            ..quadraticBezierTo(-3, -14, 6, -17),
          const Color(0xFF2FA763),
          1.2,
        ),
    );
  }
  brush
    ..inkedOval(Offset.zero, 14, 14, const Color(0xFF1F8F57))
    ..oval(const Offset(-2, -2), 5, 4, const Color(0xFF8BE8AE));
}

void _paintTuft(PlantBrush brush) {
  const foot = Offset(0, -3);
  for (var i = -4; i <= 4; i++) {
    final tip = along(foot, i * 0.3, 17);
    brush
      ..stroke(line(foot, tip), plantOutline, 2.6)
      ..stroke(line(foot, tip), const Color(0xFFF9FCFF), 1.2)
      ..canvas.drawCircle(tip, 2.7, Paint()..color = plantOutline)
      ..canvas.drawCircle(tip, 1.8, Paint()..color = const Color(0xFFF9FCFF));
  }
  brush
    ..inkedStroke(line(foot, const Offset(0, 6)), const Color(0xFFC9B27C), 1.2)
    ..inked(
      Path()
        ..moveTo(0, 4)
        ..cubicTo(7, 8, 5, 17, 0, 22)
        ..cubicTo(-5, 17, -7, 8, 0, 4)
        ..close(),
      const Color(0xFF9A6B35),
    )
    ..stroke(
      line(const Offset(-1, 9), const Offset(-1, 16)),
      const Color(0xFFD9AE6B),
      1.3,
    );
}

void _paintDots(PlantBrush brush) {
  brush.inked(
    Path()
      ..moveTo(0, 20)
      ..cubicTo(-10, 14, -17, 4, -15, -6)
      ..cubicTo(-13, -16, -5, -16, 0, -13)
      ..cubicTo(5, -16, 13, -16, 15, -6)
      ..cubicTo(17, 4, 10, 14, 0, 20)
      ..close(),
    const Color(0xFFE8433F),
  );
  for (final at in const [
    Offset(-8, -7),
    Offset(0, -6),
    Offset(8, -7),
    Offset(-5, 1),
    Offset(4, 1),
    Offset(-1, 9),
  ]) {
    brush.oval(at, 2.6, 3.8, const Color(0xFFFFD98A));
  }
  for (final angle in const [-1.2, 1.2, -0.45, 0.45]) {
    brush.leaf(const Offset(0, -12), angle, 9, 4, leafLit);
  }
}

void _paintHusk(PlantBrush brush) {
  const rib = Color(0xFFD9601A);
  final husk = Path()
    ..moveTo(0, -15)
    ..cubicTo(13, -17, 20, -4, 16, 7)
    ..cubicTo(13, 14, 5, 16, 0, 21)
    ..cubicTo(-5, 16, -13, 14, -16, 7)
    ..cubicTo(-20, -4, -13, -17, 0, -15)
    ..close();
  brush
    ..inkedStroke(
      Path()
        ..moveTo(0, -15)
        ..quadraticBezierTo(0, -20, 4, -21),
      const Color(0xFF86AE45),
      1.6,
    )
    ..inked(husk, const Color(0xFFFF8A2B))
    ..oval(const Offset(0, 2), 15, 17, const Color(0xFFFFC45E))
    ..oval(const Offset(0, 3), 8, 10, const Color(0xFFFFF3A8));
  for (final side in const [-1.0, 1.0]) {
    brush
      ..stroke(
        Path()
          ..moveTo(0, -14)
          ..quadraticBezierTo(side * 14, 1, 0, 19),
        rib,
        1.3,
      )
      ..stroke(
        Path()
          ..moveTo(side * 2, -14)
          ..quadraticBezierTo(side * 24, 0, side * 4, 16),
        rib,
        1.1,
      );
  }
}

void _paintShield(PlantBrush brush) {
  Path shield(double inset) => Path()
    ..moveTo(-9 + inset * 0.6, -19 + inset)
    ..quadraticBezierTo(0, -15 + inset, 9 - inset * 0.6, -19 + inset)
    ..cubicTo(13 - inset, -8, 16 - inset, 20 - inset, 0, 20 - inset)
    ..cubicTo(
      -16 + inset,
      20 - inset,
      -13 + inset,
      -8,
      -9 + inset * 0.6,
      inset - 19,
    )
    ..close();
  brush
    ..inked(shield(0), const Color(0xFFD9B978))
    ..fill(shield(3.4), const Color(0xFFFBEFCB))
    ..stroke(
      line(const Offset(0, -9), const Offset(0, 9)),
      const Color(0xFFE6CE97),
      1.6,
    );
}

void _paintDrop(PlantBrush brush) => brush
  ..inked(_teardrop(-21, 19, 15), const Color(0xFF3FA9EE))
  ..oval(const Offset(0, 9), 17, 11, const Color(0xFF7CCBF7))
  ..stroke(
    Path()
      ..moveTo(-8.5, 7)
      ..quadraticBezierTo(-9, 0, -4.5, -6),
    _gleam,
    2.6,
  );

void _paintTwins(PlantBrush brush) {
  for (final (side, color, lit) in const [
    (-1.0, Color(0xFFA9D94F), Color(0xFFD3EF94)),
    (1.0, Color(0xFFFF8FB0), Color(0xFFFFC9D8)),
  ]) {
    brush
      ..inked(
        Path()
          ..moveTo(0, 19)
          ..cubicTo(side * 11, 12, side * 21, 2, side * 18, -9)
          ..cubicTo(side * 15, -18, side * 3, -18, 0, -8)
          ..close(),
        color,
      )
      ..oval(Offset(side * 10, -8), 6, 5, lit);
  }
}

void _paintHorn(PlantBrush brush) {
  brush
    ..inked(
      Path()
        ..moveTo(-13, -13)
        ..cubicTo(-8, -2, -5, 8, -4, 19)
        ..quadraticBezierTo(0, 22, 4, 19)
        ..cubicTo(5, 8, 8, -2, 13, -13)
        ..close(),
      const Color(0xFF7A5BD0),
    )
    ..inkedOval(const Offset(0, -14), 32, 12, const Color(0xFFFFCB2E))
    ..oval(const Offset(0, -13.4), 17, 5.4, const Color(0xFFC9601A));
  for (final (y, half) in const [(1.0, 5.6), (9.0, 4.2)]) {
    brush.stroke(
      Path()
        ..moveTo(-half, y)
        ..quadraticBezierTo(0, y + 3, half, y),
      const Color(0xFFC6B4F5),
      1.8,
    );
  }
}

void _paintCoil(PlantBrush brush) {
  final coil = Path()..moveTo(0, 1);
  const turns = 2.2;
  for (var i = 1; i <= 60; i++) {
    final share = i / 60;
    final at = along(
      const Offset(0, 1),
      share * turns * 2 * math.pi,
      share * 14,
    );
    coil.lineTo(at.dx, at.dy);
  }
  brush
    ..inkedOval(const Offset(0, 1), 36, 36, const Color(0xFF5B4326))
    ..stroke(coil, const Color(0xFFBCE58A), 3.4);
}

void _paintGold(PlantBrush brush) {
  const gold = Color(0xFFF6B91C);
  brush
    ..inkedOval(Offset.zero, 25, 40, gold)
    ..oval(const Offset(1.4, 3), 17, 29, const Color(0xFFFFD65A))
    ..stroke(
      Path()
        ..moveTo(-7, 6)
        ..quadraticBezierTo(-9, -5, -4, -12),
      const Color(0xFFFFFDEB),
      2.8,
    );
  for (final (at, size) in const [
    (Offset(12, -16), 7.5),
    (Offset(-15, -13), 5.0),
    (Offset(-14, 15), 5.5),
  ]) {
    final star = starPath(at, size);
    brush.canvas
      ..stroke(star, plantOutline, 2)
      ..drawPath(star, Paint()..color = const Color(0xFFFFFDEB));
  }
}
