// Renders a cast of characters to a film, a still and a look picture.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/services.dart';

/// Draws one panel in a 400 x 400 box at [seconds] from the start of the film.
typedef Draw = void Function(Canvas canvas, double seconds);

class Panel {
  const Panel(this.name, this.draw, {this.still = 6});

  final String name;
  final Draw draw;

  /// The time of this panel in the still picture.
  final double still;
}

const int fps = 24;
const int _stillCell = 900;
const String _ffmpeg = '/opt/homebrew/bin/ffmpeg';

const String _font = '/System/Library/Fonts/Helvetica.ttc';

/// The place of an action name in the film.
const Offset labelAt = Offset(10, 8);

Future<void> loadLabelFont() {
  final bytes = File(_font).readAsBytesSync();
  return (FontLoader(
    'Label',
  )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
}

Paragraph label(
  String text, {
  TextAlign align = TextAlign.left,
  Color color = const Color(0xFF000000),
  double size = 22,
}) =>
    (ParagraphBuilder(ParagraphStyle(textAlign: align))
          ..pushStyle(
            TextStyle(color: color, fontFamily: 'Label', fontSize: size),
          )
          ..addText(text))
        .build()
      ..layout(const ParagraphConstraints(width: 400));

Future<void> _shot(
  String path,
  List<Panel> panels,
  int cell,
  double Function(Panel) time,
) async {
  final cols = math.min(panels.length, 4);
  final rows = (panels.length + cols - 1) ~/ cols;
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawColor(const Color(0xFFFFFFFF), BlendMode.src);
  for (final (i, panel) in panels.indexed) {
    final to = Rect.fromLTWH(
      cell * (i % cols).toDouble(),
      cell * (i ~/ cols).toDouble(),
      cell.toDouble(),
      cell.toDouble(),
    );
    canvas
      ..save()
      ..clipRect(to)
      ..translate(to.left, to.top)
      ..scale(cell / 400);
    panel.draw(canvas, time(panel));
    canvas.restore();
  }
  final image = await recorder.endRecording().toImage(cols * cell, rows * cell);
  if (cell == _stillCell) {
    final raw = (await image.toByteData())!;
    for (var i = 0; i < panels.length; i++) {
      for (final (dx, dy) in _corners(cell)) {
        final x = cell * (i % cols) + dx;
        final y = cell * (i ~/ cols) + dy;
        if (raw.getUint32((y * cols * cell + x) * 4) != 0xFFFFFFFF) {
          throw StateError('${panels[i].name}: background is not white');
        }
      }
    }
  }
  final data = await image.toByteData(format: ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
  image.dispose();
}

/// Writes still.png and frames/ to [folder], and the film to [film] or to
/// film.mp4 there.
///
/// With `--dart-define=AT=<seconds>` it writes only look.png: all panels at
/// that time, 900 px each.
Future<void> renderFilm(
  String folder,
  List<Panel> panels, {
  double seconds = 8,
  String? film,
}) async {
  // ignore: do_not_use_environment
  const at = String.fromEnvironment('AT');
  if (at.isNotEmpty) {
    await _shot(
      '$folder/look.png',
      panels,
      _stillCell,
      (_) => double.parse(at),
    );
    return;
  }
  final cell = math.min(720, 1920 ~/ math.min(panels.length, 4)) ~/ 2 * 2;
  final frames = Directory('$folder/frames');
  if (frames.existsSync()) frames.deleteSync(recursive: true);
  for (var f = 0; f < seconds * fps; f++) {
    final name = f.toString().padLeft(4, '0');
    await _shot('${frames.path}/$name.png', panels, cell, (_) => f / fps);
  }
  await _shot('$folder/still.png', panels, _stillCell, (p) => p.still);
  final result = Process.runSync(_ffmpeg, [
    '-y',
    '-loglevel',
    'error',
    '-framerate',
    '$fps',
    '-i',
    '${frames.path}/%04d.png',
    '-pix_fmt',
    'yuv420p',
    '-crf',
    '6',
    film ?? '$folder/film.mp4',
  ]);
  if (result.exitCode != 0) throw StateError('${result.stderr}');
}

List<(int, int)> _corners(int cell) => [
  for (final x in [2, cell - 3])
    for (final y in [2, cell - 3]) (x, y),
];
