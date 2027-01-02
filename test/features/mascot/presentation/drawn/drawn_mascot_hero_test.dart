import 'dart:math';
import 'dart:ui' show SemanticsAction;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gesture.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart';

import '../../../../helpers/test_helpers.dart';

void main() {
  Future<void> pumpHero(
    WidgetTester tester, {
    bool idles = false,
    bool drowsy = false,
    bool reduce = false,
    List<MascotGesture>? play,
    String speciesId = 'seed',
    int stage = 2,
  }) => tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(disableAnimations: reduce),
      child: createTestWidget(
        scaffold: true,
        child: Center(
          child: DrawnMascot(
            speciesId: speciesId,
            stage: stage,
            size: 200,
            wavesOnTap: true,
            idles: idles,
            drowsy: drowsy,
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

  testWidgets('a drowsy mascot naps after a minute, and a touch wakes it', (
    tester,
  ) async {
    await pumpHero(tester, idles: true, drowsy: true);
    await run(tester, 50);
    await tester.tapAt(const Offset(5, 5));
    await run(tester, 50);
    expect(await peak(tester, 1, (pose) => pose.eyeOpen), greaterThan(0.8));

    await run(tester, 20);
    expect(await peak(tester, 2, (pose) => pose.eyeOpen), lessThan(0.2));

    // A touch brings heavy blinks as often as the yawn that wakes it.
    var open = 0.0;
    for (var touch = 0; touch < 20 && open < 0.8; touch++) {
      await tester.tapAt(const Offset(5, 5));
      await run(tester, 10);
      open = await peak(tester, 1, (pose) => pose.eyeOpen);
    }
    expect(open, greaterThan(0.8));
  });

  testWidgets('it takes no nap by day or under reduce motion', (tester) async {
    await pumpHero(tester, idles: true);
    await run(tester, 80);
    expect(await peak(tester, 1, (pose) => pose.eyeOpen), greaterThan(0.8));

    await tester.pumpWidget(const SizedBox.shrink());
    await pumpHero(tester, idles: true, drowsy: true, reduce: true);
    await run(tester, 80);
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

  testWidgets('a cancelled touch ends the nuzzle', (tester) async {
    await pumpHero(tester);
    await run(tester, 0.2);
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(DrawnMascot)) + const Offset(40, 0),
    );
    await run(tester, 2);
    final held = await peak(tester, 1, (pose) => pose.lean.abs());
    await finger.cancel();
    final elsewhere = await tester.startGesture(const Offset(5, 5), pointer: 2);
    await run(tester, 1);
    final released = await peak(tester, 1, (pose) => pose.lean.abs());
    expect(held, greaterThan(released + 0.02));
    await elsewhere.up();
  });

  testWidgets('a long press from a screen reader gives one nuzzle', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpHero(tester);
    await run(tester, 0.2);
    tester.semantics.longPress(
      find.semantics.byAction(SemanticsAction.longPress),
    );
    final leant = await peak(tester, 3, (pose) => pose.lean.abs());
    await run(tester, 1);
    final after = await peak(tester, 3, (pose) => pose.lean.abs());
    expect(leant, greaterThan(after + 0.02));
    semantics.dispose();
  });

  testWidgets('a held sleeper gets up before it nuzzles', (tester) async {
    await pumpHero(tester, idles: true, drowsy: true);
    final side =
        tester.getCenter(find.byType(DrawnMascot)) + const Offset(40, 0);
    // The sleeper answers a finger at random, so each answer gets its turn.
    for (var i = 0; i < 8; i++) {
      await run(tester, 70);
      expect(await peak(tester, 10, (pose) => pose.sink), greaterThan(0.75));

      final finger = await tester.startGesture(side);
      var sink = pose(tester).sink;
      var jump = 0.0;
      for (var frame = 0; frame < 120; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        final now = pose(tester).sink;
        jump = max(jump, (now - sink).abs());
        sink = now;
      }
      expect(jump, lessThan(0.1));
      expect(sink, lessThan(0.1));
      expect(
        await peak(tester, 1, (pose) => pose.lean.abs()),
        greaterThan(0.02),
      );
      await finger.up();
    }
  });

  testWidgets('a second finger takes neither the gaze nor the nuzzle', (
    tester,
  ) async {
    await pumpHero(tester);
    await run(tester, 0.2);
    final center = tester.getCenter(find.byType(DrawnMascot));
    final first = await tester.startGesture(
      center + const Offset(40, 0),
      pointer: 1,
    );
    await run(tester, 2);
    final gaze = pose(tester).gaze;
    expect(gaze.dx, greaterThan(0));

    final second = await tester.startGesture(const Offset(5, 5), pointer: 2);
    await run(tester, 1);
    expect(pose(tester).gaze.dx, closeTo(gaze.dx, 0.01));
    await second.up();
    await run(tester, 1);
    expect(pose(tester).gaze.dx, closeTo(gaze.dx, 0.01));
    final held = await peak(tester, 1, (pose) => pose.lean.abs());
    await first.up();
    await run(tester, 2);
    expect(held, greaterThan(pose(tester).lean.abs() + 0.02));
    expect(pose(tester).gaze.distance, lessThan(0.01));
  });

  testWidgets('the cancel of a second finger leaves the nuzzle', (
    tester,
  ) async {
    await pumpHero(tester);
    await run(tester, 0.2);
    final center = tester.getCenter(find.byType(DrawnMascot));
    final first = await tester.startGesture(
      center + const Offset(40, 0),
      pointer: 1,
    );
    await run(tester, 2);
    for (final place in [const Offset(5, 5), center]) {
      final second = await tester.startGesture(place, pointer: 2);
      await run(tester, 1);
      await second.cancel();
      await run(tester, 1);
      expect(
        await peak(tester, 1, (pose) => pose.lean.abs()),
        greaterThan(0.02),
        reason: '$place',
      );
    }
    await first.up();
    await run(tester, 1);
    expect(await peak(tester, 1, (pose) => pose.lean.abs()), lessThan(0.02));
  });

  testWidgets('with a finger elsewhere, the one on it ends the nuzzle', (
    tester,
  ) async {
    await pumpHero(tester);
    await run(tester, 0.2);
    final elsewhere = await tester.startGesture(const Offset(5, 5), pointer: 1);
    final touch = await tester.startGesture(
      tester.getCenter(find.byType(DrawnMascot)),
      pointer: 2,
    );
    await run(tester, 2);
    final held = await peak(tester, 1, (pose) => pose.lean.abs());
    await touch.cancel();
    await run(tester, 1);
    final released = await peak(tester, 1, (pose) => pose.lean.abs());
    expect(held, greaterThan(released + 0.02));
    await elsewhere.up();
  });

  testWidgets('a new visit follows a new finger', (tester) async {
    await pumpHero(tester);
    await run(tester, 0.2);
    final center = tester.getCenter(find.byType(DrawnMascot));
    final lost = await tester.startGesture(
      center + const Offset(150, 0),
      pointer: 1,
    );
    await run(tester, 1);
    expect(pose(tester).gaze.dx, greaterThan(0.1));

    await tester.pump(const Duration(seconds: 2));
    final next = await tester.startGesture(
      center - const Offset(150, 0),
      pointer: 2,
    );
    await run(tester, 1);
    expect(pose(tester).gaze.dx, lessThan(-0.1));
    await next.up();
    await lost.up();
  });

  testWidgets('on a new visit a tap ends the nuzzle of a lost finger', (
    tester,
  ) async {
    await pumpHero(tester);
    await run(tester, 0.2);
    final center = tester.getCenter(find.byType(DrawnMascot));
    final lost = await tester.startGesture(center, pointer: 1);
    await run(tester, 2);
    await tester.pump(const Duration(seconds: 2));
    await tester.tapAt(center, pointer: 2);
    final elsewhere = await tester.startGesture(const Offset(5, 5), pointer: 3);
    await run(tester, 5);
    expect(await peak(tester, 1, (pose) => pose.lean.abs()), lessThan(0.02));
    await elsewhere.up();
    await lost.up();
  });

  testWidgets('on its page a drowsy mascot yawns', (tester) async {
    await pumpHero(tester, drowsy: true);
    // The gesture is random, so it gets some visits to come.
    var mouth = 0.0;
    for (var visit = 0; visit < 20 && mouth < 0.5; visit++) {
      await tester.pump(const Duration(seconds: 2));
      mouth = await peak(tester, 20, (pose) => pose.wow);
    }
    expect(mouth, greaterThan(0.5));
  });

  testWidgets('on its page a drowsy mascot naps, and a tap wakes it', (
    tester,
  ) async {
    await pumpHero(tester, drowsy: true);
    // The sleeper answers a finger at random, so each answer gets its turn.
    for (var i = 0; i < 8; i++) {
      await run(tester, 75);
      expect(await peak(tester, 2, (pose) => pose.eyeOpen), lessThan(0.2));
      await tester.tap(find.byType(DrawnMascot));
      await run(tester, 5);
      expect(await peak(tester, 3, (pose) => pose.eyeOpen), greaterThan(0.8));
    }
  });

  testWidgets('a sleeper gets up when bed time ends', (tester) async {
    await pumpHero(tester, drowsy: true);
    await run(tester, 75);
    expect(await peak(tester, 2, (pose) => pose.eyeOpen), lessThan(0.2));
    await pumpHero(tester);
    await run(tester, 2);
    expect(await peak(tester, 3, (pose) => pose.eyeOpen), greaterThan(0.8));
  });

  testWidgets('a gesture becomes a smile when reduce motion comes on', (
    tester,
  ) async {
    await pumpHero(tester);
    await run(tester, 0.2);
    await tester.tap(find.byType(DrawnMascot));
    await run(tester, 0.3);
    await pumpHero(tester, reduce: true);
    expect(await peak(tester, 1, (pose) => pose.smile), greaterThan(0.8));
  });

  testWidgets('taps still smile when reduce motion comes on mid gesture', (
    tester,
  ) async {
    await pumpHero(tester);
    await run(tester, 0.2);
    await tester.tap(find.byType(DrawnMascot));
    await run(tester, 0.3);
    await pumpHero(tester, reduce: true);
    await run(tester, 5);
    await tester.tap(find.byType(DrawnMascot));
    expect(await peak(tester, 1, (pose) => pose.smile), greaterThan(0.8));
  });

  testWidgets('taps still smile when reduce motion comes on in a sleep', (
    tester,
  ) async {
    await pumpHero(tester, idles: true, drowsy: true);
    await run(tester, 70);
    expect(await peak(tester, 10, (pose) => pose.sink), greaterThan(0.75));

    await pumpHero(tester, idles: true, drowsy: true, reduce: true);
    // The sleeper answers a finger at random, so each answer gets its turn.
    for (var i = 0; i < 8; i++) {
      await run(tester, 5);
      await tester.tap(find.byType(DrawnMascot));
      expect(await peak(tester, 1, (pose) => pose.smile), greaterThan(0.8));
    }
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
