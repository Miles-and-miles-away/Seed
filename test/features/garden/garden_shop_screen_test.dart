import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/explore/explore.dart';
import 'package:seed_app/features/garden/data/garden_repository.dart';
import 'package:seed_app/features/garden/domain/garden_account.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';
import 'package:seed_app/features/garden/garden.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_scene.dart';
import 'package:seed_app/features/garden/presentation/widgets/shop_land.dart';
import 'package:seed_app/features/garden/presentation/widgets/shop_offer.dart';
import 'package:seed_app/features/garden/presentation/widgets/shop_seeds.dart';

import '../../helpers/test_helpers.dart';
import 'garden_test_support.dart';

const _recycler = {'recycling': 10};
final _buySeed = _sale(75);

/// A button that sells for [points], with the long words or the short ones.
Finder _sale(int points) =>
    find.textContaining(RegExp('^(Buy (another )?for )?$points points\$'));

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
    GardenDay today,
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
    int onDevice = 0,
  }) => garden.pump(
    tester,
    route: appRoutes.gardenShop,
    still: true,
    points: points,
    onDevice: onDevice,
    actionCounts: actionCounts,
    repository: repository,
    bag: bag,
  );

  Finder tile(PlantKind kind) => find.byWidgetPredicate(
    (widget) => widget is SeedTile && widget.kind == kind,
  );

  Future<void> openSeed(
    WidgetTester tester, [
    PlantKind kind = PlantKind.sunflower,
  ]) async {
    await tester.ensureVisible(tile(kind));
    await tester.tap(tile(kind));
    await settle(tester);
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find
          .descendant(
            of: find.byType(GardenShopScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(finder);
    await settle(tester);
  }

  Finder inCard(String title, Finder finder) => find.descendant(
    of: find.ancestor(of: find.text(title), matching: find.byType(Card)).first,
    matching: finder,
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

  testWidgets('points that the server does not have yet are named', (
    tester,
  ) async {
    await openShop(tester, onDevice: 230);
    expect(find.text('200 points to spend'), findsOneWidget);
    expect(
      find.text('30 points from your latest actions are on their way.'),
      findsOneWidget,
    );
    await closeGarden(tester);
  });

  testWidgets('a first visit says that the level stays', (tester) async {
    await openShop(tester);
    expect(find.textContaining('never lowers your level'), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('a tile shows the seed and the price only', (tester) async {
    await openShop(
      tester,
      actionCounts: const {'recycling': 6, 'transport': 10},
      bag: const {
        'welcomed': true,
        'seeds': {'sunflower': 2, 'lavender': 1},
      },
    );
    for (final kind in PlantKind.values) {
      final texts = tester.widgetList<Text>(
        find.descendant(of: tile(kind), matching: find.byType(Text)),
      );
      expect(
        [for (final text in texts) text.data],
        [if (kind != PlantKind.lavender) '75'],
        reason: kind.name,
      );
      expect(
        find.descendant(of: tile(kind), matching: find.byType(Icon)),
        kind == PlantKind.lavender ? findsNothing : findsOneWidget,
      );
    }
    await closeGarden(tester);
  });

  testWidgets('a screen reader hears the state of a tile', (tester) async {
    final semantics = tester.ensureSemantics();
    await openShop(
      tester,
      actionCounts: const {'recycling': 6, 'transport': 10},
      bag: const {
        'welcomed': true,
        'seeds': {'sunflower': 2, 'lavender': 1},
      },
    );
    for (final (kind, words) in const [
      (PlantKind.sunflower, ['Sunflower seed', '2 in your bag', '75 points']),
      (PlantKind.dandelion, ['Dandelion seed', '75 points']),
      (PlantKind.pinwheel, ['Locked', '6 of 10', '75 points']),
      (PlantKind.lavender, ['Birthday gift', '1 in your bag']),
    ]) {
      await tester.ensureVisible(tile(kind));
      await tester.pump();
      final node = tester.getSemantics(tile(kind));
      expect(
        node,
        isSemantics(isButton: true, hasTapAction: true),
        reason: kind.name,
      );
      for (final word in words) {
        expect(node.label, contains(word));
      }
      expect(node.label.contains('Locked'), kind == PlantKind.pinwheel);
      expect(node.label.contains('points'), kind != PlantKind.lavender);
    }
    semantics.dispose();
    await closeGarden(tester);
  });

  for (final (width, scale, columns) in const [
    (390.0, 1.0, 3),
    (390.0, 2.0, 2),
    (320.0, 2.0, 2),
  ]) {
    testWidgets('$columns tiles in a row at $width, text x$scale', (
      tester,
    ) async {
      await garden.pump(
        tester,
        route: appRoutes.gardenShop,
        size: Size(width, 844),
        textScale: scale,
        still: true,
      );
      final tops = [
        for (final element in find.byType(SeedTile).evaluate())
          tester.getTopLeft(find.byWidget(element.widget)).dy,
      ];
      expect(tops.where((top) => top == tops.first), hasLength(columns));
      await closeGarden(tester);
    });
  }

  testWidgets('a seed shows each stage up to the full-grown plant', (
    tester,
  ) async {
    await openShop(tester);
    await openSeed(tester);
    expect(find.text('Sunflower'), findsOneWidget);
    final stages = [
      for (final name in [
        'Seed',
        'Sprout',
        'Young plant',
        'Almost grown',
        'Fully grown',
      ])
        find.text(name),
    ];
    for (final stage in stages) {
      expect(stage, findsOneWidget);
    }
    expect(
      find.text(
        'Fully grown after ${plantStageWaterings.last} waterings, '
        'one a day.',
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) => widget is CustomPaint && widget.painter is PlantPortrait,
      ),
      findsNWidgets(plantStageCount),
    );
    expect(
      [
        for (final paint in tester.widgetList<CustomPaint>(
          find.byType(CustomPaint),
        ))
          if (paint.painter case SeedPortrait(:final marked)) marked,
      ],
      [true, false],
      reason: 'the large seed has the symbol, the one in the strip has none',
    );
    await closeGarden(tester);
  });

  for (final (kind, helped) in const [
    (PlantKind.pinwheel, true),
    (PlantKind.sunflower, false),
  ]) {
    testWidgets('a magic drop for a ${kind.name}: $helped', (tester) async {
      await openShop(tester);
      await openSeed(tester, kind);
      expect(
        find.text(
          'If your first action of the day is in Recycling, it can '
          'bring one growing plant of this kind a magic drop: '
          'one extra watering.',
        ),
        helped ? findsOneWidget : findsNothing,
      );
      expect(
        find.textContaining('magic drop'),
        helped ? findsOneWidget : findsNothing,
      );
      await closeGarden(tester);
    });
  }

  testWidgets('a locked seed shows its progress and leads to its actions', (
    tester,
  ) async {
    await openShop(tester, actionCounts: const {'recycling': 6});
    await openSeed(tester, PlantKind.pinwheel);
    expect(find.byIcon(Icons.lock), findsOneWidget);
    expect(find.text('6/10'), findsOneWidget);
    expect(find.text('6 of 10 recycling actions'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      0.6,
    );
    expect(
      find.text('Any action in the Recycling category counts.'),
      findsOneWidget,
    );
    expect(_buySeed, findsNothing);
    await tester.ensureVisible(find.text('Log Action'));
    await tester.tap(find.text('Log Action'));
    await settle(tester);
    expect(find.text('the action log: recycling'), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('ten actions open a seed', (tester) async {
    await openShop(tester, actionCounts: _recycler);
    await openSeed(tester, PlantKind.pinwheel);
    final button = _buySeed;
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
    await openSeed(tester);
    await tester.tap(_buySeed);
    await settle(tester);
    expect(
      find.text('This costs 75 points. You will have 125 points left.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(await garden.spent(), 0);

    await buy(tester, _buySeed);
    expect(find.text(_bought), findsOneWidget);
    await tester.tap(find.text('Stay in the shop'));
    await settle(tester);
    expect(find.text('Plant (1 in your bag)'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Plant sunflower. 1 in your bag.'),
      findsOneWidget,
    );
    expect(_sale(75), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text('125 points to spend'), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('too few points say how many are missing', (tester) async {
    await openShop(tester, points: 74);
    await openSeed(tester);
    expect(enabled(tester, _buySeed), isFalse);
    expect(find.text('1 more point needed'), findsOneWidget);
    await closeGarden(tester);
  });

  for (final kind in [PlantKind.sunflower, PlantKind.pinwheel]) {
    testWidgets('two taps on Log Action for a ${kind.name} open one page', (
      tester,
    ) async {
      await openShop(tester, points: 74);
      await openSeed(tester, kind);
      final log = find.text('Log Action');
      await tester.ensureVisible(log);
      await tester.tap(log);
      await tester.tap(log, warnIfMissed: false);
      await settle(tester);
      expect(
        find.textContaining('the action log', skipOffstage: false),
        findsOneWidget,
      );
      await closeGarden(tester);
    });
  }

  testWidgets('a double tap buys once', (tester) async {
    await openShop(tester);
    await openSeed(tester);
    final button = _buySeed;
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
    await openSeed(tester);
    await buy(tester, _buySeed);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(enabled(tester, _buySeed), isFalse);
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
    await openSeed(tester);
    await buy(tester, _buySeed);
    await settle(tester, 100);
    return repository;
  }

  testWidgets('a late purchase stays locked, then tells its success', (
    tester,
  ) async {
    final repository = await buyLate(tester);
    expect(find.textContaining('takes longer than usual'), findsOneWidget);
    final news = tester.widget<SnackBar>(find.byType(SnackBar));
    final theme = Theme.of(tester.element(find.byType(SnackBar)));
    expect(news.backgroundColor, theme.colorScheme.primary);
    expect(find.text('Waiting for a connection'), findsOneWidget);
    expect(enabled(tester, _buySeed), isFalse);

    repository.answer.complete();
    await settle(tester);
    expect(findMessage(_bought), findsOneWidget);
    expect(find.text('Waiting for a connection'), findsNothing);
    expect(enabled(tester, _sale(75)), isTrue);
    expect(await garden.spent(), 75);
    await closeGarden(tester);
  });

  testWidgets('a late purchase says why every other button waits', (
    tester,
  ) async {
    await garden.haveBed('home_1_1', 'sunflower');
    await openShop(tester, repository: _SlowRepository(garden.firestore));
    await scrollTo(tester, _sale(15));
    await buy(tester, _sale(15));
    await settle(tester, 100);
    expect(find.text('Waiting for a connection'), findsAtLeast(2));
    await closeGarden(tester);
  });

  testWidgets('a late purchase that fails says so and unlocks', (tester) async {
    final repository = await buyLate(tester);
    repository.answer.completeError(Exception('refused'));
    await settle(tester);
    expect(find.textContaining('Something went wrong'), findsOneWidget);
    expect(enabled(tester, _buySeed), isTrue);
    await closeGarden(tester);
  });

  testWidgets('leaving during the purchase of rain keeps the rain', (
    tester,
  ) async {
    await garden.haveBed('home_1_1', 'sunflower');
    final repository = _SlowRepository(garden.firestore);
    await garden.pump(tester, repository: repository, points: 200);
    tapHut(tester);
    await settle(tester);
    await scrollTo(tester, _sale(15));
    await buy(tester, _sale(15));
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
    tapHut(tester);
    await settle(tester);
    await openSeed(tester);
    await buy(tester, _buySeed);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    repository.answer.complete();
    await settle(tester);
    expect(findMessage(_bought), findsOneWidget);
    expect(find.text('Plant it now'), findsNothing);
    await closeGarden(tester);
  });

  testWidgets('a price that changes after the question buys nothing', (
    tester,
  ) async {
    await openShop(tester, points: 2000);
    final column = _sale(120).first;
    await scrollTo(tester, column);
    await tester.tap(column);
    await settle(tester);
    await garden.haveGarden({
      'biomes': {
        'home': {'cols': 4, 'rows': 4},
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
      'home': {'cols': 3, 'rows': rows},
    },
    'beds': {
      for (var col = 0; col < 3; col++)
        for (var row = 0; row < 3; row++)
          'home_${col}_$row': {
            'kind': 'sunflower',
            'waterings': 1,
            'lastWatered': '2026-01-02',
          },
    },
  };

  testWidgets('a full garden warns before a seed and offers more ground', (
    tester,
  ) async {
    await openShop(tester, bag: fullMeadow(3));
    expect(find.textContaining('planted'), findsOneWidget);
    await openSeed(tester);
    await tester.tap(_buySeed);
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
    await openSeed(tester);
    await buy(tester, _buySeed);
    expect(find.text('Plant it now'), findsNothing);
    await tester.tap(find.text('Add flowerbeds'));
    await settle(tester, 12);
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
    await openSeed(tester);
    await buy(tester, _buySeed);
    expect(find.textContaining('so nothing was bought'), findsOneWidget);
    expect(enabled(tester, _buySeed), isTrue);
    await closeGarden(tester);
  });

  testWidgets('offline, nothing is sent', (tester) async {
    garden.offline = true;
    await openShop(tester);
    await openSeed(tester);
    await buy(tester, _buySeed);
    expect(
      find.text('The shop needs a connection. Nothing was bought.'),
      findsOneWidget,
    );
    expect(await garden.spent(), 0);
    await closeGarden(tester);
  });

  testWidgets('rain has no use while no plant is thirsty', (tester) async {
    await garden.haveBed('home_0_0', 'sunflower', lastWatered: '2026-01-02');
    await garden.haveBed('left_0_0', 'sunflower', lastWatered: '2025-12-28');
    await openShop(tester);
    expect(_sale(15), findsNothing);
    expect(find.text('No plant is thirsty right now.'), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('rain waters every plant and returns to the garden', (
    tester,
  ) async {
    await garden.haveBed('home_0_0', 'sunflower');
    await garden.haveBed('home_1_1', 'strawberry');
    await garden.pump(tester, points: 200, bag: const {'welcomed': true});
    tapHut(tester);
    await settle(tester);
    await scrollTo(tester, _sale(15));
    await buy(tester, _sale(15));
    await settle(tester);

    expect(find.byType(GardenShopScreen), findsNothing);
    final scene = tester.widget<GardenScene>(find.byType(GardenScene));
    expect(scene.animator.raining, isNotNull);
    expect(await garden.spent(), 15);
    for (final bed in (await garden.beds()).values) {
      expect(bed['waterings'], 2);
      expect(bed['lastWatered'], '2026-01-02');
    }
    await closeGarden(tester);
  });

  testWidgets('with reduced motion, words tell of the rain', (tester) async {
    await garden.haveBed('home_1_1', 'sunflower');
    await garden.pump(
      tester,
      still: true,
      points: 200,
      bag: const {'welcomed': true},
    );
    tapHut(tester);
    await settle(tester);
    await scrollTo(tester, _sale(15));
    await buy(tester, _sale(15));
    await settle(tester);
    expect(find.byType(GardenShopScreen), findsNothing);
    expect(find.textContaining('raining in your garden'), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('a new column and a new biome', (tester) async {
    await openShop(tester, points: 2000);
    final column = find.text('Meadow: add a column');
    await scrollTo(tester, column);
    await buy(tester, _sale(120).first);
    expect(find.text('Your garden has grown!'), findsOneWidget);
    await tester.tap(find.text('Stay in the shop'));
    await settle(tester);
    expect(find.text('12 flowerbeds now'), findsOneWidget);
    expect((await garden.storedMap('biomes'))['home'], {'cols': 4, 'rows': 3});

    await scrollTo(tester, find.text('Coast'));
    await buy(tester, inCard('Coast', _sale(600)));
    await tester.tap(find.text('See the garden'));
    await settle(tester, 10);
    expect((await garden.storedMap('biomes'))['left'], {'cols': 2, 'rows': 2});
    expect(await garden.spent(), 720);
    expect(find.byType(GardenShopScreen), findsNothing);
    await closeGarden(tester);
  });

  testWidgets('a biome of the largest size offers no more ground', (
    tester,
  ) async {
    await garden.haveGarden({
      'biomes': {
        'home': {'cols': 5, 'rows': 5},
      },
    });
    await openShop(tester, points: 5000);
    await scrollTo(tester, find.text('25 flowerbeds now'));
    expect(find.text('Meadow: add a column'), findsNothing);
    expect(find.text('Meadow: add a row'), findsNothing);
    expect(find.textContaining('as large as it gets'), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('a size card paints again for another theme', (tester) async {
    Future<CustomPainter> painterIn(Brightness brightness) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Theme(
              data: ThemeData(
                colorScheme: const ColorScheme.light().copyWith(
                  brightness: brightness,
                ),
              ),
              child: ShopSizeCard(
                place: GardenPlace.left,
                size: newBiomeSize,
                account: const GardenAccount(),
                onBuy: (_) {},
              ),
            ),
          ),
        ),
      );
      return tester
          .widgetList<CustomPaint>(
            find.descendant(
              of: find.byType(ShopSizeCard),
              matching: find.byType(CustomPaint),
            ),
          )
          .firstWhere((paint) => paint.size.width == shopArtSize)
          .painter!;
    }

    final day = await painterIn(Brightness.light);
    expect(day.shouldRepaint(await painterIn(Brightness.light)), isFalse);
    expect(day.shouldRepaint(await painterIn(Brightness.dark)), isTrue);
  });

  testWidgets('the golden lavender is a gift, never for sale', (tester) async {
    await openShop(tester, points: 5000);
    await openSeed(tester, PlantKind.lavender);
    expect(_buySeed, findsNothing);
    expect(find.text('Birthday gift'), findsOneWidget);
    expect(find.text("A gift on your mascot's birthday"), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
    await closeGarden(tester);
  });

  testWidgets('a seed in the bag goes into the ground from its screen', (
    tester,
  ) async {
    await garden.pump(
      tester,
      still: true,
      bag: const {
        'welcomed': true,
        'seeds': {'lavender': 1},
      },
    );
    tapHut(tester);
    await settle(tester);
    await openSeed(tester, PlantKind.lavender);
    await tester.tap(find.text('Plant (1 in your bag)'));
    await settle(tester, 10);
    await tester.tap(mapBed('Meadow, row 2, column 2, empty'));
    await settle(tester);
    expect((await garden.beds())['home_1_1']?['kind'], 'lavender');
    await closeGarden(tester);
  });

  for (final (title, route) in [
    ('the page of a seed', appRoutes.gardenSeed(PlantKind.lavender)),
    ('the shop', appRoutes.gardenShop),
  ]) {
    testWidgets('a deep link to $title still leads to a flowerbed', (
      tester,
    ) async {
      await garden.pump(
        tester,
        route: route,
        still: true,
        bag: const {
          'welcomed': true,
          'seeds': {'lavender': 1},
        },
      );
      if (route == appRoutes.gardenShop) {
        await openSeed(tester, PlantKind.lavender);
      }
      await tester.tap(find.text('Plant (1 in your bag)'));
      await settle(tester, 10);
      await tester.tap(mapBed('Meadow, row 2, column 2, empty'));
      await settle(tester);
      expect((await garden.beds())['home_1_1']?['kind'], 'lavender');
      await tester.tap(find.byType(BackButton));
      await settle(tester);
      expect(find.byType(ExploreScreen), findsOneWidget);
      await closeGarden(tester);
    });
  }

  testWidgets('the same seed goes from its page into the ground twice', (
    tester,
  ) async {
    await garden.pump(
      tester,
      still: true,
      bag: const {
        'welcomed': true,
        'seeds': {'lavender': 2},
      },
    );
    for (final (count, column) in const [(2, 1), (1, 2)]) {
      tapHut(tester);
      await settle(tester);
      await openSeed(tester, PlantKind.lavender);
      await tester.tap(find.text('Plant ($count in your bag)'));
      await settle(tester, 10);
      await tester.tap(mapBed('Meadow, row 2, column $column, empty'));
      await settle(tester);
    }
    expect((await garden.beds()).keys, ['home_0_1', 'home_1_1']);
    await closeGarden(tester);
  });

  testWidgets('two taps at once open one page', (tester) async {
    await garden.pump(
      tester,
      still: true,
      bag: const {
        'welcomed': true,
        'seeds': {'sunflower': 1},
      },
    );
    tapHut(tester);
    await settle(tester);
    await tester.tap(tile(PlantKind.sunflower));
    await tester.tap(tile(PlantKind.dandelion));
    await settle(tester);
    expect(find.byType(GardenSeedScreen, skipOffstage: false), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await openSeed(tester);
    await tester.tap(find.text('Plant (1 in your bag)'));
    await settle(tester, 10);
    expect(tester.takeException(), isNull);
    expect(mapBed('Meadow, row 2, column 2, empty'), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('the shop can go while the page of a seed is open', (
    tester,
  ) async {
    await garden.pump(tester, still: true);
    tapHut(tester);
    await settle(tester);
    await openSeed(tester);
    GoRouter.of(
      tester.element(find.byType(GardenSeedScreen)),
    ).go(appRoutes.garden);
    await settle(tester);
    expect(find.byType(GardenShopScreen, skipOffstage: false), findsNothing);
    tapHut(tester);
    await settle(tester);
    await openSeed(tester);
    expect(find.byType(GardenSeedScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await closeGarden(tester);
  });

  for (final (title, route) in [
    ('the shop', appRoutes.gardenShop),
    ('the page of a seed', appRoutes.gardenSeed(PlantKind.sunflower)),
  ]) {
    testWidgets('$title loads again after an error of the user document', (
      tester,
    ) async {
      var broken = true;
      var loads = 0;
      await garden.pump(
        tester,
        route: route,
        still: true,
        userData: () {
          loads++;
          return broken
              ? Stream.error(StateError('no access'))
              : Stream.value(const {'points': 200});
        },
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      broken = false;
      final before = loads;
      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(loads, before + 1);
      await settle(tester);
      expect(find.text('Retry'), findsNothing);
      expect(
        route == appRoutes.gardenShop
            ? find.text('200 points to spend')
            : _buySeed,
        findsOneWidget,
      );
      await closeGarden(tester);
    });
  }

  testWidgets('a biome out of reach shows how far the balance goes', (
    tester,
  ) async {
    await openShop(tester, points: 150);
    await scrollTo(tester, find.text('Coast'));
    final bar = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator).first,
    );
    expect(bar.value, 0.25);
    expect(
      inCard('Coast', find.text('450 more points needed')),
      findsOneWidget,
    );
    expect(
      inCard(
        'Coast',
        find.text('A new place with its own ground and 4 flowerbeds to start.'),
      ),
      findsOneWidget,
    );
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
    tapHut(tester);
    await settle(tester);
    await openSeed(tester);
    await buy(tester, _buySeed);
    await tester.tap(find.text('Plant it now'));
    await settle(tester, 10);
    await tester.tap(mapBed('Meadow, row 2, column 2, empty'));
    await settle(tester);
    expect((await garden.beds())['home_1_1']?['kind'], 'sunflower');
    expect((await garden.bag())['sunflower'] ?? 0, 0);
    await closeGarden(tester);
  });

  for (final language in const ['en', 'ja', 'es']) {
    for (final kind in const [
      PlantKind.sunflower,
      PlantKind.pinwheel,
      PlantKind.lavender,
    ]) {
      testWidgets('${kind.name} fits $language at 320, text x2', (
        tester,
      ) async {
        await garden.pump(
          tester,
          route: appRoutes.gardenSeed(kind),
          size: const Size(320, 568),
          locale: Locale(language),
          textScale: 2,
          still: true,
          points: 100,
          actionCounts: const {'recycling': 6},
          birth: DateTime(2025, 3, 14),
        );
        expect(tester.takeException(), isNull);
        await closeGarden(tester);
      });
    }
  }

  for (final (language, width) in [
    for (final language in const ['en', 'ja', 'es'])
      for (final width in const [320.0, 390.0]) (language, width),
  ]) {
    testWidgets('fits $language at $width, text x2', (tester) async {
      await garden.haveBed('home_0_0', 'sunflower');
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
