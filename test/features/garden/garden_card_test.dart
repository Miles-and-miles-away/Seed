import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/features/garden/garden.dart';

import '../../helpers/test_helpers.dart';
import 'garden_test_support.dart';

void main() {
  late GardenHarness garden;

  setUpAll(loadTestFonts);
  setUp(() => garden = GardenHarness());

  Finder onCard(String text) =>
      find.descendant(of: find.byType(GardenCard), matching: find.text(text));

  testWidgets('a new user is invited in', (tester) async {
    await garden.pump(tester, route: appRoutes.explore, bag: const {});
    expect(
      onCard('Come in! A sunflower seed is waiting for you.'),
      findsOneWidget,
    );
    expect(await garden.bag(), isEmpty);
    await closeGarden(tester);
  });

  testWidgets('it counts the plants that can get water', (tester) async {
    await garden.haveBed('meadow_0_0', 'lavender');
    await garden.haveBed('meadow_1_0', 'gourd');
    await garden.haveBed('meadow_2_0', 'gourd', lastWatered: '2026-01-02');
    await garden.pump(tester, route: appRoutes.explore);
    expect(onCard('2 plants are ready for water'), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('it is a button for a screen reader', (tester) async {
    final semantics = tester.ensureSemantics();
    await garden.pump(tester, route: appRoutes.explore);
    expect(
      tester.getSemantics(onCard('Plant seeds and watch them grow.')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    semantics.dispose();
    await closeGarden(tester);
  });

  testWidgets('a birthday present comes first', (tester) async {
    await garden.haveBed('meadow_0_0', 'lavender');
    await garden.pump(
      tester,
      route: appRoutes.explore,
      birth: DateTime(2025, 1, 2),
    );
    expect(onCard('A birthday present is waiting. Open it!'), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('it opens the garden, and back returns to Explore', (
    tester,
  ) async {
    await garden.pump(tester, route: appRoutes.explore);
    await tester.tap(find.byType(GardenCard));
    await settle(tester);
    expect(find.byType(GardenScreen), findsOneWidget);
    await tester.pageBack();
    await settle(tester);
    expect(find.byType(GardenScreen), findsNothing);
    expect(find.byType(GardenCard), findsOneWidget);
    await closeGarden(tester);
  });
}
