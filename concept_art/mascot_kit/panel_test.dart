// ignore_for_file: do_not_use_environment
// Writes one comparison sheet: 3 species, 4 stages, rest and wave.
// flutter test --no-pub --dart-define=OUT=<png> <this file>
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'cast.dart';
import 'kit.dart' show stand;

const String _out = String.fromEnvironment('OUT');
final double _groundY = stand.dy;

void _draw(Canvas canvas, String who, int stage, {required bool wave}) {
  final sheet = sheets[stage == 2 ? who : '$who$stage']!;
  final front = sheet.drawings['front']!;
  final pose = sheet.drawings[stage == 1 ? 'hiA' : 'waveB']!;
  sheet.draw(canvas, wave ? pose.at(front.yaw) : front);
}

const double _wide = 480;
const double _high = 400;
const double _left = 110;
const double _head = 60;
const double _ground = 372;
const Color _white = Color(0xFFFFFFFF);
const List<String> _species = ['seed', 'coral', 'fungi'];

// Figure heights above the ground line in px. The low cap of fungi 4 needs less.
const Map<String, List<double>> _heights = {
  'seed': [160, 230, 280, 320],
  'coral': [160, 230, 280, 320],
  'fungi': [160, 230, 280, 292],
};

/// The size of the figure at rest: from the ground to the top of its middle.
Future<double> _measure(String who, int stage) async {
  const size = 1200;
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawColor(_white, BlendMode.src)
    ..scale(size / 400);
  _draw(canvas, who, stage, wave: false);
  final image = await recorder.endRecording().toImage(size, size);
  final data = (await image.toByteData())!;
  final ground = (_groundY * size / 400).round();
  for (var y = 0; y < ground; y++) {
    for (var x = size ~/ 2 - 45; x < size ~/ 2 + 45; x++) {
      if (data.getUint32((y * size + x) * 4) != 0xFFFFFFFF) {
        return (ground - y) * 400 / size;
      }
    }
  }
  throw StateError('$who $stage is empty');
}

void _label(Canvas canvas, String text, Offset at, double width) {
  final builder = ParagraphBuilder(ParagraphStyle(textAlign: TextAlign.center))
    ..pushStyle(
      TextStyle(
        color: const Color(0xFF777777),
        fontFamily: 'Label',
        fontSize: 28,
      ),
    )
    ..addText(text);
  canvas.drawParagraph(
    builder.build()..layout(ParagraphConstraints(width: width)),
    at,
  );
}

void main() {
  test('panel sheet', () async {
    final font = File('/System/Library/Fonts/Helvetica.ttc').readAsBytesSync();
    await (FontLoader(
      'Label',
    )..addFont(Future.value(ByteData.sublistView(font)))).load();
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder)..drawColor(_white, BlendMode.src);
    for (var stage = 1; stage <= 4; stage++) {
      final x = _left + (stage - 1) * 2 * _wide;
      _label(canvas, 'Stage $stage', Offset(x, 18), 2 * _wide);
    }
    for (final (j, who) in _species.indexed) {
      final top = _head + j * _high;
      final name = '${who[0].toUpperCase()}${who.substring(1)}';
      _label(canvas, name, Offset(0, top + _high / 2 - 16), _left);
      for (var stage = 1; stage <= 4; stage++) {
        final natural = await _measure(who, stage);
        final scale = _heights[who]![stage - 1] / natural;
        // ignore: avoid_print
        print('$who $stage natural $natural scale $scale');
        for (final wave in const [false, true]) {
          final col = (stage - 1) * 2 + (wave ? 1 : 0);
          final cell = Rect.fromLTWH(_left + col * _wide, top, _wide, _high);
          canvas
            ..save()
            ..clipRect(cell)
            ..translate(cell.center.dx, top + _ground)
            ..scale(scale)
            ..translate(-200, -_groundY);
          _draw(canvas, who, stage, wave: wave);
          canvas.restore();
        }
      }
    }
    final image = await recorder.endRecording().toImage(
      (_left + 8 * _wide).round(),
      (_head + 3 * _high).round(),
    );
    final raw = (await image.toByteData())!;
    void white(double x, double y) => expect(
      raw.getUint32((y.toInt() * image.width + x.toInt()) * 4),
      0xFFFFFFFF,
      reason: 'a drawing touches the cell edge at $x, $y',
    );
    for (var i = 0; i <= 8; i++) {
      for (var y = _head; y < _head + 3 * _high; y++) {
        white(_left + i * _wide - (i == 0 ? 0 : 1), y);
      }
    }
    for (var j = 0; j <= 3; j++) {
      for (var x = _left; x < _left + 8 * _wide; x++) {
        white(x, _head + j * _high - (j == 0 ? 0 : 1));
      }
    }
    final data = await image.toByteData(format: ImageByteFormat.png);
    File(_out)
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}
