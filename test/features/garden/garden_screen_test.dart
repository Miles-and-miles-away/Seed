import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/garden/data/garden_repository.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';
import 'package:seed_app/features/garden/garden.dart';
import 'package:seed_app/features/garden/presentation/garden_labels.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_map.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_panel.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_scene.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';

import '../../helpers/test_helpers.dart';
import 'garden_test_support.dart';

class _MockGardenRepository extends Mock implements GardenRepository {}

const GardenTile _bed = (x: 3, y: 3);
const GardenTile _other = (x: 5, y: 1);
const _bedOnMap = 'Meadow, row 2, column 2, empty';
const _otherOnMap = 'Meadow, row 1, column 3, empty';
const Map<String, Object> _emptyBag = {'welcomed': true};

void main() {
  late GardenHarness garden;

  setUpAll(loadTestFonts);
  setUp(() => garden = GardenHarness());

  testWidgets('a seed goes into the bed that the user taps on the map', (
    tester,
  ) async {
    await garden.pump(tester);
    expect(find.text('Tap your seed to plant it'), findsOneWidget);

    await tester.tap(find.text('Golden lavender'));
    await settle(tester);
    expect(find.text('Tap a flowerbed to plant it there'), findsOneWidget);

    await tester.tap(mapBed(_bedOnMap));
    await settle(tester);
    expect(find.byType(GardenMap), findsNothing);
    expect(await garden.beds(), {
      'meadow_1_1': {
        'kind': 'lavender',
        'waterings': 0,
        'lastWatered': '2026-01-02',
      },
    });
    expect(find.text('Golden lavender'), findsNothing);
    expect(find.text('Sunflower'), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('an empty bed can be chosen before the seed', (tester) async {
    await garden.pump(tester);
    await tapBed(tester, _bed);
    expect(find.text('Choose a seed for this flowerbed'), findsOneWidget);

    await tester.tap(find.text('Sunflower'));
    await settle(tester);
    expect((await garden.beds()).keys, ['meadow_1_1']);
    await closeGarden(tester);
  });

  testWidgets('a plant gets one watering a day', (tester) async {
    await garden.haveBed('meadow_1_1', 'lavender');
    await garden.pump(tester);
    await tapBed(tester, _bed);
    expect(find.textContaining('Young plant'), findsOneWidget);
    expect(find.text('Watered today'), findsOneWidget);

    await letMascotWork(tester);
    expect(find.text('Watered today'), findsOneWidget);
    expect(find.text('Water'), findsNothing);
    expect(await garden.beds(), {
      'meadow_1_1': {
        'kind': 'lavender',
        'waterings': 1,
        'lastWatered': '2026-01-02',
      },
    });
    await tapBed(tester, _bed);
    expect((await garden.beds())['meadow_1_1']!['waterings'], 1);
    await closeGarden(tester);
  });

  testWidgets('a plant keeps its growth when it moves', (tester) async {
    const data = {
      'kind': 'strawberry',
      'waterings': 4,
      'lastWatered': '2026-01-02',
    };
    await garden.haveBed(
      'meadow_1_1',
      'strawberry',
      waterings: 4,
      lastWatered: '2026-01-02',
    );
    await garden.pump(tester);
    await tapBed(tester, _bed);
    await tester.tap(find.text('Move'));
    await settle(tester);
    expect(
      find.text(
        'Tap a flowerbed to move your strawberry there. It keeps its growth.',
      ),
      findsOneWidget,
    );
    await tester.tap(mapBed(_otherOnMap));
    await settle(tester);
    expect(await garden.beds(), {'meadow_2_0': data});

    await tester.tap(find.text('Golden lavender'));
    await settle(tester);
    await tester.tap(mapBed(_bedOnMap));
    await settle(tester);
    expect(
      (await garden.beds()).keys,
      unorderedEquals(['meadow_1_1', 'meadow_2_0']),
    );
    await closeGarden(tester);
  });

  testWidgets('a moved plant stands in its new bed at once', (tester) async {
    await garden.haveBed('meadow_1_1', 'gourd', lastWatered: '2026-01-02');
    await garden.pump(tester);
    await tapBed(tester, _bed);
    await tester.tap(find.text('Move'));
    await settle(tester);
    await tester.tap(mapBed(_otherOnMap));
    await tester.pump(const Duration(milliseconds: 50));
    final picture = tester
        .widget<GardenScene>(find.byType(GardenScene))
        .animator
        .picture
        .value;
    expect(picture.garden.keys, [_other]);
    expect(picture.pending, isEmpty);
    await settle(tester);
    await closeGarden(tester);
  });

  testWidgets('a double tap on a seed plants it once', (tester) async {
    await garden.pump(tester);
    await tapBed(tester, _bed);
    await tester.tap(find.text('Golden lavender'));
    await tester.tap(find.text('Golden lavender'), warnIfMissed: false);
    await settle(tester);
    await tapBed(tester, _other);
    expect((await garden.beds()).keys, ['meadow_1_1']);
    await closeGarden(tester);
  });

  testWidgets('a double tap on a plant waters it once', (tester) async {
    await garden.haveBed('meadow_1_1', 'lavender');
    await garden.pump(tester);
    await tapBed(tester, _bed);
    await tapBed(tester, _bed);
    expect(tester.takeException(), isNull);
    await tester.pump(Waterings.saveDelay);
    expect((await garden.beds())['meadow_1_1']!['waterings'], 1);
    await closeGarden(tester);
  });

  testWidgets('a new plant takes no move until it is planted, and no water '
      'on its first day', (tester) async {
    await garden.pump(tester);
    await tapBed(tester, _bed);
    await tester.tap(find.text('Golden lavender'));
    await settle(tester);
    await tapBed(tester, _bed);
    expect(actionOf(tester, 'Move'), isNull);

    await letMascotWork(tester);
    expect(find.text('Watered today'), findsOneWidget);
    expect(actionOf(tester, 'Move'), isNotNull);
    await closeGarden(tester);
  });

  testWidgets('planting takes one seed and keeps the others', (tester) async {
    await garden.pump(
      tester,
      bag: {
        'welcomed': true,
        'seeds': {'gourd': 2, 'trumpet': 0},
      },
    );
    expect(find.text('x2'), findsOneWidget);
    expect(find.text('Trumpet flower'), findsNothing);
    await tapBed(tester, _bed);
    await tester.tap(find.text('Bottle gourd'));
    await settle(tester);
    expect(await garden.bag(), {'gourd': 1, 'trumpet': 0});
    expect(find.text('Bottle gourd'), findsOneWidget);
    expect(find.text('x2'), findsNothing);
    await closeGarden(tester);
  });

  testWidgets('a new user finds one sunflower seed', (tester) async {
    await garden.pump(tester, bag: const {});
    expect(find.text('Sunflower'), findsOneWidget);
    expect(await garden.bag(), {'sunflower': 1});
    await closeGarden(tester);
  });

  testWidgets('plants outside the owned beds stay away', (tester) async {
    for (final id in ['coast_0_0', 'meadow_3_0']) {
      await garden.haveBed(id, 'gourd', waterings: 1);
    }
    await garden.pump(tester);
    expect(tester.takeException(), isNull);
    expect(
      tester.widget<GardenScene>(find.byType(GardenScene)).garden,
      isEmpty,
    );
    await garden.haveGarden({
      'biomes': {
        'coast': {'cols': 2, 'rows': 2},
      },
    });
    await settle(tester);
    expect(tester.widget<GardenScene>(find.byType(GardenScene)).garden.keys, [
      bedTile(Biome.coast, 0, 0),
    ]);
    expect(tester.takeException(), isNull);
    await closeGarden(tester);
  });

  testWidgets('a dormant plant says so and wakes with one watering', (
    tester,
  ) async {
    await garden.haveBed(
      'meadow_1_1',
      'gourd',
      waterings: 1,
      lastWatered: '2025-12-01',
    );
    await garden.pump(tester);
    expect(
      find.bySemanticsLabel(RegExp('Asleep. One watering wakes it.')),
      findsOneWidget,
    );
    await tapBed(tester, _bed);
    expect(find.textContaining('Seedling'), findsOneWidget);
    await letMascotWork(tester);
    expect((await garden.beds())['meadow_1_1'], {
      'kind': 'gourd',
      'waterings': 0,
      'lastWatered': '2026-01-02',
    });
    await closeGarden(tester);
  });

  for (final (lastWatered, state) in [
    ('2025-12-30', 'wilting'),
    ('2025-12-28', 'very dry'),
  ]) {
    testWidgets('a thirsty plant says that it is $state', (tester) async {
      await garden.haveBed(
        'meadow_1_1',
        'gourd',
        waterings: 5,
        lastWatered: lastWatered,
      );
      await garden.pump(tester);
      expect(
        find.bySemanticsLabel(RegExp('Fully grown, $state')),
        findsOneWidget,
      );
      await closeGarden(tester);
    });
  }

  for (final (locale, scene, map) in const [
    (
      Locale('en'),
      'Flowerbed 5: Bottle gourd, Asleep. One watering wakes it. '
          'Ready for water',
      'Meadow, row 2, column 2, Bottle gourd, '
          'Asleep. One watering wakes it. Ready for water',
    ),
    (
      Locale('ja'),
      '花壇5：ひょうたん、休眠中。一度水をあげると目を覚まします。水やりできます',
      '草原、2行目、2列目、ひょうたん、'
          '休眠中。一度水をあげると目を覚まします。水やりできます',
    ),
    (
      Locale('es'),
      'Parterre 5: Calabaza vinatera, Dormida. Un riego la despierta. '
          'Lista para regar',
      'Pradera, fila 2, columna 2, Calabaza vinatera, '
          'Dormida. Un riego la despierta. Lista para regar',
    ),
  ]) {
    testWidgets('a sleeping plant reads well in ${locale.languageCode}', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await garden.haveBed('meadow_1_1', 'gourd', lastWatered: '2025-11-01');
      await garden.pump(tester, locale: locale);
      expect(find.bySemanticsLabel(scene), findsOneWidget);
      await tester.tap(find.byIcon(Icons.map_outlined));
      await settle(tester);
      expect(mapBed(map), findsOneWidget);
      await closeGarden(tester);
      semantics.dispose();
    });
  }

  testWidgets('the map tells how each plant is', (tester) async {
    for (final (bed, day) in const [
      ('meadow_0_0', '2025-12-28'),
      ('meadow_1_0', '2026-01-02'),
    ]) {
      await garden.haveBed(bed, 'gourd', waterings: 5, lastWatered: day);
    }
    await garden.pump(tester);
    await tester.tap(find.byIcon(Icons.map_outlined));
    await settle(tester);
    const at = 'Meadow, row 1, column';
    final dry = mapBed(
      '$at 1, Bottle gourd, Fully grown, very dry. Ready for water',
    );
    final fresh = mapBed('$at 2, Bottle gourd, Fully grown');
    Finder drop(Finder bed) =>
        find.descendant(of: bed, matching: find.byType(ThirstSign));
    expect(drop(dry), findsOneWidget);
    expect(fresh, findsOneWidget);
    expect(drop(fresh), findsNothing);
    await closeGarden(tester);
  });

  for (final waterings in const [0x7fffffffffffffff, 9999, -5]) {
    testWidgets('a plant with $waterings waterings takes water', (
      tester,
    ) async {
      await garden.haveBed('meadow_1_1', 'gourd', waterings: waterings);
      await garden.pump(tester);
      await tapBed(tester, _bed);
      expect(find.text('Bottle gourd'), findsOneWidget);
      expect(find.textContaining(RegExp(r'-\d')), findsNothing);
      await letMascotWork(tester);
      expect(
        (await garden.beds())['meadow_1_1']!['waterings'],
        waterings < 0 ? 1 : 5,
      );
      expect(find.textContaining(RegExp(r'-\d')), findsNothing);
      expect(tester.takeException(), isNull);
      await closeGarden(tester);
    });
  }

  testWidgets('a plant can get water again the next day', (tester) async {
    await garden.haveBed(
      'meadow_1_1',
      'lavender',
      waterings: 1,
      lastWatered: '2026-01-02',
    );
    garden.now = DateTime(2026, 1, 3, 12);
    await garden.pump(tester);
    expect(
      find.text('Tap a plant with a water drop to water it'),
      findsOneWidget,
    );
    await tapBed(tester, _bed);
    await tester.pump(Waterings.saveDelay);
    expect((await garden.beds())['meadow_1_1']!['lastWatered'], '2026-01-03');
    await closeGarden(tester);
  });

  testWidgets('a garden left open over midnight wants water again', (
    tester,
  ) async {
    await garden.haveBed(
      'meadow_1_1',
      'lavender',
      waterings: 1,
      lastWatered: '2026-01-02',
    );
    garden.now = DateTime(2026, 1, 2, 23, 59);
    await garden.pump(tester);
    await tapBed(tester, _bed);
    expect((await garden.beds())['meadow_1_1']!['waterings'], 1);
    garden.now = DateTime(2026, 1, 3, 0, 1);
    await tester.pump(const Duration(minutes: 2));
    await settle(tester);
    await tester.tap(find.text('Water'));
    await settle(tester);
    await tester.pump(Waterings.saveDelay);
    expect((await garden.beds())['meadow_1_1'], {
      'kind': 'lavender',
      'waterings': 2,
      'lastWatered': '2026-01-03',
    });
    await closeGarden(tester);
  });

  testWidgets('a save that fails tells the user and returns the seed', (
    tester,
  ) async {
    final repository = _MockGardenRepository();
    when(
      () => repository.watch(gardenTestUid),
    ).thenAnswer((_) => Stream.value({'welcomed': true, 'seeds': threeSeeds}));
    when(
      () => repository.plant(
        gardenTestUid,
        _bed,
        PlantKind.lavender,
        '2026-01-02',
      ),
    ).thenAnswer((_) async => throw StateError('refused'));
    await garden.pump(tester, repository: repository);
    await tapBed(tester, _bed);
    await tester.tap(find.text('Golden lavender'));
    await settle(tester);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Golden lavender'), findsOneWidget);
    await closeGarden(tester);
  });

  group('water is saved', () {
    Future<void> waterOne(WidgetTester tester) async {
      await garden.haveBed('meadow_1_1', 'lavender');
      await garden.pump(tester);
      await tapBed(tester, _bed);
      expect((await garden.beds())['meadow_1_1']!['waterings'], 0);
    }

    testWidgets('when the garden closes', (tester) async {
      await waterOne(tester);
      await closeGarden(tester);
      expect((await garden.beds())['meadow_1_1']!['waterings'], 1);
    });

    testWidgets('when the app leaves the screen', (tester) async {
      await waterOne(tester);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      expect((await garden.beds())['meadow_1_1']!['waterings'], 1);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await closeGarden(tester);
    });

    testWidgets('before the plant moves', (tester) async {
      await waterOne(tester);
      await letMascotWork(tester);
      await garden.haveBed('meadow_2_0', 'gourd', waterings: 3);
      await settle(tester);
      await tapBed(tester, _other);
      await tapBed(tester, _bed);
      await tester.tap(find.text('Move'));
      await settle(tester);
      await tester.tap(mapBed('Meadow, row 1, column 1, empty'));
      await settle(tester);
      expect(await garden.beds(), {
        'meadow_0_0': {
          'kind': 'lavender',
          'waterings': 1,
          'lastWatered': '2026-01-02',
        },
        'meadow_2_0': {
          'kind': 'gourd',
          'waterings': 4,
          'lastWatered': '2026-01-02',
        },
      });
      await closeGarden(tester);
    });
  });

  testWidgets('Close and a tap beside the beds both clear the choice', (
    tester,
  ) async {
    await garden.haveBed('meadow_1_1', 'lavender');
    await garden.pump(tester);
    await tapBed(tester, _bed);
    await tester.tap(find.byType(CloseButton));
    await settle(tester);
    expect(find.byType(PlantDetails), findsNothing);

    await tapBed(tester, _bed);
    expect(find.byType(PlantDetails), findsOneWidget);
    await tester.tapAt(
      tester.getTopLeft(find.byType(GardenScene)) + const Offset(4, 4),
    );
    await settle(tester);
    expect(find.byType(PlantDetails), findsNothing);
    await closeGarden(tester);
  });

  testWidgets('a chosen bed can go back without a shift of the garden', (
    tester,
  ) async {
    await garden.pump(tester);
    final before = tester.getRect(find.byType(GardenScene));
    expect(find.text('Cancel'), findsNothing);
    await tapBed(tester, _bed);
    expect(tester.getRect(find.byType(GardenScene)), before);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(find.text('Tap your seed to plant it'), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('a closed map plants nothing', (tester) async {
    await garden.pump(tester);
    await tester.tap(find.text('Golden lavender'));
    await settle(tester);
    await tester.tap(find.byType(CloseButton));
    await settle(tester);
    expect(find.byType(GardenMap), findsNothing);
    expect(await garden.beds(), isEmpty);
    expect(await garden.bag(), threeSeeds);
    await closeGarden(tester);
  });

  testWidgets('the last seed of the day leaves everything watered', (
    tester,
  ) async {
    await garden.haveBed('meadow_0_0', 'lavender');
    await garden.haveBed('meadow_1_0', 'sunflower');
    await garden.pump(
      tester,
      bag: const {
        'welcomed': true,
        'seeds': {'strawberry': 1},
      },
    );
    for (final bed in const [(x: 1, y: 1), (x: 3, y: 1)]) {
      await tapBed(tester, bed);
    }
    await tester.tap(find.byType(CloseButton));
    await letMascotWork(tester);
    await tapBed(tester, _bed);
    await tester.tap(find.text('Strawberry'));
    await settle(tester);
    expect(
      find.text(
        "Everything is watered. Your strawberry grows with tomorrow's water!",
      ),
      findsOneWidget,
    );
    await closeGarden(tester);
  });

  group('with every plant watered', () {
    Future<void> plantAll(int waterings) async {
      for (final (bed, kind) in [
        ('meadow_0_0', 'lavender'),
        ('meadow_1_0', 'sunflower'),
        ('meadow_2_0', 'strawberry'),
      ]) {
        await garden.haveBed(
          bed,
          kind,
          waterings: kind == 'sunflower' ? waterings : 5,
          lastWatered: '2026-01-02',
        );
      }
    }

    testWidgets('the panel looks ahead and invites a butterfly', (
      tester,
    ) async {
      await plantAll(4);
      await garden.pump(tester, bag: _emptyBag);
      expect(
        find.text(
          "Everything is watered. Your sunflower grows with tomorrow's water!",
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<GardenScene>(find.byType(GardenScene)).butterflies,
        0,
      );
      await tester.tap(find.text('Log Action'));
      await settle(tester);
      expect(find.text('the action log'), findsOneWidget);
      await closeGarden(tester);
    });

    testWidgets('with points for a seed, the shop comes first', (tester) async {
      await plantAll(5);
      await garden.pump(tester, bag: _emptyBag, points: seedPrice);
      expect(
        tester.getTopLeft(find.text('Visit the shop')).dx,
        lessThan(tester.getTopLeft(find.text('Log Action')).dx),
      );
      await tester.tap(find.text('Visit the shop'));
      await settle(tester);
      expect(find.byType(GardenShopScreen), findsOneWidget);
      await closeGarden(tester);
    });

    testWidgets('with too few points, the shop stays away', (tester) async {
      await plantAll(5);
      await garden.pump(tester, bag: _emptyBag, points: seedPrice - 1);
      expect(find.text('Visit the shop'), findsNothing);
      expect(find.text('Log Action'), findsOneWidget);
      await closeGarden(tester);
    });

    testWidgets('the shop shows up once an action pays for it', (tester) async {
      await plantAll(5);
      await garden.pump(tester, bag: _emptyBag, points: seedPrice - 1);
      await garden.user.update({'points': seedPrice});
      await settle(tester);
      expect(find.text('Visit the shop'), findsOneWidget);
      await closeGarden(tester);
    });

    testWidgets('the panel claims no growth that takes longer', (tester) async {
      await plantAll(3);
      await garden.pump(tester, bag: _emptyBag);
      expect(
        find.text('Everything is watered. See you tomorrow!'),
        findsOneWidget,
      );
      await closeGarden(tester);
    });

    testWidgets('the text counts the butterflies that show', (tester) async {
      await plantAll(5);
      await garden.pump(tester, bag: _emptyBag, logged: 9);
      expect(find.textContaining('5 butterflies'), findsOneWidget);
      await closeGarden(tester);
    });

    testWidgets('butterflies answer the eco actions of today', (tester) async {
      await plantAll(5);
      await garden.pump(tester, bag: _emptyBag, logged: 2);
      expect(
        find.text('Everything is watered. See you tomorrow!'),
        findsOneWidget,
      );
      expect(find.textContaining('2 butterflies'), findsOneWidget);
      expect(find.text('Log Action'), findsNothing);
      expect(
        tester.widget<GardenScene>(find.byType(GardenScene)).butterflies,
        2,
      );
      await closeGarden(tester);
    });
  });

  testWidgets('a move can be cancelled', (tester) async {
    await garden.haveBed(
      'meadow_1_1',
      'lavender',
      waterings: 1,
      lastWatered: '2026-01-02',
    );
    await garden.pump(tester);
    await tapBed(tester, _bed);
    await tester.tap(find.text('Move'));
    await settle(tester);
    expect(
      find.text(
        'Tap a flowerbed to move your golden lavender there. It keeps its growth.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byType(CloseButton).last);
    await settle(tester);
    expect(find.byType(PlantDetails), findsOneWidget);
    expect((await garden.beds()).keys, ['meadow_1_1']);
    await closeGarden(tester);
  });

  testWidgets('with reduced motion, a plant shows at once', (tester) async {
    await garden.haveBed('meadow_1_1', 'lavender');
    await garden.pump(tester, still: true);
    await tapBed(tester, _bed);
    expect(find.textContaining('Young plant'), findsOneWidget);
    await settle(tester, 20);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await closeGarden(tester);
  });

  testWidgets('a screen reader can choose, plant and water', (tester) async {
    final semantics = tester.ensureSemantics();
    await garden.haveBed('meadow_0_0', 'lavender');
    await garden.pump(tester, screenReader: true);
    expect(
      find.bySemanticsLabel(
        'Flowerbed 1: Golden lavender, Seedling. Ready for water',
      ),
      findsOneWidget,
    );
    tester.semantics.tap(find.semantics.byLabel('Empty flowerbed 5'));
    await settle(tester);
    tester.semantics.tap(find.semantics.byLabel('Sunflower seed'));
    await settle(tester);
    expect(
      (await garden.beds()).keys,
      containsAll(['meadow_0_0', 'meadow_1_1']),
    );
    tester.semantics.tap(
      find.semantics.byLabel(
        'Flowerbed 1: Golden lavender, Seedling. Ready for water',
      ),
    );
    await settle(tester);
    await tester.pump(Waterings.saveDelay);
    expect((await garden.beds())['meadow_0_0']!['waterings'], 1);
    await closeGarden(tester);
    semantics.dispose();
  });

  testWidgets('a screen reader reads the beds in order', (tester) async {
    final semantics = tester.ensureSemantics();
    await garden.pump(tester, screenReader: true);
    final labels = tester.semantics.simulatedAccessibilityTraversal().map(
      (node) => node.label,
    );
    expect(labels.where((label) => label.startsWith('Empty flowerbed')), [
      for (var number = 1; number <= GardenWorld().beds.length; number++)
        'Empty flowerbed $number',
    ]);
    await closeGarden(tester);
    semantics.dispose();
  });

  testWidgets('an empty bed without seeds leads to a new seed', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final (bed, kind) in [
      ('meadow_0_0', 'lavender'),
      ('meadow_1_0', 'sunflower'),
      ('meadow_2_0', 'strawberry'),
    ]) {
      await garden.haveBed(bed, kind);
    }
    await garden.pump(tester, bag: _emptyBag, screenReader: true);
    expect(
      tester.getSemantics(
        find.bySemanticsLabel('Tap a plant with a water drop to water it'),
      ),
      isSemantics(isLiveRegion: true),
    );
    tester.semantics.tap(find.semantics.byLabel('Empty flowerbed 5'));
    await settle(tester);
    expect(find.text('Your seed bag is empty'), findsOneWidget);
    expect(
      find.text('Log eco actions to earn points for a new seed.'),
      findsOneWidget,
    );
    await closeGarden(tester);
    semantics.dispose();
  });

  testWidgets('a garden that no cache has says so offline', (tester) async {
    final repository = _MockGardenRepository();
    final server = StreamController<Map<String, dynamic>>.broadcast();
    addTearDown(server.close);
    when(
      () => repository.watch(gardenTestUid),
    ).thenAnswer((_) => server.stream);
    await garden.pump(tester, repository: repository);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(
      find.text(
        'The garden needs a connection for its first visit. '
        'Please try again when you are online.',
      ),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);

    clearInteractions(repository);
    await tester.tap(find.text('Retry'));
    await settle(tester);
    verify(() => repository.watch(gardenTestUid)).called(1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(
      find.text(
        'The garden needs a connection for its first visit. '
        'Please try again when you are online.',
      ),
      findsOneWidget,
    );
    verifyNoMoreInteractions(repository);

    server.add({'welcomed': true, 'seeds': threeSeeds});
    await settle(tester);
    expect(find.byType(GardenScene), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('a failed load offers a retry', (tester) async {
    sizeViewport(tester, size: const Size(390, 844));
    await tester.pumpWidget(
      createTestWidget(
        overrides: [
          gardenProvider.overrideWithValue(
            AsyncError(StateError('no access'), StackTrace.empty),
          ),
          activeMascotAssetPathProvider.overrideWithValue(null),
        ],
        child: const GardenScreen(),
      ),
    );
    await settle(tester);
    expect(find.text('Retry'), findsOneWidget);
    await closeGarden(tester);
  });

  for (final language in ['en', 'ja', 'es']) {
    for (final (width, textScale) in [
      (320.0, 1.0),
      (320.0, 2.0),
      (393.0, 1.3),
    ]) {
      testWidgets('fits $language at $width, text x$textScale', (tester) async {
        await garden.haveBed('meadow_1_1', 'strawberry', waterings: 1);
        await garden.pump(
          tester,
          size: Size(width, 640),
          locale: Locale(language),
          textScale: textScale,
        );
        expect(tester.takeException(), isNull);
        final l10n = lookupAppLocalizations(Locale(language));
        final name = tester.renderObject<RenderParagraph>(
          find.text(l10n.plantName(PlantKind.sunflower)),
        );
        expect(
          name.size.width,
          greaterThanOrEqualTo(name.getMaxIntrinsicWidth(double.infinity)),
        );
        await tapBed(tester, _bed);
        expect(find.byType(PlantDetails), findsOneWidget);
        expect(tester.takeException(), isNull);
        await closeGarden(tester);
      });

      testWidgets('two buttons fit $language at $width, text x$textScale', (
        tester,
      ) async {
        await garden.haveBed(
          'meadow_1_1',
          'gourd',
          waterings: 5,
          lastWatered: '2026-01-02',
        );
        await garden.pump(
          tester,
          size: Size(width, 640),
          locale: Locale(language),
          textScale: textScale,
          bag: _emptyBag,
          points: seedPrice,
        );
        final l10n = lookupAppLocalizations(Locale(language));
        for (final label in [l10n.gardenShopOpen, l10n.homeLogAction]) {
          final text = tester.renderObject<RenderParagraph>(find.text(label));
          expect(text.didExceedMaxLines, isFalse);
          await tester.ensureVisible(find.text(label));
          await settle(tester);
          expect(find.text(label).hitTestable(), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
        await closeGarden(tester);
      });
    }
  }
}
