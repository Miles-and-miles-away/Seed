import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import 'package:seed_app/features/garden/domain/gardener.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/plant_brush.dart';

const Color _wood = Color(0xFFC98F5A);
const Color _woodLit = Color(0xFFE2B27C);
const Color _rope = Color(0xFFF3E3C0);
const Color _cloth = Color(0xFF6FB7D9);
const Color _stripe = Color(0xFFFFF6E6);
const Color _lining = Color(0xFF3F7F9E);
const Color _shade = Color(0x33203010);

const double _postX = 30;
const double _postTop = -46;
const double _clothX = 26;
const double _clothTop = -36;
const double _sag = 13;
const double _depth = 15;
const double _roundness = 18;
const double _overhang = 9;
const int _stripes = 7;

/// How high the rim of the cloth hangs in its middle.
const double hammockRim = _clothTop + _sag;

const double _swayAngle = 0.035;
const double _swayPeriod = 5;
const Rect _bounds = Rect.fromLTRB(-_postX, -68, _postX, 0);

/// The part of the screen that means a mascot in the hammock.
Rect hammockRect(GardenView view) {
  final foot = view.project(sleepSpotOf(view.world));
  final unit = view.designScale;
  return Rect.fromLTRB(
    foot.dx + _bounds.left * unit,
    foot.dy + _bounds.top * unit,
    foot.dx + _bounds.right * unit,
    foot.dy + _bounds.bottom * unit,
  );
}

/// A cloth between two posts. [paintSleeper] draws in screen units, behind
/// the front of the cloth, with its head to the left if [mirrored].
/// [paintCrown] draws on top of it all.
void paintHammock(
  Canvas canvas,
  GardenView view, {
  required double seconds,
  required Color? light,
  bool mirrored = false,
  void Function()? paintSleeper,
  void Function()? paintCrown,
}) {
  final foot = view.project(sleepSpotOf(view.world));
  final unit = view.designScale;
  final brush = PlantBrush(canvas, light: light);
  canvas
    ..save()
    ..translate(foot.dx, foot.dy)
    ..scale(unit);
  brush.oval(const Offset(0, 1), _postX * 2 + 10, 12, _shade);
  for (final x in const [-_postX, _postX]) {
    brush
      ..inked(_box(x - 3, _postTop, x + 3, 2), _wood)
      ..inked(_box(x - 4.5, _postTop - 3, x + 4.5, _postTop + 1), _woodLit);
  }
  canvas
    ..translate(0, _postTop)
    ..rotate(_swayAngle * math.sin(seconds * 2 * math.pi / _swayPeriod))
    ..translate(0, -_postTop);
  for (final side in const [-1.0, 1.0]) {
    brush.inkedStroke(
      Path()
        ..moveTo(side * _postX, _postTop + 6)
        ..lineTo(side * _clothX, _clothTop),
      _rope,
      2,
    );
  }
  brush.inked(
    _curve(_sag)
      ..quadraticBezierTo(0, _clothTop + 2 * _sag / 3, -_clothX, _clothTop)
      ..close(),
    _lining,
  );
  if (paintSleeper != null) {
    final side = mirrored ? -1.0 : 1.0;
    canvas
      ..save()
      ..scale(side, 1)
      ..clipPath(_aboveRim)
      ..scale(side / unit, 1 / unit)
      ..translate(-foot.dx, -foot.dy);
    paintSleeper();
    canvas.restore();
  }
  brush.fill(_front, _cloth);
  canvas
    ..save()
    ..clipPath(_front);
  const width = _clothX * 2 / _stripes;
  for (var i = 1; i < _stripes; i += 2) {
    brush.fill(
      Path()..addRect(
        Rect.fromLTWH(-_clothX + i * width, _clothTop, width, _depth + _sag),
      ),
      _stripe,
    );
  }
  canvas
    ..restore()
    ..stroke(_front, plantOutline, gardenOutlineWidth);
  brush.inkedStroke(_curve(_sag), _rope, 2.2);
  if (paintCrown != null) {
    canvas
      ..scale(1 / unit)
      ..translate(-foot.dx, -foot.dy);
    paintCrown();
  }
  canvas.restore();
}

/// The curve whose middle hangs [sag] below the ends of the cloth.
Path _curve(double sag) => Path()
  ..moveTo(-_clothX, _clothTop)
  ..quadraticBezierTo(0, _clothTop + 2 * sag, _clothX, _clothTop);

/// The front of the cloth, with a round belly.
final Path _front = _curve(_sag)
  ..cubicTo(
    _roundness,
    _clothTop + (_sag + _depth) * 4 / 3,
    -_roundness,
    _clothTop + (_sag + _depth) * 4 / 3,
    -_clothX,
    _clothTop,
  )
  ..close();

/// Leaves room on the right, where the head lies.
final Path _aboveRim = _curve(_sag)
  ..lineTo(_clothX, _clothTop + _overhang)
  ..lineTo(200, _clothTop + _overhang)
  ..lineTo(200, -300)
  ..lineTo(-200, -300)
  ..lineTo(-200, _postTop)
  ..lineTo(-_postX, _postTop)
  ..close();

Path _box(double left, double top, double right, double bottom) =>
    Path()..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(left, top, right, bottom),
        const Radius.circular(2),
      ),
    );
