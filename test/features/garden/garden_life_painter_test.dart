import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_life_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/garden_animator.dart';

const String _today = '2026-01-02';
const GardenTile _back = (x: 3, y: 3);
const GardenTile _front = (x: 5, y: 5);
const GardenPlant _sunflower = (
  kind: PlantKind.sunflower,
  waterings: 5,
  lastWatered: _today,
);
const GardenPlant _strawberry = (
  kind: PlantKind.strawberry,
  waterings: 5,
  lastWatered: _today,
);
const GardenPlant _thirsty = (
  kind: PlantKind.strawberry,
  waterings: 0,
  lastWatered: '2026-01-01',
);

final _world = GardenWorld();

void main() {
  final view = GardenView.fit(const Size(390, 560), _world);
  late GardenAnimator animator;

  setUp(() => animator = GardenAnimator(random: math.Random(1)));
  tearDown(() => animator.dispose());

  Offset above(GardenTile bed, double units) =>
      view.bedCentre(bed) - Offset(0, units * view.designScale);

  ({bool mascot, GardenTile? bed})? hit(Garden garden, Offset point) {
    animator.sync(garden, world: _world, today: _today);
    return GardenLifePainter(
      view: view,
      animator: animator,
      speciesId: 'seed',
      stage: 2,
      today: _today,
      openBeds: const {},
      selected: null,
    ).hits(point);
  }

  test('a tap on a tall plant means that plant, not the bed behind', () {
    expect(hit({_back: _strawberry, _front: _sunflower}, above(_front, 80)), (
      mascot: false,
      bed: _front,
    ));
  });

  test('a tap on a drop means its plant, even behind a tall one', () {
    expect(hit({_back: _thirsty, _front: _sunflower}, above(_back, 33)), (
      mascot: false,
      bed: _back,
    ));
  });

  test('a tap over a plant with no drop means nothing', () {
    expect(hit({_back: _strawberry}, above(_back, 60)), isNull);
  });

  test('the mascot takes a tap only where no plant shows', () {
    final mascot = view.project(animator.gardener.position);
    final chest = mascot - Offset(0, 20 * view.designScale);
    expect(hit(const {}, chest), (mascot: true, bed: null));
    expect(hit({_front: _sunflower}, above(_front, 20)), (
      mascot: false,
      bed: _front,
    ));
  });

  test('a tap on the mascot makes it wave', () {
    animator
      ..tick(0.05)
      ..greet();
    final still = animator.pose;
    for (var frame = 0; frame < 30; frame++) {
      animator.tick(1 / 60);
    }
    expect(animator.pose, isNot(still));
    expect(animator.pose.smile, greaterThan(still.smile));
  });

  test('a full plant sparkles at every watering', () {
    const before = (
      kind: PlantKind.lavender,
      waterings: 5,
      lastWatered: '2026-01-01',
    );
    animator
      ..sync({_back: before}, world: _world, today: _today)
      ..water(_back)
      ..sync({_back: before.wateredOn(_today)}, world: _world, today: _today);
    for (var i = 0; i < 3600 && animator.sparkleOf(_back) == null; i++) {
      animator.tick(1 / 60);
    }
    expect(animator.sparkleOf(_back), isNotNull);
  });

  test('the largest world fits on the screen', () {
    const largest = (cols: maxBiomeSide, rows: maxBiomeSide);
    final world = GardenWorld({
      for (final biome in Biome.values) biome: largest,
    });
    const size = Size(390, 560);
    final view = GardenView.fit(size, world);
    for (final tile in world.paths) {
      final at = view.project(Offset(tile.x.toDouble(), tile.y.toDouble()));
      expect((Offset.zero & size).contains(at), isTrue);
    }
  });
}
