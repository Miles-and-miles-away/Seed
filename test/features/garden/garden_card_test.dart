import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/features/garden/domain/gardener.dart';
import 'package:seed_app/features/garden/garden.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_life_painter.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';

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

  testWidgets('it names and shows a golden drop', (tester) async {
    await garden.haveBed('meadow_0_0', 'pinwheel', lastWatered: '2026-01-02');
    await garden.haveGarden(goldenDropOn('meadow_0_0', 'pinwheel'));
    await garden.pump(tester, route: appRoutes.explore);
    expect(
      onCard('Your action brought your garden a golden drop!'),
      findsOneWidget,
    );
    final life = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((it) => it.painter)
        .whereType<GardenLifePainter>()
        .single;
    expect(life.animator.goldenBed, (x: 1, y: 1));
    await closeGarden(tester);
  });

  testWidgets('it does not claim an empty garden before it knows', (
    tester,
  ) async {
    await garden.pump(
      tester,
      route: appRoutes.explore,
      overrides: [
        gardenProvider.overrideWith(
          (_) => AsyncError(Exception('refused'), StackTrace.empty),
        ),
      ],
    );
    expect(find.byType(GardenCard), findsOneWidget);
    expect(onCard('Plant seeds and watch them grow.'), findsNothing);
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

  testWidgets('a birthday gift comes first', (tester) async {
    await garden.haveBed('meadow_0_0', 'lavender');
    await garden.pump(
      tester,
      route: appRoutes.explore,
      birth: DateTime(2025, 1, 2),
    );
    expect(onCard('A birthday gift is waiting. Open it!'), findsOneWidget);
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

  testWidgets('it shows the mascot asleep at night', (tester) async {
    garden.now = DateTime(2026, 1, 2, 22);
    await garden.pump(tester, route: appRoutes.explore);
    final life = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((it) => it.painter)
        .whereType<GardenLifePainter>()
        .single;
    expect(life.animator.gardener.activity, GardenerActivity.sleep);
    await closeGarden(tester);
  });
}
