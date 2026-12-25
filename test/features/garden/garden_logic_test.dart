import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/features/garden/data/garden_repository.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/gardener.dart';

const _frame = 1 / 60;
const _uid = 'alice';
const _bed = (x: 1, y: 3);
const _otherBed = (x: 5, y: 5);

// Two paths on one odd column or row have a bed between them to go round.
int _steps(GardenTile a, GardenTile b) {
  final (dx, dy) = ((a.x - b.x).abs(), (a.y - b.y).abs());
  final blocked =
      (dx == 0 && dy > 1 && a.x.isOdd) || (dy == 0 && dx > 1 && a.y.isOdd);
  return dx + dy + (blocked ? 2 : 0);
}

GardenPlant _plant(int waterings, [String? lastWatered]) =>
    (kind: PlantKind.sunflower, waterings: waterings, lastWatered: lastWatered);

// Distance to the nearest even row or column, which are the paths.
double _offPath(double at) => (at - (at / 2).round() * 2).abs();

void _run(Gardener gardener, double seconds, [void Function()? check]) {
  for (var t = 0.0; t < seconds; t += _frame) {
    gardener.update(_frame);
    check?.call();
  }
}

void main() {
  group('grid', () {
    test('every bed has a path on all four sides', () {
      expect(gardenBeds, hasLength(9));
      expect(gardenBeds.length + gardenPaths.length, gardenSize * gardenSize);
      for (final (:x, :y) in gardenBeds) {
        expect(isGardenPath((x: x + 1, y: y)), isTrue);
        expect(isGardenPath((x: x - 1, y: y)), isTrue);
        expect(isGardenPath((x: x, y: y + 1)), isTrue);
        expect(isGardenPath((x: x, y: y - 1)), isTrue);
      }
    });

    test('tending happens at the left and right corners of the bed', () {
      expect(tendingTiles(_bed), [(x: 0, y: 4), (x: 2, y: 2)]);
    });

    test('a route joins any two paths in single steps over paths', () {
      final random = math.Random(1);
      for (final from in gardenPaths) {
        for (final to in gardenPaths) {
          var at = from;
          var steps = 0;
          for (final next in gardenRoute(from, to, random)) {
            expect((next.x - at.x).abs() + (next.y - at.y).abs(), 1);
            expect(isGardenPath(next), isTrue);
            at = next;
            steps++;
          }
          expect(at, to);
          expect(steps, _steps(from, to));
        }
      }
    });
  });

  group('growth', () {
    test('waterings lead through the four stages', () {
      expect(
        [for (var i = 0; i <= 6; i++) _plant(i).stage],
        [1, 2, 2, 3, 3, 4, 4],
      );
      expect(
        [for (var i = 0; i <= 6; i++) _plant(i).wateringsToGrow],
        [1, 2, 1, 2, 1, 0, 0],
      );
    });

    test('a plant drinks once per day', () {
      expect(_plant(0).thirstyOn('2026-01-31'), isTrue);
      expect(_plant(1, '2026-01-30').thirstyOn('2026-01-31'), isTrue);
      expect(_plant(1, '2026-01-31').thirstyOn('2026-01-31'), isFalse);
      expect(_plant(1, '2026-02-01').thirstyOn('2026-01-31'), isFalse);
    });

    test('a planted kind leaves the seed bag', () {
      expect(seedsLeft({}), PlantKind.values);
      expect(seedsLeft({_bed: _plant(0)}), [
        PlantKind.lavender,
        PlantKind.strawberry,
      ]);
    });
  });

  group('repository', () {
    late FakeFirebaseFirestore firestore;
    late GardenRepository repository;

    setUp(() {
      firestore = FakeFirebaseFirestore();
      repository = GardenRepository(firestore);
    });

    test('plants, waters and moves', () async {
      await repository.plant(_uid, _bed, PlantKind.sunflower);
      expect(await repository.watch(_uid).first, {_bed: _plant(0)});
      await repository.water(_uid, _bed, _plant(0), '2026-01-30');
      await repository.water(_uid, _bed, _plant(1, '2026-01-30'), '2026-01-31');
      final watered = _plant(2, '2026-01-31');
      expect(await repository.watch(_uid).first, {_bed: watered});
      await repository.move(_uid, _bed, _otherBed, watered);
      expect(await repository.watch(_uid).first, {_otherBed: watered});
    });

    test('a late watering does not copy a plant that has moved', () async {
      await repository.plant(_uid, _bed, PlantKind.sunflower);
      await repository.move(_uid, _bed, _otherBed, _plant(0));
      await expectLater(
        repository.water(_uid, _bed, _plant(0), '2026-01-30'),
        throwsA(isA<FirebaseException>()),
      );
      expect(await repository.watch(_uid).first, {_otherBed: _plant(0)});
    });

    test('skips documents it cannot read', () async {
      final beds = firestore.collection('users/$_uid/gardenBeds');
      await beds.doc('1_1').set({'kind': 'triffid', 'waterings': 0});
      await beds.doc('9_9').set({'kind': 'lavender', 'waterings': 0});
      await beds.doc('3_1').set({'kind': 'lavender', 'waterings': 'two'});
      await beds.doc('3_3').set({'kind': 'lavender', 'waterings': 2});
      expect((await repository.watch(_uid).first).keys, [(x: 3, y: 3)]);
    });
  });

  group('gardener', () {
    test('strolls over the paths without a jump, and rests', () {
      for (var seed = 0; seed < 20; seed++) {
        final gardener = Gardener(random: math.Random(seed))
          ..planted = {_bed, _otherBed};
        final seen = <GardenerActivity>{};
        var last = gardener.position;
        _run(gardener, 120, () {
          final at = gardener.position;
          expect((at - last).distance, lessThan(0.05));
          expect(math.min(_offPath(at.dx), _offPath(at.dy)), lessThan(1e-9));
          seen.add(gardener.activity);
          last = at;
        });
        expect(seen, {
          GardenerActivity.rest,
          GardenerActivity.walk,
          GardenerActivity.admire,
        });
      }
    });

    test('does its tasks in order, beside each bed, once each', () {
      for (var seed = 0; seed < 50; seed++) {
        final gardener = Gardener(random: math.Random(seed));
        _run(gardener, seed / 7);
        final done = <GardenTile>[];
        for (final bed in [_bed, _otherBed]) {
          gardener.addTask(
            GardenerTask(
              GardenerActivity.plant,
              bed,
              onReveal: () {
                done.add(bed);
                final timing = taskTimings[GardenerActivity.plant]!;
                expect(
                  gardener.seconds,
                  closeTo(timing.seconds * timing.reveal, _frame),
                );
                expect(gardener.focus, bed);
                expect(tendingTiles(bed), contains(_tileOf(gardener)));
                expect(gardener.facingLeft, _tileOf(gardener).y < bed.y);
                expect(gardener.facingAway, isFalse);
              },
            ),
          );
        }
        var last = gardener.position;
        _run(gardener, 25, () {
          expect((gardener.position - last).distance, lessThan(0.05));
          last = gardener.position;
        });
        expect(done, [_bed, _otherBed]);
        expect(gardener.task, isNull);
      }
    });

    test('faces the way it walks', () {
      final gardener = Gardener(random: math.Random(3));
      var last = gardener.position;
      _run(gardener, 60, () {
        final step = gardener.position - last;
        final right = step.dx - step.dy;
        // A frame that turns a corner moves along both paths.
        if (step.dx == 0 || step.dy == 0) {
          if (right.abs() > 0.02) expect(gardener.facingLeft, right < 0);
        }
        last = gardener.position;
      });
    });

    test('shows its back only while it walks up the screen', () {
      for (var seed = 0; seed < 20; seed++) {
        final gardener = Gardener(random: math.Random(seed))
          ..planted = {_bed, _otherBed};
        var last = gardener.position;
        var backs = 0;
        _run(gardener, 60, () {
          final step = gardener.position - last;
          last = gardener.position;
          if (gardener.facingAway) backs++;
          if (gardener.activity != GardenerActivity.walk) {
            expect(gardener.facingAway, isFalse);
          } else if (step.dx == 0 || step.dy == 0) {
            final down = step.dx + step.dy;
            if (down.abs() > 0.02) expect(gardener.facingAway, down < 0);
          }
        });
        expect(backs, greaterThan(0));
      }
    });

    test(
      'works beside every bed, level with it, with its face to the user',
      () {
        for (final bed in gardenBeds) {
          for (final start in gardenPaths) {
            final gardener = Gardener(random: math.Random(1), start: start)
              ..addTask(GardenerTask(GardenerActivity.water, bed));
            _run(gardener, 15, () {
              if (gardener.activity != GardenerActivity.water) return;
              final tile = _tileOf(gardener);
              expect(tile.x + tile.y, bed.x + bed.y);
              expect(gardener.facingAway, isFalse);
            });
            expect(gardener.task, isNull);
          }
        }
      },
    );

    test('goes to the nearer side of the bed', () {
      for (final (start, side) in const [
        ((x: 0, y: 6), (x: 0, y: 4)),
        ((x: 4, y: 2), (x: 2, y: 2)),
      ]) {
        final gardener = Gardener(random: math.Random(1), start: start)
          ..addTask(const GardenerTask(GardenerActivity.water, _bed))
          ..finishTasks();
        expect(_tileOf(gardener), side);
      }
    });

    test('finishes every task at once without motion', () {
      final gardener = Gardener(random: math.Random(1));
      final done = <GardenTile>[];
      void add(GardenerActivity activity, GardenTile bed) => gardener.addTask(
        GardenerTask(activity, bed, onReveal: () => done.add(bed)),
      );
      add(GardenerActivity.lift, _bed);
      while (!gardener.revealed) {
        gardener.update(_frame);
      }
      add(GardenerActivity.plant, _otherBed);
      add(GardenerActivity.water, _bed);
      gardener.finishTasks();
      expect(done, [_bed, _otherBed, _bed]);
      expect(gardener.task, isNull);
      expect(gardener.activity, GardenerActivity.rest);
      expect(tendingTiles(_bed), contains(_tileOf(gardener)));
    });

    test('a stroll goes on when there is no task to finish', () {
      final gardener = Gardener(random: math.Random(1));
      while (gardener.position.dx % 1 == 0 && gardener.position.dy % 1 == 0) {
        gardener.update(_frame);
      }
      gardener.finishTasks();
      expect(gardener.activity, GardenerActivity.walk);
    });
  });
}

GardenTile _tileOf(Gardener gardener) =>
    (x: gardener.position.dx.round(), y: gardener.position.dy.round());
