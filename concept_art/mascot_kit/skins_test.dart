// Draws the mascots in each skin. Run from the repo root:
// flutter test --no-pub concept_art/mascot_kit/skins_test.dart
// Add --plain-name 'line-up', 'cast pencil' or 'film brush' for one of them.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'cast.dart';
import 'harness.dart';
import 'kit.dart';
import 'skin.dart';
import 'smooth.dart';
import 'wet.dart';

const _folder = 'concept_art/mascot_kit/skins';
const _cell = 400;
const _grown = ['seed4', 'coral4', 'fungi4'];
const _cast = [
  'seed1', 'seed', 'seed3', 'seed4', //
  'coral1', 'coral', 'coral3', 'coral4',
  'fungi1', 'fungi', 'fungi3', 'fungi4',
];

Future<double> _heightOf(String who) async {
  final recorder = PictureRecorder();
  sheets[who]!.draw(Canvas(recorder), sheets[who]!.drawings['rest']!);
  final image = await recorder.endRecording().toImage(_cell, _cell);
  final data = (await image.toByteData())!;
  for (var i = 3; i < data.lengthInBytes; i += 4) {
    if (data.getUint8(i) > 128) return stand.dy - i ~/ (4 * _cell);
  }
  throw StateError(who);
}

/// The first pose of each of [names] in each of [skins], from left to right.
Future<void> _sheet(
  String file,
  List<(String, Skin)> cells,
  int columns,
) async {
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawColor(const Color(0xFFFFFFFF), BlendMode.src);
  for (final (i, (who, style)) in cells.indexed) {
    final walker = Walker(who, await _heightOf(who), acts: true);
    final (_, body) = walker.at(0);
    canvas
      ..save()
      ..translate(
        (i % columns + 0.5) * 2 * _cell,
        (i ~/ columns + 0.875) * 2 * _cell,
      )
      ..scale(who.endsWith('1') ? 3.2 : 2.2)
      ..translate(
        -cellWide / 2 - body.x * walker.unit,
        -groundY - body.z * walker.unit * pitch,
      );
    skin = style;
    walker.paint(canvas, 0);
    skin = Skin.ink;
    canvas.restore();
  }
  final image = await recorder.endRecording().toImage(
    columns * 2 * _cell,
    cells.length ~/ columns * 2 * _cell,
  );
  final data = await image.toByteData(format: ImageByteFormat.png);
  File('$_folder/$file.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
  image.dispose();
}

/// A mascot that walks and waves, with the speed and the slosh of its wet paint.
class _Actor {
  _Actor(this.walker) : _last = (walker.jumpAt * fps).floor() {
    const fine = 4;
    var x = walker.at(0).$2.x;
    var run = 0.0;
    var tip = 0.0;
    var push = 0.0;
    for (var i = 0; i <= _last * fine; i++) {
      final (pose, body) = walker.at(i / (fps * fine));
      final speed = (body.x - x) * fps * fine;
      final before = run;
      x = body.x;
      _top = math.max(_top, speed.abs());
      run += (speed - run) / fps;
      push +=
          (-45 * tip -
              3 * push -
              (run - before) * fps * fine * 0.9 -
              pose.roll * 5) /
          (fps * fine);
      tip += push / (fps * fine);
      _most = math.max(_most, tip.abs());
      if (i % fine == 0) {
        _flows.add(run);
        _tips.add(tip);
      }
    }
  }

  final Walker walker;
  final int _last;
  final List<double> _flows = [];
  final List<double> _tips = [];
  double _top = 0;
  double _most = 0;

  double get seconds => (_last + 1) / fps;

  void draw(Canvas canvas, double t, Skin style) {
    final f = math.min((t * fps).round(), _last);
    final now = f / fps;
    final body = walker.at(now).$2;
    flow = _flows[f] / _top;
    slosh = _tips[f] / _most;
    wet = 4 * math.pi * f / (_last + 1);
    clock = 1.1 + now;
    moved = (ago) {
      final then = walker.at(math.max(now - ago, 0)).$2;
      return Offset(then.x - body.x, (then.z - body.z) * pitch);
    };
    skin = style;
    canvas.scale(_cell / cellWide);
    walker.paint(canvas, now);
    skin = Skin.ink;
  }
}

void main() {
  test('line-up', () async {
    await _sheet('line_up', [
      for (final who in _grown)
        for (final style in Skin.values) (who, style),
    ], Skin.values.length);
  });
  for (final style in Skin.values) {
    test('cast ${style.name}', () async {
      await _sheet('cast_${style.name}', [
        for (final who in _cast) (who, style),
      ], 4);
    });
    test('film ${style.name}', () async {
      final actors = {
        for (final who in _grown)
          who: _Actor(Walker(who, await _heightOf(who), acts: true)),
      };
      await renderFilm('$_folder/${style.name}', [
        for (final MapEntry(key: who, value: actor) in actors.entries)
          Panel(who, (canvas, t) => actor.draw(canvas, t, style), still: 1),
      ], seconds: actors.values.map((a) => a.seconds).reduce(math.max));
    }, timeout: const Timeout(Duration(minutes: 15)));
  }
}
