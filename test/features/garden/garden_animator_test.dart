import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/gardener.dart';
import 'package:seed_app/features/garden/presentation/garden_animator.dart';
import 'package:seed_app/features/mascot/presentation/drawn/coral_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/fungi_painter.dart';

const _bed = (x: 1, y: 1);
const _other = (x: 5, y: 5);
const _today = '2026-01-02';
const GardenDay _day = (date: _today, lastAction: '');
final _world = GardenWorld();
const GardenPlant _sown = (
  kind: PlantKind.lavender,
  waterings: 0,
  lastWatered: '',
);
const GardenPlant _seedling = (
  kind: PlantKind.lavender,
  waterings: 1,
  lastWatered: '2026-01-01',
);
const GardenPlant _watered = (
  kind: PlantKind.lavender,
  waterings: 2,
  lastWatered: '2026-01-02',
);

const _smoothLean = 0.02;
const _smoothSwivel = 0.22;
const _smoothSwim = 1;
const _smoothSpot = 0.22;

void main() {
  late GardenAnimator animator;

  setUp(() => animator = GardenAnimator(random: math.Random(1)));
  tearDown(() => animator.dispose());

  void runUntil(bool Function() done) {
    for (var frame = 0; frame < 300 * 60 && !done(); frame++) {
      animator.tick(1 / 60);
    }
    expect(done(), isTrue, reason: 'within five minutes');
  }

  Garden shown() => animator.picture.value.garden;
  Set<Object> pending() => animator.picture.value.pending;

  test('a seed lies in the ground at once and pops when the mascot comes', () {
    animator
      ..plant(_bed)
      ..sync({_bed: _sown}, world: _world, today: _day);
    expect(shown(), {_bed: _sown});
    expect(pending(), {_bed});

    runUntil(() => pending().isEmpty);
    expect(animator.gardener.activity, GardenerActivity.plant);
    expect(animator.popOf(_bed), lessThan(1));
    expect(animator.sparkleOf(_bed), isNull);
  });

  test('the first water waits for the planting, then the seed sprouts', () {
    int stage() => animator.picture.value.health[_bed]!.stage;
    animator
      ..plant(_bed)
      ..sync({_bed: _sown}, world: _world, today: _day)
      ..water(_bed)
      ..sync({_bed: _seedling}, world: _world, today: _day);
    runUntil(() => pending().isEmpty);
    expect(stage(), 0);
    runUntil(() => animator.sparkleOf(_bed) != null);
    expect(animator.gardener.activity, GardenerActivity.water);
    expect(stage(), 1);
  });

  test('a watered plant is wet at once and grows when the mascot comes', () {
    int stage() => animator.picture.value.health[_bed]!.stage;
    animator
      ..sync({_bed: _seedling}, world: _world, today: _day)
      ..water(_bed)
      ..sync({_bed: _watered}, world: _world, today: _day);
    expect(shown(), {_bed: _watered});
    expect(pending(), isEmpty);
    expect(stage(), 1);

    runUntil(() => animator.sparkleOf(_bed) != null);
    expect(animator.gardener.activity, GardenerActivity.water);
    expect(stage(), 2);
  });

  test('a plant that has just had water can move', () {
    animator
      ..sync({_bed: _seedling}, world: _world, today: _day)
      ..water(_bed)
      ..sync({_bed: _watered}, world: _world, today: _day)
      ..move(_bed, _other)
      ..sync({_other: _watered}, world: _world, today: _day);
    int stage() => animator.picture.value.health[_other]!.stage;
    expect(shown(), {_other: _watered});
    expect(stage(), 1);
    expect(animator.gardener.task!.bed, _other);

    runUntil(() => animator.sparkleOf(_other) != null);
    expect(stage(), 2);
    runUntil(() => animator.gardener.task == null);
  });

  test('a visit waits for the watering and changes nothing', () {
    animator
      ..sync({_bed: _seedling}, world: _world, today: _day)
      ..sync({_bed: _watered}, world: _world, today: _day)
      ..water(_bed)
      ..visit(_other);
    final gardener = animator.gardener;
    runUntil(() => gardener.activity == GardenerActivity.water);
    runUntil(() => gardener.activity == GardenerActivity.admire);
    expect(gardener.focus, _other);
    expect(gardener.task, isNull);
    expect(shown(), {_bed: _watered});
    expect(pending(), isEmpty);
  });

  test('a visit reports its start once on the whole walk', () {
    var starts = 0;
    animator
      ..sync(const {}, world: _world, today: _day)
      ..visit((x: 1, y: 1), onStart: () => starts++);
    final gardener = animator.gardener;
    final from = gardener.position;
    runUntil(() => gardener.activity == GardenerActivity.admire);
    expect((gardener.position - from).distance, greaterThan(3));
    expect(starts, 1);
  });

  test('a later visit or task replaces a visit under way', () {
    animator
      ..sync({_bed: _seedling}, world: _world, today: _day)
      ..visit(_other)
      ..visit(_bed);
    expect(animator.gardener.task?.bed, _bed);
    animator
      ..visit(_other)
      ..water(_bed);
    expect(animator.gardener.task?.activity, GardenerActivity.water);
  });

  test('a visit is a jump without motion', () {
    animator
      ..setReduceMotion(enabled: true)
      ..sync(const {}, world: _world, today: _day)
      ..visit(_other);
    final gardener = animator.gardener;
    expect(
      tendingTiles(_other).map((at) => Offset(1.0 * at.x, 1.0 * at.y)),
      contains(gardener.position),
    );
    expect(gardener.activity, GardenerActivity.rest);
  });

  test('a move calls the mascot away from the old bed', () {
    animator
      ..sync({_bed: _seedling}, world: _world, today: _day)
      ..water(_bed)
      ..sync({_bed: _watered}, world: _world, today: _day);
    runUntil(() => animator.gardener.activity == GardenerActivity.water);
    animator
      ..move(_bed, _other)
      ..sync({_other: _watered}, world: _world, today: _day);
    expect(animator.gardener.activity, isNot(GardenerActivity.water));
    runUntil(() => animator.gardener.activity == GardenerActivity.water);
    expect(animator.gardener.focus, _other);
    runUntil(() => animator.sparkleOf(_other) != null);
  });

  test('a move after the water leaves the mascot to finish', () {
    animator
      ..sync({_bed: _seedling}, world: _world, today: _day)
      ..water(_bed)
      ..sync({_bed: _watered}, world: _world, today: _day);
    runUntil(() => animator.gardener.revealed);
    animator
      ..move(_bed, _other)
      ..sync({_other: _watered}, world: _world, today: _day);
    expect(animator.picture.value.health[_other]!.stage, 2);
    runUntil(() => animator.gardener.activity == GardenerActivity.cheer);
  });

  for (final (count, most, world) in [
    (9, 20, _world),
    (25, 40, GardenWorld(const {Biome.meadow: (cols: 5, rows: 5)})),
    (
      75,
      160,
      GardenWorld({
        for (final biome in Biome.values)
          biome: (cols: maxBiomeSide, rows: maxBiomeSide),
      }),
    ),
  ]) {
    test('the mascot waters $count plants without a slide', () {
      final beds = [...world.beds]..shuffle(math.Random(2));
      expect(beds, hasLength(count));
      animator.sync(
        {for (final bed in beds) bed: _seedling},
        world: world,
        today: _day,
      );
      beds.forEach(animator.water);
      animator.sync(
        {for (final bed in beds) bed: _watered},
        world: world,
        today: _day,
      );
      runUntil(() {
        expect(animator.gardener.speed, lessThanOrEqualTo(maxTilesPerSecond));
        return animator.gardener.task == null;
      });
      expect(animator.seconds, inInclusiveRange(10, most));
      expect(
        animator.picture.value.health.values.map((health) => health.stage),
        everyElement(2),
      );
    });
  }

  test('one watering keeps its pace, also after a long queue', () {
    double secondsOfWater() {
      animator.water(_bed);
      runUntil(() => animator.gardener.activity == GardenerActivity.water);
      final start = animator.seconds;
      runUntil(() => animator.gardener.task == null);
      return animator.seconds - start;
    }

    animator.sync(
      {for (final bed in _world.beds) bed: _seedling},
      world: _world,
      today: _day,
    );
    expect(secondsOfWater(), closeTo(2.6, 0.05));
    _world.beds.forEach(animator.water);
    runUntil(() => animator.gardener.task == null);
    expect(secondsOfWater(), closeTo(2.6, 0.05));
  });

  test('the steps keep up with a fast walk', () {
    double strideOver(int beds) {
      animator.sync(
        {for (final bed in _world.beds) bed: _seedling},
        world: _world,
        today: _day,
      );
      _world.beds.take(beds).forEach(animator.water);
      runUntil(() => animator.walkSeconds > 0.1);
      final hurry = animator.gardener.speed / gardenerTilesPerSecond.first;
      final before = animator.walkSeconds;
      animator.tick(1 / 60);
      final cadence = (animator.walkSeconds - before) * 60;
      expect(cadence * animator.stride, closeTo(hurry, 0.01));
      return animator.stride;
    }

    final alone = strideOver(1);
    runUntil(() => animator.gardener.task == null);
    expect(strideOver(9), greaterThan(alone));
  });

  test('rain wets every plant at once without a visit', () {
    animator.sync({_bed: _seedling}, world: _world, today: _day);
    expect(animator.raining, isNull);
    animator
      ..rain()
      ..sync({_bed: _watered}, world: _world, today: _day);
    expect(animator.raining, 0);
    expect(shown(), {_bed: _watered});
    expect(animator.picture.value.health[_bed]!.stage, 2);
    expect(animator.gardener.task, isNull);
    runUntil(() => (animator.raining ?? 0) > 0.5);
    runUntil(() => animator.raining == null);
    expect(animator.seconds, closeTo(rainSeconds, 0.05));

    animator
      ..rain()
      ..setReduceMotion(enabled: true);
    expect(animator.raining, isNull);
    animator.rain();
    expect(animator.raining, isNull);
  });

  test('a moved plant shows in its new bed at once', () {
    animator
      ..sync({_bed: _watered}, world: _world, today: _day)
      ..move(_bed, _other)
      ..sync({_other: _watered}, world: _world, today: _day);
    expect(shown(), {_other: _watered});
    expect(pending(), isEmpty);
    expect(animator.gardener.task, isNull);
    expect(animator.popOf(_other), lessThan(1));
    expect(animator.sparkleOf(_other), isNull);
  });

  test('the mascot turns to show its back and turns again to water', () {
    animator
      ..sync({_bed: _seedling}, world: _world, today: _day)
      ..water(_bed);
    runUntil(() => animator.pose.away);
    expect(animator.gardener.facingAway, isTrue);
    expect(animator.pose.slide.abs(), greaterThan(0.9));

    runUntil(() => (animator.taskProgress ?? 0) > 0.1);
    expect(animator.gardener.activity, GardenerActivity.water);
    expect(animator.pose.away, isFalse);
    expect(animator.pose.slide, 0);
  });

  test('a turn keeps the width and hides the face edge on', () {
    var slid = false;
    for (var frame = 0; frame < 60 * 30; frame++) {
      final before = animator.pose;
      animator.tick(1 / 60);
      expect(animator.turn.abs(), 1);
      slid |= animator.pose.slide != 0;
      if (animator.pose.away != before.away) {
        expect(animator.pose.slide.abs(), greaterThan(0.9));
      }
    }
    expect(slid, isTrue);
  });

  test('a turn goes round one way and a corner keeps the step', () {
    var turns = 0;
    var corners = 0;
    for (var frame = 0; frame < 60 * 60 * 5; frame++) {
      final before = animator.pose;
      final mirror = animator.turn;
      animator.tick(1 / 60);
      final pose = animator.pose;
      if (pose.away != before.away) {
        turns++;
        expect(
          (pose.slide * animator.turn).sign,
          -(before.slide * mirror).sign,
        );
      } else if (animator.turn != mirror) {
        corners++;
        expect(
          pose.lean * animator.turn,
          closeTo(before.lean * mirror, _smoothLean),
        );
      }
    }
    expect(turns, greaterThan(10));
    expect(corners, greaterThan(10));
  });

  test('coral sponges go round with the body and the fish swim on', () {
    var last = CoralPainter(stage: 4, pose: animator.pose);
    var mirror = animator.turn;
    var backs = 0;
    for (var frame = 0; frame < 60 * 60 * 5; frame++) {
      animator.tick(1 / 60);
      final now = CoralPainter(stage: 4, pose: animator.pose);
      final side = now.swivel * animator.turn;
      expect(side, closeTo(last.swivel * mirror, _smoothSwivel));
      if (now.pose.slide == 0) expect(side, now.pose.away ? -1 : 1);
      if (now.pose.away) backs++;
      for (final (index, fish) in now.shoal.indexed) {
        expect(
          (fish.centre.dx - 50) * animator.turn,
          closeTo((last.shoal[index].centre.dx - 50) * mirror, _smoothSwim),
        );
      }
      last = now;
      mirror = animator.turn;
    }
    expect(backs, greaterThan(100));
  });

  test('marks on a dome go round its edge and rest where they are drawn', () {
    const homes = [-0.76, -0.38, 0.02, 0.44];
    List<({double x, double narrow})> marks() {
      final painter = FungiPainter(stage: 4, pose: animator.pose);
      return [
        for (final home in homes)
          switch (painter.roundDome(home, 0.9)) {
            (:final x, :final narrow) => (x: x * animator.turn, narrow: narrow),
          },
      ];
    }

    var last = marks();
    var wraps = 0;
    for (var frame = 0; frame < 60 * 60 * 5; frame++) {
      animator.tick(1 / 60);
      final now = marks();
      for (final (index, mark) in now.indexed) {
        if (animator.pose.slide == 0) {
          expect(mark.x, closeTo(homes[index], 1e-9));
          expect(mark.narrow, closeTo(1, 1e-9));
        }
        if ((mark.x - last[index].x).abs() > 0.9) {
          wraps++;
          expect(mark.narrow + last[index].narrow, lessThan(0.5));
        } else {
          expect(mark.x, closeTo(last[index].x, _smoothSpot));
        }
      }
      last = now;
    }
    expect(wraps, greaterThan(20));
  });

  test('the mascot looks back at a tap while it walks away', () {
    runUntil(() => animator.pose.away && animator.pose.slide == 0);
    animator.greet();
    runUntil(() => !animator.pose.away);
    expect(animator.gardener.facingAway, isTrue);
  });

  test('without motion the mascot always faces the user', () {
    animator.plant(_bed);
    runUntil(() => animator.pose.away && animator.pose.slide != 0);
    animator.setReduceMotion(enabled: true);
    expect(animator.pose.away, isFalse);
    expect(animator.pose.slide, 0);

    animator
      ..setReduceMotion(enabled: false)
      ..tick(0.001);
    expect(animator.pose.away, isFalse);
    expect(animator.gardener.facingAway, isFalse);
  });

  test('a write that the server refuses leaves the bed as stored', () {
    animator
      ..plant(_bed)
      ..sync({_bed: _seedling}, world: _world, today: _day)
      ..sync({}, world: _world, today: _day);
    runUntil(() => pending().isEmpty);
    expect(shown(), isEmpty);
  });

  test('reduced motion does every task at once and stays still', () {
    animator
      ..sync({_bed: _seedling}, world: _world, today: _day)
      ..water(_bed)
      ..sync({_bed: _watered}, world: _world, today: _day)
      ..setReduceMotion(enabled: true);
    expect(shown(), {_bed: _watered});
    expect(pending(), isEmpty);

    animator
      ..move(_bed, _other)
      ..sync({_other: _watered}, world: _world, today: _day);
    expect(shown(), {_other: _watered});
    expect(animator.popOf(_other), 1);
    final seconds = animator.seconds;
    animator.tick(1);
    expect(animator.seconds, seconds);
  });

  test('a dormant plant sparkles when water wakes it', () {
    const asleep = (
      kind: PlantKind.lavender,
      waterings: 1,
      lastWatered: '2025-12-01',
    );
    animator.sync({_bed: asleep}, world: _world, today: _day);
    expect(animator.picture.value.health[_bed]!.dormant, isTrue);
    animator
      ..water(_bed)
      ..sync({_bed: asleep.wateredOn(_day)}, world: _world, today: _day);
    runUntil(() => animator.sparkleOf(_bed) != null);
    expect(animator.picture.value.health[_bed]!.dormant, isFalse);
  });

  test('a new day withers the picture', () {
    animator.sync({_bed: _watered}, world: _world, today: _day);
    expect(animator.picture.value.health[_bed]!.witherStep, 0);
    animator.sync(
      {_bed: _watered},
      world: _world,
      today: (date: '2026-01-05', lastAction: ''),
    );
    expect(animator.picture.value.health[_bed]!.witherStep, 1);
  });

  test('a refused biome takes its tasks along', () {
    const coast = (x: -3, y: 3);
    animator
      ..sync(
        {},
        world: GardenWorld(const {Biome.coast: newBiomeSize}),
        today: _day,
      )
      ..plant(coast)
      ..sync({}, world: _world, today: _day);
    expect(pending(), isEmpty);
    expect(animator.gardener.task, isNull);
    for (var frame = 0; frame < 60 * 30; frame++) {
      animator.tick(1 / 60);
    }
  });
}
