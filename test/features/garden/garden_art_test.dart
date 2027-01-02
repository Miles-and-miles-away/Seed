import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/gardener.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ground_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_life_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_rain.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_sky_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';
import 'package:seed_app/features/garden/presentation/garden_animator.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot.dart';

import '../../helpers/test_helpers.dart';

const _today = '2026-01-02';
const GardenDay _day = (date: _today, lastAction: '');
const _yesterday = '2026-01-01';
final _world = GardenWorld();

const _sceneSize = Size(400, 520);
const _cellSize = Size(220, 180);
const _plantSize = Size(120, 130);
const _seedCell = Size(150, 150);
const double _tileSeed = 72;
const _worldSize = Size(390, 430);
const _night = Color(0xFF3B5A45);
const GardenTile _emptyBed = (x: 3, y: 3);
const GardenTile _thirstyBed = (x: 3, y: 5);
const GardenTile _bushyBed = (x: 3, y: 1);
const Garden _garden = {
  (x: 1, y: 1): (kind: PlantKind.sunflower, waterings: 6, lastWatered: _today),
  _bushyBed: (kind: PlantKind.lavender, waterings: 6, lastWatered: _yesterday),
  (x: 5, y: 1): (kind: PlantKind.strawberry, waterings: 6, lastWatered: _today),
  (x: 1, y: 3): (
    kind: PlantKind.sunflower,
    waterings: 4,
    lastWatered: _yesterday,
  ),
  (x: 5, y: 3): (kind: PlantKind.lavender, waterings: 2, lastWatered: _today),
  _thirstyBed: (
    kind: PlantKind.strawberry,
    waterings: 2,
    lastWatered: _yesterday,
  ),
};

PlantHealth _health(int stage, {int witherStep = 0, bool dormant = false}) => (
  stage: stage,
  witherStep: witherStep,
  dormant: dormant,
  wateringsToGrow: 0,
);

const BiomeSize _largest = (cols: maxBiomeSide, rows: maxBiomeSide);
final _fullWorld = GardenWorld({
  for (final place in GardenPlace.values) place: _largest,
});

/// Every kind at every age and in every health, over the beds of [world].
Garden _mixedGarden(GardenWorld world) => {
  for (final (index, bed) in world.beds.indexed)
    if (index % 7 != 5)
      bed: (
        kind: PlantKind.values[index * 4 % PlantKind.values.length],
        waterings: plantStageWaterings[4 - index % 9 ~/ 6],
        lastWatered: switch (index % 11) {
          4 => '2025-12-29',
          8 => '2025-12-28',
          10 => '2025-06-01',
          _ => _today,
        },
      ),
};

/// The mixed garden in [world] after [seconds] of motion, with a new seed
/// in the bed [sown].
Widget _worldScene(
  GardenWorld world, {
  bool dark = false,
  bool rain = false,
  double seconds = 1.6,
  GardenTile? sown,
  Set<GardenTile> openBeds = const {},
}) {
  final animator = GardenAnimator(random: math.Random(1))
    ..sync(
      {
        ..._mixedGarden(world),
        ?sown: (kind: PlantKind.sunflower, waterings: 0, lastWatered: ''),
      },
      world: world,
      today: _day,
    );
  addTearDown(animator.dispose);
  if (rain) animator.rain();
  for (var frame = 0; frame < seconds * 60; frame++) {
    animator.tick(1 / 60);
  }
  return _scene(
    animator,
    drawnSpeciesIds.first,
    3,
    _worldSize,
    world: world,
    dark: dark,
    openBeds: openBeds,
  );
}

void _water(GardenAnimator animator, GardenTile bed) => animator
  ..water(bed)
  ..sync(
    {..._garden, bed: _garden[bed]!.wateredOn(_day)},
    world: _world,
    today: _day,
  );

/// The garden at the moment the mascot is [share] of the way through
/// [activity], or strolling.
GardenAnimator _at(
  GardenerActivity activity,
  double share, {
  GardenTile bed = _thirstyBed,
}) {
  final animator = GardenAnimator(random: math.Random(1))
    ..sync(_garden, world: _world, today: _day);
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
    ..sync(_garden, world: _world, today: _day);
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
  GardenWorld? world,
  bool dark = false,
  Set<GardenTile> openBeds = const {},
  int butterflies = 0,
}) {
  final view = GardenView.fit(size, world ?? _world);
  final painters = <CustomPainter>[
    GardenSkyPainter(view: view, dark: dark),
    RainbowPainter(view: view, animator: animator),
    GardenGroundPainter(view: view, dark: dark),
    GardenLifePainter(
      view: view,
      animator: animator,
      speciesId: speciesId,
      stage: stage,
      today: _day,
      openBeds: openBeds,
      selected: null,
      butterflies: butterflies,
      dark: dark,
    ),
  ];
  return SizedBox.fromSize(
    size: size,
    child: Stack(
      fit: StackFit.expand,
      children: [for (final painter in painters) CustomPaint(painter: painter)],
    ),
  );
}

Widget _portrait(PlantKind kind, PlantHealth health, {required bool dark}) =>
    ColoredBox(
      color: dark ? _night : Colors.transparent,
      child: CustomPaint(painter: PlantPortrait(kind, health)),
    );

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
  setUpAll(() async {
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  // Anti-aliasing differs per platform; the goldens are macOS renders.
  group('approved look', skip: !Platform.isMacOS, () {
    testWidgets('plants at every stage', (tester) async {
      await _expectSheet(tester, 'plants.png', _plantSize, [
        for (final kind in PlantKind.values)
          [
            for (final dark in const [false, true]) ...[
              for (var stage = 0; stage <= plantStageCount; stage++)
                _portrait(kind, _health(stage), dark: dark),
              for (final health in [
                _health(plantStageCount, witherStep: 1),
                _health(plantStageCount, witherStep: 2),
              ])
                _portrait(kind, health, dark: dark),
            ],
          ],
        [
          for (final dark in const [false, true])
            for (final health in [
              for (final step in const [1, 2])
                for (final stage in const [2, 3])
                  _health(stage, witherStep: step),
              _health(1, dormant: true),
              _health(1, witherStep: 2),
              _health(1, witherStep: 1),
            ])
              _portrait(PlantKind.sunflower, health, dark: dark),
        ],
      ]);
    });

    testWidgets('the seed of every kind', (tester) async {
      await loadTestFonts();
      Widget seed(PlantKind kind, {required bool dark, bool marked = true}) =>
          ColoredBox(
            color: dark ? _night : Colors.transparent,
            child: CustomPaint(painter: SeedPortrait(kind, marked: marked)),
          );
      Widget tile(PlantKind kind, {required bool marked}) => Center(
        child: SizedBox.square(
          dimension: _tileSeed,
          child: seed(kind, dark: false, marked: marked),
        ),
      );
      const kinds = PlantKind.values;
      await _expectSheet(tester, 'seeds.png', _seedCell, [
        [for (final kind in kinds) seed(kind, dark: false)],
        [for (final kind in kinds) seed(kind, dark: true)],
        [for (final kind in kinds) seed(kind, dark: false, marked: false)],
        [for (final kind in kinds) tile(kind, marked: true)],
        [for (final kind in kinds) tile(kind, marked: false)],
      ]);
    });

    testWidgets('every shape of the world', (tester) async {
      await _expectSheet(tester, 'worlds.png', _worldSize, [
        [
          _worldScene(_world),
          _worldScene(GardenWorld(const {GardenPlace.home: _largest})),
          _worldScene(
            GardenWorld(const {GardenPlace.left: newBiomeSize}),
            sown: (x: -1, y: 1),
          ),
        ],
        [
          _worldScene(GardenWorld(const {GardenPlace.right: newBiomeSize})),
          _worldScene(_fullWorld),
          _worldScene(_fullWorld, dark: true),
        ],
        [
          _worldScene(
            GardenWorld(const {
              GardenPlace.left: (cols: 4, rows: 2),
              GardenPlace.right: (cols: 2, rows: 3),
            }),
            rain: true,
            seconds: 1.2,
          ),
          _worldScene(_fullWorld, rain: true, seconds: 2.5),
          _worldScene(_world, dark: true, rain: true, seconds: 1.4),
        ],
        [
          _worldScene(GardenWorld(const {}, Biome.coast)),
          _worldScene(GardenWorld(_fullWorld.sizes, Biome.coast)),
          _worldScene(GardenWorld(_fullWorld.sizes, Biome.forest)),
        ],
      ]);
    });

    testWidgets('the coast and the forest at night', (tester) async {
      Widget night(GardenPlace place, GardenTile sown) {
        final world = GardenWorld({place: newBiomeSize});
        final planted = {..._mixedGarden(world).keys, sown};
        return _worldScene(
          world,
          dark: true,
          sown: sown,
          openBeds: world.beds.toSet().difference(planted),
        );
      }

      await _expectSheet(tester, 'worlds_dark.png', _worldSize, [
        [
          night(GardenPlace.left, (x: -1, y: 1)),
          night(GardenPlace.right, (x: 1, y: -1)),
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

  testWidgets('the mascots asleep in the hammock', skip: !Platform.isMacOS, (
    tester,
  ) async {
    const garden = Size(1700, 2210);
    const cell = Size(420, 400);
    Widget asleep(
      String speciesId,
      int stage, {
      required bool dark,
      GardenWorld? inWorld,
    }) {
      final world = inWorld ?? _world;
      final spot = GardenView.fit(garden, world).project(sleepSpotOf(world));
      final animator = GardenAnimator(random: math.Random(1))
        ..sync(_mixedGarden(world), world: world, today: _day)
        ..setNight(enabled: true, atOnce: true);
      addTearDown(animator.dispose);
      return OverflowBox(
        alignment: Alignment.topLeft,
        maxWidth: garden.width,
        maxHeight: garden.height,
        child: Transform.translate(
          offset: const Offset(210, 290) - spot,
          child: _scene(
            animator,
            speciesId,
            stage,
            garden,
            world: world,
            dark: dark,
          ),
        ),
      );
    }

    // With land only on the right, the sleeper lies the other way round.
    final mirrored = GardenWorld({GardenPlace.right: _largest});
    await _expectSheet(tester, 'garden_hammock.png', cell, [
      for (final stage in const [1, 2, 3, 4])
        [
          for (final speciesId in drawnSpeciesIds)
            asleep(speciesId, stage, dark: stage.isEven),
        ],
      [
        for (final speciesId in drawnSpeciesIds)
          asleep(speciesId, 4, dark: false, inWorld: mirrored),
      ],
    ]);
  });
}
