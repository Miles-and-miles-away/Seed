import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/gardener.dart';
import 'package:seed_app/features/garden/presentation/garden_animator.dart';
import 'package:seed_app/features/mascot/presentation/drawn/coral_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/fungi_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gesture.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart';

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
    (25, 40, GardenWorld(const {GardenPlace.home: (cols: 5, rows: 5)})),
    (
      75,
      160,
      GardenWorld({
        for (final place in GardenPlace.values)
          place: (cols: maxBiomeSide, rows: maxBiomeSide),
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
      expect(cadence * animator.stride * animator.growth, closeTo(hurry, 0.01));
      return animator.stride;
    }

    final alone = strideOver(1);
    runUntil(() => animator.gardener.task == null);
    expect(strideOver(9), greaterThan(alone));

    runUntil(() => animator.gardener.task == null);
    animator.growth = 0.7;
    expect(strideOver(1), greaterThan(alone));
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

  testWidgets('without motion a greeting is a short smile', (tester) async {
    animator
      ..setReduceMotion(enabled: true)
      ..greet();
    expect(animator.gesture, isNull);
    expect(animator.pose.smile, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(animator.pose.smile, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(animator.pose.smile, 0);
  });

  test('a long frame counts as a tenth of a second', () {
    animator.tick(60);
    expect(animator.seconds, closeTo(0.1, 1e-9));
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
        world: GardenWorld(const {GardenPlace.left: newBiomeSize}),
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

  group('gestures', () {
    const fullGrown = (
      kind: PlantKind.lavender,
      waterings: 60,
      lastWatered: _today,
    );

    /// Every gesture of a long stroll, by what the mascot was doing.
    Map<GardenerActivity, List<MascotPose>> stroll({
      String? species = 'seed',
      int stage = 4,
      Garden garden = const {},
      double minutes = 20,
    }) {
      animator
        ..speciesId = species
        ..gardener.mascotStage = stage
        ..sync(garden, world: _world, today: _day);
      final seen = <GardenerActivity, List<MascotPose>>{};
      for (var frame = 0; frame < minutes * 60 * 20; frame++) {
        animator.tick(1 / 20);
        (seen[animator.gardener.activity] ??= []).add(animator.pose);
      }
      return seen;
    }

    test('come at some stops and never twice in a row', () {
      animator
        ..speciesId = 'seed'
        ..gardener.mascotStage = 4
        ..sync({}, world: _world, today: _day);
      final played = <MascotGesture>[];
      var stops = 0;
      var quiet = 0;
      MascotGesture? shown;
      var last = animator.gardener.activity;
      for (var frame = 0; frame < 40 * 60 * 20; frame++) {
        animator.tick(1 / 20);
        final gesture = animator.gesture;
        if (gesture != null && gesture != shown) played.add(gesture);
        shown = gesture;
        final now = animator.gardener.activity;
        if (now != last && now == GardenerActivity.rest) {
          stops++;
          if (gesture == null) quiet++;
        }
        last = now;
      }
      expect(quiet / stops, inInclusiveRange(0.25, 0.7));
      expect(played.toSet(), {
        MascotGesture.lookAround,
        MascotGesture.hum,
        MascotGesture.smile,
        MascotGesture.giggle,
        MascotGesture.rustle,
      });
      for (var i = 1; i < played.length; i++) {
        expect(played[i], isNot(played[i - 1]));
      }
    });

    test('a hum may go with a walk and keeps the steps', () {
      final walks = stroll()[GardenerActivity.walk]!;
      final humming = walks.where((pose) => pose.tune % 1 > 0);
      expect(humming, isNotEmpty);
      expect(humming.length, lessThan(walks.length * 0.7));
      expect(humming.any((pose) => pose.kickR != 0), isTrue);
    });

    test('a stage that cannot hum stays quiet on its walk', () {
      final walks = stroll(stage: 1)[GardenerActivity.walk]!;
      expect(walks.every((pose) => pose.tune % 1 == 0), isTrue);
    });

    test('a full-grown plant can make the mascot proud', () {
      final beds = {for (final bed in _world.beds) bed: fullGrown};
      final admiring = stroll(garden: beds)[GardenerActivity.admire]!;
      expect(
        admiring.any((pose) => pose.sparkle > 0 || pose.glow % 1 > 0),
        isTrue,
      );
    });

    test('a growing plant does not', () {
      final beds = {for (final bed in _world.beds) bed: _watered};
      final admiring = stroll(garden: beds)[GardenerActivity.admire]!;
      expect(
        admiring.every((pose) => pose.sparkle == 0 && pose.glow % 1 == 0),
        isTrue,
      );
    });

    test('the rest lasts as long as the gesture', () {
      animator
        ..speciesId = 'seed'
        ..gardener.mascotStage = 4
        ..sync({}, world: _world, today: _day);
      for (var stop = 0; stop < 20; stop++) {
        runUntil(
          () =>
              animator.gardener.activity == GardenerActivity.walk &&
              animator.gesture == null,
        );
        runUntil(() => animator.gesture != null);
        final from = animator.seconds;
        final length = animator.gesture!.seconds;
        runUntil(
          () =>
              animator.gesture == null ||
              animator.seconds - from >= length - 0.05,
        );
        expect(animator.seconds - from, closeTo(length, 0.1));
      }
    });

    test('a task ends one at once', () {
      animator
        ..speciesId = 'seed'
        ..gardener.mascotStage = 4
        ..sync({_bed: _seedling}, world: _world, today: _day);
      runUntil(
        () =>
            animator.gardener.activity == GardenerActivity.rest &&
            animator.gesture != null,
      );
      animator
        ..water(_bed)
        ..tick(1 / 60);
      expect(animator.gesture, isNull);
      expect(animator.gardener.activity, isNot(GardenerActivity.rest));
    });

    test('a task ends a hum on the walk with a blend', () {
      animator
        ..speciesId = 'seed'
        ..gardener.mascotStage = 4
        ..sync({_bed: _seedling}, world: _world, today: _day);
      runUntil(
        () =>
            animator.gardener.activity == GardenerActivity.walk &&
            animator.pose.glad > 0.9,
      );
      animator
        ..water(_bed)
        ..tick(1 / 60);
      expect(animator.gesture, isNull);
      expect(animator.pose.glad, inExclusiveRange(0.5, 1));
      runUntil(() => animator.pose.glad == 0);
    });

    test('none come without motion', () {
      animator.setReduceMotion(enabled: true);
      final before = animator.pose;
      final poses = stroll(minutes: 2).values.expand((poses) => poses);
      expect(poses.every((pose) => identical(pose, before)), isTrue);
    });
  });

  group('after a break', () {
    MascotGesture? welcome(String species, int stage) {
      animator
        ..speciesId = species
        ..gardener.mascotStage = stage
        ..welcomeBack()
        ..tick(1 / 60);
      return animator.gesture;
    }

    for (final (species, stage, gesture) in const [
      ('seed', 3, MascotGesture.wave),
      ('seed', 4, MascotGesture.perch),
      ('coral', 2, MascotGesture.wave),
      ('coral', 3, MascotGesture.kiss),
      ('fungi', 1, MascotGesture.wave),
      ('fungi', 2, MascotGesture.hatTip),
    ]) {
      test('$species at stage $stage greets with ${gesture.name}', () {
        expect(welcome(species, stage), gesture);
        final end = animator.seconds + gesture.seconds - 0.1;
        while (animator.seconds < end) {
          animator.tick(1 / 60);
          expect(animator.gardener.activity, GardenerActivity.rest);
          expect(animator.gesture, gesture);
        }
        runUntil(() => animator.gesture != gesture);
      });
    }

    test('a mascot on a walk greets when it stops', () {
      runUntil(() => animator.gardener.activity == GardenerActivity.walk);
      expect(welcome('fungi', 2), isNot(MascotGesture.hatTip));
      runUntil(() => animator.gardener.activity != GardenerActivity.walk);
      expect(animator.gesture, MascotGesture.hatTip);
    });

    test('a task takes the place of the greeting', () {
      animator
        ..sync({_bed: _seedling}, world: _world, today: _day)
        ..water(_bed);
      expect(welcome('fungi', 2), isNull);
      runUntil(() {
        expect(animator.gesture, isNot(MascotGesture.hatTip));
        return animator.gardener.activity == GardenerActivity.cheer;
      });
    });

    test('a sleeper sleeps on without a greeting', () {
      animator.setNight(enabled: true, atOnce: true);
      expect(welcome('fungi', 2), isNull);
      expect(animator.gardener.activity, GardenerActivity.sleep);
    });

    test('without motion it stays still', () {
      animator.setReduceMotion(enabled: true);
      expect(welcome('fungi', 2), isNull);
    });
  });

  group('at night', () {
    GardenerActivity activity() => animator.gardener.activity;
    Offset spot() => sleepSpotOf(_world);

    void open({bool atOnce = true}) => animator
      ..speciesId = 'seed'
      ..gardener.mascotStage = 4
      ..sync({_bed: _seedling}, world: _world, today: _day)
      ..setNight(enabled: true, atOnce: atOnce);

    test('the mascot is asleep at once when the garden opens', () {
      open();
      expect(activity(), GardenerActivity.sleep);
      expect(animator.gardener.position, spot());
      expect(animator.pose.eyeOpen, 0);
      runUntil(() => animator.seconds > 60);
      expect(activity(), GardenerActivity.sleep);
    });

    test('it walks to bed when the night starts, and back in the morning', () {
      open(atOnce: false);
      expect(activity(), isNot(GardenerActivity.sleep));
      var last = animator.gardener.position;
      runUntil(() {
        final now = animator.gardener.position;
        expect((now - last).distance, lessThan(0.5));
        last = now;
        return activity() == GardenerActivity.sleep;
      });
      expect(last, spot());

      animator.setNight(enabled: false);
      runUntil(() => animator.gardener.position == Offset.zero);
      runUntil(() => activity() == GardenerActivity.rest);
      runUntil(() => activity() == GardenerActivity.walk);
    });

    test('a task wakes it, and it goes back to sleep', () {
      open();
      animator
        ..water(_bed)
        ..tick(1 / 60);
      expect(activity(), GardenerActivity.walk);
      runUntil(() => activity() == GardenerActivity.water);
      runUntil(() => activity() == GardenerActivity.rest);
      runUntil(() => activity() == GardenerActivity.sleep);
      expect(animator.gardener.position, spot());
    });

    test('a task on the way to bed turns it round', () {
      open(atOnce: false);
      runUntil(() {
        final at = animator.gardener.position;
        return at.dx + at.dy < -1;
      });
      animator.water(_bed);
      runUntil(() => activity() == GardenerActivity.water);
      runUntil(() => activity() == GardenerActivity.sleep);
    });

    test('it wakes with a yawn in its hammock, then gets out and waves', () {
      open();
      expect(animator.inHammock, 1);
      animator
        ..setNight(enabled: false)
        ..tick(1 / 60);
      expect(animator.gesture, MascotGesture.yawn);
      runUntil(() {
        if (animator.gesture != MascotGesture.yawn) return true;
        expect(animator.gardener.position, spot());
        expect(animator.inHammock, 1);
        return false;
      });
      runUntil(() => animator.gesture == MascotGesture.wave);
      runUntil(() => animator.inHammock == 0);
      expect(activity(), isNot(GardenerActivity.sleep));
    });

    test('a wake on its way to bed brings only a wave', () {
      open(atOnce: false);
      animator
        ..tick(1 / 60)
        ..setNight(enabled: false)
        ..tick(1 / 60);
      expect(animator.gesture, MascotGesture.wave);
    });

    test('up at bed time, it yawns more than anything else', () {
      Map<MascotGesture, int> gestures({required bool drowsy}) {
        final up = GardenAnimator(random: math.Random(3))
          ..speciesId = 'seed'
          ..gardener.mascotStage = 4
          ..drowsy = drowsy
          ..sync({_bed: _seedling}, world: _world, today: _day);
        addTearDown(up.dispose);
        final counts = <MascotGesture, int>{};
        MascotGesture? last;
        for (var frame = 0; frame < 60 * 60 * 20; frame++) {
          up.tick(1 / 60);
          final now = up.gesture;
          if (now != null && now != last) {
            counts.update(now, (n) => n + 1, ifAbsent: () => 1);
          }
          last = now;
        }
        return counts;
      }

      final drowsy = gestures(drowsy: true);
      final yawns = drowsy.remove(MascotGesture.yawn)!;
      expect(drowsy.values, everyElement(lessThan(yawns)));
      expect(gestures(drowsy: false)[MascotGesture.yawn] ?? 0, lessThan(yawns));
    });

    test('a tap by day brings a wave', () {
      animator
        ..greet()
        ..tick(1 / 60);
      expect(animator.gesture, MascotGesture.wave);
    });

    test('without motion it sits asleep and still, also after a task', () {
      animator.setReduceMotion(enabled: true);
      open();
      expect(animator.gardener.position, spot());
      final asleep = animator.pose;
      expect(asleep.eyeOpen, 0);
      animator
        ..tick(1)
        ..greet()
        ..tick(1);
      expect(animator.pose, same(asleep));
      animator.water(_bed);
      expect(activity(), GardenerActivity.sleep);
      expect(animator.gardener.position, spot());
      expect(animator.pose.eyeOpen, 0);
    });
  });
}
