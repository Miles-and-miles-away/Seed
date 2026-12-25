import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/features/garden/data/garden_repository.dart';
import 'package:seed_app/features/garden/domain/garden_account.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';
import 'package:seed_app/features/garden/garden.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_scene.dart';

import 'garden_test_support.dart';

const _recycler = {'recycling': 10};
const _bought = 'Your sunflower seed is in your bag!';

/// Answers a purchase the way [onBuy] does.
class _Repository extends GardenRepository {
  _Repository(super.firestore, this.onBuy);

  final Future<void> Function() onBuy;

  @override
  Future<void> buySeed(String uid, GardenAccount account, PlantKind kind) =>
      onBuy();
}

/// Buys only when [answer] completes.
class _SlowRepository extends GardenRepository {
  _SlowRepository(super.firestore);

  final Completer<void> answer = Completer<void>();

  @override
  Future<void> buySeed(
    String uid,
    GardenAccount account,
    PlantKind kind,
  ) async {
    await answer.future;
    await super.buySeed(uid, account, kind);
  }

  @override
  Future<void> buyRain(
    String uid,
    GardenAccount account,
    Garden garden,
    String today,
  ) async {
    await answer.future;
    await super.buyRain(uid, account, garden, today);
  }
}

void main() {
  late GardenHarness garden;

  setUp(() => garden = GardenHarness());

  Future<void> openShop(
    WidgetTester tester, {
    int points = 200,
    Map<String, int> actionCounts = const {},
    GardenRepository? repository,
    Map<String, Object> bag = const {'welcomed': true},
  }) => garden.pump(
    tester,
    route: appRoutes.gardenShop,
    still: true,
    points: points,
    actionCounts: actionCounts,
    repository: repository,
    bag: bag,
  );

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(finder);
    await settle(tester);
  }

  Finder price(String title, String price) => find.descendant(
    of: find.ancestor(of: find.text(title), matching: find.byType(Card)).first,
    matching: find.text(price),
  );

  bool enabled(WidgetTester tester, Finder label) =>
      tester
          .widget<ButtonStyleButton>(
            find.ancestor(
              of: label,
              matching: find.bySubtype<ButtonStyleButton>(),
            ),
          )
          .onPressed !=
      null;

  Future<void> buy(WidgetTester tester, Finder button) async {
    await tester.tap(button);
    await settle(tester);
    await tester.tap(find.text('Buy'));
    await settle(tester);
  }

  testWidgets('the balance is points less spent points', (tester) async {
    await garden.user.set({'pointsSpent': 60});
    await openShop(tester);
    expect(find.text('140 points to spend'), findsOneWidget);
    expect(find.textContaining('never lowers'), findsNothing);
    await closeGarden(tester);
  });

  testWidgets('a first visit says that the level stays', (tester) async {
    await openShop(tester);
    expect(find.textContaining('never lowers your level'), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('a locked seed shows progress and explains itself', (
    tester,
  ) async {
    await openShop(tester, actionCounts: const {'recycling': 6});
    expect(find.text('6 of 10 recycling actions'), findsOneWidget);
    expect(price('Pinwheel flower', '75 points'), findsNothing);
    await tester.tap(find.text('Pinwheel flower'));
    await settle(tester);
    expect(find.textContaining('You have logged 6 so far'), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('ten actions open a seed', (tester) async {
    await openShop(tester, actionCounts: _recycler);
    final button = price('Pinwheel flower', '75 points');
    expect(enabled(tester, button), isTrue);
    await buy(tester, button);
    expect((await garden.bag())['pinwheel'], 1);
    expect(await garden.spent(), 75);
    await closeGarden(tester);
  });

  testWidgets('a purchase shows its price and what stays, then the seed', (
    tester,
  ) async {
    await openShop(tester);
    await tester.tap(price('Sunflower', '75 points'));
    await settle(tester);
    expect(
      find.text('This costs 75 points. You will have 125 points left.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(await garden.spent(), 0);

    await buy(tester, price('Sunflower', '75 points'));
    expect(find.text(_bought), findsOneWidget);
    await tester.tap(find.text('Stay in the shop'));
    await settle(tester);
    expect(find.text('125 points to spend'), findsOneWidget);
    expect(find.text('Plant (1 in your bag)'), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('too few points say how many are missing', (tester) async {
    await openShop(tester, points: 74);
    expect(enabled(tester, price('Sunflower', '75 points')), isFalse);
    expect(price('Sunflower', '1 more point needed'), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('a double tap buys once', (tester) async {
    await openShop(tester);
    final button = price('Sunflower', '75 points');
    final at = tester.getCenter(button);
    await tester.tapAt(at);
    await tester.tapAt(at);
    await settle(tester);
    expect(find.text('Buy'), findsOneWidget);
    final confirm = tester.getCenter(find.text('Buy'));
    await tester.tapAt(confirm);
    await tester.tapAt(confirm);
    await settle(tester);
    expect(await garden.spent(), 75);
    expect((await garden.bag())['sunflower'], 1);
    await closeGarden(tester);
  });

  testWidgets('no second purchase starts before the first one shows', (
    tester,
  ) async {
    var sent = 0;
    await openShop(
      tester,
      repository: _Repository(garden.firestore, () async => sent++),
    );
    await buy(tester, price('Sunflower', '75 points'));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(enabled(tester, price('Sunflower', '75 points')), isFalse);
    expect(sent, 1);

    await garden.user.set({'pointsSpent': 75, 'points': 200});
    await garden.haveGarden({
      'seeds': {'sunflower': 1},
    });
    await settle(tester);
    expect(find.text(_bought), findsOneWidget);
    await closeGarden(tester);
  });

  Future<_SlowRepository> buyLate(WidgetTester tester) async {
    final repository = _SlowRepository(garden.firestore);
    await openShop(tester, repository: repository);
    await buy(tester, price('Sunflower', '75 points'));
    await settle(tester, 100);
    return repository;
  }

  testWidgets('a late purchase stays locked, then tells its success', (
    tester,
  ) async {
    final repository = await buyLate(tester);
    expect(find.textContaining('takes longer than usual'), findsOneWidget);
    expect(find.text('Waiting for a connection'), findsOneWidget);
    expect(enabled(tester, price('Sunflower', '75 points')), isFalse);

    repository.answer.complete();
    await settle(tester);
    expect(
      find.descendant(of: find.byType(SnackBar), matching: find.text(_bought)),
      findsOneWidget,
    );
    expect(find.text('Waiting for a connection'), findsNothing);
    expect(enabled(tester, price('Sunflower', '75 points')), isTrue);
    expect(await garden.spent(), 75);
    await closeGarden(tester);
  });

  testWidgets('a late purchase that fails says so and unlocks', (tester) async {
    final repository = await buyLate(tester);
    repository.answer.completeError(Exception('refused'));
    await settle(tester);
    expect(find.textContaining('Something went wrong'), findsOneWidget);
    expect(enabled(tester, price('Sunflower', '75 points')), isTrue);
    await closeGarden(tester);
  });

  testWidgets('leaving during the purchase of rain keeps the rain', (
    tester,
  ) async {
    await garden.haveBed('meadow_1_1', 'sunflower');
    final repository = _SlowRepository(garden.firestore);
    await garden.pump(tester, repository: repository, points: 200);
    await tester.tap(find.text('Shop'));
    await settle(tester);
    await scrollTo(tester, find.text('15 points'));
    await buy(tester, find.text('15 points'));
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    final scene = tester.widget<GardenScene>(find.byType(GardenScene));
    expect(scene.animator.raining, isNull);

    repository.answer.complete();
    await settle(tester);
    expect(scene.animator.raining, isNotNull);
    expect(find.textContaining('raining in your garden'), findsOneWidget);
    expect(await garden.spent(), 15);
    await closeGarden(tester);
  });

  testWidgets('leaving during the purchase of a seed still tells the result', (
    tester,
  ) async {
    final repository = _SlowRepository(garden.firestore);
    await garden.pump(tester, repository: repository, points: 200);
    await tester.tap(find.text('Shop'));
    await settle(tester);
    await buy(tester, price('Sunflower', '75 points'));
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    repository.answer.complete();
    await settle(tester);
    expect(find.text(_bought), findsOneWidget);
    expect(find.text('Plant it now'), findsNothing);
    await closeGarden(tester);
  });

  testWidgets('a price that changes after the question buys nothing', (
    tester,
  ) async {
    await openShop(tester, points: 2000);
    final column = find.text('120 points').first;
    await scrollTo(tester, column);
    await tester.tap(column);
    await settle(tester);
    await garden.haveGarden({
      'biomes': {
        'meadow': {'cols': 4, 'rows': 4},
      },
    });
    await settle(tester);
    await tester.tap(find.text('Buy'));
    await settle(tester);
    expect(find.textContaining('so nothing was bought'), findsOneWidget);
    expect(await garden.spent(), 0);
    await closeGarden(tester);
  });

  Map<String, Object> fullMeadow(int rows) => {
    'welcomed': true,
    'biomes': {
      'meadow': {'cols': 3, 'rows': rows},
    },
    'beds': {
      for (var col = 0; col < 3; col++)
        for (var row = 0; row < 3; row++)
          'meadow_${col}_$row': {
            'kind': 'sunflower',
            'waterings': 0,
            'lastWatered': '2026-01-02',
          },
    },
  };

  testWidgets('a full garden warns before a seed and offers more ground', (
    tester,
  ) async {
    await openShop(tester, bag: fullMeadow(3));
    expect(find.textContaining('Every flowerbed is planted'), findsOneWidget);
    await tester.tap(price('Sunflower', '75 points'));
    await settle(tester);
    expect(find.textContaining('waits in your bag'), findsOneWidget);
    await tester.tap(find.text('Add flowerbeds'));
    await settle(tester);
    expect(find.text('Garden size').hitTestable(), findsOneWidget);
    expect(await garden.spent(), 0);
    await closeGarden(tester);
  });

  testWidgets('a seed bought for a full garden leads to more ground', (
    tester,
  ) async {
    await openShop(tester, bag: fullMeadow(3));
    await buy(tester, price('Sunflower', '75 points'));
    expect(find.text('Plant it now'), findsNothing);
    await tester.tap(find.text('Add flowerbeds'));
    await settle(tester);
    expect(find.text('Garden size').hitTestable(), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('the balance counts the free flowerbeds', (tester) async {
    await openShop(tester, bag: fullMeadow(4));
    expect(find.text('3 free flowerbeds'), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('a refusal says that nothing was bought', (tester) async {
    await openShop(
      tester,
      repository: _Repository(
        garden.firestore,
        () async => throw const PurchaseRefused(ShopRefusal.balanceTooLow),
      ),
    );
    await buy(tester, price('Sunflower', '75 points'));
    expect(find.textContaining('so nothing was bought'), findsOneWidget);
    expect(enabled(tester, price('Sunflower', '75 points')), isTrue);
    await closeGarden(tester);
  });

  testWidgets('offline, nothing is sent', (tester) async {
    garden.offline = true;
    await openShop(tester);
    await buy(tester, price('Sunflower', '75 points'));
    expect(
      find.text('The shop needs a connection. Nothing was bought.'),
      findsOneWidget,
    );
    expect(await garden.spent(), 0);
    await closeGarden(tester);
  });

  testWidgets('rain has no use while no plant is thirsty', (tester) async {
    await garden.haveBed('meadow_0_0', 'sunflower', lastWatered: '2026-01-02');
    await garden.haveBed('coast_0_0', 'sunflower', lastWatered: '2025-12-28');
    await openShop(tester);
    expect(find.text('15 points'), findsNothing);
    expect(find.text('No plant is thirsty right now.'), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('rain waters every plant and returns to the garden', (
    tester,
  ) async {
    await garden.haveBed('meadow_0_0', 'sunflower');
    await garden.haveBed('meadow_1_1', 'strawberry');
    await garden.pump(tester, points: 200, bag: const {'welcomed': true});
    await tester.tap(find.text('Shop'));
    await settle(tester);
    await scrollTo(tester, find.text('15 points'));
    await buy(tester, price('Rain', '15 points'));
    await settle(tester);

    expect(find.byType(GardenShopScreen), findsNothing);
    final scene = tester.widget<GardenScene>(find.byType(GardenScene));
    expect(scene.animator.raining, isNotNull);
    expect(await garden.spent(), 15);
    for (final bed in (await garden.beds()).values) {
      expect(bed['waterings'], 1);
      expect(bed['lastWatered'], '2026-01-02');
    }
    await closeGarden(tester);
  });

  testWidgets('a new column and a new biome', (tester) async {
    await openShop(tester, points: 2000);
    final column = find.text('Meadow: add a column');
    await scrollTo(tester, column);
    await buy(tester, find.text('120 points').first);
    expect(find.text('Your garden has grown!'), findsOneWidget);
    await tester.tap(find.text('Stay in the shop'));
    await settle(tester);
    expect(find.text('12 flowerbeds now'), findsOneWidget);
    expect((await garden.storedMap('biomes'))['meadow'], {
      'cols': 4,
      'rows': 3,
    });

    await scrollTo(tester, find.text('Coast'));
    await buy(tester, price('Coast', '1,200 points'));
    await tester.tap(find.text('See the garden'));
    await settle(tester, 10);
    expect((await garden.storedMap('biomes'))['coast'], {'cols': 2, 'rows': 2});
    expect(await garden.spent(), 1320);
    expect(find.byType(GardenShopScreen), findsNothing);
    await closeGarden(tester);
  });

  testWidgets('a biome of the largest size offers no more ground', (
    tester,
  ) async {
    await garden.haveGarden({
      'biomes': {
        'meadow': {'cols': 5, 'rows': 5},
      },
    });
    await openShop(tester, points: 5000);
    await scrollTo(tester, find.text('25 flowerbeds now'));
    expect(find.text('Meadow: add a column'), findsNothing);
    expect(find.text('Meadow: add a row'), findsNothing);
    expect(find.textContaining('as large as it gets'), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('the golden lavender is a gift, never for sale', (tester) async {
    await openShop(tester, points: 5000);
    await scrollTo(tester, find.text('Golden lavender'));
    expect(price('Golden lavender', '75 points'), findsNothing);
    expect(find.text("A gift on your mascot's birthday"), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('a seed from the shop goes into the bed of the map', (
    tester,
  ) async {
    await garden.pump(
      tester,
      still: true,
      points: 100,
      bag: const {'welcomed': true},
    );
    await tester.tap(find.text('Shop'));
    await settle(tester);
    await buy(tester, price('Sunflower', '75 points'));
    await tester.tap(find.text('Plant it now'));
    await settle(tester, 10);
    await tester.tap(mapBed('Meadow, row 2, column 2, empty'));
    await settle(tester);
    expect((await garden.beds())['meadow_1_1']?['kind'], 'sunflower');
    expect((await garden.bag())['sunflower'] ?? 0, 0);
    await closeGarden(tester);
  });

  for (final (language, width) in [
    for (final language in const ['en', 'ja', 'es'])
      for (final width in const [320.0, 390.0]) (language, width),
  ]) {
    testWidgets('fits $language at $width, text x2', (tester) async {
      await garden.haveBed('meadow_0_0', 'sunflower');
      await garden.pump(
        tester,
        route: appRoutes.gardenShop,
        size: Size(width, 700),
        locale: Locale(language),
        textScale: 2,
        still: true,
        points: 100,
        actionCounts: const {'transport': 12, 'recycling': 6},
        birth: DateTime(2025, 3, 14),
      );
      for (var i = 0; i < 20; i++) {
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -400),
        );
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
      await closeGarden(tester);
    });
  }
}
