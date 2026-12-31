import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';

typedef _Sky = ({Color top, Color bottom, Color farHill, Color hill});

const _Sky _day = (
  top: Color(0xFFBFE5F5),
  bottom: Color(0xFFEFF8E4),
  farHill: Color(0xFFCDE8C2),
  hill: Color(0xFFB5DCA2),
);
const _Sky _night = (
  top: Color(0xFF141F46),
  bottom: Color(0xFF263B69),
  farHill: Color(0xFF283F68),
  hill: Color(0xFF22355C),
);

const Color _sun = Color(0xFFFFE08A);
const Color _moon = Color(0xFFF4F0D8);
const Color _cloud = Color(0xB3FFFFFF);

const int _starSeed = 11;

/// Paints again only for another world or theme.
abstract class StillPainter extends CustomPainter {
  const StillPainter({required this.view, required this.dark});

  final GardenView view;
  final bool dark;

  @override
  bool shouldRepaint(StillPainter oldDelegate) =>
      oldDelegate.view.size != view.size ||
      oldDelegate.view.world.home != view.world.home ||
      !mapEquals(oldDelegate.view.world.sizes, view.world.sizes) ||
      oldDelegate.dark != dark;
}

/// The sky and the hills behind the garden.
class GardenSkyPainter extends StillPainter {
  const GardenSkyPainter({required super.view, required super.dark});

  @override
  void paint(Canvas canvas, Size size) {
    _paintSky(canvas, size);
    if (dark) _paintMoon(canvas, size.width);
  }

  double get _horizon => view.top + view.tileHeight * 1.5;

  Offset _light(double width) => Offset(width * 0.84, _horizon * 0.3);

  void _paintMoon(Canvas canvas, double w) {
    final light = _light(w);
    Path disc(Offset centre, double radius) =>
        Path()..addOval(Rect.fromCircle(center: centre, radius: radius));
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        disc(light, w * 0.055),
        disc(light + Offset(-w * 0.024, -w * 0.012), w * 0.047),
      ),
      Paint()..color = _moon,
    );
  }

  void _paintSky(Canvas canvas, Size size) {
    final sky = dark ? _night : _day;
    final area = Offset.zero & size;
    canvas.drawRect(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [sky.top, sky.bottom],
          stops: const [0, 0.6],
        ).createShader(area),
    );
    final w = size.width;
    final horizon = _horizon;
    if (dark) {
      final random = math.Random(_starSeed);
      for (var i = 0; i < 26; i++) {
        final at = Offset(
          random.nextDouble() * w,
          random.nextDouble() * horizon,
        );
        canvas.drawCircle(
          at,
          0.6 + random.nextDouble(),
          Paint()..color = _moon,
        );
      }
    } else {
      canvas.drawCircle(_light(w), w * 0.055, Paint()..color = _sun);
      _paintCloud(canvas, Offset(w * 0.2, horizon * 0.34), w * 0.05);
      _paintCloud(canvas, Offset(w * 0.6, horizon * 0.16), w * 0.035);
    }
    canvas
      ..oval(
        Offset(w * 0.82, horizon + w * 0.2),
        w * 1.1,
        w * 0.62,
        sky.farHill,
      )
      ..oval(Offset(w * 0.3, horizon + w * 0.5), w * 2.2, w * 0.9, sky.hill)
      ..drawRect(
        Rect.fromLTRB(0, horizon + w * 0.5, w, size.height),
        Paint()..color = sky.hill,
      );
  }

  void _paintCloud(Canvas canvas, Offset at, double r) {
    final cloud = Path()
      ..addOval(Rect.fromCircle(center: at, radius: r))
      ..addOval(
        Rect.fromCircle(center: at + Offset(r * 1.1, r * 0.3), radius: r * 0.7),
      )
      ..addOval(
        Rect.fromCircle(
          center: at + Offset(-r * 1.1, r * 0.35),
          radius: r * 0.65,
        ),
      );
    canvas.drawPath(cloud, Paint()..color = _cloud);
  }
}
