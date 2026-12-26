import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/gardener.dart';

const BiomeSize _largest = (cols: maxBiomeSide, rows: maxBiomeSide);

GardenWorld _largestWorld() =>
    GardenWorld({for (final biome in Biome.values) biome: _largest});

void main() {
  test('a bed id leads to its tile and back', () {
    for (final bed in _largestWorld().beds) {
      expect(bedOfId(bedId(bed)), bed);
    }
    expect(bedOfId('meadow_0_0'), (x: 1, y: 1));
    expect(bedOfId('coast_2_1'), (x: -5, y: 3));
    expect(bedOfId('forest_1_4'), (x: 3, y: -9));
    for (final id in ['1_1', 'meadow_5_0', 'coast_0', 'desert_0_0', '']) {
      expect(bedOfId(id), isNull);
    }
  });

  test('a biome keeps its beds and their ids when it grows', () {
    for (final biome in Biome.values) {
      var before = <GardenTile, String>{};
      for (var side = 2; side <= maxBiomeSide; side++) {
        for (final size in [
          (cols: side, rows: side - 1),
          (cols: side, rows: side),
        ]) {
          final beds = {
            for (final bed in GardenWorld({biome: size}).beds) bed: bedId(bed),
          };
          for (final MapEntry(:key, :value) in before.entries) {
            expect(beds[key], value);
          }
          before = beds;
        }
      }
    }
  });

  test('the biomes lie in front, on the left and on the right', () {
    final world = GardenWorld(const {
      Biome.coast: newBiomeSize,
      Biome.forest: newBiomeSize,
    });
    expect(world.sizes[Biome.meadow], meadowStartSize);
    expect(world.beds, hasLength(9 + 4 + 4));
    expect(world.beds.toSet(), hasLength(17));
    for (final (:x, :y) in world.beds) {
      expect(x < 0 && y < 0, isFalse, reason: 'the back stays free');
    }
    // The screen has x - y to the right and x + y down.
    for (var i = 0; i < 2; i++) {
      final coast = bedTile(Biome.coast, i, i);
      final forest = bedTile(Biome.forest, i, i);
      final meadow = bedTile(Biome.meadow, i, i);
      expect(coast.x - coast.y, isNegative);
      expect(forest.x - forest.y, isPositive);
      expect((meadow.x - meadow.y, meadow.x + meadow.y), (0, 4 * i + 2));
    }
  });

  test('a path runs beside every bed and the axes are shared', () {
    final world = _largestWorld();
    expect(world.beds, hasLength(75));
    expect(world.paths.toSet(), hasLength(world.paths.length));
    for (final (:x, :y) in world.beds) {
      expect(world.isBed((x: x, y: y)), isTrue);
      expect(world.isPath((x: x, y: y)), isFalse);
      for (final side in [
        (x: x + 1, y: y),
        (x: x - 1, y: y),
        (x: x, y: y + 1),
        (x: x, y: y - 1),
        ...tendingTiles((x: x, y: y)),
      ]) {
        expect(world.isPath(side), isTrue);
      }
    }
    expect(world.contains((x: -1, y: -1)), isFalse);
    expect(world.contains((x: 11, y: 0)), isFalse);
  });

  test('routes cross the biomes in single steps over paths', () {
    final random = math.Random(1);
    final world = GardenWorld(const {
      Biome.coast: (cols: 2, rows: 3),
      Biome.forest: newBiomeSize,
    });
    for (final from in world.paths) {
      for (final to in world.paths) {
        var at = from;
        for (final next in world.route(from, to, random)) {
          expect((next.x - at.x).abs() + (next.y - at.y).abs(), 1);
          expect(world.isPath(next), isTrue);
          at = next;
        }
        expect(at, to);
      }
    }
    final coast = tendingTiles(bedTile(Biome.coast, 1, 1)).first;
    final forest = tendingTiles(bedTile(Biome.forest, 1, 1)).last;
    expect(world.route(coast, forest, random), hasLength(16));
  });

  test('a route over the largest world takes under 4 ms on average', () {
    final world = _largestWorld();
    final random = math.Random(1);
    const runs = 500;
    final watch = Stopwatch()..start();
    for (var i = 0; i < runs; i++) {
      world.route((x: -10, y: 10), (x: 10, y: -10), random);
    }
    final average = watch.elapsedMicroseconds / runs;
    printOnFailure('$average us per route');
    expect(average, lessThan(4000));
  });

  group('walk speed', () {
    double secondsToReach(Gardener gardener) {
      var seconds = 0.0;
      while (gardener.activity != GardenerActivity.water && seconds < 60) {
        gardener.update(1 / 60);
        seconds += 1 / 60;
      }
      return seconds;
    }

    Gardener at(GardenTile start, GardenTile bed, {int stage = 1}) =>
        Gardener(random: math.Random(1), start: start, world: _largestWorld())
          ..mascotStage = stage
          ..addTask(GardenerTask(GardenerActivity.water, bed));

    test('an errand walks over 4 seconds only at the top speed', () {
      for (final start in const [
        (x: -10, y: 10),
        (x: 10, y: -10),
        (x: 10, y: 10),
      ]) {
        for (final bed in _largestWorld().beds) {
          final gardener = at(start, bed);
          final seconds = secondsToReach(gardener);
          expect(gardener.speed, lessThanOrEqualTo(maxTilesPerSecond));
          expect(
            seconds < maxWalkSeconds + 0.1 ||
                gardener.speed == maxTilesPerSecond && seconds < 6,
            isTrue,
            reason: '$start to $bed took $seconds s',
          );
        }
      }
    });

    test('no stroll on the largest world walks over 4 seconds', () {
      for (var stage = 1; stage <= 4; stage++) {
        final gardener = Gardener(
          random: math.Random(stage),
          world: _largestWorld(),
        )..mascotStage = stage;
        for (var t = 0.0; t < 300; t += 1 / 60) {
          gardener.update(1 / 60);
          if (gardener.activity == GardenerActivity.walk) {
            expect(gardener.seconds, lessThan(maxWalkSeconds + 0.1));
          }
        }
      }
    });

    test('a more evolved mascot walks faster', () {
      final times = [
        for (var stage = 1; stage <= 4; stage++)
          secondsToReach(at((x: 4, y: 0), (x: 1, y: 1), stage: stage)),
      ];
      for (var i = 1; i < times.length; i++) {
        expect(times[i], lessThan(times[i - 1]));
      }
    });
  });

  test('the mascot goes home when its ground is gone', () {
    final gardener = Gardener(
      random: math.Random(1),
      start: (x: -4, y: 2),
      world: GardenWorld(const {Biome.coast: newBiomeSize}),
    );
    var done = false;
    gardener
      ..addTask(
        GardenerTask(
          GardenerActivity.water,
          bedTile(Biome.coast, 0, 0),
          onReveal: () => done = true,
        ),
      )
      ..world = GardenWorld();
    expect(done, isTrue);
    expect(gardener.task, isNull);
    expect(gardener.position, const Offset(3, 6));
  });
}
