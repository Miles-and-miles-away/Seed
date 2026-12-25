import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/garden/data/garden_repository.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';
import 'package:seed_app/features/garden/garden.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ground_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_hut.dart';
import 'package:seed_app/features/garden/presentation/garden_camera.dart';
import 'package:seed_app/features/garden/presentation/widgets/birthday_gift.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_scene.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';

import 'garden_test_support.dart';

final _large = {
  'biomes': {
    for (final biome in ['meadow', 'coast', 'forest'])
      biome: {'cols': 5, 'rows': 5},
  },
};
const _garden = [WalkthroughItem.garden];
const _smallPhone = Size(320, 568);
final _full = {
  'beds': {
    for (var row = 0; row < 3; row++)
      for (var col = 0; col < 3; col++)
        'meadow_${col}_$row': {
          'kind': 'lavender',
          'waterings': 5,
          'lastWatered': '2026-01-02',
        },
  },
};

/// Shows a write at once, then takes it back, like a refusal of the rules.
class _Refusing extends GardenRepository {
  _Refusing(this.garden) : super(garden.firestore);

  final GardenHarness garden;
  int claims = 0;

  @override
  Future<void> claimWelcomeSeed(String uid) async {
    claims++;
    await super.claimWelcomeSeed(uid);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    await garden.garden.set({'welcomed': false});
    throw StateError('refused');
  }

  @override
  Future<void> water(String uid, Garden watered, {required String lastDay}) =>
      Future.error(StateError('refused'));
}

void main() {
  late GardenHarness garden;

  setUp(() => garden = GardenHarness());

  group('a plant that only a newer app knows', () {
    const newer = {'kind': 'moonflower', 'waterings': 4, 'petals': 7};
    const bed = (x: 3, y: 3);
    const about = 'Update the app to see this plant';
    const onMap = 'Meadow, row 2, column 2, Mystery plant, $about';

    Future<void> haveNewer() => garden.haveGarden({
      'beds': {'meadow_1_1': newer},
    });

    testWidgets('says so, and offers no water and no move', (tester) async {
      final semantics = tester.ensureSemantics();
      await haveNewer();
      await garden.pump(tester);
      expect(
        find.bySemanticsLabel(RegExp('Mystery plant, $about')),
        findsOneWidget,
      );
      await tapBed(tester, bed);
      expect(find.text('Mystery plant'), findsOneWidget);
      expect(find.text(about), findsOneWidget);
      expect(find.text('Water'), findsNothing);
      expect(find.text('Move'), findsNothing);
      expect(find.text('Golden lavender'), findsNothing);
      expect((await garden.beds())['meadow_1_1'], newer);
      await closeGarden(tester);
      semantics.dispose();
    });

    testWidgets('keeps its bed from a seed', (tester) async {
      await haveNewer();
      await garden.pump(tester);
      await tester.tap(find.text('Golden lavender'));
      await settle(tester);
      expect(mapBed('Meadow, row 2, column 2, empty'), findsNothing);
      await tester.tap(mapBed(onMap), warnIfMissed: false);
      await settle(tester);
      expect(await garden.beds(), {'meadow_1_1': newer});
      expect(await garden.bag(), threeSeeds);
      await closeGarden(tester);
    });

    testWidgets('keeps its bed from a move', (tester) async {
      await haveNewer();
      await garden.haveBed('meadow_2_0', 'gourd', lastWatered: '2026-01-02');
      final before = await garden.beds();
      await garden.pump(tester);
      await tapBed(tester, (x: 5, y: 1));
      await tester.tap(find.text('Move'));
      await settle(tester);
      await tester.tap(mapBed(onMap), warnIfMissed: false);
      await settle(tester);
      expect(await garden.beds(), before);
      await closeGarden(tester);
    });

    testWidgets('stays when it takes the bed during a move', (tester) async {
      await garden.haveBed('meadow_1_1', 'gourd', lastWatered: '2026-01-02');
      await garden.pump(tester);
      await tapBed(tester, bed);
      await tester.tap(find.text('Move'));
      await settle(tester);
      await garden.garden.update({'beds.meadow_1_1': newer});
      final stored = await garden.beds();
      await settle(tester);
      await tester.tap(mapBed('Meadow, row 1, column 1, empty'));
      await settle(tester);
      expect(await garden.beds(), stored);
      await closeGarden(tester);
    });

    testWidgets('leaves no free bed in a full garden', (tester) async {
      await garden.haveGarden(_full);
      await garden.garden.update({'beds.meadow_1_1': newer});
      await garden.pump(tester);
      expect(
        find.text('Every flowerbed is planted. The shop has room for more.'),
        findsOneWidget,
      );
      await closeGarden(tester);
    });
  });

  GardenCamera cameraOf(WidgetTester tester) =>
      tester.widget<GardenScene>(find.byType(GardenScene)).camera;

  group('the camera', () {
    testWidgets('a drag shows the follow button, which brings it back', (
      tester,
    ) async {
      await garden.haveGarden(_large);
      await garden.pump(tester);
      expect(find.byTooltip('Follow your mascot'), findsNothing);
      await tester.drag(find.byType(GardenScene), const Offset(-120, -60));
      await settle(tester);
      expect(cameraOf(tester).following.value, isFalse);
      await tester.tap(find.byTooltip('Follow your mascot'));
      await settle(tester);
      expect(cameraOf(tester).following.value, isTrue);
      expect(find.byTooltip('Follow your mascot'), findsNothing);
      await closeGarden(tester);
    });

    testWidgets('ten idle seconds bring it back', (tester) async {
      await garden.haveGarden(_large);
      await garden.pump(tester);
      await tester.drag(find.byType(GardenScene), const Offset(-120, -60));
      await settle(tester, 90);
      expect(cameraOf(tester).following.value, isFalse);
      await settle(tester, 20);
      expect(cameraOf(tester).following.value, isTrue);
      await closeGarden(tester);
    });

    testWidgets('a visit to another screen brings it back', (tester) async {
      await garden.haveGarden(_large);
      await garden.pump(tester);
      await tester.drag(find.byType(GardenScene), const Offset(-120, -60));
      await settle(tester);
      await tester.tap(find.text('Shop'));
      await settle(tester, 10);
      await tester.pageBack();
      await settle(tester, 10);
      expect(cameraOf(tester).following.value, isTrue);
      await closeGarden(tester);
    });

    testWidgets('it moves without a new picture of the ground', (tester) async {
      await garden.haveGarden(_large);
      await garden.pump(tester);
      final ground = tester.renderObject<RenderRepaintBoundary>(
        find
            .ancestor(
              of: find.byWidgetPredicate(
                (widget) =>
                    widget is CustomPaint &&
                    widget.painter is GardenGroundPainter,
              ),
              matching: find.byType(RepaintBoundary),
            )
            .first,
      );
      Object? picture() =>
          (ground.debugLayer!.firstChild! as PictureLayer).picture;
      final before = picture();
      expect(before, isNotNull);

      final from = cameraOf(tester).value;
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(GardenScene)),
      );
      for (var i = 0; i < 20; i++) {
        await gesture.moveBy(const Offset(-8, -5));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      expect(cameraOf(tester).value, isNot(from));
      cameraOf(tester).follow();
      await settle(tester, 30);
      expect(identical(picture(), before), isTrue);
      await closeGarden(tester);
    });

    testWidgets('a bed on the map takes it there', (tester) async {
      await garden.haveGarden(_large);
      await garden.pump(tester, still: true);
      await tester.tap(find.byTooltip('Garden map'));
      await settle(tester);
      final bed = mapBed('Meadow, row 1, column 4, empty');
      await tester.ensureVisible(bed);
      await tester.tap(bed);
      await settle(tester);
      final centre = onScreen(tester, (view) => view.bedCentre((x: 7, y: 1)));
      expect(tester.getRect(find.byType(GardenScene)).contains(centre), isTrue);
      expect(find.byTooltip('Follow your mascot'), findsOneWidget);
      expect(await garden.beds(), isEmpty);
      await closeGarden(tester);
    });
  });

  group('the way to the shop', () {
    testWidgets('a tap on the hut', (tester) async {
      await garden.pump(tester, still: true);
      await tester.tapAt(onScreen(tester, (view) => shopHutRect(view).center));
      await settle(tester);
      expect(find.byType(GardenShopScreen), findsOneWidget);
      await closeGarden(tester);
    });

    testWidgets('an empty bag, once there are points', (tester) async {
      await garden.pump(
        tester,
        still: true,
        points: 100,
        bag: const {'welcomed': true},
      );
      await tester.tap(find.text('Visit the shop'));
      await settle(tester);
      expect(find.byType(GardenShopScreen), findsOneWidget);
      await closeGarden(tester);
    });
  });

  group('the walkthrough', () {
    Future<void> next(WidgetTester tester) async {
      await tester.tap(find.text('Next'));
      await settle(tester);
    }

    Future<bool?> welcomed() async =>
        (await garden.garden.get()).data()?['welcomed'] as bool?;

    testWidgets('hands over one sunflower seed', (tester) async {
      await garden.pump(tester, bag: const {}, toFind: _garden);
      expect(find.textContaining('This is our garden'), findsOneWidget);
      expect(await welcomed(), isNull);
      await next(tester);
      expect(find.textContaining('a sunflower seed'), findsOneWidget);
      expect(await welcomed(), isTrue);
      expect(await garden.bag(), {'sunflower': 1});
      await next(tester);
      expect(find.textContaining("I'll plant it for you"), findsOneWidget);
      await next(tester);
      expect(find.textContaining('water drop'), findsWidgets);
      await next(tester);
      expect(find.textContaining('your level never goes down'), findsOneWidget);
      expect(await garden.bag(), {'sunflower': 1});
      await closeGarden(tester);
    });

    testWidgets('a user who skips still gets the seed', (tester) async {
      await garden.pump(tester, bag: const {}, toFind: _garden);
      await tester.tap(find.text('Skip'));
      await settle(tester, 10);
      expect(await garden.bag(), {'sunflower': 1});
      await closeGarden(tester);
    });

    testWidgets('who already has a garden gets no second seed', (tester) async {
      await garden.pump(tester, bag: const {'welcomed': true}, toFind: _garden);
      expect(find.textContaining('This is our garden'), findsOneWidget);
      await next(tester);
      expect(find.textContaining('water drop'), findsWidgets);
      expect(find.textContaining('a sunflower seed'), findsNothing);
      expect(await garden.bag(), isEmpty);
      await closeGarden(tester);
    });

    testWidgets('it closes the list of a new user', (tester) async {
      await garden.pump(tester, bag: const {}, toFind: _garden);
      for (var page = 0; page < 5; page++) {
        await next(tester);
      }
      expect(find.textContaining("That's everything"), findsOneWidget);
      await closeGarden(tester);
    });

    testWidgets('who finished the old list sees the garden steps only', (
      tester,
    ) async {
      await garden.pump(
        tester,
        bag: const {},
        toFind: _garden,
        discovered: const ['bio_10'],
      );
      for (var page = 0; page < 4; page++) {
        await next(tester);
      }
      expect(find.text('Next'), findsNothing);
      expect(find.text('Skip'), findsNothing);
      await tester.tap(find.text('Got it'));
      await settle(tester, 10);
      expect(find.textContaining("That's everything"), findsNothing);
      final settings = (await garden.user.get()).data()?['settings'] as Map?;
      expect(settings?['walkthroughFound'], contains('garden'));
      await closeGarden(tester);
    });

    testWidgets('it stays away once found', (tester) async {
      await garden.pump(tester);
      expect(find.text('Skip'), findsNothing);
      await closeGarden(tester);
    });
  });

  group('the birthday present', () {
    testWidgets('opens into one golden lavender seed', (tester) async {
      await garden.pump(
        tester,
        still: true,
        bag: const {'welcomed': true},
        birth: DateTime(2025, 1, 2),
      );
      await tester.tap(find.byType(BirthdayGift));
      await settle(tester);
      expect(
        find.textContaining('You found a golden lavender seed'),
        findsOneWidget,
      );
      await tester.tap(find.text('Keep it for later'));
      await settle(tester);
      expect(find.byType(BirthdayGift), findsNothing);
      expect(await garden.bag(), {'lavender': 1});
      await closeGarden(tester);
    });

    testWidgets('holds every missed birthday', (tester) async {
      await garden.pump(
        tester,
        still: true,
        bag: const {'welcomed': true},
        birth: DateTime(2023, 6),
      );
      await tester.tap(find.byType(BirthdayGift));
      await settle(tester);
      expect(await garden.bag(), {'lavender': 2});
      await closeGarden(tester);
    });

    testWidgets('waits for the day', (tester) async {
      await garden.pump(tester, still: true, birth: DateTime(2025, 1, 3));
      expect(find.byType(BirthdayGift), findsNothing);
      await closeGarden(tester);
    });
  });

  group('a refused write', () {
    testWidgets('of the first seed is not sent again', (tester) async {
      final repository = _Refusing(garden);
      await garden.haveGarden({'welcomed': false});
      await garden.pump(
        tester,
        still: true,
        bag: const {},
        repository: repository,
      );
      await settle(tester, 100);
      expect(repository.claims, 1);
      await closeGarden(tester);
    });

    testWidgets('of a watering is reported after the garden closed', (
      tester,
    ) async {
      await garden.haveBed('meadow_1_1', 'sunflower', waterings: 1);
      await garden.pump(
        tester,
        still: true,
        route: '/explore',
        repository: _Refusing(garden),
      );
      final entry = find.text('Garden').first;
      await tester.ensureVisible(entry);
      await tester.tap(entry);
      await settle(tester, 10);
      await tapBed(tester, (x: 3, y: 3));
      await tester.pageBack();
      await settle(tester, 10);
      expect(find.byType(GardenScreen), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
      await closeGarden(tester);
    });
  });

  group('what changed meanwhile', () {
    const gone =
        'That seed or flowerbed is no longer available. '
        'Please choose again.';

    testWidgets('a seed that is gone is not planted', (tester) async {
      await garden.pump(tester, still: true);
      await tester.tap(find.text('Sunflower'));
      await settle(tester);
      await garden.haveGarden({
        'seeds': {'sunflower': 0},
      });
      await settle(tester);
      await tester.tap(mapBed('Meadow, row 2, column 2, empty'));
      await settle(tester);
      expect(find.text(gone), findsOneWidget);
      expect(await garden.beds(), isEmpty);
      await closeGarden(tester);
    });

    testWidgets('a bed that is taken keeps its plant', (tester) async {
      await garden.pump(tester, still: true);
      await tester.tap(find.text('Sunflower'));
      await settle(tester);
      await garden.haveBed('meadow_1_1', 'lavender');
      await settle(tester);
      await tester.tap(mapBed('Meadow, row 2, column 2, empty'));
      await settle(tester);
      expect(find.text(gone), findsOneWidget);
      expect((await garden.beds())['meadow_1_1']!['kind'], 'lavender');
      expect((await garden.bag())['sunflower'], 1);
      await closeGarden(tester);
    });

    testWidgets('a move does not replace a plant', (tester) async {
      const watered = '2026-01-02';
      await garden.haveBed('meadow_1_1', 'strawberry', lastWatered: watered);
      await garden.pump(tester, still: true);
      await tapBed(tester, (x: 3, y: 3));
      await tester.tap(find.text('Move'));
      await settle(tester);
      await garden.haveBed('meadow_2_0', 'lavender', lastWatered: watered);
      await settle(tester);
      await tester.tap(mapBed('Meadow, row 1, column 3, empty'));
      await settle(tester);
      final beds = await garden.beds();
      expect(beds['meadow_1_1']!['kind'], 'strawberry');
      expect(beds['meadow_2_0']!['kind'], 'lavender');
      await closeGarden(tester);
    });

    testWidgets('a present opens once', (tester) async {
      await garden.pump(
        tester,
        still: true,
        bag: const {'welcomed': true},
        birth: DateTime(2025, 1, 2),
      );
      final open = tester
          .widget<BirthdayGift>(find.byType(BirthdayGift))
          .onOpen;
      open();
      await settle(tester);
      await tester.tap(find.text('Keep it for later'));
      await settle(tester);
      open();
      await settle(tester);
      expect(find.text('Keep it for later'), findsNothing);
      expect(await garden.bag(), {'lavender': 1});
      await closeGarden(tester);
    });
  });

  group('the fingers', () {
    testWidgets('hold the camera until the last one lifts', (tester) async {
      await garden.haveGarden(_large);
      await garden.pump(tester);
      final centre = tester.getCenter(find.byType(GardenScene));
      final first = await tester.startGesture(centre);
      for (var i = 0; i < 5; i++) {
        await first.moveBy(const Offset(-20, -10));
        await tester.pump(const Duration(milliseconds: 16));
      }
      final second = await tester.startGesture(centre + const Offset(60, 60));
      await second.up();
      await settle(tester, 120);
      expect(cameraOf(tester).following.value, isFalse);
      await first.cancel();
      await settle(tester, 90);
      expect(cameraOf(tester).following.value, isFalse);
      await settle(tester, 20);
      expect(cameraOf(tester).following.value, isTrue);
      await closeGarden(tester);
    });

    testWidgets('on a trackpad start the idle time too', (tester) async {
      await garden.haveGarden(_large);
      await garden.pump(tester);
      await tester.trackpadFling(
        find.byType(GardenScene),
        const Offset(-120, -60),
        500,
      );
      expect(cameraOf(tester).following.value, isFalse);
      await settle(tester, 110);
      expect(cameraOf(tester).following.value, isTrue);
      await closeGarden(tester);
    });
  });

  testWidgets('the camera follows the mascot to a new seed', (tester) async {
    await garden.haveGarden(_large);
    await garden.pump(tester, still: true);
    cameraOf(tester).lookAt(const Offset(7, 1));
    await settle(tester);
    expect(cameraOf(tester).following.value, isFalse);
    await tapBed(tester, (x: 7, y: 1));
    await tester.tap(find.text('Sunflower'));
    await settle(tester);
    expect(cameraOf(tester).following.value, isTrue);
    await closeGarden(tester);
  });

  testWidgets('the hint shows the way to a thirsty plant', (tester) async {
    await garden.haveGarden(_large);
    await garden.haveBed('forest_4_4', 'sunflower', waterings: 5);
    await garden.pump(tester, still: true);
    expect(find.textContaining('Tap a plant with a water drop'), findsNothing);
    await tester.tap(find.text('1 thirsty plant this way'));
    await settle(tester);
    expect(
      find.textContaining('Tap a plant with a water drop'),
      findsOneWidget,
    );
    await closeGarden(tester);
  });

  testWidgets('a screen reader gets the whole of a large garden', (
    tester,
  ) async {
    await garden.haveGarden(_large);
    await garden.pump(tester, still: true, screenReader: true);
    final scene = tester.widget<GardenScene>(find.byType(GardenScene));
    expect(scene.camera.zoom, 1);
    await closeGarden(tester);
  });

  testWidgets('a full garden shows the way to the shop', (tester) async {
    await garden.haveGarden(_full);
    await garden.pump(tester, still: true);
    await tester.tap(find.text('Sunflower'));
    await settle(tester);
    await tester.tap(find.text('Visit the shop'));
    await settle(tester);
    expect(find.byType(GardenShopScreen), findsOneWidget);
    await closeGarden(tester);
  });

  testWidgets('a new biome comes into view after its purchase', (tester) async {
    await garden.haveGarden(_large);
    await garden.haveGarden({
      'biomes': {'forest': FieldValue.delete()},
    });
    await garden.pump(tester, still: true, points: 5000);
    await tester.tap(find.text('Shop'));
    await settle(tester);
    await garden.haveGarden({
      'biomes': {
        'forest': {'cols': 2, 'rows': 2},
      },
    });
    await settle(tester);
    tester
        .state<NavigatorState>(find.byType(Navigator).last)
        .pop(const BiomeItem(Biome.forest));
    await settle(tester);
    final last = GardenWorld(const {
      Biome.forest: (cols: 2, rows: 2),
    }).beds.last;
    final centre = onScreen(tester, (view) => view.bedCentre(last));
    expect(tester.getRect(find.byType(GardenScene)).contains(centre), isTrue);
    expect(cameraOf(tester).following.value, isFalse);
    await closeGarden(tester);
  });

  group('a small phone', () {
    testWidgets('keeps the garden still when a panel changes', (tester) async {
      await garden.haveBed('meadow_1_1', 'sunflower');
      await garden.pump(tester, still: true, size: _smallPhone);
      final before = tester.getRect(find.byType(GardenScene));
      await tapBed(tester, (x: 3, y: 3));
      expect(tester.getRect(find.byType(GardenScene)), before);
      await tapBed(tester, (x: 5, y: 5));
      expect(tester.getRect(find.byType(GardenScene)), before);
      await closeGarden(tester);
    });

    testWidgets('shows both answers to a present', (tester) async {
      for (final scale in const [1.0, 1.5, 2.0]) {
        garden = GardenHarness();
        await garden.pump(
          tester,
          still: true,
          size: _smallPhone,
          textScale: scale,
          bag: const {'welcomed': true},
          birth: DateTime(2025, 1, 2),
        );
        await tester.tap(find.byType(BirthdayGift));
        await settle(tester);
        for (final label in const ['Plant it now', 'Keep it for later']) {
          final button = tester.getRect(find.text(label));
          expect(button.bottom, lessThanOrEqualTo(_smallPhone.height));
        }
        await closeGarden(tester);
      }
    });

    testWidgets('shows every word of the walkthrough', (tester) async {
      await garden.pump(
        tester,
        still: true,
        size: _smallPhone,
        bag: const {},
        toFind: _garden,
      );
      while (find.text('Next').evaluate().isNotEmpty) {
        final scroll = tester.state<ScrollableState>(
          find
              .descendant(
                of: find.byType(WalkthroughOverlay),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(scroll.position.maxScrollExtent, 0);
        await tester.tap(find.text('Next'));
        await settle(tester);
      }
      await closeGarden(tester);
    });
  });
}
