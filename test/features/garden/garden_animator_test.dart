import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/gardener.dart';
import 'package:seed_app/features/garden/presentation/garden_animator.dart';
import 'package:seed_app/features/mascot/presentation/drawn/coral_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/fungi_painter.dart';

const _bed = (x: 1, y: 1);
const _other = (x: 5, y: 5);
const GardenPlant _seedling = (
  kind: PlantKind.lavender,
  waterings: 0,
  lastWatered: null,
);
const GardenPlant _watered = (
  kind: PlantKind.lavender,
  waterings: 1,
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
    for (var frame = 0; frame < 60 * 60 && !done(); frame++) {
      animator.tick(1 / 60);
    }
    expect(done(), isTrue, reason: 'within a minute');
  }

  Garden shown() => animator.picture.value.garden;
  Set<Object> pending() => animator.picture.value.pending;

  test('a new plant shows only once the mascot has planted it', () {
    animator
      ..plant(_bed)
      ..sync({_bed: _seedling});
    expect(shown(), isEmpty);
    expect(pending(), {_bed});

    runUntil(() => pending().isEmpty);
    expect(animator.gardener.activity, GardenerActivity.plant);
    expect(shown(), {_bed: _seedling});
    expect(animator.popOf(_bed), lessThan(1));
    expect(animator.sparkleOf(_bed), isNull);
  });

  test('a watered plant grows and sparkles when the mascot waters it', () {
    animator
      ..sync({_bed: _seedling})
      ..water(_bed)
      ..sync({_bed: _watered});
    expect(shown(), {_bed: _seedling});

    runUntil(() => pending().isEmpty);
    expect(shown(), {_bed: _watered});
    expect(animator.sparkleOf(_bed), isNotNull);
  });

  test('a moved plant is carried from its old bed to the new one', () {
    animator
      ..sync({_bed: _watered})
      ..move(_bed, _other)
      ..sync({_other: _watered});
    expect(shown(), {_bed: _watered});

    runUntil(() => animator.carried != null);
    expect(shown(), isEmpty);
    expect(animator.carried, _watered);

    runUntil(() => pending().isEmpty);
    expect(shown(), {_other: _watered});
    expect(animator.carried, isNull);
  });

  test('the mascot turns to show its back and turns again to water', () {
    animator
      ..sync({_bed: _seedling})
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
      ..sync({_bed: _seedling})
      ..sync({});
    runUntil(() => pending().isEmpty);
    expect(shown(), isEmpty);
  });

  test('reduced motion does every task at once and stays still', () {
    animator
      ..sync({_bed: _seedling})
      ..water(_bed)
      ..sync({_bed: _watered})
      ..setReduceMotion(enabled: true);
    expect(shown(), {_bed: _watered});
    expect(pending(), isEmpty);

    animator
      ..move(_bed, _other)
      ..sync({_other: _watered});
    expect(shown(), {_other: _watered});
    final seconds = animator.seconds;
    animator.tick(1);
    expect(animator.seconds, seconds);
  });
}
