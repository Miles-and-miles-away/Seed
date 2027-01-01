import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/core/theme/app_theme.dart';
import 'package:seed_app/features/mascot/data/mascot_species_loader.dart';
import 'package:seed_app/features/mascot/data/models/mascot_species_model.dart';
import 'package:seed_app/features/mascot/presentation/drawn/coral_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gestures.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart';
import 'package:seed_app/features/mascot/presentation/drawn/sprout_painter.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_image.dart';

import '../../../../helpers/test_helpers.dart';

final _keyPoses = <String, MascotPose>{
  'rest': const MascotPose(),
  'half blink': const MascotPose(eyeOpen: 0.45),
  'shut': const MascotPose(eyeOpen: 0),
  'look left': const MascotPose(gaze: Offset(-1, 0)),
  'look up right': const MascotPose(gaze: Offset(0.8, -0.8)),
  'look down': const MascotPose(gaze: Offset(0, 1)),
  'smile': const MascotPose(smile: 1),
  'wave': wave(const MascotPose(), 0.5),
  'wink': const MascotPose(wink: 1, smile: 0.6),
  'hop crouch': hop(const MascotPose(), _hopTakeoff - 0.01),
  'hop air': hop(const MascotPose(), _hopPeak),
};

// Routine frames: checked for geometry, kept out of the goldens.
final _celebrationPoses = <String, MascotPose>{
  for (var beat = 0; beat < 4; beat++)
    'dance beat ${beat / 2}': dance(
      const MascotPose(),
      danceBeatSeconds * (2 + beat / 2),
    ),
  'cheer up': cheer(const MascotPose(), 1.25 / cheerHz),
  'cheer down': cheer(const MascotPose(), 1.75 / cheerHz),
  'evolve gasp': evolve(const MascotPose(), evolveGaspSeconds / 2),
  'evolve crouch': evolve(const MascotPose(), evolveGaspSeconds + 0.17),
  'hatch asleep': hatch(const MascotPose(), 0.3),
  for (var step = 0; step < 4; step++)
    'stroll $step': stroll(const MascotPose(), step / 4 / strollStepsPerSecond),
  for (final progress in [0.3, 0.5, 0.7]) ...{
    'sow $progress': sow(const MascotPose(), progress),
    'pour $progress': pour(const MascotPose(), progress),
  },
  'hatch look': hatch(const MascotPose(), 1.5),
  'hatch gasp': hatch(const MascotPose(), hatchGaspSeconds - 0.3),
  for (final frame in _hopWiggleFrames)
    'hop wiggle $frame': hop(const MascotPose(), frame / 60 / hopSeconds),
  for (final breath in [0.25, 0.75])
    'sleep breath $breath': sleep(
      const MascotPose(),
      sleepBreathSeconds * (1 + breath),
    ),
  for (var i = 1; i < 10; i++)
    'sleep zzz $i': sleep(const MascotPose(), sleepBreathSeconds / 4 + i / 2),
  for (final side in [-1.0, 1.0])
    for (var i = 0; i < 6; i++)
      'nuzzle $side $i': nuzzle(
        MascotPose(gaze: Offset(side, 0), squash: 0.016),
        1 + i * 0.25,
      ),
  for (final entry in _oneShots.entries)
    for (var i = 1; i < 10; i++)
      '${entry.key} $i': entry.value(const MascotPose(squash: 0.016), i / 10),
};

const _oneShots = <String, MascotRoutine>{
  'wink': wink,
  'yawn': yawn,
  'giggle': giggle,
  'look around': lookAround,
  'hum': hum,
  'nod': nod,
  'grow': grow,
  'proud': proud,
  'sparkle': sparkle,
  'rustle': rustle,
  'spore puff': sporePuff,
  'fish dart': fishDart,
};

const _gestureSpecies = {
  'rustle': 'seed',
  'spore puff': 'fungi',
  'fish dart': 'coral',
};

// The light behind the mascot reaches past the box, so it is left out.
Map<String, MascotPose> _geometryPoses(String speciesId) => {
  ..._keyPoses,
  for (final entry in _celebrationPoses.entries)
    if (_gestureSpecies.entries.every(
      (own) => own.value == speciesId || !entry.key.startsWith(own.key),
    ))
      entry.key: entry.value.copyWith(glow: 0),
};

const _hopTakeoff = hopCrouchFrames / 60 / hopSeconds;
const _hopPeak =
    (hopCrouchFrames + (hopRiseFrames + hopFallFrames) / 4) / 60 / hopSeconds;
const _hopWiggleFrames = [20, 24, 28, 32, 36, 40];
const _stages = [1, 2, 3, 4];
const _heroSize = 120.0;
const _thumbSize = 48.0;
const _portraitSize = 260.0;
const _thumbPoses = ['rest', 'smile', 'wave'];
const _portraitPoses = ['rest', 'smile', 'wave', 'wink'];
const _sheetSize = Size(1580, 600);
const _portraitSheetSize = Size(1200, 1200);
const _magicScale = 2.0;
final _lineUpSize = Size(drawnSpeciesIds.length * 520, 460);
const _opaque = 128;
const _pixelsPerUnit = 2;
const _light = 160;
const _eyeSamples = 32;
const _clearanceStep = 0.05;
const _minEyeClearance = 0.3;
const _minGazeClearance = 0.2;
const _minHandClearance = 0.35;
const _fishReach = [
  Offset(-8.5, -3.4),
  Offset(-8.5, 3.4),
  Offset(8.5, -3.4),
  Offset(8.5, 3.4),
];

const _flatAlpha = 0x80;
final _inkPixels = DrawnMascotPainter.inkShift * _pixelsPerUnit.toDouble();

class _FlatPainter extends SproutPainter {
  const _FlatPainter({required super.pose}) : super(stage: 1);

  @override
  void paintBody(Canvas canvas) =>
      canvas.drawPaint(Paint()..color = const Color(_flatAlpha << 24));
}

class _Raster {
  _Raster(this.side, this.rgba);

  final int side;
  final ByteData rgba;

  int colourAt(Offset unit) {
    final x = (unit.dx * _pixelsPerUnit).round();
    final y = (unit.dy * _pixelsPerUnit).round();
    return rgba.getUint32((y * side + x) * 4);
  }

  bool opaque(int x, int y) => rgba.getUint8((y * side + x) * 4 + 3) >= _opaque;

  bool light(int x, int y) => rgba.getUint8((y * side + x) * 4 + 2) >= _light;

  Iterable<int> get _range => Iterable.generate(side);

  int get lowestRow => _range.lastWhere((y) => _range.any((x) => opaque(x, y)));

  int get highestRow =>
      _range.firstWhere((y) => _range.any((x) => opaque(x, y)));

  bool get touchesBorder => _range.any(
    (i) =>
        opaque(i, 0) ||
        opaque(i, side - 1) ||
        opaque(0, i) ||
        opaque(side - 1, i),
  );
}

Future<_Raster> _rasterise(WidgetTester tester, CustomPainter painter) async {
  const side = DrawnMascotPainter.designSize * _pixelsPerUnit;
  final recorder = ui.PictureRecorder();
  painter.paint(Canvas(recorder), const Size.square(side));
  final picture = recorder.endRecording();
  final rgba = await tester.runAsync(() async {
    final image = await picture.toImage(side.toInt(), side.toInt());
    final bytes = await image.toByteData();
    image.dispose();
    return bytes;
  });
  picture.dispose();
  return _Raster(side.toInt(), rgba!);
}

// The clear space between a hand and the body, which paints over the
// arms, in arm lengths. The body transform moves the arms too, so the
// check leaves it out.
double _handClearance(DrawnMascotPainter painter, Offset hand) {
  bool clear(double gap) => Iterable<int>.generate(_eyeSamples).every((i) {
    final angle = i * 2 * math.pi / _eyeSamples;
    final reach = Offset(math.cos(angle), math.sin(angle)) * gap;
    return !painter.bodyOutline.contains(hand + reach);
  });

  var gap = 0.0;
  while (clear(gap + _clearanceStep)) {
    gap += _clearanceStep;
  }
  return gap / painter.rig.armLength;
}

// The clear space between the eyes and the body outline, in eye widths.
double _eyeClearance(DrawnMascotPainter painter) {
  bool clear(double gap) => painter.eyeBounds.every((eye) {
    final grown = eye.inflate(gap);
    return Iterable<int>.generate(_eyeSamples).every((i) {
      final angle = i * 2 * math.pi / _eyeSamples;
      final reach = Offset(
        math.cos(angle) * grown.width / 2,
        math.sin(angle) * grown.height / 2,
      );
      return painter.bodyOutline.contains(grown.center + reach);
    });
  });

  var gap = 0.0;
  while (clear(gap + _clearanceStep)) {
    gap += _clearanceStep;
  }
  return gap / painter.rig.eyeSize;
}

// The longer of the two legs between the ground and the posed bottom.
double _visibleLeg(DrawnMascotPainter painter) {
  final outline = painter.bodyOutline.transform(
    (painter.bodyTransform..multiply(painter.hipTransform)).storage,
  );
  double leg(double side) {
    final x = DrawnMascotPainter.designSize / 2 + side * painter.rig.footX;
    var y = DrawnMascotPainter.groundY;
    while (y > 0 && !outline.contains(Offset(x, y))) {
      y -= _clearanceStep;
    }
    return DrawnMascotPainter.groundY - y;
  }

  return math.max(leg(-1), leg(1));
}

Widget _cell(DrawnMascotPainter painter, double size, String label) => Column(
  mainAxisSize: MainAxisSize.min,
  children: [
    CustomPaint(size: Size.square(size), painter: painter),
    Text(label),
  ],
);

Widget _band(Brightness brightness, List<Widget> rows) {
  final scheme = appTheme(brightness).colorScheme;
  return Expanded(
    child: ColoredBox(
      color: scheme.primaryContainer,
      child: DefaultTextStyle(
        style: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 12,
          color: scheme.onPrimaryContainer,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: rows,
        ),
      ),
    ),
  );
}

Future<void> _expectMagic(
  WidgetTester tester,
  Size size,
  List<Widget> bands,
  String file,
) async {
  sizeViewport(tester, size: size * _magicScale);
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: RepaintBoundary(
        child: FittedBox(
          child: SizedBox.fromSize(
            size: size,
            child: Column(children: bands),
          ),
        ),
      ),
    ),
  );
  await expectLater(
    find.byType(RepaintBoundary).first,
    matchesGoldenFile('goldens/$file'),
  );
}

Widget _spread(List<Widget> cells) => Row(
  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
  crossAxisAlignment: CrossAxisAlignment.end,
  children: cells,
);

void main() {
  setUpAll(loadTestFonts);

  // Anti-aliasing differs per platform; the goldens are macOS renders.
  group('approved look', skip: !Platform.isMacOS, () {
    testWidgets('the cast line-up', (tester) async {
      await _expectMagic(tester, _lineUpSize, [
        for (final brightness in Brightness.values.reversed)
          _band(brightness, [
            for (final size in [_heroSize, _thumbSize])
              _spread([
                for (final speciesId in drawnSpeciesIds)
                  for (final stage in _stages)
                    _cell(
                      drawnMascotPainter(speciesId, stage),
                      size,
                      size == _heroSize
                          ? '$speciesId $stage'
                          : '${size.toInt()} dp',
                    ),
              ]),
          ]),
      ], 'cast_line_up.png');
    });

    for (final speciesId in drawnSpeciesIds) {
      testWidgets('the $speciesId contact sheet', (tester) async {
        await _expectMagic(tester, _sheetSize, [
          _band(Brightness.light, [
            for (final stage in _stages)
              _spread([
                Text('stage $stage'),
                for (final pose in _keyPoses.entries)
                  _cell(
                    drawnMascotPainter(speciesId, stage, pose.value),
                    _heroSize,
                    pose.key,
                  ),
                for (final pose in _thumbPoses)
                  _cell(
                    drawnMascotPainter(speciesId, stage, _keyPoses[pose]!),
                    _thumbSize,
                    '${_thumbSize.toInt()} dp',
                  ),
              ]),
          ]),
        ], '${speciesId}_contact_sheet.png');
      });

      testWidgets('the $speciesId portrait sheet', (tester) async {
        await _expectMagic(tester, _portraitSheetSize, [
          _band(Brightness.light, [
            for (final stage in _stages)
              _spread([
                for (final pose in _portraitPoses)
                  _cell(
                    drawnMascotPainter(speciesId, stage, _keyPoses[pose]!),
                    _portraitSize,
                    'stage $stage $pose',
                  ),
              ]),
          ]),
        ], '${speciesId}_portrait_sheet.png');
      });
    }
  });

  test('the front view keeps its hands and feet', () {
    const pose = MascotPose(armL: 0.3, armR: -0.2, kickL: 0.5);
    final joints = drawnMascotPainter('coral', 3, pose).joints;
    for (final (joint, place) in [
      (joints.handL, const Offset(11.3, 70.3)),
      (joints.handR, const Offset(85.8, 76.1)),
      (joints.footL, const Offset(37.3, 93.5)),
      (joints.footR, const Offset(61.5, 96)),
    ]) {
      expect((joint - place).distance, lessThan(0.1));
    }
  });

  for (final id in drawnSpeciesIds) {
    test('$id closes its feet in a turn and steps the way it faces', () {
      Offset gap(MascotPose pose) {
        final joints = drawnMascotPainter(id, 3, pose).joints;
        return joints.footR - joints.footL;
      }

      final edgeOn = gap(const MascotPose(slide: 0.9)).dx;
      expect(edgeOn / gap(const MascotPose()).dx, closeTo(0.436, 0.001));

      double step({required bool away}) {
        MascotJoints at(double kick) => drawnMascotPainter(
          id,
          3,
          MascotPose(slide: 0.99, away: away, kickL: kick),
        ).joints;
        return at(1).footL.dx - at(0).footL.dx;
      }

      expect(step(away: false), greaterThan(1));
      expect(step(away: true), lessThan(-1));
    });

    test('$id swaps its sides with the back view and the mirror', () {
      for (final (away, mirrored) in const [
        (false, false),
        (false, true),
        (true, false),
        (true, true),
      ]) {
        DrawnMascotPainter at(double slide) => drawnMascotPainter(
          id,
          3,
          MascotPose(slide: slide, away: away, mirrored: mirrored),
        );
        final way = away == mirrored ? 1 : -1;
        final reason = 'away $away mirrored $mirrored';
        expect(at(0).swivel, way, reason: reason);
        expect([at(0).layerOf(-1), at(0).layerOf(1)], [0, 0], reason: reason);
        final turned = at(0.9);
        expect(
          [turned.layerOf(-1), turned.layerOf(1)],
          [way, -way],
          reason: reason,
        );
      }
    });
  }

  testWidgets('a turn brings the near arm in front and hides the far one', (
    tester,
  ) async {
    const arm = Offset(15, 73);
    const limb = 0x9F8EEAFF;
    const body = 0xB3A4F5FF;
    for (final slide in [-0.9, 0.9]) {
      final raster = await _rasterise(
        tester,
        drawnMascotPainter('coral', 3, MascotPose(slide: slide)),
      );
      final near = Offset(50 - arm.dx * slide.sign, arm.dy);
      final far = Offset(50 + arm.dx * slide.sign, arm.dy);
      expect(raster.colourAt(near), limb);
      expect(raster.colourAt(far), body);
    }
  });

  testWidgets('the shine stays on its side when the scene flips', (
    tester,
  ) async {
    const shine = Offset(40.7, 52.3);
    final (left, right) = (
      await _rasterise(tester, drawnMascotPainter('coral', 3)),
      await _rasterise(
        tester,
        drawnMascotPainter('coral', 3, const MascotPose(mirrored: true)),
      ),
    );
    final opposite = Offset(100 - shine.dx, shine.dy);
    expect(right.colourAt(opposite), left.colourAt(shine));
    expect(right.colourAt(shine), left.colourAt(opposite));
    expect(left.colourAt(shine), isNot(left.colourAt(opposite)));
  });

  // A flat translucent fill shows a doubled or a missed strip at the split.
  testWidgets('the two wiggle passes meet with no seam', (tester) async {
    for (final lean in const [0.0, 0.1]) {
      final raster = await _rasterise(
        tester,
        _FlatPainter(pose: MascotPose(lean: lean, hips: 1)),
      );
      for (final x in [10, raster.side - 10]) {
        for (var y = 0; y < raster.side; y++) {
          expect(
            raster.rgba.getUint8((y * raster.side + x) * 4 + 3),
            closeTo(_flatAlpha, 1),
            reason: 'lean $lean, column $x, row $y',
          );
        }
      }
    }
  });

  testWidgets('the figure centres match the drawn bounds', (tester) async {
    for (final speciesId in drawnSpeciesIds) {
      for (final stage in _stages) {
        final raster = await _rasterise(
          tester,
          drawnMascotPainter(speciesId, stage),
        );
        final centre = (raster.highestRow + raster.lowestRow) / 2 / raster.side;
        expect(
          drawnMascotCentres[speciesId]![stage - 1],
          closeTo(centre, 0.015),
          reason: '$speciesId stage $stage',
        );
      }
    }
  });

  for (final speciesId in drawnSpeciesIds) {
    test('the $speciesId body never shrinks on a new level', () async {
      final species = getSpeciesById(speciesId, await loadMascotSpecies())!;
      var last = Size.zero;
      for (var level = 1; level <= 50; level++) {
        final stage = species.getStageIndexForLevel(level);
        final body = drawnMascotPainter(speciesId, stage).body;
        final size =
            Size(body.halfWidth * 2, body.bottom - body.top) *
            species.getGrowthForLevel(level);
        expect(size.width, greaterThanOrEqualTo(last.width), reason: '$level');
        expect(
          size.height,
          greaterThanOrEqualTo(last.height),
          reason: '$level',
        );
        last = size;
      }
    });

    test('the $speciesId body grows wider and taller at every stage', () {
      final bodies = [
        for (final stage in _stages) drawnMascotPainter(speciesId, stage).body,
      ];
      for (var i = 1; i < bodies.length; i++) {
        final (smaller, larger) = (bodies[i - 1], bodies[i]);
        expect(larger.halfWidth, greaterThan(smaller.halfWidth));
        expect(
          larger.bottom - larger.top,
          greaterThan(smaller.bottom - smaller.top),
        );
      }
    });

    for (final stage in _stages) {
      group('$speciesId stage $stage', () {
        test('keeps the eyes clear of the body outline', () {
          for (final entry in _geometryPoses(speciesId).entries) {
            final minimum = entry.value.gaze == Offset.zero
                ? _minEyeClearance
                : _minGazeClearance;
            expect(
              _eyeClearance(drawnMascotPainter(speciesId, stage, entry.value)),
              greaterThanOrEqualTo(minimum),
              reason: entry.key,
            );
          }
        });

        test('keeps the hands clear of the body in every pose', () {
          if (drawnMascotPainter(speciesId, stage).rig.armLength == 0) return;
          for (final entry in _geometryPoses(speciesId).entries) {
            final upright = entry.value.copyWith(
              lean: 0,
              squash: 0,
              sink: 0,
              hips: 0,
            );
            final painter = drawnMascotPainter(speciesId, stage, upright);
            final joints = painter.joints;
            for (final hand in [joints.handL, joints.handR]) {
              expect(
                _handClearance(painter, hand),
                greaterThanOrEqualTo(_minHandClearance),
                reason: entry.key,
              );
            }
          }
        });

        test('covers at least half of each leg in the hop crouch', () {
          final painter = drawnMascotPainter(speciesId, stage);
          if (painter.body.bottom >= DrawnMascotPainter.groundY) return;
          final rest = _visibleLeg(painter);
          for (final frame in _hopWiggleFrames) {
            final pose = hop(const MascotPose(), frame / 60 / hopSeconds);
            expect(
              _visibleLeg(drawnMascotPainter(speciesId, stage, pose)),
              lessThanOrEqualTo(rest / 2),
              reason: 'frame $frame',
            );
          }
        });

        testWidgets('stands on the ground line in every key pose', (
          tester,
        ) async {
          const ground = DrawnMascotPainter.groundY * _pixelsPerUnit;
          for (final entry in _geometryPoses(speciesId).entries) {
            final raster = await _rasterise(
              tester,
              drawnMascotPainter(speciesId, stage, entry.value),
            );
            expect(
              raster.lowestRow,
              inInclusiveRange(ground - 2, ground + 2 + _inkPixels.dy),
              reason: entry.key,
            );
          }
        });

        testWidgets('every key pose stays inside the design box', (
          tester,
        ) async {
          const box = Rect.fromLTWH(
            0,
            0,
            DrawnMascotPainter.designSize,
            DrawnMascotPainter.designSize,
          );
          for (final entry in _geometryPoses(speciesId).entries) {
            final painter = drawnMascotPainter(speciesId, stage, entry.value);
            final raster = await _rasterise(tester, painter);
            // Only the cheer plays the growth, and nothing clips it there.
            if (!entry.key.startsWith('grow')) {
              expect(raster.touchesBorder, isFalse, reason: entry.key);
            }

            final joints = painter.joints;
            for (final joint in [
              joints.faceAnchor,
              joints.topAnchor,
              joints.handL,
              joints.handR,
              joints.footL,
              joints.footR,
            ]) {
              expect(
                box.contains(joint),
                isTrue,
                reason: '${entry.key} $joint',
              );
            }
            final face = joints.faceAnchor * _pixelsPerUnit.toDouble();
            expect(
              raster.opaque(face.dx.round(), face.dy.round()),
              isTrue,
              reason: '${entry.key} face anchor is on the body',
            );
          }
        });

        test('shears the hips by a finite amount', () {
          final painter = drawnMascotPainter(
            speciesId,
            stage,
            const MascotPose(hips: 1),
          );
          expect(painter.hipTransform.storage.every((v) => v.isFinite), isTrue);
        });

        // What grows from the top may be lopsided; the body may not, but
        // for the heavy side of its line.
        testWidgets('is symmetric below the face anchor at rest', (
          tester,
        ) async {
          final painter = drawnMascotPainter(speciesId, stage);
          final raster = await _rasterise(tester, painter);
          final face = painter.joints.faceAnchor;
          final firstRow = (face.dy * _pixelsPerUnit).ceil();
          for (var y = firstRow; y <= raster.lowestRow; y++) {
            final columns = [
              for (var x = 0; x < raster.side; x++)
                if (raster.opaque(x, y)) x,
            ];
            expect(
              columns.first + columns.last,
              closeTo(raster.side - 1 + _inkPixels.dx, 1),
              reason: 'row $y',
            );
          }
        });
      });
    }
  }

  group('DrawnMascot', () {
    Future<void> pumpMascot(
      WidgetTester tester, {
      required bool animate,
      bool hopOnLoad = false,
      MascotRoutine? routine,
      bool reduceMotion = false,
    }) => tester.pumpWidget(
      ProviderScope(
        child: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: DrawnMascot(
                speciesId: drawnSpeciesIds.first,
                stage: 2,
                size: 100,
                animate: animate,
                wavesOnTap: true,
                hopOnLoad: hopOnLoad,
                routine: routine,
              ),
            ),
          ),
        ),
      ),
    );

    MascotPose pose(WidgetTester tester) {
      final paint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(DrawnMascot),
          matching: find.byType(CustomPaint),
        ),
      );
      return (paint.painter! as DrawnMascotPainter).pose;
    }

    testWidgets('a static instance owns no ticker', (tester) async {
      await pumpMascot(tester, animate: false);
      expect(tester.binding.transientCallbackCount, 0);
    });

    testWidgets('the hero smiles on the trigger, then relaxes', (tester) async {
      await pumpMascot(tester, animate: true);
      expect(tester.binding.transientCallbackCount, greaterThan(0));
      ProviderScope.containerOf(
        tester.element(find.byType(DrawnMascot)),
      ).read(mascotSmileTriggerProvider.notifier).triggerSmile();
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(pose(tester).smile, greaterThan(0.8));
      for (var i = 0; i < 180; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(pose(tester).smile, lessThan(0.05));
    });

    testWidgets('the hero waves when tapped', (tester) async {
      await pumpMascot(tester, animate: true);
      await tester.tap(find.byType(DrawnMascot));
      for (var i = 0; i < 50; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(pose(tester).armR, greaterThan(1));
      for (var i = 0; i < 80; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(pose(tester).armR, lessThan(0.2));
    });

    testWidgets('under reduce motion a tap smiles in place of the wave', (
      tester,
    ) async {
      await pumpMascot(tester, animate: true, reduceMotion: true);
      await tester.tap(find.byType(DrawnMascot));
      for (var i = 0; i < 50; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(pose(tester).smile, greaterThan(0.8));
      expect(pose(tester).armR, 0);
    });

    testWidgets('the hero crouches, springs up and settles on load', (
      tester,
    ) async {
      await pumpMascot(tester, animate: true, hopOnLoad: true);
      Future<void> run(int milliseconds) async {
        for (var i = 0; i < milliseconds ~/ 50; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      await tester.pump();
      await run(700);
      expect(pose(tester).squash, lessThan(-0.1));
      expect(pose(tester).smile, lessThan(0.05));
      await run(150);
      expect(pose(tester).squash, greaterThan(-0.03));
      expect(pose(tester).armR, greaterThan(0.8));
      expect(pose(tester).smile, 1);
      await run(1200);
      expect(pose(tester).squash.abs(), lessThan(0.02));
      expect(pose(tester).armR, lessThan(0.1));
    });

    testWidgets('a long frame does not hold the hop back', (tester) async {
      await pumpMascot(tester, animate: true, hopOnLoad: true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 850));
      expect(pose(tester).armR, greaterThan(0.8));
    });

    testWidgets('a routine set after mount starts from its first frame', (
      tester,
    ) async {
      await pumpMascot(tester, animate: true);
      await tester.pump(const Duration(seconds: 1));
      await pumpMascot(tester, animate: true, routine: dance);
      await tester.pump(const Duration(milliseconds: 16));
      expect(pose(tester).smile, lessThan(0.5));
    });

    testWidgets('a routine replaces the breathing and moves the limbs', (
      tester,
    ) async {
      await pumpMascot(tester, animate: true, routine: dance);
      final arms = <double>{};
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        arms.add(pose(tester).armL);
      }
      expect(arms.reduce(math.max) - arms.reduce(math.min), greaterThan(1));
      expect(pose(tester).smile, 1);
    });

    testWidgets('under reduce motion a routine is a held smile', (
      tester,
    ) async {
      await pumpMascot(
        tester,
        animate: true,
        routine: dance,
        reduceMotion: true,
      );
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final held = pose(tester);
      expect(held.smile, greaterThan(0.9));
      expect((held.armL, held.kickL, held.lean), (0, 0, 0));
    });

    testWidgets('the eyes follow a pointer and recentre on release', (
      tester,
    ) async {
      await pumpMascot(tester, animate: true);
      final gesture = await tester.startGesture(Offset.zero);
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(pose(tester).gaze.dx, lessThan(-0.8));
      expect(pose(tester).gaze.dy, lessThan(-0.8));
      await gesture.up();
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(pose(tester).gaze.distance, lessThan(0.05));
    });

    testWidgets('a blink covers a large jump of the eyes', (tester) async {
      await pumpMascot(tester, animate: true);
      await tester.pump(const Duration(milliseconds: 500));
      final gesture = await tester.startGesture(Offset.zero);
      await tester.pump(
        Duration(
          microseconds: ((blinkCloseSeconds + blinkHoldSeconds / 2) * 1e6)
              .round(),
        ),
      );
      expect(pose(tester).eyeOpen, 0);
      await gesture.up();
    });
  });

  test('a hop starts and ends at rest with no jump in the body', () {
    const steps = 200;
    var last = hop(const MascotPose(), 0);
    expect((last.squash, last.sink, last.hips), (0, 0, 0));
    for (var i = 1; i <= steps; i++) {
      final pose = hop(const MascotPose(), i / steps);
      expect((pose.squash - last.squash).abs(), lessThan(0.05), reason: '$i');
      expect((pose.sink - last.sink).abs(), lessThan(0.3), reason: '$i');
      expect((pose.hips - last.hips).abs(), lessThan(0.8), reason: '$i');
      last = pose;
    }
    expect(last.squash, closeTo(0, 1e-9));
    expect((last.sink, last.hips), (0, 0));
    expect(hop(const MascotPose(), 1).smile, 0);
  });

  test('the coral fish hide behind the body for the whole air time', () {
    const landing = hopCrouchFrames + hopRiseFrames + hopFallFrames;
    for (final stage in _stages) {
      for (var frame = hopCrouchFrames; frame <= landing; frame++) {
        final pose = hop(const MascotPose(swim: 5), frame / 60 / hopSeconds);
        final painter = CoralPainter(stage: stage, pose: pose);
        final body = painter.bodyOutline.transform(
          painter.bodyTransform.storage,
        );
        for (final fish in painter.shoal) {
          for (final reach in _fishReach) {
            expect(
              body.contains(fish.centre + reach),
              isTrue,
              reason: 'stage $stage frame $frame',
            );
          }
        }
      }
      expect(
        CoralPainter(stage: stage, pose: hop(const MascotPose(), 1)).shoal,
        CoralPainter(stage: stage).shoal,
      );
    }
  });

  test('a routine never kicks both feet at once', () {
    for (final routine in [dance, cheer, evolve, hatch]) {
      for (var i = 0; i < 600; i++) {
        final pose = routine(const MascotPose(), i / 60);
        expect(math.min(pose.kickL, pose.kickR), 0, reason: '$routine $i');
      }
    }
  });

  test('a routine starts at rest with no jump in the pose', () {
    for (final routine in [dance, cheer]) {
      final start = routine(const MascotPose(), 0);
      expect((start.armL, start.lean, start.kickL, start.smile), (0, 0, 0, 0));
    }
    for (final routine in [dance, cheer, evolve, hatch]) {
      var last = routine(const MascotPose(), 0);
      for (var i = 1; i < 600; i++) {
        final pose = routine(const MascotPose(), i / 120);
        expect((pose.armL - last.armL).abs(), lessThan(0.2), reason: '$i');
        expect((pose.squash - last.squash).abs(), lessThan(0.05));
        expect((pose.wow - last.wow).abs(), lessThan(0.2), reason: '$i');
        expect((pose.smile - last.smile).abs(), lessThan(0.2), reason: '$i');
        last = pose;
      }
    }
  });

  testWidgets('the proud light takes the colour of the species', (
    tester,
  ) async {
    for (final (species, hue) in [('seed', 1), ('coral', 2), ('fungi', 0)]) {
      final raster = await _rasterise(
        tester,
        drawnMascotPainter(species, 1, const MascotPose(glow: 0.5)),
      );
      final colour = raster.colourAt(const Offset(50, 8));
      final rgb = [
        for (final shift in [24, 16, 8]) colour >> shift & 0xFF,
      ];
      expect(rgb[hue], rgb.reduce(math.max), reason: species);
      expect(rgb.toSet().length, greaterThan(1), reason: species);
    }
  });

  test('a one-shot move starts and ends on the pose it was given', () {
    const given = MascotPose(gaze: Offset(0.5, 0), armL: 0.1, squash: 0.01);
    List<double> values(MascotPose pose) => [
      ...[pose.squash, pose.lean, pose.armL, pose.armR, pose.topSway],
      ...[pose.gaze.dx, pose.gaze.dy, pose.eyeOpen, pose.smile],
      ...[pose.wink, pose.wow, pose.hips, pose.sink],
      ...[pose.glad, pose.sparkle],
    ];
    const steps = 400;
    for (final entry in _oneShots.entries) {
      var last = given;
      for (var i = 0; i <= steps; i++) {
        final pose = entry.value(given, i / steps);
        for (final (j, value) in values(pose).indexed) {
          expect(
            (value - values(last)[j]).abs(),
            lessThan(i % steps == 0 ? 1e-9 : 0.25),
            reason: '${entry.key} step $i value $j',
          );
        }
        last = i == steps - 1 ? given : pose;
      }
    }
  });

  test('a wink faces the viewer and never narrows the open eye', () {
    const aside = MascotPose(gaze: Offset(1, 0), eyeOpen: 0);
    var shut = 0;
    for (var i = 0; i <= 300; i++) {
      final pose = wink(aside, i / 300);
      expect(pose.smile * (1 - pose.wink), closeTo(0, 1e-9), reason: '$i');
      if (pose.wink == 0) continue;
      shut++;
      expect((pose.gaze, pose.eyeOpen), (Offset.zero, 1), reason: '$i');
    }
    expect(shut, greaterThan(30));
  });

  testWidgets('the gestures move a body with no arms or feet', (tester) async {
    final frames = <String, List<MascotPose>>{
      'sleep': [
        sleep(const MascotPose(), sleepBreathSeconds * 1.25),
        sleep(const MascotPose(), sleepBreathSeconds * 1.75),
      ],
      'yawn': [yawn(const MascotPose(), 0.17), yawn(const MascotPose(), 0.58)],
      'giggle': [
        giggle(const MascotPose(), 0.3),
        giggle(const MascotPose(), 0.7),
      ],
      'look around': [
        lookAround(const MascotPose(), 0.25),
        lookAround(const MascotPose(), 0.7),
      ],
      'nuzzle': [
        nuzzle(const MascotPose(gaze: Offset(1, 0)), 0),
        nuzzle(const MascotPose(gaze: Offset(1, 0)), 1),
      ],
      'nod': [nod(const MascotPose(), 0.25), nod(const MascotPose(), 0.5)],
    };
    for (final speciesId in drawnSpeciesIds) {
      expect(drawnMascotPainter(speciesId, 1).rig.armLength, 0);
      for (final entry in frames.entries) {
        final [a, b] = [
          for (final pose in entry.value)
            await _rasterise(tester, drawnMascotPainter(speciesId, 1, pose)),
        ];
        var changed = 0;
        for (var y = 0; y < a.side; y++) {
          for (var x = 0; x < a.side; x++) {
            if (a.opaque(x, y) != b.opaque(x, y)) changed++;
          }
        }
        expect(changed, greaterThan(100), reason: '$speciesId ${entry.key}');
      }
    }
  });

  testWidgets('notes and Zzz read the same on a mirrored mascot', (
    tester,
  ) async {
    /// The light lines of the last mark in the air, from their own corner.
    Future<({Set<(int, int)> shape, bool onRight})> mark(
      MascotPose pose,
      MascotPose bare,
    ) async {
      final [a, b] = [
        for (final each in [pose, bare])
          await _rasterise(tester, _Seen(drawnMascotPainter('seed', 1, each))),
      ];
      final marked = {
        for (var y = 0; y < a.side; y++)
          for (var x = 0; x < a.side; x++)
            if (a.light(x, y) && !b.opaque(x, y)) (x, y),
      };
      final left = marked.map((at) => at.$1).reduce(math.min);
      final top = marked.map((at) => at.$2).reduce(math.min);
      return (
        shape: {for (final (x, y) in marked) (x - left, y - top)},
        onRight: left > a.side / 2,
      );
    }

    const late = 0.86;
    for (final (pose, mirroredOnRight) in const [
      (MascotPose(tune: late), true),
      (MascotPose(snooze: late), false),
    ]) {
      final plain = await mark(pose, const MascotPose());
      final mirrored = await mark(
        pose.copyWith(mirrored: true),
        const MascotPose(mirrored: true),
      );
      final (a, b) = (plain.shape, mirrored.shape);
      expect(a.length, greaterThan(50));
      expect(a.intersection(b).length / a.union(b).length, greaterThan(0.75));
      expect((plain.onRight, mirrored.onRight), (true, mirroredOnRight));
    }
  });

  test('Zzz rises with every second breath, not all the time', () {
    double snooze(double seconds) => sleep(const MascotPose(), seconds).snooze;
    expect(snooze(0), 0);
    for (final cycle in [0, 1, 2]) {
      final start = sleepBreathSeconds * (0.25 + 2 * cycle);
      expect(snooze(start + 2), inExclusiveRange(0, 1), reason: '$cycle');
      expect(snooze(start + sleepBreathSeconds), 1, reason: '$cycle');
    }
  });

  test('a fish dart ends where the swim would be', () {
    for (final swim in [0.0, 4.0, 9.0]) {
      final given = MascotPose(swim: swim);
      for (final stage in [3, 4]) {
        final rest = CoralPainter(stage: stage, pose: given).shoal;
        final (mid, end) = (
          CoralPainter(stage: stage, pose: fishDart(given, 0.4)).shoal,
          CoralPainter(stage: stage, pose: fishDart(given, 1)).shoal,
        );
        for (final (i, fish) in rest.indexed) {
          expect((mid[i].centre - fish.centre).distance, greaterThan(5));
          expect((end[i].centre - fish.centre).distance, lessThan(1e-6));
          expect(end[i].facing, closeTo(fish.facing, 1e-6));
        }
      }
    }
  });

  test('sleep settles from rest and keeps the eyes shut', () {
    final start = sleep(const MascotPose(), 0);
    expect((start.squash, start.sink, start.eyeOpen), (0, 0, 1));
    for (var i = 0; i < 600; i++) {
      final pose = sleep(
        const MascotPose(gaze: Offset(1, 1)),
        sleepSettleSeconds + i / 60,
      );
      expect((pose.eyeOpen, pose.gaze), (0, Offset.zero), reason: '$i');
    }
  });

  test('a blink opens more slowly than it closes', () {
    expect(blinkOpenSeconds, greaterThan(blinkCloseSeconds));
    expect(blinkEyeOpen(-0.01), 1);
    expect(blinkEyeOpen(0), 1);
    expect(blinkEyeOpen(blinkCloseSeconds + blinkHoldSeconds / 2), 0);
    expect(blinkEyeOpen(blinkSeconds), 1);
    final closing = blinkEyeOpen(blinkCloseSeconds / 2);
    final opening = blinkEyeOpen(blinkSeconds - blinkOpenSeconds / 2);
    expect(closing, inExclusiveRange(0, 1));
    expect(opening, inExclusiveRange(0, 1));
  });
}

/// A painter as a scene shows it, which flips a mirrored mascot.
class _Seen extends CustomPainter {
  const _Seen(this.painter);

  final DrawnMascotPainter painter;

  @override
  void paint(Canvas canvas, Size size) {
    if (painter.pose.mirrored) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    painter.paint(canvas, size);
  }

  @override
  bool shouldRepaint(_Seen oldDelegate) => true;
}
