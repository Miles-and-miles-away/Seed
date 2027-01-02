// Colour from layers of pencil strokes on white paper.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';
import 'kit.dart';
import 'skin.dart';

const double _tile = 128;
const double _fine = 4;

Image _sheet(int seed, int count, double len, double wide, double tooth) {
  final random = math.Random(seed);
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder)..scale(_fine);
  double some(double a, double b) => a + (b - a) * random.nextDouble();
  void wrapped(Offset at, double r, void Function(Offset) draw) {
    for (var x = -1; x <= 1; x++) {
      for (var y = -1; y <= 1; y++) {
        final to = at + Offset(x * _tile, y * _tile);
        if (Offset(_tile / 2, _tile / 2).translate(-to.dx, -to.dy).distance <
            _tile * 0.75 + r) {
          draw(to);
        }
      }
    }
  }

  if (count == 0) canvas.drawColor(const Color(0xFFFFFFFF), BlendMode.src);
  for (var i = 0; i < count; i++) {
    final way = Offset.fromDirection(
      -math.pi / 3.2 + some(-0.1, 0.1),
      some(0.5, 1) * len,
    );
    final bow = Offset(-way.dy, way.dx) * some(0.02, 0.09);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..color = Color.fromRGBO(255, 255, 255, some(0.15, 0.48))
      ..strokeWidth = some(0.55, 1) * wide
      ..strokeCap = StrokeCap.round;
    wrapped(Offset(some(0, _tile), some(0, _tile)), len, (at) {
      final mid = at + way / 2 + bow;
      final end = at + way;
      canvas.drawPath(
        Path()
          ..moveTo(at.dx, at.dy)
          ..quadraticBezierTo(mid.dx, mid.dy, end.dx, end.dy),
        paint,
      );
    });
  }
  for (var i = 0; i < 15000; i++) {
    final r = some(0.2, 0.52);
    final paint = Paint()
      ..blendMode = BlendMode.dstOut
      ..color = Color.fromRGBO(0, 0, 0, some(0.2, 1) * tooth);
    wrapped(
      Offset(some(0, _tile), some(0, _tile)),
      r,
      (at) => canvas.drawCircle(at, r, paint),
    );
  }
  const px = _tile * _fine;
  return recorder.endRecording().toImageSync(px.round(), px.round());
}

final Image _even = _sheet(11, 2900, 17, 1.05, 0.6);
final Image _firm = _sheet(12, 2100, 14, 1.15, 0.5);
final Image _lead = _sheet(13, 0, 0, 0, 0.5);

Paint _lay(Image tile, Color c, Offset at, [double turn = 0, double big = 1]) {
  final fine = _fine / big;
  final to = at + Offset(boil * 37.0 % _tile, boil * 53.0 % _tile);
  return Paint()
    ..blendMode = BlendMode.multiply
    ..colorFilter = ColorFilter.mode(c, BlendMode.srcIn)
    ..shader = ImageShader(
      tile,
      TileMode.repeated,
      TileMode.repeated,
      Float64List.fromList([
        math.cos(turn) / fine, math.sin(turn) / fine, 0, 0, //
        -math.sin(turn) / fine, math.cos(turn) / fine, 0, 0,
        0, 0, 1, 0, to.dx, to.dy, 0, 1,
      ]),
      filterQuality: FilterQuality.medium,
    );
}

/// Turns the hue of [c] at most [by] degrees to [goal].
Color _toward(Color c, double goal, double by, double up) {
  final hsl = HSL.of(c);
  final way = (goal - hsl.h + 540) % 360 - 180;
  return hsl.moved(way.clamp(-by, by), up);
}

Color lighter(Color c) => _toward(c, 55, HSL.of(c).l > 0.8 ? 0 : 9, 0.07);

/// The next darker pencil: a cooler neighbour of [c].
Color darker(Color c) {
  final pale = HSL.of(c).l > 0.8;
  return _toward(c, 262, pale ? 10 : 24, pale ? -0.2 : -0.14);
}

/// Bark and stems get strokes along them, and a dome gets strokes over it.
double wayOf(Color c) {
  final HSL(:h, :l) = HSL.of(c);
  return switch (h) {
    > 12 && < 50 => l > 0.8 ? -0.5 : -0.56,
    > 235 && < 270 => -0.3,
    < 12 || > 350 => -0.34,
    _ => 0.1,
  };
}

/// The line of a part: a dark pencil of the same family.
Color lineFor(Color c) => _toward(c, 262, 8, HSL.of(c).l > 0.8 ? -0.2 : -0.08);

/// Pigment that a finger spreads on the paper, with no end that you can see.
void rub(Canvas canvas, Path path, Color c, double k) {
  final at = path.getBounds().center;
  canvas.drawPath(
    path.shift(toLight * -1.2 * k),
    _lay(_lead, lighter(c).withValues(alpha: 0.3), at, 0, 1.3)
      ..blendMode = BlendMode.srcOver
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 1.7 * k),
  );
}

void rougeOn(Canvas canvas, Path path, Color c, double alpha) {
  final at = path.getBounds().center;
  for (final (tile, turn) in [(_even, -0.3), (_firm, 0.1)]) {
    canvas.drawPath(
      path,
      _lay(tile, c.withValues(alpha: alpha * 0.8), at, turn)
        ..blendMode = BlendMode.srcOver
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6),
    );
  }
}
