import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/gardener.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ground_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_life_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';
import 'package:seed_app/features/garden/presentation/garden_animator.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot.dart';

import '../../helpers/test_helpers.dart';

const _today = '2026-01-02';
const _yesterday = '2026-01-01';
final _world = GardenWorld();

/// The kinds with a drawing of their own.
const _drawnKinds = [
  PlantKind.sunflower,
  PlantKind.lavender,
  PlantKind.strawberry,
];
const _sceneSize = Size(400, 520);
const _cellSize = Size(220, 180);
const _plantSize = Size(120, 130);
const GardenTile _emptyBed = (x: 3, y: 3);
const GardenTile _thirstyBed = (x: 3, y: 5);
const GardenTile _bushyBed = (x: 3, y: 1);
const Garden _garden = {
  (x: 1, y: 1): (kind: PlantKind.sunflower, waterings: 5, lastWatered: _today),
  _bushyBed: (kind: PlantKind.lavender, waterings: 5, lastWatered: _yesterday),
  (x: 5, y: 1): (kind: PlantKind.strawberry, waterings: 5, lastWatered: _today),
  (x: 1, y: 3): (
    kind: PlantKind.sunflower,
    waterings: 3,
    lastWatered: _yesterday,
  ),
  (x: 5, y: 3): (kind: PlantKind.lavender, waterings: 1, lastWatered: _today),
  _thirstyBed: (
    kind: PlantKind.strawberry,
    waterings: 1,
    lastWatered: _yesterday,
  ),
};

void _water(GardenAnimator animator, GardenTile bed) => animator
  ..water(bed)
  ..sync(
    {..._garden, bed: _garden[bed]!.wateredOn(_today)},
    world: _world,
    today: _today,
  );

/// The garden at the moment the mascot is [share] of the way through
/// [activity], or strolling.
GardenAnimator _at(
  GardenerActivity activity,
  double share, {
  GardenTile bed = _thirstyBed,
}) {
  final animator = GardenAnimator(random: math.Random(1))
    ..sync(_garden, world: _world, today: _today);
  addTearDown(animator.dispose);
  if (activity == GardenerActivity.plant) animator.plant(_emptyBed);
  if (activity == GardenerActivity.water) _water(animator, bed);
  final gardener = animator.gardener;
  for (var frame = 0; frame < 60 * 60; frame++) {
    final progress = animator.taskProgress ?? gardener.seconds;
    if (gardener.activity == activity &&
        progress >= share &&
        !animator.pose.away) {
      return animator;
    }
    animator.tick(1 / 60);
  }
  throw StateError('the mascot never came to $activity');
}

/// The mascot on its way up the screen, with the can for an errand.
GardenAnimator _away({required bool errand}) {
  final animator = GardenAnimator(random: math.Random(1))
    ..sync(_garden, world: _world, today: _today);
  addTearDown(animator.dispose);
  if (errand) _water(animator, _thirstyBed);
  for (var frame = 0; frame < 60 * 60; frame++) {
    if (animator.pose.away && animator.pose.slide == 0) return animator;
    animator.tick(1 / 60);
  }
  throw StateError('the mascot never walked away');
}

Widget _scene(
  GardenAnimator animator,
  String speciesId,
  int stage,
  Size size, {
  bool dark = false,
  Set<GardenTile> openBeds = const {},
  int butterflies = 0,
}) {
  final view = GardenView.fit(size, _world);
  return CustomPaint(
    size: size,
    painter: GardenGroundPainter(view: view, dark: dark),
    foregroundPainter: GardenLifePainter(
      view: view,
      animator: animator,
      speciesId: speciesId,
      stage: stage,
      today: _today,
      openBeds: openBeds,
      selected: null,
      butterflies: butterflies,
    ),
  );
}

Future<void> _expectSheet(
  WidgetTester tester,
  String file,
  Size cell,
  List<List<Widget>> rows,
) async {
  sizeViewport(
    tester,
    size: Size(cell.width * rows.first.length, cell.height * rows.length),
  );
  await tester.pumpWidget(
    RepaintBoundary(
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: const Color(0xFFF4EFE4),
          child: Column(
            children: [
              for (final row in rows)
                Row(
                  children: [
                    for (final child in row)
                      ClipRect(
                        child: SizedBox.fromSize(size: cell, child: child),
                      ),
                  ],
                ),
            ],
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

void main() {
  // Anti-aliasing differs per platform; the goldens are macOS renders.
  group('approved look', skip: !Platform.isMacOS, () {
    testWidgets('plants at every stage', (tester) async {
      await _expectSheet(tester, 'plants.png', _plantSize, [
        for (final kind in _drawnKinds)
          [
            for (var stage = 1; stage <= plantStageCount; stage++)
              CustomPaint(painter: PlantPortrait(kind, stage)),
          ],
      ]);
    });

    testWidgets('garden in light, dark and with open beds', (tester) async {
      final [first, second, third, ...] = drawnSpeciesIds.toList();
      await _expectSheet(tester, 'garden.png', _sceneSize, [
        [
          _scene(_at(GardenerActivity.water, 0.5), first, 3, _sceneSize),
          _scene(
            _at(GardenerActivity.plant, 0.45),
            second,
            4,
            _sceneSize,
            dark: true,
          ),
          _scene(
            _at(GardenerActivity.walk, 0.1),
            third,
            2,
            _sceneSize,
            openBeds: {_emptyBed, (x: 1, y: 5), (x: 5, y: 5)},
            butterflies: maxButterflies,
          ),
        ],
      ]);
    });

    testWidgets('every mascot walks, plants and waters', (tester) async {
      const size = Size(700, 910);
      Widget closeUp(GardenAnimator animator, String id, int s) {
        final feet = GardenView.fit(
          size,
          _world,
        ).project(animator.gardener.position);
        final corner = Offset(_cellSize.width / 2, _cellSize.height * 0.72);
        return OverflowBox(
          minWidth: size.width,
          maxWidth: size.width,
          minHeight: size.height,
          maxHeight: size.height,
          alignment: Alignment.topLeft,
          child: Transform.translate(
            offset: corner - feet,
            child: _scene(animator, id, s, size),
          ),
        );
      }

      await _expectSheet(tester, 'gardeners.png', _cellSize, [
        for (final id in drawnSpeciesIds)
          for (final animator in [
            _at(GardenerActivity.walk, 0.1),
            _away(errand: false),
            _away(errand: true),
            _at(GardenerActivity.plant, 0.45),
            _at(GardenerActivity.water, 0.5),
            _at(GardenerActivity.water, 0.5, bed: _bushyBed),
          ])
            [
              for (var stage = 1; stage <= 4; stage++)
                closeUp(animator, id, stage),
            ],
      ]);
    });
  });
}
