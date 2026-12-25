import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';

const Color _can = Color(0xFF5DB7C9);
const Color _canLit = Color(0xFF8AD3DF);
const Color _paper = Color(0xFFF7E3B5);
const Color _paperFold = Color(0xFFE3C584);
const Color _emblem = Color(0xFF6DB33F);
const Color _pot = Color(0xFFD9794A);
const Color _potRim = Color(0xFFE8925F);

const double _canTip = 0.5;
const Offset _canRaise = Offset(1, -12);
const Offset _rose = Offset(17, 2);
const double _pouchTip = 2.1;
const double _pottedShare = 0.5;

/// Where the water leaves a can held at [hand] and tipped by [tilt] 0..1.
Offset canRose(Offset hand, double tilt) {
  final angle = tilt * _canTip;
  final (cos, sin) = (math.cos(angle), math.sin(angle));
  return hand +
      _canRaise * tilt +
      Offset(_rose.dx * cos - _rose.dy * sin, _rose.dx * sin + _rose.dy * cos);
}

/// A watering can that hangs from [hand], with the spout to the right.
void paintWateringCan(Canvas canvas, Offset hand, double tilt) {
  final grip = hand + _canRaise * tilt;
  canvas
    ..save()
    ..translate(grip.dx, grip.dy)
    ..rotate(tilt * _canTip)
    ..inkedStroke(
      Path()
        ..moveTo(6, 12)
        ..lineTo(15.4, 3.2),
      _can,
      2.4,
      toolOutline,
    )
    ..inkedStroke(
      Path()
        ..moveTo(14.2, 0)
        ..lineTo(17.8, 4.8),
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
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(-8, 5.5, 8, 18),
          const Radius.circular(3),
        ),
      ),
      _can,
      toolOutline,
    )
    ..oval(const Offset(-3.6, 9.6), 5, 3, _canLit)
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

/// A plant in a small pot held at [hand], on its way to another bed.
void paintPottedPlant(
  Canvas canvas,
  Offset hand,
  PlantKind kind,
  PlantHealth health,
) {
  canvas
    ..save()
    ..translate(hand.dx + 5, hand.dy + 2)
    ..save()
    ..scale(_pottedShare);
  paintPlant(canvas, kind, health.stage);
  canvas
    ..restore()
    ..inked(
      Path()
        ..moveTo(-6.5, 1)
        ..lineTo(6.5, 1)
        ..lineTo(4.8, 11)
        ..lineTo(-4.8, 11)
        ..close(),
      _pot,
    )
    ..inked(
      Path()..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(-8, -1.5, 8, 2.5),
          const Radius.circular(1.5),
        ),
      ),
      _potRim,
    )
    ..restore();
}
