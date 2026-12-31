import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_rain.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/plant_brush.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/seeds.dart';
import 'package:seed_app/features/garden/presentation/drawn/still_images.dart';

import '../../helpers/test_helpers.dart';

const _side = 240;

PlantHealth _health(int stage, {int witherStep = 0, bool dormant = false}) => (
  stage: stage,
  witherStep: witherStep,
  dormant: dormant,
  wateringsToGrow: 0,
);

final List<PlantHealth> _healths = [
  for (var stage = 1; stage <= plantStageCount; stage++)
    for (var step = 0; step <= witherStepDays.length; step++)
      _health(stage, witherStep: step),
];

Future<Uint8List> _pixels(void Function(Canvas canvas) paint) async {
  final recorder = PictureRecorder();
  paint(Canvas(recorder));
  final image = await recorder.endRecording().toImage(_side, _side);
  final bytes = (await image.toByteData())!.buffer.asUint8List();
  image.dispose();
  return bytes;
}

Future<Uint8List> _plantPixels(
  PlantKind kind,
  PlantHealth health, {
  double time = 0,
  bool dark = false,
  StillImages? images,
}) => _pixels(
  (canvas) => paintPlant(
    canvas..translate(_side / 2, _side * 0.75),
    kind,
    health,
    moment: (time: time, dark: dark, mascotSide: 1),
    images: images,
  ),
);

/// The share of pixels that a viewer can tell apart.
double _difference(Uint8List a, Uint8List b) {
  var changed = 0;
  for (var i = 0; i < a.length; i += 4) {
    var gap = 0;
    for (var channel = 0; channel < 4; channel++) {
      gap = math.max(gap, (a[i + channel] - b[i + channel]).abs());
    }
    if (gap > 24) changed++;
  }
  return changed / (_side * _side);
}

/// Pixels with much more green than red and blue.
int _freshGreen(Uint8List bytes) {
  var count = 0;
  for (var i = 0; i < bytes.length; i += 4) {
    if (bytes[i + 1] - math.max(bytes[i], bytes[i + 2]) > 50) count++;
  }
  return count;
}

/// The box round the ink of one plant in design units.
Future<Rect> _inkOf(PlantKind kind, PlantHealth health) async {
  final bytes = await _plantPixels(kind, health);
  Rect? ink;
  for (var i = 0; i < _side * _side; i++) {
    if (bytes[i * 4 + 3] < 200) continue;
    final dot =
        Offset(i % _side - _side / 2, i ~/ _side - _side * 0.75) &
        const Size(1, 1);
    ink = ink?.expandToInclude(dot) ?? dot;
  }
  return ink!;
}

void main() {
  test('a marked seed paints its symbol on its disc, a bare one does not', () {
    void Function(Canvas) paintOf(PlantKind kind, {required bool marked}) =>
        (canvas) => SeedPortrait(
          kind,
          marked: marked,
        ).paint(canvas, const Size.square(80));
    for (final kind in PlantKind.values) {
      final marked = paintOf(kind, marked: true);
      expect(
        marked,
        paints
          ..something(
            (method, arguments) =>
                method == #drawCircle &&
                (arguments[2] as Paint).color.toARGB32() ==
                    seedMark(kind).disc.toARGB32(),
          )
          ..paragraph(),
        reason: kind.name,
      );
      expect(marked, paintsExactlyCountTimes(#drawParagraph, 1));
      expect(
        paintOf(kind, marked: false),
        paintsExactlyCountTimes(#drawParagraph, 0),
        reason: kind.name,
      );
    }
  });

  test('the symbol of every seed stands out on its disc', () {
    for (final kind in PlantKind.values) {
      final (:disc, :ink, icon: _) = seedMark(kind);
      expect(
        contrastRatio(ink, disc),
        greaterThanOrEqualTo(3),
        reason: kind.name,
      );
    }
  });

  test('a small plant droops further than a big one', () {
    double kept(int stage) =>
        plantTop(PlantKind.gourd, _health(stage, witherStep: 1)).dy /
        plantTop(PlantKind.gourd, _health(stage)).dy;
    expect(kept(1), lessThan(kept(4) - 0.2));
  });

  test('a sprout at rest has no fresh green', () async {
    final dormant = await _plantPixels(
      PlantKind.gourd,
      _health(1, dormant: true),
    );
    final fresh = await _plantPixels(PlantKind.gourd, _health(1));
    expect(_freshGreen(dormant), 0);
    expect(_freshGreen(fresh), greaterThan(0));
  });

  test('the rain leaves out the dry place', () async {
    final view = GardenView.fit(const Size.square(240), GardenWorld());
    Future<Uint8List> rain(Rect dry) => _pixels(
      (canvas) => paintRain(
        canvas,
        view,
        Offset.zero & const Size.square(240),
        dry,
        0.4,
      ),
    );
    expect(
      _difference(await rain(Rect.zero), await rain(Rect.largest)),
      greaterThan(0),
    );
  });

  final images = StillImages();
  tearDownAll(images.dispose);
  for (final kind in PlantKind.values) {
    test('${kind.name} fits its height and reach in every health', () async {
      for (final health in _healths) {
        final ink = await _inkOf(kind, health);
        final top = plantTop(kind, health);
        final reach = plantReach(kind, health);
        // The leaves of a turned plant can stand above its tip.
        expect(
          ink.top,
          health.witherStep == 0
              ? closeTo(top.dy, 5.5)
              : lessThan(top.dy + 5.5),
          reason: 'height at $health',
        );
        expect(
          ink.left,
          greaterThan(-reach - 3),
          reason: 'left reach at $health',
        );
        expect(
          ink.right,
          lessThan(top.dx + reach + 3),
          reason: 'right reach at $health',
        );
      }
    });

    test('${kind.name} changes its look with thirst and night', () async {
      final fresh = await _plantPixels(kind, fullHealth);
      final wilting = await _plantPixels(kind, _health(4, witherStep: 1));
      final dry = await _plantPixels(kind, _health(4, witherStep: 2));
      final night = await _plantPixels(kind, fullHealth, dark: true);
      for (final (a, b) in [(fresh, wilting), (wilting, dry), (fresh, night)]) {
        expect(_difference(a, b), greaterThan(0.01));
      }
    });

    test('${kind.name} shows some life within any 5 seconds', () async {
      // It only turns with the mascot.
      if (kind == PlantKind.sunflower) return;
      for (var from = 0.0; from < 25; from += 2.5) {
        final first = await _plantPixels(kind, fullHealth, time: from);
        var most = 0.0;
        for (var after = 0.25; after <= 5; after += 0.25) {
          final later = await _plantPixels(
            kind,
            fullHealth,
            time: from + after,
          );
          most = math.max(most, _difference(first, later));
        }
        expect(most, greaterThan(0.0005), reason: 'from $from s');
      }
    });

    test('the portrait of ${kind.name} stays inside its box', () async {
      const box = Rect.fromLTWH(60, 60, 112, 112);
      for (final health in [..._healths, _health(1, dormant: true)]) {
        final bytes = await _pixels(
          (canvas) => PlantPortrait(
            kind,
            health,
          ).paint(canvas..translate(box.left, box.top), box.size),
        );
        for (var i = 0; i < _side * _side; i++) {
          final dot = Offset(i % _side + 0.5, (i ~/ _side) + 0.5);
          if (bytes[i * 4 + 3] == 0 || box.contains(dot)) continue;
          fail('ink at $dot for $health');
        }
      }
    });

    test('${kind.name} looks the same from an image', () async {
      for (final dark in const [false, true]) {
        for (final health in _healths) {
          final shapes = await _plantPixels(kind, health, dark: dark);
          final copy = await _plantPixels(
            kind,
            health,
            dark: dark,
            images: images,
          );
          expect(
            _difference(shapes, copy),
            lessThan(0.02),
            reason: '$health, dark: $dark',
          );
        }
      }
    });

    test('${kind.name} fits in its image', () async {
      final images = StillImages();
      for (final health in _healths) {
        final canvas = TestRecordingCanvas();
        paintPlant(canvas, kind, health, images: images);
        final area =
            canvas.invocations
                    .singleWhere(
                      (it) => it.invocation.memberName == #drawImageRect,
                    )
                    .invocation
                    .positionalArguments[2]
                as Rect;
        final ink = await _pixels(
          (canvas) => plantArt(kind).paint(
            PlantBrush(canvas..translate(_side / 2, _side * 0.75)),
            health.stage,
          ),
        );
        for (var i = 0; i < _side * _side; i++) {
          final dot = Offset(
            i % _side + 0.5 - _side / 2,
            i ~/ _side + 0.5 - _side * 0.75,
          );
          if (ink[i * 4 + 3] == 0 || area.contains(dot)) continue;
          fail('ink at $dot for $health');
        }
      }
      images.dispose();
    });

    test('${kind.name} paints at any moment', () {
      for (final dark in const [false, true]) {
        for (final side in const [-1.0, 0.0, 1.0]) {
          for (var time = -20.0; time < 40; time += 0.37) {
            final recorder = PictureRecorder();
            final canvas = Canvas(recorder);
            for (final health in [fullHealth, _health(1, dormant: true)]) {
              paintPlant(
                canvas,
                kind,
                health,
                moment: (time: time, dark: dark, mascotSide: side),
              );
            }
            recorder.endRecording().dispose();
          }
        }
      }
    });
  }
}
