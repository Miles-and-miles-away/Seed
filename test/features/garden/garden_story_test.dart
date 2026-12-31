import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/garden/data/garden_repository.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';
import 'package:seed_app/features/garden/domain/gardener.dart';
import 'package:seed_app/features/garden/garden.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_hut.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_life_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';
import 'package:seed_app/features/garden/presentation/garden_camera.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/features/garden/presentation/widgets/birthday_gift.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_panel.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_scene.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_display.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';

import 'garden_test_support.dart';

final _large = {
  'biomes': {
    for (final biome in ['home', 'left', 'right'])
      biome: {'cols': 5, 'rows': 5},
  },
};
const _garden = [WalkthroughItem.garden];
const _smallPhone = Size(320, 568);
final _full = {
  'beds': {
    for (var row = 0; row < 3; row++)
      for (var col = 0; col < 3; col++)
        'home_${col}_$row': {
          'kind': 'lavender',
          'waterings': 6,
          'lastWatered': '2026-01-02',
        },
  },
};

Matrix4 _toScreen(SemanticsNode node) {
  final own = node.transform ?? Matrix4.identity();
  final parent = node.parent;
  return parent == null ? own : _toScreen(parent).multiplied(own);
}

/// Shows a write at once, then takes it back, like a refusal of the rules.
class _Refusing extends GardenRepository {
  _Refusing(this.garden, {this.firstSeedError}) : super(garden.firestore);

  final GardenHarness garden;
  final Exception? firstSeedError;
  int claims = 0;

  @override
  Future<void> claimWelcomeSeed(String uid) async {
    claims++;
    await super.claimWelcomeSeed(uid);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    await garden.garden.set({'welcomed': false});
    throw firstSeedError ?? Exception('refused');
  }

  @override
  Future<void> water(String uid, Garden watered, {required String lastDay}) =>
      Future.error(StateError('refused'));
}

final _shopPill = find.widgetWithText(FilledButton, 'Shop');
final _seedArt = find.byWidgetPredicate(
  (widget) => widget is CustomPaint && widget.painter is SeedPortrait,
);

void main() {
  late GardenHarness garden;

  setUp(() => garden = GardenHarness());

  group('a plant that only a newer app knows', () {
    const newer = {'kind': 'moonflower', 'waterings': 4, 'petals': 7};
    const bed = (x: 3, y: 3);
    const about = 'Update the app to see this plant';
    const onMap = 'Meadow, row 2, column 2, Mystery plant, $about';

    Future<void> haveNewer() => garden.haveGarden({
      'beds': {'home_1_1': newer},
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
      expect((await garden.beds())['home_1_1'], newer);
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
      expect(await garden.beds(), {'home_1_1': newer});
      expect(await garden.bag(), threeSeeds);
      await closeGarden(tester);
    });

    testWidgets('keeps its bed from a move', (tester) async {
      await haveNewer();
      await garden.haveBed('home_2_0', 'gourd', lastWatered: '2026-01-02');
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
      await garden.haveBed('home_1_1', 'gourd', lastWatered: '2026-01-02');
      await garden.pump(tester);
      await tapBed(tester, bed);
      await tester.tap(find.text('Move'));
      await settle(tester);
      await garden.garden.update({'beds.home_1_1': newer});
      final stored = await garden.beds();
      await settle(tester);
      await tester.tap(mapBed('Meadow, row 1, column 1, empty'));
      await settle(tester);
      expect(await garden.beds(), stored);
      await closeGarden(tester);
    });

    testWidgets('leaves no free bed in a full garden', (tester) async {
      await garden.haveGarden(_full);
      await garden.garden.update({'beds.home_1_1': newer});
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

  testWidgets('plants get images for this screen, gone with the garden', (
    tester,
  ) async {
    await garden.haveGarden(_full);
    await garden.pump(tester);
    GardenLifePainter painter() => tester
        .widgetList<CustomPaint>(
          find.descendant(
            of: find.byType(GardenScene),
            matching: find.byType(CustomPaint),
          ),
        )
        .map((paint) => paint.painter)
        .whereType<GardenLifePainter>()
        .single;
    expect(painter().pixelRatio, tester.view.devicePixelRatio);
    tester.view.devicePixelRatio = 2;
    await tester.pump();
    expect(painter().pixelRatio, 2);
    final canvas = TestRecordingCanvas();
    painter().images!.draw(canvas, 'dot', Offset.zero & const Size(9, 9), 1, (
      canvas,
    ) {
      canvas.drawCircle(const Offset(4, 4), 4, Paint());
    });
    final image =
        canvas.invocations.single.invocation.positionalArguments.first
            as ui.Image;
    expect(image.debugDisposed, isFalse);
    await closeGarden(tester);
    expect(image.debugDisposed, isTrue);
  });

  testWidgets('a drag and a walk hardly need new images', (tester) async {
    await garden.haveGarden({..._large, ..._full});
    await garden.pump(tester);
    await settle(tester);
    const frame = Duration(milliseconds: 16);
    final drag = await tester.startGesture(
      tester.getCenter(find.byType(GardenScene)),
    );
    final cameras = <Rect>{};
    final count = await newImages(() async {
      for (var i = 0; i < 120; i++) {
        await drag.moveBy(Offset(i < 60 ? -2.3 : 2.3, 0));
        await tester.pump(frame);
        cameras.add(cameraOf(tester).value);
      }
      await drag.up();
      for (var i = 0; i < 120; i++) {
        await tester.pump(frame);
      }
    });
    expect(cameras.length, greaterThan(50));
    expect(count, lessThan(20));
    await closeGarden(tester);
  });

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

    testWidgets('four idle seconds bring it back', (tester) async {
      await garden.haveGarden(_large);
      await garden.pump(tester);
      await tester.drag(find.byType(GardenScene), const Offset(-120, -60));
      await settle(tester, 30);
      expect(cameraOf(tester).following.value, isFalse);
      await settle(tester, 20);
      expect(cameraOf(tester).following.value, isTrue);
      await closeGarden(tester);
    });

    testWidgets('it stays at a plant whose details are open', (tester) async {
      await garden.haveGarden(_large);
      await garden.haveBed('home_0_4', 'gourd', lastWatered: '2026-01-02');
      await garden.pump(tester);
      await tapBed(tester, (x: 1, y: 9));
      await settle(tester, 300);
      expect(cameraOf(tester).following.value, isFalse);
      expect(cameraOf(tester).wayTo(const Offset(1, 9)), isNull);
      await tester.tap(find.byTooltip('Close'));
      await settle(tester, 110);
      expect(cameraOf(tester).following.value, isTrue);
      await closeGarden(tester);
    });

    testWidgets('a visit to another screen brings it back', (tester) async {
      await garden.haveGarden(_large);
      await garden.pump(tester);
      await tester.drag(find.byType(GardenScene), const Offset(-120, -60));
      await settle(tester);
      tapHut(tester);
      await settle(tester, 10);
      await tester.pageBack();
      await settle(tester, 10);
      expect(cameraOf(tester).following.value, isTrue);
      await closeGarden(tester);
    });

    testWidgets('a bed on the map takes the mascot there', (tester) async {
      await garden.haveGarden(_large);
      await garden.pump(tester, still: true);
      final before = (await garden.garden.get()).data();
      await tester.drag(find.byType(GardenScene), const Offset(-120, -60));
      expect(cameraOf(tester).following.value, isFalse);
      await tester.tap(find.byTooltip('Garden map'));
      await settle(tester);
      await tapMapBed(tester, 'Meadow, row 1, column 4, empty');
      await settle(tester);
      final scene = tester.widget<GardenScene>(find.byType(GardenScene));
      expect(
        tendingTiles((x: 7, y: 1)).map((at) => Offset(1.0 * at.x, 1.0 * at.y)),
        contains(scene.animator.gardener.position),
      );
      final centre = onScreen(tester, (view) => view.bedCentre((x: 7, y: 1)));
      expect(tester.getRect(find.byType(GardenScene)).contains(centre), isTrue);
      expect(cameraOf(tester).following.value, isTrue);
      expect((await garden.garden.get()).data(), before);
      await closeGarden(tester);
    });

    testWidgets('a bed on the map shows at once while the mascot has work', (
      tester,
    ) async {
      const picked = (x: 7, y: 1);
      await garden.haveGarden(_large);
      await garden.haveBed('home_0_4', 'gourd');
      await garden.haveBed('home_1_4', 'gourd');
      await garden.pump(tester);
      await tapBed(tester, (x: 1, y: 9));
      await tapBed(tester, (x: 3, y: 9));
      await tester.tap(find.byTooltip('Garden map'));
      await settle(tester);
      await tapMapBed(tester, 'Meadow, row 1, column 4, empty');
      await settle(tester, 20);
      final scene = tester.widget<GardenScene>(find.byType(GardenScene));
      final gardener = scene.animator.gardener;
      expect(gardener.task!.activity, GardenerActivity.water);
      expect(cameraOf(tester).following.value, isFalse);
      final centre = onScreen(tester, (view) => view.bedCentre(picked));
      expect(tester.getRect(find.byType(GardenScene)).contains(centre), isTrue);
      for (var i = 0; i < 300; i++) {
        if (gardener.task?.bed == picked) break;
        await tester.pump(const Duration(milliseconds: 100));
      }
      await settle(tester, 1);
      expect(gardener.task?.bed, picked);
      expect(cameraOf(tester).following.value, isTrue);
      await closeGarden(tester);
    });

    testWidgets('a finger during the wait keeps the camera from the mascot', (
      tester,
    ) async {
      const picked = (x: 7, y: 1);
      await garden.haveGarden(_large);
      await garden.haveBed('home_0_4', 'gourd');
      await garden.pump(tester);
      await tapBed(tester, (x: 1, y: 9));
      await tester.tap(find.byTooltip('Garden map'));
      await settle(tester);
      await tapMapBed(tester, 'Meadow, row 1, column 4, empty');
      await settle(tester, 10);
      final scene = find.byType(GardenScene);
      final gardener = tester.widget<GardenScene>(scene).animator.gardener;
      expect(gardener.task!.activity, GardenerActivity.water);
      final finger = await tester.startGesture(tester.getCenter(scene));
      await finger.moveBy(const Offset(-60, -40));
      await finger.moveBy(const Offset(-60, -40));
      final place = cameraOf(tester).value;
      for (var i = 0; i < 300 && gardener.task?.bed != picked; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await settle(tester, 10);
      expect(gardener.task?.bed, picked);
      expect(cameraOf(tester).following.value, isFalse);
      expect(cameraOf(tester).value, place);
      await finger.up();
      await tester.pump(GardenCamera.scrollIdleTime);
      expect(cameraOf(tester).following.value, isTrue);
      await closeGarden(tester);
    });

    testWidgets('a screen reader that starts gets the whole garden', (
      tester,
    ) async {
      await garden.haveGarden(_large);
      await garden.pump(tester);
      expect(cameraOf(tester).zoom, greaterThan(1));
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(
            accessibleNavigation: true,
            disableAnimations: true,
          );
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await settle(tester);
      expect(cameraOf(tester).zoom, 1);
      await closeGarden(tester);
    });

    testWidgets('a bed that went while the map was open is no goal', (
      tester,
    ) async {
      Future<void> haveColumns(int cols) => garden.haveGarden({
        'biomes': {
          'home': {'cols': cols, 'rows': 3},
        },
      });
      await haveColumns(4);
      await garden.pump(tester);
      await tester.tap(find.byTooltip('Garden map'));
      await settle(tester);
      await haveColumns(3);
      await settle(tester);
      await tapMapBed(tester, 'Meadow, row 1, column 4, empty');
      await settle(tester, 20);
      expect(tester.takeException(), isNull);
      final scene = tester.widget<GardenScene>(find.byType(GardenScene));
      expect(scene.animator.gardener.task, isNull);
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

    testWidgets('the hut for a screen reader', (tester) async {
      final semantics = tester.ensureSemantics();
      await garden.pump(tester, still: true, screenReader: true);
      final hut = find.semantics.byLabel('Garden shop');
      expect(hut, isSemantics(isButton: true, hasTapAction: true));
      tester.semantics.tap(hut);
      await settle(tester);
      expect(find.byType(GardenShopScreen), findsOneWidget);
      await closeGarden(tester);
      semantics.dispose();
    });

    testWidgets('no button while the hut is in view', (tester) async {
      await garden.pump(tester);
      expect(cameraOf(tester).shopOnScreen, isNotNull);
      expect(_shopPill, findsNothing);
      await closeGarden(tester);
    });

    testWidgets('a button on a phone too small for the hut', (tester) async {
      await garden.pump(tester, size: _smallPhone);
      expect(cameraOf(tester).shopOnScreen, isNull);
      await tester.tap(_shopPill);
      await settle(tester);
      expect(find.byType(GardenShopScreen), findsOneWidget);
      await closeGarden(tester);
    });

    for (final (locale, name) in const [('ja', 'ショップ'), ('es', 'Tienda')]) {
      testWidgets('a button with one line of large $locale text', (
        tester,
      ) async {
        await garden.pump(
          tester,
          size: _smallPhone,
          locale: Locale(locale),
          textScale: 2,
        );
        await tester.drag(find.byType(GardenScene), const Offset(-60, -40));
        await settle(tester);
        expect(cameraOf(tester).following.value, isFalse);
        final label = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.widgetWithText(FilledButton, name),
            matching: find.text(name),
          ),
        );
        final line = label.getFullHeightForCaret(const TextPosition(offset: 0));
        expect(label.size.height, lessThan(1.5 * line));
        await closeGarden(tester);
      });
    }

    testWidgets('a button that comes and goes with the hut', (tester) async {
      await garden.haveGarden(_large);
      await garden.pump(tester);
      final camera = cameraOf(tester)..lookAt(Offset.zero);
      await settle(tester, 40);
      expect(camera.shopOnScreen, isNotNull);
      expect(_shopPill, findsNothing);
      await tester.drag(find.byType(GardenScene), const Offset(-250, -250));
      await settle(tester, 1);
      expect(camera.shopOnScreen, isNull);
      expect(_shopPill, findsOneWidget);
      await closeGarden(tester);
    });

    testWidgets('the map', (tester) async {
      await garden.pump(tester, still: true);
      await tester.tap(find.byTooltip('Garden map'));
      await settle(tester);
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

    for (final (size, shown) in const [
      (Size(390, 844), 'the hut'),
      (Size(320, 720), 'the button'),
    ]) {
      testWidgets('the shop page at ${size.width} wide lights $shown', (
        tester,
      ) async {
        await garden.pump(tester, size: size, still: true, toFind: _garden);
        for (var page = 0; page < 3; page++) {
          await next(tester);
        }
        final lit = tester
            .widget<CelebrationOverlay>(find.byType(CelebrationOverlay))
            .clearRect;
        final hut = cameraOf(tester).shopOnScreen;
        final scene = tester.getTopLeft(find.byType(GardenScene));
        expect(hut == null, shown == 'the button');
        expect(lit, hut?.shift(scene) ?? tester.getRect(_shopPill));
        await closeGarden(tester);
      });
    }

    testWidgets('the light on the shop stays while the mascot walks', (
      tester,
    ) async {
      await garden.haveGarden(_large);
      await garden.pump(tester, toFind: _garden, discovered: const ['bio_10']);
      for (var page = 0; page < 3; page++) {
        await next(tester);
      }
      final camera = cameraOf(tester);
      final place = camera.value;
      final scene = tester.widget<GardenScene>(find.byType(GardenScene));
      final start = scene.animator.gardener.position;
      var moved = false;
      for (var frame = 0; frame < 200; frame++) {
        await settle(tester, 1);
        moved |= scene.animator.gardener.position != start;
        expect(camera.value, place);
      }
      expect(moved, isTrue);
      expect(
        tester
            .widget<CelebrationOverlay>(find.byType(CelebrationOverlay))
            .clearRect,
        camera.shopOnScreen?.shift(
              tester.getTopLeft(find.byType(GardenScene)),
            ) ??
            tester.getRect(_shopPill),
      );
      await tester.tap(find.text('Got it'));
      await settle(tester, 100);
      expect(camera.value, isNot(place));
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
      await garden.haveBed('home_0_0', 'sunflower');
      await garden.pump(tester, bag: const {'welcomed': true}, toFind: _garden);
      final words = find.textContaining('This is our garden');
      expect(tester.getSemantics(words), isSemantics(isLiveRegion: true));
      await next(tester);
      expect(find.textContaining('water drop'), findsWidgets);
      expect(find.textContaining('a sunflower seed'), findsNothing);
      expect(await garden.bag(), isEmpty);
      await closeGarden(tester);
    });

    testWidgets('who left after the gift still learns to plant', (
      tester,
    ) async {
      await garden.pump(
        tester,
        bag: const {
          'welcomed': true,
          'seeds': {'sunflower': 1},
        },
        toFind: _garden,
      );
      await next(tester);
      expect(find.textContaining("I'll plant it for you"), findsOneWidget);
      expect(await garden.bag(), {'sunflower': 1});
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
      expect(find.text('Skip the tour'), findsNothing);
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

    testWidgets('a skipped tour still brings the first seed', (tester) async {
      await garden.pump(
        tester,
        still: true,
        bag: const {},
        toFind: WalkthroughItem.values,
        skippedTour: true,
      );
      await settle(tester);
      expect(find.byType(WalkthroughOverlay), findsNothing);
      expect(await garden.bag(), {'sunflower': 1});
      await closeGarden(tester);
    });

    testWidgets('no seed is for sale while it still waits', (tester) async {
      await garden.pump(
        tester,
        still: true,
        points: 100,
        bag: const {},
        toFind: const [WalkthroughItem.intro, ..._garden],
      );
      expect(find.text('Skip'), findsNothing);
      expect(find.text('Visit the shop'), findsNothing);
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
        find.textContaining(
          'Pip had a birthday and brought you a golden lavender seed!',
        ),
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

  for (final (waterings, lastWatered, after, before) in const [
    (0, '', 'It sprouted! Hello, little one.', 'Water it and it sprouts.'),
    (6, '2025-12-30', 'Fresh again!', 'It is a little thirsty.'),
    (
      1,
      '2025-12-30',
      'Fresh again!',
      'It is very dry. A watering perks it up.',
    ),
    (
      2,
      '2025-12-30',
      'Fresh again!',
      'It is very dry. Water it soon to keep its growth.',
    ),
    (4, '2025-12-30', 'Fresh again!', 'It is a little thirsty.'),
    (
      6,
      '2025-12-28',
      'Fresh again!',
      'It is very dry. Water it soon to keep its growth.',
    ),
    (
      6,
      '2025-12-21',
      'Fresh again!',
      'It is very dry. Water it soon to keep its growth.',
    ),
    (
      6,
      '2025-12-24',
      'Fresh again!',
      'It lost some growth while dry. Water it, and it can grow again.',
    ),
    (
      6,
      '2025-12-01',
      'It woke up, happy to see you!',
      'It is having a rest. One watering wakes it up.',
    ),
  ]) {
    testWidgets('$waterings waterings and none since "$lastWatered": '
        '"$before", then "$after"', (tester) async {
      await garden.haveBed(
        'home_1_1',
        'gourd',
        waterings: waterings,
        lastWatered: lastWatered,
      );
      await garden.pump(tester, repository: _Refusing(garden));
      await tapBed(tester, (x: 3, y: 3));
      expect(find.text(after), findsOneWidget);
      expect(find.text(before), findsNothing);
      expect(find.text('Watered today'), findsOneWidget);
      await tester.pump(Waterings.saveDelay);
      await settle(tester);
      expect(find.text(after), findsNothing);
      expect(find.text(before), findsOneWidget);
      await settle(tester, 100);
      expect(find.byType(SnackBar), findsNothing);
      await tester.tap(find.text('Water'));
      await settle(tester);
      expect(find.text(after), findsOneWidget);
      await tester.pump(Waterings.saveDelay);
      await closeGarden(tester);
    });
  }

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
      await settle(tester, 10);
      expect(find.textContaining('Something went wrong'), findsOneWidget);
      await settle(tester, 90);
      expect(repository.claims, 1);
      await closeGarden(tester);
    });

    testWidgets('of a first seed that another device claimed shows no error', (
      tester,
    ) async {
      final repository = _Refusing(
        garden,
        firstSeedError: FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
        ),
      );
      await garden.haveGarden({'welcomed': false});
      await garden.pump(
        tester,
        still: true,
        bag: const {},
        repository: repository,
      );
      await settle(tester, 10);
      expect(repository.claims, 1);
      expect(find.textContaining('Something went wrong'), findsNothing);
      await closeGarden(tester);
    });

    testWidgets('of the first seed is sent again with the next visit', (
      tester,
    ) async {
      final repository = _Refusing(garden);
      await garden.haveGarden({'welcomed': false});
      await garden.pump(
        tester,
        still: true,
        bag: const {},
        repository: repository,
      );
      await settle(tester, 100);
      tapHut(tester);
      await settle(tester, 10);
      await tester.pageBack();
      await settle(tester, 100);
      expect(repository.claims, 2);
      await closeGarden(tester);
    });

    testWidgets('of a watering is reported after the garden closed', (
      tester,
    ) async {
      await garden.haveBed('home_1_1', 'sunflower', waterings: 2);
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
      expect(
        find.textContaining('Check that the date on your device is right'),
        findsOneWidget,
      );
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
      await garden.haveBed('home_1_1', 'lavender');
      await settle(tester);
      await tester.tap(mapBed('Meadow, row 2, column 2, empty'));
      await settle(tester);
      expect(find.text(gone), findsOneWidget);
      expect((await garden.beds())['home_1_1']!['kind'], 'lavender');
      expect((await garden.bag())['sunflower'], 1);
      await closeGarden(tester);
    });

    testWidgets('a move does not replace a plant', (tester) async {
      const watered = '2026-01-02';
      await garden.haveBed('home_1_1', 'strawberry', lastWatered: watered);
      await garden.pump(tester, still: true);
      await tapBed(tester, (x: 3, y: 3));
      await tester.tap(find.text('Move'));
      await settle(tester);
      await garden.haveBed('home_2_0', 'lavender', lastWatered: watered);
      await settle(tester);
      await tester.tap(mapBed('Meadow, row 1, column 3, empty'));
      await settle(tester);
      final beds = await garden.beds();
      expect(beds['home_1_1']!['kind'], 'strawberry');
      expect(beds['home_2_0']!['kind'], 'lavender');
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
      await settle(tester, 30);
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
      await settle(tester, 50);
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
    await garden.haveBed('right_4_4', 'sunflower', waterings: 4);
    await garden.pump(tester, still: true);
    cameraOf(tester).follow();
    await settle(tester);
    expect(find.textContaining('Tap a plant with a water drop'), findsNothing);
    await tester.tap(find.text('1 thirsty plant this way'));
    await settle(tester);
    expect(
      find.textContaining('Tap a plant with a water drop'),
      findsOneWidget,
    );
    await closeGarden(tester);
  });

  testWidgets('the garden opens on a thirsty plant out of view', (
    tester,
  ) async {
    await garden.haveGarden(_large);
    await garden.haveBed('right_4_4', 'sunflower', waterings: 4);
    await garden.pump(tester);
    expect(
      find.textContaining('Tap a plant with a water drop'),
      findsOneWidget,
    );
    await closeGarden(tester);
  });

  testWidgets('the camera moves without a repaint of the page', (tester) async {
    await garden.haveGarden(_large);
    await garden.pump(tester, still: true);
    final page = {
      tester.renderObject(find.text('Garden')),
      tester.renderObject(find.byType(GardenPanel)),
    };
    var paints = 0;
    debugOnProfilePaint = (painted) => paints += page.contains(painted) ? 1 : 0;
    addTearDown(() => debugOnProfilePaint = null);
    // The first drag shows the button that leads back.
    for (var i = 0; i < 10; i++) {
      if (i == 1) paints = 0;
      cameraOf(tester).drag(const Offset(-8, -5), at: const Offset(195, 200));
      await tester.pump(const Duration(milliseconds: 16));
    }
    debugOnProfilePaint = null;
    expect(paints, 0);
    await closeGarden(tester);
  });

  testWidgets('a screen reader finds each bed where the camera shows it', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await garden.haveGarden(_large);
    await garden.pump(tester, still: true);
    for (var i = 0; i < 2; i++) {
      final node = tester.getSemantics(
        find.bySemanticsLabel(RegExp(r'flowerbed 12\b')),
      );
      final bed = tester
          .widget<GardenScene>(find.byType(GardenScene))
          .world
          .beds[11];
      final centre = MatrixUtils.transformRect(
        _toScreen(node),
        node.rect,
      ).center;
      final shown = onScreen(tester, (view) => view.bedCentre(bed));
      expect((centre - shown).distance, lessThan(2));
      cameraOf(tester).drag(const Offset(-60, -40), at: const Offset(195, 200));
      await settle(tester);
    }
    semantics.dispose();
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
      'biomes': {'right': FieldValue.delete()},
    });
    await garden.pump(tester, still: true, points: 5000);
    tapHut(tester);
    await settle(tester);
    await garden.haveGarden({
      'biomes': {
        'right': {'cols': 2, 'rows': 2},
      },
    });
    await settle(tester);
    tester
        .state<NavigatorState>(find.byType(Navigator).last)
        .pop(const BiomeItem(GardenPlace.right));
    await settle(tester);
    final last = GardenWorld(const {
      GardenPlace.right: (cols: 2, rows: 2),
    }).beds.last;
    final centre = onScreen(tester, (view) => view.bedCentre(last));
    expect(tester.getRect(find.byType(GardenScene)).contains(centre), isTrue);
    expect(cameraOf(tester).following.value, isFalse);
    await closeGarden(tester);
  });

  testWidgets('a tap that misses goes to the thirsty plant near it', (
    tester,
  ) async {
    const fresh = (x: 5, y: 5);
    await garden.haveBed('home_2_2', 'strawberry', lastWatered: '2026-01-02');
    await garden.haveBed(
      'home_2_1',
      'strawberry',
      waterings: 6,
      lastWatered: '2025-12-28',
    );
    await garden.pump(tester);
    await tester.tapAt(
      onScreen(tester, (view) {
        final beds = view.world.beds;
        final at = Offset.lerp(
          view.bedCentre(fresh),
          view.bedCentre((x: 5, y: 3)),
          0.46,
        )!;
        expect(view.nearestBed(at, beds, reach: GardenView.soilReach), isNull);
        expect(view.nearestBed(at, beds), fresh);
        return at;
      }),
    );
    await settle(tester);
    await letMascotWork(tester);
    expect(
      (await garden.beds())['home_2_1'],
      containsPair('lastWatered', '2026-01-02'),
    );
    await closeGarden(tester);
  });

  testWidgets('the mascot on the map covers no sign in a bed', (tester) async {
    await garden.pump(tester, still: true);
    await tester.tap(find.byTooltip('Garden map'));
    await settle(tester);
    final mascot = tester.getRect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(MascotAvatar),
      ),
    );
    final signs = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byIcon(Icons.add),
    );
    expect(signs, findsNWidgets(9));
    for (final sign in signs.evaluate()) {
      final box = sign.renderObject! as RenderBox;
      final centre = box.localToGlobal(box.size.center(Offset.zero));
      final rect = Rect.fromCircle(center: centre, radius: 12);
      expect(rect.overlaps(mascot), isFalse);
    }
    await closeGarden(tester);
  });

  group('a small phone', () {
    testWidgets('keeps the garden still when a panel changes', (tester) async {
      await garden.haveBed('home_1_1', 'sunflower');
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

    testWidgets('never covers the first seed with large text', (tester) async {
      await garden.pump(
        tester,
        still: true,
        size: _smallPhone,
        textScale: 2,
        bag: const {},
        toFind: _garden,
      );
      await tester.tap(find.text('Next'));
      await settle(tester);
      expect(find.text('Tap your seed to plant it'), findsNothing);
      final seed = tester.getRect(_seedArt);
      expect(
        tester.getRect(find.text('Skip')).bottom,
        lessThanOrEqualTo(seed.top),
      );
      await closeGarden(tester);
    });

    for (final locale in AppLocalizations.supportedLocales) {
      testWidgets('shows that more words follow, in $locale', (tester) async {
        await garden.pump(
          tester,
          still: true,
          size: _smallPhone,
          textScale: 2,
          locale: locale,
          bag: const {},
          toFind: _garden,
        );
        final next = find.text(lookupAppLocalizations(locale).walkthroughNext);
        final arrow = find.byIcon(Icons.arrow_downward);
        var pages = 0;
        while (next.evaluate().isNotEmpty) {
          pages++;
          final position = tester
              .state<ScrollableState>(
                find
                    .descendant(
                      of: find.byType(WalkthroughOverlay),
                      matching: find.byType(Scrollable),
                    )
                    .first,
              )
              .position;
          expect(arrow, findsOneWidget);
          for (var tap = 0; tap < 20 && arrow.evaluate().isNotEmpty; tap++) {
            await tester.tapAt(tester.getCenter(arrow));
            await settle(tester);
          }
          expect(arrow, findsNothing);
          expect(position.pixels, position.maxScrollExtent);
          await tester.tap(next);
          await settle(tester);
        }
        expect(pages, greaterThan(3));
        await closeGarden(tester);
      });
    }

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
