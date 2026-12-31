import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/gardener.dart';

final _meadow = GardenWorld();
const _frame = 1 / 60;
const _bed = (x: 1, y: 3);
const _otherBed = (x: 5, y: 5);

// Two paths on one odd column or row have a bed between them to go round.
int _steps(GardenTile a, GardenTile b) {
  final (dx, dy) = ((a.x - b.x).abs(), (a.y - b.y).abs());
  final blocked =
      (dx == 0 && dy > 1 && a.x.isOdd) || (dy == 0 && dx > 1 && a.y.isOdd);
  return dx + dy + (blocked ? 2 : 0);
}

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
      expect(_meadow.beds, hasLength(9));
      expect(_meadow.beds.length + _meadow.paths.length, 7 * 7);
      for (final (:x, :y) in _meadow.beds) {
        expect(_meadow.isPath((x: x + 1, y: y)), isTrue);
        expect(_meadow.isPath((x: x - 1, y: y)), isTrue);
        expect(_meadow.isPath((x: x, y: y + 1)), isTrue);
        expect(_meadow.isPath((x: x, y: y - 1)), isTrue);
      }
    });

    test('tending happens at the left and right corners of the bed', () {
      expect(tendingTiles(_bed), [(x: 0, y: 4), (x: 2, y: 2)]);
    });

    test('a route joins any two paths in single steps over paths', () {
      final random = math.Random(1);
      for (final from in _meadow.paths) {
        for (final to in _meadow.paths) {
          var at = from;
          var steps = 0;
          for (final next in _meadow.route(from, to, random)) {
            expect((next.x - at.x).abs() + (next.y - at.y).abs(), 1);
            expect(_meadow.isPath(next), isTrue);
            at = next;
            steps++;
          }
          expect(at, to);
          expect(steps, _steps(from, to));
        }
      }
    });
  });

  test('whoever stands before a bed hides it, not whoever stands beside', () {
    const bed = (x: 3, y: 3);
    for (final (spot, hides) in const [
      ((x: 4, y: 4), true),
      ((x: 4, y: 3), true),
      ((x: 4, y: 5), true),
      ((x: 5, y: 5), false),
      ((x: 5, y: 3), false),
      ((x: 2, y: 2), false),
    ]) {
      expect(hidesBed(spot, bed), hides, reason: '$spot');
    }
    for (final spot in tendingTiles(bed)) {
      expect(hidesBed(spot, bed), isFalse);
    }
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

    test('never rests in front of a thirsty plant', () {
      for (var seed = 0; seed < 20; seed++) {
        final gardener = Gardener(random: math.Random(seed))
          ..planted = {_bed, _otherBed}
          ..thirsty = {_bed, _otherBed};
        // The first rest is wherever the garden opens.
        _run(gardener, 3);
        _run(gardener, 120, () {
          if (gardener.activity == GardenerActivity.walk) return;
          for (final bed in gardener.thirsty) {
            expect(hidesBed(_tileOf(gardener), bed), isFalse);
          }
        });
      }
    });

    test('strolls in a full garden where every plant is thirsty', () {
      const size = (cols: maxBiomeSide, rows: maxBiomeSide);
      final world = GardenWorld({
        for (final place in GardenPlace.values) place: size,
      });
      for (var stage = 1; stage <= gardenerTilesPerSecond.length; stage++) {
        for (var seed = 0; seed < 10; seed++) {
          final gardener = Gardener(random: math.Random(seed), world: world)
            ..mascotStage = stage
            ..planted = world.beds.toSet()
            ..thirsty = world.beds.toSet();
          final reason = 'stage $stage seed $seed';
          _run(gardener, 10);
          expect(gardener.position, isNot(const Offset(3, 6)), reason: reason);
          var walked = false;
          _run(gardener, 60, () {
            if (gardener.activity == GardenerActivity.walk) {
              walked = true;
            } else if (walked) {
              final spot = _tileOf(gardener);
              final hidden = gardener.thirsty.any((bed) => hidesBed(spot, bed));
              expect(hidden, isFalse, reason: reason);
            }
          });
          expect(walked, isTrue, reason: reason);
        }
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
        for (final bed in _meadow.beds) {
          for (final start in _meadow.paths) {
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
      add(GardenerActivity.water, _bed);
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
