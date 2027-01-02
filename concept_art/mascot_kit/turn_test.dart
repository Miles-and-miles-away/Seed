// ignore_for_file: do_not_use_environment
// The turn check. Run from the repo root, with OUT as an absolute path:
// flutter test --no-pub --plain-name strip --dart-define=OUT=/tmp/a.png \
//   --dart-define=SHOW=seed:rest --dart-define=FROM=30 --dart-define=TO=60 \
//   concept_art/mascot_kit/turn_test.dart
// With --plain-name jumps it writes the changed pixels of each frame to OUT,
// for the pose in SHOW. With --plain-name motion it does this for the film
// frames of STAGE.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'actions.dart';
import 'cast.dart';
import 'kit.dart';

const _out = String.fromEnvironment('OUT');
const _stage = int.fromEnvironment('STAGE', defaultValue: 2);
const _show = String.fromEnvironment('SHOW', defaultValue: 'seed:rest');
const _from = int.fromEnvironment('FROM');
const _to = int.fromEnvironment('TO', defaultValue: 357);
const _step = int.fromEnvironment('STEP', defaultValue: 3);
const _cols = int.fromEnvironment('COLS', defaultValue: 6);
const _cell = int.fromEnvironment('CELL', defaultValue: 400);
// The top of the 400 unit box that the check sees, and its height.
const _top = int.fromEnvironment('TOP');
const _high = int.fromEnvironment('HIGH', defaultValue: 400);

const int _film = 640;
const int _frames = 240;
const int _seen = 48;

Future<ByteData> _frame(String who, Pose pose) async {
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawColor(const Color(0xFFFFFFFF), BlendMode.src)
    ..scale(_film / 400);
  sheets[who]!.draw(canvas, pose);
  final image = await recorder.endRecording().toImage(_film, _film);
  final data = (await image.toByteData())!;
  image.dispose();
  return data;
}

int _changed(ByteData a, ByteData b) {
  final p = a.buffer.asUint8List();
  final q = b.buffer.asUint8List();
  var n = 0;
  const row = _film * 4;
  const from = _top * _film ~/ 400 * row;
  const to = from + _high * _film ~/ 400 * row;
  for (var i = from; i < math.min(to, p.length); i += 4) {
    final d = [for (var j = i; j < i + 3; j++) (p[j] - q[j]).abs()];
    if (d[0] > _seen || d[1] > _seen || d[2] > _seen) n++;
  }
  return n;
}

void main() {
  test('strip', () async {
    final [who, pose] = _show.split(':');
    final sheet = sheets[who]!;
    final yaws = [for (var y = _from; y <= _to; y += _step) y];
    final rows = (yaws.length + _cols - 1) ~/ _cols;
    final high = _cell * _high ~/ 400;
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder)
      ..drawColor(const Color(0xFFFFFFFF), BlendMode.src);
    for (final (i, yaw) in yaws.indexed) {
      final at = Offset(i % _cols * 1.0 * _cell, i ~/ _cols * 1.0 * high);
      canvas
        ..save()
        ..clipRect(at & Size(_cell * 1.0, high * 1.0))
        ..translate(at.dx, at.dy)
        ..scale(_cell / 400)
        ..translate(0, -_top * 1.0);
      final p = sheet.drawings[pose]!;
      sheet.draw(canvas, p.at(Form.wrap(yaw * 1.0)));
      canvas.restore();
    }
    final image = await recorder.endRecording().toImage(
      _cols * _cell,
      rows * high,
    );
    final data = await image.toByteData(format: ImageByteFormat.png);
    File(_out)
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  }, skip: _out.isEmpty);
  test(
    'jumps',
    () async {
      final text = StringBuffer('who,yaw,changed\n');
      final pose = _show.split(':').last;
      for (final who in sheets.keys) {
        if (!sheets[who]!.drawings.containsKey(pose)) continue;
        final turn = sheets[who]!.drawings[pose]!;
        final all = <(int, double)>[];
        final first = await _frame(who, turn.at(0));
        var last = first;
        for (var i = 1; i <= _frames; i++) {
          final yaw = 360 * i / _frames;
          final now = i < _frames
              ? await _frame(who, turn.at(Form.wrap(yaw)))
              : first;
          all.add((_changed(last, now), yaw));
          text.writeln('$who,$yaw,${all.last.$1}');
          last = now;
        }
        all.sort((a, b) => b.$1.compareTo(a.$1));
        debugPrint('$who mid ${all[_frames ~/ 2].$1} top ${all.take(8)}');
      }
      File(_out)
        ..createSync(recursive: true)
        ..writeAsStringSync('$text');
    },
    skip: _out.isEmpty,
    timeout: const Timeout(Duration(minutes: 15)),
  );
  test(
    'motion',
    () async {
      final text = StringBuffer('who,frame,action,from,to,yaw,changed\n');
      for (final who in species) {
        final key = keyOf(who, _stage);
        final reel = reelOf(key);
        // The changes in each group: the same 2 drawings, one after the other.
        final groups = <String, List<(int, int)>>{};
        var last = await _frame(key, reel.first.$2.$2);
        for (var f = 1; f < reel.length; f++) {
          final (_, (was, before)) = reel[f - 1];
          final (action, (name, pose)) = reel[f];
          if (identical(before, pose)) continue;
          final now = await _frame(key, pose);
          final n = _changed(last, now);
          final yaw = pose.yaw.round();
          if (n == 0) continue;
          groups.putIfAbsent('$action $was-$name', () => []).add((n, f));
          text.writeln('$key,$f,$action,$was,$name,$yaw,$n');
          last = now;
        }
        for (final MapEntry(key: group, value: all) in groups.entries) {
          all.sort((a, b) => b.$1.compareTo(a.$1));
          debugPrint(
            '$key $group n ${all.length} mid ${all[all.length ~/ 2].$1} '
            'top ${all.take(5)}',
          );
        }
      }
      File(_out)
        ..createSync(recursive: true)
        ..writeAsStringSync('$text');
    },
    skip: _out.isEmpty,
    timeout: const Timeout(Duration(minutes: 15)),
  );
}
