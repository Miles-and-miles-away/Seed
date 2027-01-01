import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/haptics.dart';
import 'package:seed_app/features/actions/domain/enums/action_category.dart';
import 'package:seed_app/features/garden/data/garden_repository.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';
import 'package:seed_app/features/garden/domain/gardener.dart';
import 'package:seed_app/features/garden/garden.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ground_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_life_painter.dart';
import 'package:seed_app/features/garden/presentation/garden_animator.dart';
import 'package:seed_app/features/garden/presentation/garden_labels.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_map.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_panel.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_scene.dart';
import 'package:seed_app/features/garden/presentation/widgets/thirst_hint.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gesture.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';

import '../../helpers/test_helpers.dart';
import 'garden_test_support.dart';

class _MockGardenRepository extends Mock implements GardenRepository {}

class _RefusesClear extends GardenRepository {
  _RefusesClear(super._firestore);

  int asked = 0;

  @override
  Future<void> dropMagicDrop(String uid, MagicDrop drop) async {
    asked++;
    throw StateError('refused');
  }
}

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
    expect(garden.analytics.events, ['planted lavender']);
    expect(await garden.beds(), {
      'home_1_1': {'kind': 'lavender', 'waterings': 0, 'lastWatered': ''},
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
    expect((await garden.beds()).keys, ['home_1_1']);
    await closeGarden(tester);
  });

  testWidgets('a watering does not vibrate with haptics off', (tester) async {
    final haptics = recordHaptics(tester);
    hapticsEnabled = false;
    addTearDown(() => hapticsEnabled = true);
    await garden.haveBed('home_1_1', 'lavender');
    await garden.pump(tester);
    await tapBed(tester, _bed);
    await letMascotWork(tester);
    expect(find.text('Watered today'), findsOneWidget);
    expect(haptics, isEmpty);
    await closeGarden(tester);
  });

  testWidgets('a plant gets one watering a day', (tester) async {
    await garden.haveBed('home_1_1', 'lavender');
    await garden.pump(tester);
    await tapBed(tester, _bed);
    expect(find.textContaining('Young plant'), findsOneWidget);
    expect(find.text('Watered today'), findsOneWidget);

    await letMascotWork(tester);
    expect(find.text('Watered today'), findsOneWidget);
    expect(find.text('Water'), findsNothing);
    expect(await garden.beds(), {
      'home_1_1': {
        'kind': 'lavender',
        'waterings': 2,
        'lastWatered': '2026-01-02',
      },
    });
    await tapBed(tester, _bed);
    expect((await garden.beds())['home_1_1']!['waterings'], 2);
    await closeGarden(tester);
  });

  testWidgets('a plant keeps its growth when it moves', (tester) async {
    const data = {
      'kind': 'strawberry',
      'waterings': 5,
      'lastWatered': '2026-01-02',
    };
    await garden.haveBed(
      'home_1_1',
      'strawberry',
      waterings: 5,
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
    expect(await garden.beds(), {'home_2_0': data});

    await tester.tap(find.text('Golden lavender'));
    await settle(tester);
    await tester.tap(mapBed(_bedOnMap));
    await settle(tester);
    expect(
      (await garden.beds()).keys,
      unorderedEquals(['home_1_1', 'home_2_0']),
    );
    await closeGarden(tester);
  });

  testWidgets('a moved plant stands in its new bed at once', (tester) async {
    await garden.haveBed('home_1_1', 'gourd', lastWatered: '2026-01-02');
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
    expect((await garden.beds()).keys, ['home_1_1']);
    await closeGarden(tester);
  });

  testWidgets('a double tap on a plant waters it once', (tester) async {
    await garden.haveBed('home_1_1', 'lavender');
    await garden.pump(tester);
    await tapBed(tester, _bed);
    await tapBed(tester, _bed);
    expect(tester.takeException(), isNull);
    await tester.pump(Waterings.saveDelay);
    expect((await garden.beds())['home_1_1']!['waterings'], 2);
    await closeGarden(tester);
  });

  testWidgets('a tap at a faded drop waters its plant', (tester) async {
    await garden.haveBed('home_1_1', 'lavender');
    await garden.haveBed('home_1_2', 'gourd');
    await garden.pump(tester);
    await tapBed(tester, _bed);
    final GardenScene(:animator) = tester.widget(find.byType(GardenScene));
    for (var i = 0; animator.taskProgress == null && i < 900; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final life = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<GardenLifePainter>()
        .single;
    const hidden = (x: 3, y: 5);
    expect(life.dropOpacity(hidden), lessThan(1));
    await tester.tapAt(
      onScreen(tester, (_) => life.dropCentre(hidden) - const Offset(0, 12)),
    );
    await tester.pump(Waterings.saveDelay);
    expect((await garden.beds())['home_1_2']!['waterings'], 2);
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
    for (final id in ['left_0_0', 'home_3_0']) {
      await garden.haveBed(id, 'gourd', waterings: 2);
    }
    await garden.pump(tester);
    expect(tester.takeException(), isNull);
    expect(
      tester.widget<GardenScene>(find.byType(GardenScene)).garden,
      isEmpty,
    );
    await garden.haveGarden({
      'biomes': {
        'left': {'cols': 2, 'rows': 2},
      },
    });
    await settle(tester);
    expect(tester.widget<GardenScene>(find.byType(GardenScene)).garden.keys, [
      bedTile(GardenPlace.left, 0, 0),
    ]);
    expect(tester.takeException(), isNull);
    await closeGarden(tester);
  });

  testWidgets('a dormant plant says so and wakes with one watering', (
    tester,
  ) async {
    await garden.haveBed(
      'home_1_1',
      'gourd',
      waterings: 2,
      lastWatered: '2025-12-01',
    );
    await garden.pump(tester);
    expect(
      find.bySemanticsLabel(RegExp('Asleep. One watering wakes it.')),
      findsOneWidget,
    );
    await tapBed(tester, _bed);
    expect(find.textContaining('Sprout'), findsOneWidget);
    await letMascotWork(tester);
    expect((await garden.beds())['home_1_1'], {
      'kind': 'gourd',
      'waterings': 1,
      'lastWatered': '2026-01-02',
    });
    await closeGarden(tester);
  });

  testWidgets('what the water did shows for the chosen plant alone', (
    tester,
  ) async {
    const revived = 'Fresh again!';
    await garden.haveBed(
      'home_1_1',
      'gourd',
      waterings: 4,
      lastWatered: '2025-12-28',
    );
    await garden.haveBed('home_2_0', 'lavender', lastWatered: '2026-01-02');
    await garden.pump(tester);
    await tapBed(tester, _bed);
    expect(find.text(revived), findsOneWidget);
    await tapBed(tester, _bed);
    expect(find.text(revived), findsOneWidget);
    await letMascotWork(tester);
    expect(find.text(revived), findsOneWidget);
    await tapBed(tester, _other);
    expect(find.text('Golden lavender'), findsOneWidget);
    expect(find.text(revived), findsNothing);
    await tapBed(tester, _bed);
    expect(find.text('Watered today'), findsOneWidget);
    expect(find.text(revived), findsNothing);
    await closeGarden(tester);
  });

  testWidgets('what the water did is old news after midnight', (tester) async {
    const woke = 'It woke up, happy to see you!';
    await garden.haveBed('home_1_1', 'gourd', lastWatered: '2025-12-01');
    garden.now = DateTime(2026, 1, 2, 23, 59);
    await garden.pump(tester);
    await tapBed(tester, _bed);
    expect(find.text(woke), findsOneWidget);
    garden.now = DateTime(2026, 1, 3, 0, 1);
    await tester.pump(const Duration(minutes: 2));
    await settle(tester);
    expect(find.text('Water'), findsOneWidget);
    expect(find.text(woke), findsNothing);
    await closeGarden(tester);
  });

  group('a seed in the address', () {
    void go(WidgetTester tester, PlantKind kind) => GoRouter.of(
      tester.element(find.byType(GardenScene)),
    ).go(appRoutes.gardenPlanting(kind));

    testWidgets('opens no second map', (tester) async {
      await garden.pump(tester, still: true);
      go(tester, PlantKind.lavender);
      await settle(tester);
      expect(find.byType(GardenMap), findsOneWidget);
      go(tester, PlantKind.sunflower);
      await settle(tester);
      expect(find.byType(GardenMap), findsOneWidget);
      await tester.tap(mapBed(_bedOnMap));
      await settle(tester);
      expect(find.byType(GardenMap), findsNothing);
      expect((await garden.beds())['home_1_1']!['kind'], 'lavender');
      await closeGarden(tester);
    });

    testWidgets('counts once', (tester) async {
      await garden.pump(tester, still: true);
      go(tester, PlantKind.lavender);
      await settle(tester);
      await tester.tap(mapBed(_bedOnMap));
      await settle(tester);
      await garden.haveGarden({
        'seeds': {'lavender': 1},
      });
      tapHut(tester);
      await settle(tester);
      await tester.tap(find.byType(BackButton));
      await settle(tester, 10);
      expect(find.byType(GardenShopScreen), findsNothing);
      expect(find.byType(GardenMap), findsNothing);
      await closeGarden(tester);
    });

    testWidgets('does nothing when the user does not have it', (tester) async {
      await garden.pump(tester, still: true);
      go(tester, PlantKind.trumpet);
      await settle(tester);
      expect(find.byType(GardenMap), findsNothing);
      await tapBed(tester, _bed);
      go(tester, PlantKind.gourd);
      await settle(tester);
      expect(find.byType(GardenMap), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(await garden.beds(), isEmpty);
      await closeGarden(tester);
    });

    testWidgets('does nothing while the garden loads', (tester) async {
      await garden.pump(tester, still: true, userData: Stream.empty);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      GoRouter.of(
        tester.element(find.byType(GardenScreen)),
      ).go(appRoutes.gardenPlanting(PlantKind.lavender));
      await settle(tester);
      expect(find.byType(GardenMap), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      await closeGarden(tester);
    });
  });

  for (final (waterings, lastWatered, state) in const [
    (6, '2025-12-30', 'Fully grown, thirsty'),
    (6, '2025-12-28', 'Fully grown, very dry'),
    (2, '2025-12-30', 'Young plant, very dry'),
  ]) {
    testWidgets('a dry plant reads "$state"', (tester) async {
      await garden.haveBed(
        'home_1_1',
        'gourd',
        waterings: waterings,
        lastWatered: lastWatered,
      );
      await garden.pump(tester);
      expect(find.bySemanticsLabel(RegExp(state)), findsOneWidget);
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
      '花壇5：ひょうたん、おやすみ中。一度水をあげると目を覚まします。水やりできます',
      '草原、2行目、2列目、ひょうたん、'
          'おやすみ中。一度水をあげると目を覚まします。水やりできます',
    ),
    (
      Locale('es'),
      'Parterre 5: Calabaza vinatera, Dormida. Un riego la despierta. '
          'Se puede regar',
      'Pradera, fila 2, columna 2, Calabaza vinatera, '
          'Dormida. Un riego la despierta. Se puede regar',
    ),
  ]) {
    testWidgets('a sleeping plant reads well in ${locale.languageCode}', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await garden.haveBed('home_1_1', 'gourd', lastWatered: '2025-11-01');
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
      ('home_0_0', '2025-12-28'),
      ('home_1_0', '2026-01-02'),
    ]) {
      await garden.haveBed(bed, 'gourd', waterings: 6, lastWatered: day);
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
      await garden.haveBed(
        'home_1_1',
        'gourd',
        waterings: waterings,
        lastWatered: '2025-12-29',
      );
      await garden.pump(tester);
      await tapBed(tester, _bed);
      expect(find.text('Bottle gourd'), findsOneWidget);
      expect(find.textContaining(RegExp(r'-\d')), findsNothing);
      await letMascotWork(tester);
      expect(
        (await garden.beds())['home_1_1']!['waterings'],
        waterings < 0 ? 2 : 6,
      );
      expect(find.textContaining(RegExp(r'-\d')), findsNothing);
      expect(tester.takeException(), isNull);
      await closeGarden(tester);
    });
  }

  testWidgets('a plant can get water again the next day', (tester) async {
    await garden.haveBed(
      'home_1_1',
      'lavender',
      waterings: 2,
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
    expect((await garden.beds())['home_1_1']!['lastWatered'], '2026-01-03');
    await closeGarden(tester);
  });

  testWidgets('a garden left open over midnight wants water again', (
    tester,
  ) async {
    await garden.haveBed(
      'home_1_1',
      'lavender',
      waterings: 2,
      lastWatered: '2026-01-02',
    );
    garden.now = DateTime(2026, 1, 2, 23, 59);
    await garden.pump(tester);
    await tapBed(tester, _bed);
    expect((await garden.beds())['home_1_1']!['waterings'], 2);
    garden.now = DateTime(2026, 1, 3, 0, 1);
    await tester.pump(const Duration(minutes: 2));
    await settle(tester);
    await tester.tap(find.text('Water'));
    await settle(tester);
    await tester.pump(Waterings.saveDelay);
    expect((await garden.beds())['home_1_1'], {
      'kind': 'lavender',
      'waterings': 3,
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
      () => repository.plant(gardenTestUid, _bed, PlantKind.lavender),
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
      await garden.haveBed('home_1_1', 'lavender');
      await garden.pump(tester);
      await tapBed(tester, _bed);
      expect((await garden.beds())['home_1_1']!['waterings'], 1);
    }

    testWidgets('when the garden closes', (tester) async {
      await waterOne(tester);
      await closeGarden(tester);
      expect((await garden.beds())['home_1_1']!['waterings'], 2);
    });

    testWidgets('when the app leaves the screen', (tester) async {
      await waterOne(tester);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      expect((await garden.beds())['home_1_1']!['waterings'], 2);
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
      await garden.haveBed('home_2_0', 'gourd', waterings: 4);
      await settle(tester);
      await tapBed(tester, _other);
      await tapBed(tester, _bed);
      await tester.tap(find.text('Move'));
      await settle(tester);
      await tester.tap(mapBed('Meadow, row 1, column 1, empty'));
      await settle(tester);
      expect(await garden.beds(), {
        'home_0_0': {
          'kind': 'lavender',
          'waterings': 2,
          'lastWatered': '2026-01-02',
        },
        'home_2_0': {
          'kind': 'gourd',
          'waterings': 5,
          'lastWatered': '2026-01-02',
        },
      });
      await closeGarden(tester);
    });
  });

  testWidgets('the mascot walks the garden at the size of its level', (
    tester,
  ) async {
    await garden.pump(
      tester,
      overrides: [activeMascotGrowthProvider.overrideWithValue(0.7)],
    );
    final GardenScene(:animator) = tester.widget(find.byType(GardenScene));
    expect(animator.growth, 0.7);
    await closeGarden(tester);
  });

  testWidgets('a flowerbed under the mascot wins over its greeting', (
    tester,
  ) async {
    await garden.pump(tester);
    final GardenScene(:animator, :liveBeds) = tester.widget(
      find.byType(GardenScene),
    );
    final life = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<GardenLifePainter>()
        .single;
    Offset? overlap() => liveBeds
        .map(life.view.bedCentre)
        .where((soil) => life.hits(soil)?.mascot ?? false)
        .firstOrNull;
    for (var i = 0; overlap() == null && i < 900; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final soil = overlap()!;
    await tester.tapAt(onScreen(tester, (_) => soil));
    await tester.pump(const Duration(milliseconds: 16));
    expect(animator.gesture, isNot(MascotGesture.wave));
    expect(find.text('Cancel'), findsOneWidget);
    await closeGarden(tester);
  });

  for (final (hertz, moves) in [(60, 60), (90, 90), (120, 60)]) {
    testWidgets('a $hertz Hz screen moves the garden $moves times a second', (
      tester,
    ) async {
      await garden.pump(tester);
      final GardenScene(:animator) = tester.widget(find.byType(GardenScene));
      await tester.pump(const Duration(milliseconds: 20));
      var count = 0;
      void onMove() => count++;
      animator.addListener(onMove);
      final before = animator.seconds;
      for (var i = 0; i < hertz; i++) {
        await tester.pump(Duration(microseconds: 1000000 ~/ hertz));
      }
      animator.removeListener(onMove);
      expect(count, moves);
      expect(animator.seconds - before, closeTo(1, 0.01));
      await closeGarden(tester);
    });
  }

  testWidgets('a low window keeps room for the panel', (tester) async {
    await garden.pump(tester, size: const Size(700, 260));
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(GardenPanel)).height, 120);
    await closeGarden(tester);
  });

  testWidgets('Close and a tap beside the beds both clear the choice', (
    tester,
  ) async {
    await garden.haveBed('home_1_1', 'lavender');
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

  testWidgets('the camera stays at a plant with open details while the garden '
      'is out of view', (tester) async {
    const largest = {'cols': 5, 'rows': 5};
    await garden.haveGarden({
      'biomes': {for (final place in GardenPlace.values) place.name: largest},
    });
    await garden.haveBed(bedId(_bed), 'sunflower');
    await garden.pump(tester);
    await tapBed(tester, _bed);
    final camera = tester.widget<GardenScene>(find.byType(GardenScene)).camera;
    for (final hasDetails in [true, false]) {
      if (!hasDetails) {
        await tester.tap(find.bySemanticsLabel('Close'));
        await settle(tester);
      }
      expect(camera.following.value, isFalse);
      tapHut(tester);
      await settle(tester);
      await tester.pageBack();
      await settle(tester);
      expect(camera.following.value, !hasDetails);
    }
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

  testWidgets('a new seed is thirsty, and its first water makes it sprout', (
    tester,
  ) async {
    await garden.haveBed('home_0_0', 'lavender', lastWatered: '2026-01-02');
    await garden.pump(
      tester,
      bag: const {
        'welcomed': true,
        'seeds': {'strawberry': 1},
      },
    );
    await tapBed(tester, _bed);
    await tester.tap(find.text('Strawberry'));
    await settle(tester);
    expect(
      find.text('Tap a plant with a water drop to water it'),
      findsOneWidget,
    );
    await tapBed(tester, _bed);
    await letMascotWork(tester);
    expect(find.text('Watered today'), findsOneWidget);
    expect(find.textContaining('Sprout'), findsOneWidget);
    expect((await garden.beds())['home_1_1'], {
      'kind': 'strawberry',
      'waterings': 1,
      'lastWatered': '2026-01-02',
    });
    await tester.tap(find.byType(CloseButton));
    await settle(tester);
    expect(find.text('Everything is watered for today.'), findsOneWidget);
    await closeGarden(tester);
  });

  group('with every plant watered', () {
    Future<void> plantAll(int waterings) async {
      for (final (bed, kind) in [
        ('home_0_0', 'lavender'),
        ('home_1_0', 'sunflower'),
        ('home_2_0', 'strawberry'),
      ]) {
        await garden.haveBed(
          bed,
          kind,
          waterings: kind == 'sunflower' ? waterings : 6,
          lastWatered: '2026-01-02',
        );
      }
    }

    testWidgets('the panel looks ahead and invites a butterfly', (
      tester,
    ) async {
      await plantAll(5);
      await garden.pump(tester, bag: _emptyBag);
      expect(find.text('Everything is watered for today.'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(PanelHint),
          matching: find.textContaining('a butterfly visits'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('unlock'), findsNothing);
      expect(
        tester.widget<GardenScene>(find.byType(GardenScene)).butterflies,
        0,
      );
      await closeGarden(tester);
    });

    testWidgets('the panel has words and no buttons', (tester) async {
      await plantAll(6);
      await garden.pump(tester, bag: _emptyBag, points: seedPrice);
      expect(find.byType(GardenAtRest), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(GardenPanel),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
        findsNothing,
      );
      await closeGarden(tester);
    });

    testWidgets('the panel names the nearest seed to open', (tester) async {
      await plantAll(6);
      await garden.pump(
        tester,
        bag: _emptyBag,
        logged: 1,
        actionCounts: const {'recycling': 6, 'food': 2},
      );
      expect(
        find.text(
          '4 more recycling actions unlock the pinwheel flower '
          'seed in the shop.',
        ),
        findsOneWidget,
      );
      await closeGarden(tester);
    });

    testWidgets('no seed is left to open', (tester) async {
      await plantAll(6);
      await garden.pump(
        tester,
        bag: _emptyBag,
        actionCounts: {
          for (final category in ActionCategory.values) category.name: 10,
        },
      );
      expect(find.textContaining('unlock'), findsNothing);
      await closeGarden(tester);
    });

    testWidgets('the panel claims no growth that takes longer', (tester) async {
      await plantAll(4);
      await garden.pump(tester, bag: _emptyBag);
      expect(find.text('Everything is watered for today.'), findsOneWidget);
      await closeGarden(tester);
    });

    testWidgets('the text counts the butterflies that show', (tester) async {
      await plantAll(6);
      await garden.pump(tester, bag: _emptyBag, logged: 9);
      expect(find.textContaining('5 butterflies'), findsOneWidget);
      await closeGarden(tester);
    });

    testWidgets('butterflies answer the eco actions of today', (tester) async {
      await plantAll(6);
      await garden.pump(tester, bag: _emptyBag, logged: 2);
      expect(find.text('Everything is watered for today.'), findsOneWidget);
      expect(find.textContaining('2 butterflies'), findsOneWidget);
      expect(
        tester.widget<GardenScene>(find.byType(GardenScene)).butterflies,
        2,
      );
      await closeGarden(tester);
    });
  });

  group('the action of today', () {
    const dry = '2025-12-28';

    for (final waterings in const [4, 6]) {
      testWidgets('does not water a plant of $waterings waterings', (
        tester,
      ) async {
        await garden.haveBed(
          'home_1_1',
          'gourd',
          waterings: waterings,
          lastWatered: dry,
        );
        await garden.pump(
          tester,
          logged: 1,
          lastActionDay: '2026-01-02',
          bag: _emptyBag,
        );
        expect(find.byType(ThirstHint), findsOneWidget);
        await closeGarden(tester);
      });
    }
  });

  group('a magic drop', () {
    const magic =
        'Flowerbed 5: Pinwheel flower, Sprout. '
        'Magic drop: a growth boost is ready';
    Future<void> haveMagic({
      int waterings = 1,
      String lastWatered = '2026-01-01',
      String dropKind = 'pinwheel',
    }) async {
      await garden.haveBed(
        'home_1_1',
        'pinwheel',
        waterings: waterings,
        lastWatered: lastWatered,
      );
      await garden.haveGarden(magicDropOn('home_1_1', dropKind));
    }

    Future<Object?> dropBed() async =>
        (await garden.storedMap('magicDrop'))['bed'];

    setUp(() => gardenLuckRandom = const _Luck(1));
    tearDown(() => gardenLuckRandom = math.Random());

    testWidgets('a lucky drop rains on the other thirsty plants', (
      tester,
    ) async {
      gardenLuckRandom = const _Luck(0);
      await garden.haveBed('home_0_1', 'sunflower');
      await haveMagic();
      await garden.pump(tester, bag: _emptyBag);

      await tapBed(tester, _bed);
      expect(
        findMessage(
          "It's your lucky day! The magic drop started a rain shower.",
        ),
        findsOneWidget,
      );
      final GardenScene(:animator) = tester.widget(find.byType(GardenScene));
      expect(animator.raining, isNotNull);
      await tester.pump(Waterings.saveDelay);
      await settle(tester);
      final beds = await garden.beds();
      expect(beds['home_0_1'], containsPair('waterings', 2));
      expect(beds['home_1_1'], containsPair('waterings', 3));
      await closeGarden(tester);
    });

    testWidgets('waters a thirsty plant and gives one more step', (
      tester,
    ) async {
      await haveMagic();
      await garden.pump(tester, bag: _emptyBag);
      expect(find.byType(ThirstHint), findsOneWidget);
      expect(find.bySemanticsLabel(magic), findsOneWidget);

      await tapBed(tester, _bed);
      expect((await garden.beds())['home_1_1'], {
        'kind': 'pinwheel',
        'waterings': 3,
        'lastWatered': '2026-01-02',
      });
      expect(
        find.text('The magic drop gave this plant one extra watering.'),
        findsOneWidget,
      );
      expect(await dropBed(), '');
      expect(find.bySemanticsLabel(magic), findsNothing);
      expect(
        find.bySemanticsLabel(RegExp(r'^Flowerbed 5: .*Ready for water$')),
        findsNothing,
      );
      await closeGarden(tester);
    });

    testWidgets('shows on a plant that had its water', (tester) async {
      await haveMagic(lastWatered: '2026-01-02');
      await garden.pump(tester, bag: _emptyBag);
      expect(find.byType(ThirstHint), findsOneWidget);
      await tapBed(tester, _bed);
      expect((await garden.beds())['home_1_1']!['waterings'], 2);
      expect(find.text('Water'), findsNothing);
      expect(find.text('Watered today'), findsOneWidget);
      await closeGarden(tester);
    });

    testWidgets('keeps the day of a later water', (tester) async {
      await haveMagic();
      await garden.haveGarden({'wateredOn': '2026-01-02'});
      await garden.pump(tester, bag: _emptyBag);
      await tapBed(tester, _bed);
      expect(await dropBed(), '');
      expect((await garden.garden.get()).data()?['wateredOn'], '2026-01-02');
      await closeGarden(tester);
    });

    testWidgets('and unsaved water both count', (tester) async {
      await garden.haveBed('home_1_1', 'pinwheel');
      await garden.pump(tester, bag: _emptyBag);
      await tapBed(tester, _bed);
      expect((await garden.beds())['home_1_1']!['waterings'], 1);
      await garden.haveGarden(magicDropOn('home_1_1', 'pinwheel'));
      await settle(tester);
      await tapBed(tester, _bed);
      await tester.pump(Waterings.saveDelay);
      await settle(tester);
      expect((await garden.beds())['home_1_1'], {
        'kind': 'pinwheel',
        'waterings': 3,
        'lastWatered': '2026-01-02',
      });
      expect(await dropBed(), '');
      await closeGarden(tester);
    });

    testWidgets('gives the Water button back to a watered plant', (
      tester,
    ) async {
      await garden.haveBed('home_1_1', 'pinwheel', lastWatered: '2026-01-02');
      await garden.pump(tester, bag: _emptyBag);
      await tapBed(tester, _bed);
      expect(find.text('Water'), findsNothing);
      await garden.haveGarden(magicDropOn('home_1_1', 'pinwheel'));
      await settle(tester);
      await tester.tap(find.text('Water'));
      await settle(tester);
      expect((await garden.beds())['home_1_1']!['waterings'], 2);
      await closeGarden(tester);
    });

    testWidgets('has its own sign on the map', (tester) async {
      await haveMagic(lastWatered: '2026-01-02');
      await garden.haveBed('home_0_1', 'gourd');
      await garden.haveBed('home_2_1', 'gourd', lastWatered: '2026-01-02');
      await garden.pump(tester, bag: _emptyBag);
      await tester.tap(find.byTooltip('Garden map'));
      await settle(tester);
      expect(
        find.bySemanticsLabel(RegExp('^Meadow, row 2, column 2, .*Magic drop')),
        findsOneWidget,
      );
      expect(
        tester
            .widgetList<ThirstSign>(find.byType(ThirstSign))
            .map((sign) => sign.magic),
        unorderedEquals([true, false]),
      );
      await closeGarden(tester);
    });

    for (final (why, waterings, dropKind) in const [
      ('is full grown', 6, 'pinwheel'),
      ('has gone', 2, 'gourd'),
    ]) {
      testWidgets('goes when its plant $why', (tester) async {
        await haveMagic(waterings: waterings, dropKind: dropKind);
        await garden.pump(tester);
        await settle(tester);
        expect(await dropBed(), '');
        expect((await garden.beds())['home_1_1']!['waterings'], waterings);
        await closeGarden(tester);
      });
    }

    testWidgets('that has no plant is cleared once, even if refused', (
      tester,
    ) async {
      await haveMagic(dropKind: 'gourd');
      final repository = _RefusesClear(garden.firestore);
      await garden.pump(tester, repository: repository);
      await garden.haveGarden({'birthdaySeeds': 1});
      await settle(tester);
      expect(repository.asked, 1);
      expect(find.byType(SnackBar), findsNothing);
      await closeGarden(tester);
    });
  });

  testWidgets('a thirsty garden with an empty bag asks only for water', (
    tester,
  ) async {
    await garden.haveBed('home_1_1', 'sunflower');
    await garden.pump(tester, bag: _emptyBag);
    expect(find.byType(ThirstHint), findsOneWidget);
    expect(find.textContaining('butterfly'), findsNothing);
    await closeGarden(tester);
  });

  group('the notes of a thirsty garden', () {
    const dryHint = 'Water a dry plant to make it fresh again.';

    for (final (state, lastWatered, shown) in const [
      ('fresh', '2026-01-01', false),
      ('withered', '2025-12-29', true),
      ('asleep', '2025-10-01', true),
    ]) {
      testWidgets('put the dry hint first: $state, $shown', (tester) async {
        await garden.haveBed(
          'home_0_0',
          'gourd',
          waterings: 2,
          lastWatered: lastWatered,
        );
        await garden.haveBed('home_1_1', 'sunflower');
        await garden.pump(tester, bag: _emptyBag);
        final notes = tester
            .widget<GardenAtRest>(find.byType(GardenAtRest))
            .notes;
        expect(notes.length, lessThanOrEqualTo(2));
        expect(notes.first == dryHint, shown);
        expect(notes.last, contains('grows with the next watering'));
        await closeGarden(tester);
      });
    }
  });

  group('the panel of a plant', () {
    Future<void> open(
      WidgetTester tester, {
      required int waterings,
      required String lastWatered,
      Map<String, int> actionCounts = const {},
    }) async {
      await garden.haveBed(
        'home_1_1',
        'pinwheel',
        waterings: waterings,
        lastWatered: lastWatered,
      );
      await garden.pump(tester, actionCounts: actionCounts);
      await tapBed(tester, _bed);
    }

    testWidgets('asks nothing of a fresh full-grown plant', (tester) async {
      await open(tester, waterings: 6, lastWatered: '2026-01-01');
      expect(find.text('Fully grown'), findsOneWidget);
      expect(find.text('Happy and well.'), findsOneWidget);
      expect(find.text('Water'), findsNothing);
      await closeGarden(tester);
    });

    testWidgets('tells the joke and the actions behind it', (tester) async {
      await open(
        tester,
        waterings: 6,
        lastWatered: '2026-01-02',
        actionCounts: const {'recycling': 14},
      );
      expect(
        find.text('Its petals turn like the recycling arrows.'),
        findsOneWidget,
      );
      expect(
        find.text('You have logged 14 recycling actions.'),
        findsOneWidget,
      );
      await closeGarden(tester);
    });
  });

  for (final (day, away) in const [
    ('2025-12-30', true),
    ('2025-12-31', false),
  ]) {
    testWidgets(
      'after water on $day the welcome is ${away ? 'warm' : 'usual'}',
      (tester) async {
        await garden.haveBed('home_1_1', 'gourd', lastWatered: day);
        await garden.pump(tester);
        expect(
          find.text('Good to see you. A watering perks each plant up.'),
          away ? findsOneWidget : findsNothing,
        );
        await closeGarden(tester);
      },
    );
  }

  for (final (title, days, action, away) in const [
    ('the newest water counts', ['2025-12-20', '2026-01-01'], '', false),
    ('the order does not count', ['2026-01-01', '2025-12-20'], '', false),
    ('an action of today', ['2025-12-20', '2025-12-21'], '2026-01-02', false),
    ('an old action', ['2025-12-20', '2025-12-21'], '2025-12-25', true),
  ]) {
    testWidgets('$title for the welcome back', (tester) async {
      await garden.haveBed('home_1_1', 'gourd', lastWatered: days.first);
      await garden.haveBed('home_0_1', 'gourd', lastWatered: days.last);
      await garden.pump(tester, lastActionDay: action);
      expect(
        find.text('Good to see you. A watering perks each plant up.'),
        away ? findsOneWidget : findsNothing,
      );
      expect(find.byType(ThirstHint), findsOneWidget);
      await closeGarden(tester);
    });
  }

  for (final (day, gesture) in const [
    ('2025-12-30', MascotGesture.hatTip),
    ('2025-12-31', null),
  ]) {
    testWidgets('after water on $day the mascot greets with $gesture', (
      tester,
    ) async {
      await garden.haveBed('home_1_1', 'gourd', lastWatered: day);
      await garden.pump(tester, drawn: ('fungi', 2));
      final GardenScene(:animator) = tester.widget(find.byType(GardenScene));
      expect(animator.gesture, gesture);
      await settle(tester, 40);
      tester.element(find.byType(GardenScreen)).markNeedsBuild();
      for (var i = 0; i < 100; i++) {
        expect(animator.gesture, isNot(MascotGesture.hatTip));
        await settle(tester, 1);
      }
      await closeGarden(tester);
    });
  }

  testWidgets('a garden of unknown plants claims no water', (tester) async {
    await garden.haveBed('home_1_1', 'triffid', lastWatered: '2026-01-02');
    await garden.pump(tester, bag: _emptyBag);
    expect(find.textContaining('Everything is watered'), findsNothing);
    expect(find.text('Nothing needs water today.'), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('a move to a bed that was filled meanwhile says so', (
    tester,
  ) async {
    await garden.haveBed('home_1_1', 'lavender', waterings: 2);
    await garden.pump(tester);
    await tapBed(tester, _bed);
    await tester.tap(find.text('Move'));
    await settle(tester);
    await garden.haveBed('home_0_0', 'gourd');
    await settle(tester);
    await tester.tap(mapBed('Meadow, row 1, column 1, empty'));
    await settle(tester);
    expect(
      findMessage(
        'That seed or flowerbed is no longer available. Please choose again.',
      ),
      findsOneWidget,
    );
    await closeGarden(tester);
  });

  testWidgets('the panel keeps over half of a small screen for the garden', (
    tester,
  ) async {
    await garden.haveBed('home_1_1', 'lavender', waterings: 2);
    await garden.pump(tester, size: const Size(320, 568), textScale: 2);
    await tapBed(tester, _bed);
    final scene = tester.getSize(find.byType(GardenScene)).height;
    expect(scene, greaterThanOrEqualTo(568 * 0.55 - 0.01));
    await closeGarden(tester);
  });

  testWidgets('the map and the panel have headers', (tester) async {
    final semantics = tester.ensureSemantics();
    await garden.haveBed('home_1_1', 'lavender', waterings: 2);
    await garden.pump(tester);
    await tapBed(tester, _bed);
    void expectHeader(String text) => expect(
      tester.getSemantics(find.text(text)),
      isSemantics(isHeader: true, label: text),
    );
    expectHeader('Golden lavender');
    await tester.tap(find.byTooltip('Garden map'));
    await settle(tester);
    expectHeader('Garden map');
    semantics.dispose();
    await closeGarden(tester);
  });

  testWidgets('a move can be cancelled', (tester) async {
    await garden.haveBed(
      'home_1_1',
      'lavender',
      waterings: 2,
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
    expect((await garden.beds()).keys, ['home_1_1']);
    await closeGarden(tester);
  });

  testWidgets('with reduced motion, a plant shows at once', (tester) async {
    await garden.haveBed('home_1_1', 'lavender');
    await garden.pump(tester, still: true);
    await tapBed(tester, _bed);
    expect(find.textContaining('Young plant'), findsOneWidget);
    await settle(tester, 20);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await closeGarden(tester);
  });

  testWidgets('a screen reader can choose, plant and water', (tester) async {
    final semantics = tester.ensureSemantics();
    await garden.haveBed('home_0_0', 'lavender');
    await garden.pump(tester, screenReader: true);
    expect(
      find.bySemanticsLabel(
        'Flowerbed 1: Golden lavender, Sprout. Ready for water',
      ),
      findsOneWidget,
    );
    tester.semantics.tap(find.semantics.byLabel('Empty flowerbed 5'));
    await settle(tester);
    tester.semantics.tap(find.semantics.byLabel('Sunflower seed'));
    await settle(tester);
    expect((await garden.beds()).keys, containsAll(['home_0_0', 'home_1_1']));
    tester.semantics.tap(
      find.semantics.byLabel(
        'Flowerbed 1: Golden lavender, Sprout. Ready for water',
      ),
    );
    await settle(tester);
    await tester.pump(Waterings.saveDelay);
    expect((await garden.beds())['home_0_0']!['waterings'], 2);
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

  testWidgets('a screen reader finds every bed on the largest map', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    const largest = {'cols': maxBiomeSide, 'rows': maxBiomeSide};
    await garden.haveGarden({
      'biomes': {for (final place in GardenPlace.values) place.name: largest},
    });
    await garden.pump(
      tester,
      size: const Size(320, 568),
      still: true,
      screenReader: true,
    );
    await tester.tap(find.byTooltip('Garden map'));
    await settle(tester);
    final beds = tester.semantics
        .simulatedAccessibilityTraversal()
        .map((node) => node.label)
        .where((label) => label.contains(', row '));
    expect(beds.toSet(), hasLength(75));
    await closeGarden(tester);
    semantics.dispose();
  });

  for (final (points, logs) in const [
    (seedPrice - 1, findsOneWidget),
    (seedPrice, findsNothing),
  ]) {
    testWidgets('$points points and an empty garden: Log Action, $logs', (
      tester,
    ) async {
      await garden.pump(tester, bag: _emptyBag, points: points);
      expect(find.text('Your flowerbeds are ready for a seed'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(GardenPanel),
          matching: find.text('Log Action'),
        ),
        logs,
      );
      await closeGarden(tester);
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets('the map has the soil of the garden, ${brightness.name}', (
      tester,
    ) async {
      final dark = brightness == Brightness.dark;
      await garden.pump(tester, brightness: brightness);
      await tester.tap(find.byTooltip('Garden map'));
      await settle(tester);
      final bed = tester.widget<Ink>(
        find.descendant(of: mapBed(_bedOnMap), matching: find.byType(Ink)),
      );
      expect(
        (bed.decoration! as BoxDecoration).color,
        groundColor(terrainOf(Biome.meadow, dark: dark).soil, dark: dark),
      );
      await closeGarden(tester);
    });
  }

  testWidgets('an empty bed without seeds leads to a new seed', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final (bed, kind) in [
      ('home_0_0', 'lavender'),
      ('home_1_0', 'sunflower'),
      ('home_2_0', 'strawberry'),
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
    expect(find.byType(CloseButton), findsOneWidget);
    expect(
      find.text('Log actions to earn points for a new seed.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Log Action'));
    await settle(tester);
    expect(find.text('the action log'), findsOneWidget);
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
      find.text('This takes longer than usual. Check your connection.'),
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
      find.text('This takes longer than usual. Check your connection.'),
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
        await garden.haveBed('home_1_1', 'strawberry', waterings: 2);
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
    }
  }

  group('night', () {
    GardenAnimator animator(WidgetTester tester) =>
        tester.widget<GardenScene>(find.byType(GardenScene)).animator;
    GardenerActivity activity(WidgetTester tester) =>
        animator(tester).gardener.activity;

    for (final (hour, minute, asleep) in const [
      (21, 59, false),
      (22, 0, true),
      (6, 59, true),
      (7, 0, false),
    ]) {
      testWidgets('at $hour:$minute the mascot is '
          '${asleep ? 'asleep' : 'awake'}', (tester) async {
        garden.now = DateTime(2026, 1, 2, hour, minute);
        await garden.pump(tester);
        expect(activity(tester) == GardenerActivity.sleep, asleep);
        await closeGarden(tester);
      });
    }

    testWidgets('sends the mascot to bed and wakes it', (tester) async {
      garden.now = DateTime(2026, 1, 2, 21, 59);
      await garden.pump(tester);
      garden.now = DateTime(2026, 1, 2, 22, 2);
      await tester.pump(const Duration(minutes: 3));
      expect(activity(tester), isNot(GardenerActivity.sleep));
      await settle(tester, 200);
      expect(activity(tester), GardenerActivity.sleep);

      garden.now = DateTime(2026, 1, 3, 7);
      await tester.pump(const Duration(hours: 9));
      await settle(tester, 60);
      expect(activity(tester), isNot(GardenerActivity.sleep));
      await closeGarden(tester);
    });

    testWidgets('ends when the app resumes after a clock change', (
      tester,
    ) async {
      garden.now = DateTime(2026, 1, 2, 22);
      await garden.pump(tester);
      expect(activity(tester), GardenerActivity.sleep);
      garden.now = DateTime(2026, 1, 2, 12);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await settle(tester, 60);
      expect(activity(tester), isNot(GardenerActivity.sleep));
      await closeGarden(tester);
    });

    testWidgets('that starts in the shop shows the mascot asleep on return', (
      tester,
    ) async {
      garden.now = DateTime(2026, 1, 2, 21, 59);
      await garden.pump(tester);
      tapHut(tester);
      await settle(tester);
      garden.now = DateTime(2026, 1, 2, 22, 2);
      await tester.pump(const Duration(minutes: 3));
      await tester.pageBack();
      await settle(tester);
      expect(find.byType(GardenShopScreen), findsNothing);
      expect(activity(tester), GardenerActivity.sleep);
      await closeGarden(tester);
    });

    testWidgets('without motion puts the mascot in its bed at once', (
      tester,
    ) async {
      garden.now = DateTime(2026, 1, 2, 21, 59);
      await garden.pump(tester, still: true);
      expect(activity(tester), isNot(GardenerActivity.sleep));
      garden.now = DateTime(2026, 1, 2, 22, 2);
      await tester.pump(const Duration(minutes: 3));
      await settle(tester);
      final GardenScene(:world) = tester.widget(find.byType(GardenScene));
      expect(activity(tester), GardenerActivity.sleep);
      expect(animator(tester).gardener.position, sleepSpotOf(world));
      await closeGarden(tester);
    });

    testWidgets('has nothing to do with the dark theme', (tester) async {
      await garden.pump(tester, brightness: Brightness.dark);
      expect(activity(tester), isNot(GardenerActivity.sleep));
      await closeGarden(tester);
    });

    testWidgets('a tap on the sleeper wakes it, for Home too', (tester) async {
      garden.now = DateTime(2026, 1, 2, 22);
      await garden.pump(tester);
      final GardenScene(:world) = tester.widget(find.byType(GardenScene));
      final at = onScreen(
        tester,
        (view) =>
            view.project(sleepSpotOf(world)) - Offset(0, 14 * view.designScale),
      );
      await tester.tapAt(at);
      await settle(tester, 2);
      expect(animator(tester).gesture, MascotGesture.yawn);
      expect(find.byType(GardenShopScreen), findsNothing);
      await settle(tester, 60);
      expect(activity(tester), isNot(GardenerActivity.sleep));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(GardenScreen)),
      );
      expect(container.read(mascotAsleepProvider), isFalse);
      await closeGarden(tester);
    });

    testWidgets('a screen reader can wake it', (tester) async {
      garden.now = DateTime(2026, 1, 2, 22);
      await garden.pump(tester, screenReader: true);
      final wake = find.semantics.byLabel(RegExp('^Wake '));
      expect(wake, findsOne);
      tester.semantics.tap(wake);
      await settle(tester, 60);
      expect(activity(tester), isNot(GardenerActivity.sleep));
      expect(wake, findsNothing);
      await closeGarden(tester);
    });

    testWidgets('watering leaves it asleep for Home', (tester) async {
      await garden.haveBed('home_1_1', 'lavender');
      garden.now = DateTime(2026, 1, 2, 22);
      await garden.pump(tester);
      animator(tester).water(bedTile(GardenPlace.home, 1, 1));
      await settle(tester, 4);
      expect(activity(tester), isNot(GardenerActivity.sleep));
      await letMascotWork(tester);
      expect(activity(tester), GardenerActivity.sleep);
      await closeGarden(tester);
    });

    testWidgets('without motion it sits asleep at the shop', (tester) async {
      garden.now = DateTime(2026, 1, 2, 22);
      await garden.pump(tester, still: true);
      expect(activity(tester), GardenerActivity.sleep);
      expect(animator(tester).pose.eyeOpen, 0);
      await closeGarden(tester);
    });

    testWidgets('waits for the walkthrough', (tester) async {
      garden.now = DateTime(2026, 1, 2, 22);
      await garden.pump(tester, toFind: const [WalkthroughItem.garden]);
      await settle(tester, 20);
      expect(activity(tester), isNot(GardenerActivity.sleep));
      await closeGarden(tester);
    });

    testWidgets('waits for the birthday present', (tester) async {
      garden.now = DateTime(2026, 1, 2, 22);
      await garden.pump(tester, birth: DateTime(2025, 1, 2));
      expect(activity(tester), isNot(GardenerActivity.sleep));
      await closeGarden(tester);
    });
  });
}

class _Luck implements math.Random {
  const _Luck(this.roll);

  final double roll;

  @override
  double nextDouble() => roll;

  @override
  int nextInt(int max) => 0;

  @override
  bool nextBool() => false;
}
