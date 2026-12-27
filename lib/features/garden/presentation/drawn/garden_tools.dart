import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';

const Color _can = Color(0xFF5DB7C9);
const Color _canLit = Color(0xFF8AD3DF);
const Color _paper = Color(0xFFF7E3B5);
const Color _paperFold = Color(0xFFE3C584);
const Color _emblem = Color(0xFF6DB33F);

/// How far a can turns to pour, in radians.
const double canTip = 0.5;
const Offset _canRaise = Offset(1, -12);
const Offset _rose = Offset(17, 2);
const double _pouchTip = 2.1;

/// Where the seeds leave an upright pouch, from the hand.
const Offset pouchOpening = Offset(0, -10);

/// The round-cornered body of a can, from the hand.
const Rect canBody = Rect.fromLTRB(-8, 5.5, 8, 18);
const double canCorner = 3;

/// The drop with its glow, in units of [paintWaterDrop].
const double waterDropHeight = 22;

/// The sparkles beside a golden drop, each with its size.
const List<(Offset, double)> _dropStars = [
  (Offset(8.5, -7.5), 4.5),
  (Offset(-9.5, -3), 3),
];

/// Where the water leaves a can held at [hand] and tipped by [tilt] 0..1,
/// with the spout to the right at [facing] 1 and to the left at -1.
Offset canRose(Offset hand, double tilt, {double facing = 1}) {
  final angle = tilt * canTip * facing;
  final (cos, sin) = (math.cos(angle), math.sin(angle));
  final rose = _rose.scale(facing, 1);
  return hand +
      _canRaise * tilt +
      Offset(rose.dx * cos - rose.dy * sin, rose.dx * sin + rose.dy * cos);
}

/// A watering can that hangs from [hand], with the spout to the right at
/// [facing] 1 and to the left at -1.
void paintWateringCan(
  Canvas canvas,
  Offset hand,
  double tilt, {
  double facing = 1,
  bool mirrored = false,
}) {
  final grip = hand + _canRaise * tilt;
  canvas
    ..save()
    ..translate(grip.dx, grip.dy)
    ..rotate(tilt * canTip * facing)
    ..inkedStroke(
      Path()
        ..moveTo(6 * facing, 12)
        ..lineTo(15.4 * facing, 3.2),
      _can,
      2.4,
      toolOutline,
    )
    ..inkedStroke(
      Path()
        ..moveTo(14.2 * facing, 0)
        ..lineTo(17.8 * facing, 4.8),
      _canLit,
      1.8,
      toolOutline,
    )
    ..inkedStroke(
      Path()
        ..moveTo(-6, 7)
        ..cubicTo(-5, -3, 5, -3, 6, 7),
      _can,
      1.6,
      toolOutline,
    )
    ..inked(
      Path()..addRRect(
        RRect.fromRectAndRadius(canBody, const Radius.circular(canCorner)),
      ),
      _can,
      toolOutline,
    )
    ..oval(Offset(mirrored ? 3.6 : -3.6, 9.6), 5, 3, _canLit)
    ..restore();
}

/// A paper seed bag held at [hand] and tipped to the right by [tilt] 0..1.
void paintSeedPouch(Canvas canvas, Offset hand, double tilt) {
  canvas
    ..save()
    ..translate(hand.dx, hand.dy)
    ..rotate(tilt * _pouchTip)
    ..inked(
      Path()
        ..moveTo(-6, -10)
        ..lineTo(6, -10)
        ..lineTo(7, 6)
        ..lineTo(-7, 6)
        ..close(),
      _paper,
    )
    ..stroke(
      Path()
        ..moveTo(-5.2, -7)
        ..lineTo(5.2, -7),
      _paperFold,
      1.4,
    )
    ..inked(
      Path()
        ..moveTo(0, 3.4)
        ..quadraticBezierTo(-6, -1, 0, -5)
        ..quadraticBezierTo(6, -1, 0, 3.4)
        ..close(),
      _emblem,
    )
    ..restore();
}

/// The outline of [paintWaterDrop].
Path waterDropPath(Offset at, double unit) => Path()
  ..moveTo(at.dx, at.dy - 9 * unit)
  ..cubicTo(
    at.dx + 3 * unit,
    at.dy - 4 * unit,
    at.dx + 6 * unit,
    at.dy - 1 * unit,
    at.dx + 6 * unit,
    at.dy + 2 * unit,
  )
  ..arcToPoint(
    Offset(at.dx - 6 * unit, at.dy + 2 * unit),
    radius: Radius.circular(6 * unit),
  )
  ..cubicTo(
    at.dx - 6 * unit,
    at.dy - 1 * unit,
    at.dx - 3 * unit,
    at.dy - 4 * unit,
    at.dx,
    at.dy - 9 * unit,
  )
  ..close();

/// The drop of a thirsty plant, around [at]. A [golden] one is the gift of an
/// eco action, with a gold rim and sparkles.
void paintWaterDrop(
  Canvas canvas,
  Offset at,
  double unit, {
  bool golden = false,
}) {
  final drop = waterDropPath(at, unit);
  if (golden) {
    canvas
      ..stroke(drop, toolOutline, 8 * unit)
      ..stroke(drop, goldColor, 6 * unit)
      ..stroke(drop, goldLitColor, 3 * unit);
  } else {
    canvas
      ..stroke(drop, glowColor, 5 * unit)
      ..stroke(drop, toolOutline, 2.4 * unit);
  }
  canvas
    ..drawPath(drop, Paint()..color = waterColor)
    ..oval(at + Offset(-2, 2.4) * unit, 2.2 * unit, 3.4 * unit, waterLitColor);
  if (!golden) return;
  for (final (aside, size) in _dropStars) {
    final star = starPath(at + aside * unit, size * unit);
    canvas
      ..stroke(star, toolOutline, 1.6 * unit)
      ..drawPath(star, Paint()..color = goldGlintColor);
  }
}
