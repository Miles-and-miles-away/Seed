import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gesture.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_image.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_peek.dart';

import '../../../../helpers/test_helpers.dart';

void main() {
  Future<void> pumpPeek(
    WidgetTester tester, {
    required int roll,
    bool visible = true,
    bool reduce = false,
    bool hasMascot = true,
    String speciesId = 'coral',
    int stage = 1,
  }) => tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(disableAnimations: reduce),
      child: TickerMode(
        enabled: visible,
        child: createTestWidget(
          overrides: [
            activeMascotAssetPathProvider.overrideWith(
              (_) => hasMascot ? drawnMascotPath(speciesId, stage) : null,
            ),
          ],
          scaffold: true,
          child: Center(
            child: MascotPeek(
              random: FixedRandom(roll),
              child: const SizedBox.square(dimension: 60, child: Text('sun')),
            ),
          ),
        ),
      ),
    ),
  );

  final mascot = find.byType(DrawnMascot);

  Future<void> run(WidgetTester tester, double seconds) async {
    for (var i = 0; i < seconds * 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  for (final reduce in [false, true]) {
    testWidgets('it rises, waves and leaves (reduce motion: $reduce)', (
      tester,
    ) async {
      await pumpPeek(tester, roll: 0, reduce: reduce);
      expect(mascot, findsNothing);

      await run(tester, 1.7);
      expect(tester.widget<DrawnMascot>(mascot).play, [MascotGesture.wave]);
      expect(find.text('sun'), findsOneWidget);

      await run(tester, 4);
      expect(mascot, findsNothing);
      expect(tester.hasRunningAnimations, isFalse);
    });
  }

  testWidgets('every mascot is smaller than the sun and shows its mouth', (
    tester,
  ) async {
    for (final speciesId in drawnSpeciesIds) {
      for (final stage in [1, 2, 3, 4]) {
        await pumpPeek(tester, roll: 0, speciesId: speciesId, stage: stage);
        await run(tester, 1.7);

        final box = tester.getRect(mascot);
        final sun = tester.getRect(find.byType(MascotPeek));
        final painter = drawnMascotPainter(speciesId, stage);
        final scale = box.height / DrawnMascotPainter.designSize;
        final reason = '$speciesId stage $stage';
        expect(
          box.top + painter.chin * scale,
          moreOrLessEquals(sun.top, epsilon: 0.5),
          reason: reason,
        );
        expect(
          painter.body.halfWidth * 2 * scale,
          lessThan(sun.width * 0.7),
          reason: reason,
        );
        await tester.pumpWidget(const SizedBox.shrink());
      }
    }
  });

  testWidgets('it stays away on the other rolls', (tester) async {
    for (final roll in [1, 2]) {
      await pumpPeek(tester, roll: roll);
      await run(tester, 2);
      expect(mascot, findsNothing, reason: '$roll');
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('it stays away without a mascot', (tester) async {
    await pumpPeek(tester, roll: 0, hasMascot: false);
    await run(tester, 2);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('leaving the tab ends it, and a new visit starts it again', (
    tester,
  ) async {
    await pumpPeek(tester, roll: 0);
    await run(tester, 1.7);
    expect(mascot, findsOneWidget);

    await pumpPeek(tester, roll: 0, visible: false);
    await run(tester, 2);
    expect(mascot, findsNothing);

    await pumpPeek(tester, roll: 0);
    await run(tester, 1.7);
    expect(mascot, findsOneWidget);
    await run(tester, 4);
    expect(mascot, findsNothing);
  });
}
