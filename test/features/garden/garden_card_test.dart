import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/features/garden/domain/gardener.dart';
import 'package:seed_app/features/garden/garden.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_life_painter.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';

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
    await garden.haveBed('home_0_0', 'lavender');
    await garden.haveBed('home_1_0', 'gourd');
    await garden.haveBed('home_2_0', 'gourd', lastWatered: '2026-01-02');
    await garden.pump(tester, route: appRoutes.explore);
    expect(onCard('2 plants are ready for water'), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('it names and shows a magic drop', (tester) async {
    await garden.haveBed('home_0_0', 'pinwheel', lastWatered: '2026-01-02');
    await garden.haveGarden(magicDropOn('home_0_0', 'pinwheel'));
    await garden.pump(tester, route: appRoutes.explore);
    expect(
      onCard('Your action brought your garden a magic drop!'),
      findsOneWidget,
    );
    final life = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((it) => it.painter)
        .whereType<GardenLifePainter>()
        .single;
    expect(life.animator.magicBed, (x: 1, y: 1));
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
    await garden.haveBed('home_0_0', 'lavender');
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

  testWidgets('on the hunt it explains itself and stays closed', (
    tester,
  ) async {
    await garden.pump(
      tester,
      route: appRoutes.explore,
      walkthroughFound: [walkthroughWelcomed, WalkthroughItem.explore.name],
    );
    await tester.tapAt(tester.getCenter(find.byType(GardenCard)));
    await settle(tester);
    expect(find.text('Tend the garden'), findsOneWidget);
    expect(
      tester.getRect(find.byType(GardenCard)).bottom,
      lessThan(tester.getRect(find.text('Tend the garden')).top),
    );
    await tester.tap(find.text('Got it'));
    await settle(tester, 12);
    expect(find.text('Tend the garden'), findsNothing);
    expect(find.byType(GardenScreen), findsNothing);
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

  testWidgets('it keeps its picture while Explore scrolls', (tester) async {
    await garden.haveBed('home_0_0', 'lavender');
    final first = await newImages(
      () => garden.pump(tester, route: appRoutes.explore),
    );
    expect(first, greaterThan(0));
    await settle(tester);
    final scroll = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    final count = await newImages(() async {
      for (var i = 0; i < 60; i++) {
        scroll.jumpTo((i < 30 ? i : 60 - i) * 2.3);
        await tester.pump(const Duration(milliseconds: 16));
      }
    });
    expect(count, 0);
    await closeGarden(tester);
  });

  group('it draws its picture again for', () {
    // Without the text of the card, which changes on its own.
    Future<Uint8List> shot(WidgetTester tester) async {
      final picture = tester.renderObject<RenderBox>(
        find.byType(SnapshotWidget),
      );
      RenderObject boundary = picture;
      while (!boundary.isRepaintBoundary) {
        boundary = boundary.parent!;
      }
      final bounds = MatrixUtils.transformRect(
        picture.getTransformTo(boundary),
        Offset.zero & picture.size,
      );
      final layer = boundary.debugLayer! as OffsetLayer;
      final data = await tester.runAsync(() async {
        final image = await layer.toImage(bounds);
        return image.toByteData();
      });
      return data!.buffer.asUint8List();
    }

    const size = Size(360, 800);
    const wide = Size(700, 800);
    for (final (name, end, change)
        in <(String, Size, Future<void> Function(WidgetTester))>[
          (
            'a new width',
            wide,
            (tester) async =>
                tester.view.physicalSize = wide * tester.view.devicePixelRatio,
          ),
          (
            'a new theme',
            size,
            (tester) async =>
                tester.platformDispatcher.platformBrightnessTestValue =
                    Brightness.dark,
          ),
          (
            'a plant with water',
            size,
            (_) => garden.haveBed(
              'home_0_0',
              'lavender',
              waterings: 6,
              lastWatered: '2026-01-02',
            ),
          ),
        ]) {
      testWidgets(name, (tester) async {
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await garden.haveBed('home_0_0', 'lavender');
        await garden.pump(tester, route: appRoutes.explore, size: size);
        final before = await shot(tester);
        await change(tester);
        await settle(tester);
        final after = await shot(tester);
        expect(listEquals(after, before), isFalse);
        await closeGarden(tester);

        await garden.pump(tester, route: appRoutes.explore, size: end);
        await settle(tester);
        expect(listEquals(await shot(tester), after), isTrue);
        await closeGarden(tester);
      });
    }
  });
}
