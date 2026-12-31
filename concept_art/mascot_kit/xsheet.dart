// The exposure sheet: which drawing shows on each frame, and where.
import 'dart:io';
import 'dart:ui';

import 'harness.dart';

/// One row of a sheet: the drawing, its frames, its place in film pixels.
///
/// The place is the x of the root on the ground. 320 is the middle.
class X {
  const X(this.drawing, this.frames, this.x);
  final String drawing;
  final int frames;
  final int x;
}

const double _pixel = 0.625;
const int _cel = 640;

/// Shows the named drawings of one character by the rows of its sheet.
///
/// [P] is the data of one drawing, for example a pose.
class Sheet<P> {
  Sheet(this.draw, this.drawings, this.rows);

  final void Function(Canvas, P) draw;
  final Map<String, P> drawings;
  final List<X> rows;
  final Map<String, Image> _cels = {};

  X rowAt(double seconds) {
    var f = (seconds * fps + 0.001).floor();
    for (final r in rows) {
      if (f < r.frames) return r;
      f -= r.frames;
    }
    return rows.last;
  }

  /// A drawing is painted one time for the film. Then it only moves.
  Image _celOf(String name) => _cels.putIfAbsent(name, () {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder)..scale(1 / _pixel);
    draw(canvas, drawings[name] as P);
    return recorder.endRecording().toImageSync(_cel, _cel);
  });

  void paint(Canvas canvas, double seconds) {
    final row = rowAt(seconds);
    final scale = canvas.getTransform()[0];
    if ((scale * _pixel - 1).abs() < 1e-6) {
      canvas
        ..save()
        ..scale(_pixel)
        ..drawImage(_celOf(row.drawing), Offset(row.x - 320, 0), Paint())
        ..restore();
      return;
    }
    canvas
      ..save()
      ..translate((row.x - 320) * _pixel, 0);
    draw(canvas, drawings[row.drawing] as P);
    canvas.restore();
  }

  /// Writes a light table to [path]: the [names] in a grid, [cell] px each.
  ///
  /// A name can carry a place: `cL@100`. With [onion] all names share one
  /// cell, half transparent, to compare places and shapes.
  Future<void> table(
    String path,
    List<String> names, {
    int cell = 600,
    int cols = 4,
    bool onion = false,
  }) async {
    final wide = onion ? 1 : (names.length < cols ? names.length : cols);
    final high = onion ? 1 : (names.length + wide - 1) ~/ wide;
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder)
      ..drawColor(const Color(0xFFFFFFFF), BlendMode.src);
    for (final (i, n) in names.indexed) {
      final parts = n.split('@');
      final pose = drawings[parts[0]];
      if (pose == null) throw StateError('no drawing ${parts[0]}');
      final dx = parts.length > 1 ? (int.parse(parts[1]) - 320) * _pixel : 0.0;
      canvas
        ..save()
        ..translate(
          onion ? 0 : cell * (i % wide).toDouble(),
          onion ? 0 : cell * (i ~/ wide).toDouble(),
        )
        ..scale(cell / 400);
      if (onion) {
        canvas.saveLayer(null, Paint()..color = const Color(0x70FFFFFF));
      }
      canvas.translate(dx, 0);
      draw(canvas, pose);
      if (onion) canvas.restore();
      canvas.restore();
    }
    final image = await recorder.endRecording().toImage(
      wide * cell,
      high * cell,
    );
    final data = await image.toByteData(format: ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  }
}
