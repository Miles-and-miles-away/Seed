// Writes the review sheets of a stage. Run from the repo root:
// flutter test --no-pub concept_art/mascot_kit/sheet_test.dart
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'cast.dart';
import 'harness.dart';
import 'kit.dart';

const String _folder = 'concept_art/mascot_kit';
const double _cell = 400;
const double _row = 440;
const double _near = 1.8;
const List<String> _hop = [
  'front', 'rest', 'side', 'back', 'blink', 'crouch', 'rise', 'air', 'land', //
  'dip', 'hiA', 'hiB',
];
const List<String> _walk = [
  'rest', 'blink', 'front', 'waveA', 'waveB', //
  'c1', 'p1', 'c2', 'p2', 't1', 't2',
];

Map<String, String> _names(List<String> all) => {for (final n in all) n: n};
Map<String, String> _round(String name) => {
  for (var a = 0; a < 360; a += 45) '$name$a': '$a',
};

typedef _Cell = (String, String, Pose);

// The keys of stage 2 carry no number.
String _key(String who, int stage) => stage == 2 ? who : '$who$stage';

const List<String> _species = ['seed', 'coral', 'fungi'];

Future<void> _write(String file, int stage, Map<String, String> names) =>
    _grid(file, [
      for (final who in _species.map((w) => _key(w, stage)))
        [
          for (final e in names.entries)
            (e.value, who, sheets[who]!.drawings[e.key]!),
        ],
    ]);

// With [face], each cell shows the part round that point, [_near] times larger.
Future<void> _grid(String file, List<List<_Cell>> rows, {Offset? face}) async {
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawColor(const Color(0xFFFFFFFF), BlendMode.src);
  for (final (j, row) in rows.indexed) {
    for (final (i, (name, who, pose)) in row.indexed) {
      canvas
        ..save()
        ..translate(i * _cell, j * _row)
        ..save();
      if (face != null) {
        canvas
          ..clipRect(const Rect.fromLTRB(8, 40, _cell - 8, _row - 8))
          ..translate(_cell / 2, _row / 2 + 16)
          ..scale(_near)
          ..translate(-face.dx, -face.dy);
      }
      sheets[who]!.draw(canvas, pose);
      canvas
        ..restore()
        ..drawParagraph(
          label(name, align: TextAlign.center),
          Offset(0, face == null ? 402 : 12),
        )
        ..restore();
    }
  }
  final image = await recorder.endRecording().toImage(
    (rows.first.length * _cell).round(),
    (rows.length * _row).round(),
  );
  final data = await image.toByteData(format: ImageByteFormat.png);
  File('$_folder/$file')
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}

final Map<String, Pose Function(Pose)> _faces = {
  'rest': (p) => p,
  'glad': (p) => p.copy(glad: 1),
  'smile': (p) => p.copy(shut: true, open: true),
  'laugh': (p) => p.copy(laugh: 1),
  'wow': (p) => p.copy(wow: 1),
  'wink': (p) => p.copy(wink: 1),
  'gaze left-up': (p) => p.copy(gaze: const Offset(-0.7, -0.7)),
  'gaze right-down': (p) => p.copy(gaze: const Offset(0.7, 0.7)),
  'strong blush': (p) => p.copy(blush: 1),
};

void main() {
  setUpAll(loadLabelFont);
  test('sheets of stage 1', () async {
    await _write('sheet_stage1.png', 1, _names(_hop));
    await _write('rotation_stage1.png', 1, _round('r'));
  });
  test('sheets of stage 2', () async {
    await _write('sheet.png', 2, _names(_walk));
    await _write('rotation.png', 2, _round('r'));
    await _write('rotation_walk.png', 2, _round('w'));
  });
  test('sheets of stage 3', () async {
    await _write('sheet_stage3.png', 3, _names(_walk));
    await _write('rotation_stage3.png', 3, _round('r'));
    await _write('rotation_walk_stage3.png', 3, _round('w'));
  });
  test('sheets of stage 4', () async {
    await _write('sheet_stage4.png', 4, _names(_walk));
    await _write('rotation_stage4.png', 4, _round('r'));
    await _write('rotation_walk_stage4.png', 4, _round('w'));
  });
  test('faces', () async {
    for (var stage = 1; stage <= 4; stage++) {
      await _grid('panel/faces_stage$stage.png', [
        for (final who in _species.map((w) => _key(w, stage)))
          [
            for (final e in _faces.entries)
              (e.key, who, e.value(sheets[who]!.drawings['rest']!)),
          ],
      ], face: Offset(205, stage == 1 ? 285 : 250));
    }
    final rest = sheets['coral']!.drawings['rest']!;
    await _grid('panel/faces_turn.png', [
      for (final (name, value) in [
        ('gaze right', rest.copy(gaze: const Offset(1, 0))),
        ('wink', rest.copy(wink: 1)),
        ('laugh', rest.copy(laugh: 1)),
      ])
        [
          for (final yaw in const [-70, -35, 0, 35, 70])
            ('$name, $yaw', 'coral', value.at(yaw * 1.0)),
        ],
    ], face: const Offset(200, 265));
  });
}
