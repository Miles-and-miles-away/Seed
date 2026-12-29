import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gesture.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';

import '../../../../helpers/test_helpers.dart';

final _day = DateTime(2026, 3, 10, 12);
final _night = DateTime(2026, 3, 10, 23);

void main() {
  Future<void> pumpHero(
    WidgetTester tester, {
    DateTime? now,
    bool idles = false,
    bool reduce = false,
    List<MascotGesture>? play,
    String speciesId = 'seed',
    int stage = 2,
  }) => tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(disableAnimations: reduce),
      child: createTestWidget(
        overrides: [clockProvider.overrideWithValue(() => now ?? _day)],
        scaffold: true,
        child: Center(
          child: DrawnMascot(
            speciesId: speciesId,
            stage: stage,
            size: 200,
            wavesOnTap: true,
            idles: idles,
            play: play,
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

  Future<void> run(WidgetTester tester, double seconds) async {
    for (var i = 0; i < seconds * 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// The largest [value] over the next [seconds].
  Future<double> peak(
    WidgetTester tester,
    double seconds,
    double Function(MascotPose) value,
  ) async {
    var top = double.negativeInfinity;
    for (var i = 0; i < seconds * 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      final now = value(pose(tester));
      if (now > top) top = now;
    }
    return top;
  }

  test('the night runs from 22:00 to 06:00', () {
    for (final (hour, night) in [
      (21, false),
      (22, true),
      (0, true),
      (5, true),
      (6, false),
    ]) {
      expect(
        isMascotNight(DateTime(2026, 3, 10, hour)),
        night,
        reason: '$hour',
      );
    }
  });

  testWidgets('it is asleep on the first frames of a night visit', (
    tester,
  ) async {
    await pumpHero(tester, now: _night, idles: true);
    await run(tester, 0.2);
    expect(pose(tester).eyeOpen, lessThan(0.2));
  });

  testWidgets('a touch wakes it, and it falls asleep again', (tester) async {
    await pumpHero(tester, now: _night, idles: true);
    await run(tester, 1);
    // A touch brings heavy blinks as often as the yawn that wakes it.
    var open = 0.0;
    for (var touch = 0; touch < 20 && open < 0.8; touch++) {
      await tester.tapAt(const Offset(5, 5));
      await run(tester, 10);
      open = await peak(tester, 1, (pose) => pose.eyeOpen);
    }
    expect(open, greaterThan(0.8));

    await run(tester, 70);
    expect(await peak(tester, 2, (pose) => pose.eyeOpen), lessThan(0.2));
  });

  testWidgets('it stays awake at night off Home and under reduce motion', (
    tester,
  ) async {
    await pumpHero(tester, now: _night);
    await run(tester, 1);
    expect(await peak(tester, 1, (pose) => pose.eyeOpen), greaterThan(0.8));

    await tester.pumpWidget(const SizedBox.shrink());
    await pumpHero(tester, now: _night, idles: true, reduce: true);
    await run(tester, 1);
    expect(await peak(tester, 1, (pose) => pose.eyeOpen), greaterThan(0.8));
  });

  testWidgets('a held finger makes it nuzzle until the finger lifts', (
    tester,
  ) async {
    await pumpHero(tester);
    await run(tester, 0.2);
    final center = tester.getCenter(find.byType(DrawnMascot));
    final finger = await tester.startGesture(center + const Offset(40, 0));
    await run(tester, 1);
    final held = await peak(tester, 1, (pose) => pose.lean.abs());
    await finger.up();
    await run(tester, 1);
    final released = await peak(tester, 1, (pose) => pose.lean.abs());
    expect(held, greaterThan(released + 0.02));
  });

  for (final (taps, giggles) in [(2, false), (3, true)]) {
    testWidgets('$taps quick taps ${giggles ? '' : 'do not '}tickle it', (
      tester,
    ) async {
      await pumpHero(tester);
      await run(tester, 0.2);
      for (var i = 0; i < taps; i++) {
        await tester.tap(find.byType(DrawnMascot));
        await run(tester, 0.2);
      }
      // A wave lifts one arm high, a giggle both.
      final arms = await peak(tester, 6, (pose) => min(pose.armL, pose.armR));
      expect(arms, giggles ? greaterThan(0.5) : lessThan(0.5));
    });
  }

  testWidgets('a youngest mascot sparkles at the third quick tap', (
    tester,
  ) async {
    await pumpHero(tester, speciesId: 'coral', stage: 1);
    await run(tester, 0.2);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byType(DrawnMascot));
      await run(tester, 0.2);
    }
    expect(await peak(tester, 6, (pose) => pose.sparkle), greaterThan(0.5));
  });

  testWidgets('later taps do more than wave at stage 1', (tester) async {
    await pumpHero(tester, speciesId: 'coral', stage: 1);
    await run(tester, 0.2);
    var others = 0;
    for (var i = 0; i < 30; i++) {
      await tester.tap(find.byType(DrawnMascot));
      if (await peak(tester, 4, (pose) => pose.armR) < 1) others++;
    }
    expect(others, greaterThan(0));
  });

  testWidgets('a listed gesture plays once at mount', (tester) async {
    const play = [MascotGesture.wave];
    await pumpHero(tester, play: play);
    expect(await peak(tester, 2, (pose) => pose.armR), greaterThan(1));
    await run(tester, 2);
    await pumpHero(tester, play: play);
    expect(await peak(tester, 2, (pose) => pose.armR), lessThan(1));
  });

  testWidgets('a gesture it cannot do becomes a smile', (tester) async {
    await pumpHero(tester, play: const [MascotGesture.sporePuff]);
    expect(await peak(tester, 1, (pose) => pose.smile), greaterThan(0.8));
  });
}
