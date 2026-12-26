import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/garden/presentation/widgets/garden_panel.dart';

import 'garden_test_support.dart';

void main() {
  late GardenHarness garden;

  setUp(() => garden = GardenHarness());

  for (final (textScale, moves) in const [(1.0, false), (3.0, true)]) {
    testWidgets('at text scale $textScale a drag moves the panel: $moves', (
      tester,
    ) async {
      await garden.haveBed(
        'meadow_1_1',
        'gourd',
        waterings: 6,
        lastWatered: '2026-01-02',
      );
      await garden.pump(
        tester,
        bag: const {'welcomed': true},
        textScale: textScale,
        logged: 1,
      );
      final text = find.byType(PanelHint);
      final from = tester.getTopLeft(text);
      for (final way in const [-60.0, 60.0]) {
        final gesture = await tester.startGesture(tester.getCenter(text));
        await gesture.moveBy(Offset(0, way));
        await gesture.moveBy(Offset(0, way));
        await tester.pump();
        expect(tester.getTopLeft(text) != from, way < 0 && moves);
        await gesture.up();
        await settle(tester, 10);
        if (moves) break;
      }
      await closeGarden(tester);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  }
}
