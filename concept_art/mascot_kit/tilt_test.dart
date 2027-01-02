// Writes panel/gills_tilt.png: the wide caps tipped back in 2 happy poses.
// flutter test --no-pub concept_art/mascot_kit/tilt_test.dart
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'cast.dart';
import 'harness.dart';

const String _out = 'concept_art/mascot_kit/panel/gills_tilt.png';
const double _cell = 640;
const double _head = 50;
const double _zoom = 1.6;
const List<double> _tips = [0, 5, 10, 15, 20];

void main() {
  test('tilt strip', () async {
    await loadLabelFont();
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder)
      ..drawColor(const Color(0xFFFFFFFF), BlendMode.src);
    var row = 0;
    for (final stage in const [3, 4]) {
      final sheet = sheets['fungi$stage']!;
      for (final name in const ['waveB', 'air']) {
        for (final view in const ['front', 'rest']) {
          final yaw = sheet.drawings[view]!.yaw;
          final title =
              '${name == 'air' ? 'jump air' : 'wave'}, yaw ${yaw.round()}';
          for (final (i, tip) in _tips.indexed) {
            canvas
              ..save()
              ..translate(i * _cell, row * (_cell + _head))
              ..drawParagraph(
                label('Stage $stage, $title: ${tip.round()} deg'),
                const Offset(120, 12),
              )
              ..translate(0, _head)
              ..scale(_zoom);
            sheet.draw(canvas, sheet.drawings[name]!.copy(yaw: yaw, tip: tip));
            canvas.restore();
          }
          row++;
        }
      }
    }
    final image = await recorder.endRecording().toImage(
      (_tips.length * _cell).round(),
      (row * (_cell + _head)).round(),
    );
    final data = await image.toByteData(format: ImageByteFormat.png);
    File(_out)
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}
