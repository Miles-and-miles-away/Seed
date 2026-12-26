import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';
import 'package:seed_app/features/garden/presentation/garden_animator.dart';
import 'package:seed_app/features/garden/presentation/garden_camera.dart';
import 'package:seed_app/features/garden/presentation/widgets/birthday_gift.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_panel.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_scene.dart';
import 'package:seed_app/features/garden/presentation/widgets/shop_offer.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';

import '../../helpers/test_helpers.dart';
import 'garden_test_support.dart';

const _today = '2026-01-02';
const GardenDay _day = (date: _today, lastAction: '');
const Map<String, Object> _threeBiomes = {
  'biomes': {
    'meadow': {'cols': 4, 'rows': 3},
    'coast': {'cols': 3, 'rows': 3},
    'forest': {'cols': 2, 'rows': 3},
  },
};

Future<void> _expectScreen(String name, {Type screen = MaterialApp}) =>
    expectLater(
      find.byType(screen),
      matchesGoldenFile('goldens/screen_$name.png'),
    );

void main() {
  late GardenHarness garden;

  setUpAll(() async {
    await loadTestFonts();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  setUp(() => garden = GardenHarness());

  Future<void> haveGrown() async {
    for (final (index, kind) in const [
      'sunflower',
      'lavender',
      'strawberry',
      'gourd',
      'trumpet',
    ].indexed) {
      await garden.haveBed(
        'meadow_${index % 3}_${index ~/ 3}',
        kind,
        waterings: 6,
        lastWatered: _today,
      );
    }
  }

  Future<void> haveThirsty() async {
    for (final (bed, kind, day) in const [
      ('meadow_0_0', 'sunflower', '2026-01-01'),
      ('meadow_1_0', 'strawberry', '2025-12-29'),
      ('meadow_2_0', 'gourd', '2025-12-28'),
      ('meadow_0_1', 'trumpet', '2025-11-01'),
      ('meadow_1_1', 'lavender', '2025-12-29'),
      ('meadow_2_1', 'strawberry', '2026-01-02'),
    ]) {
      await garden.haveBed(bed, kind, waterings: 6, lastWatered: day);
    }
  }

  for (final locale in AppLocalizations.supportedLocales) {
    const smallPhone = Size(320, 568);
    final seedArt = find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.painter is SeedPortrait,
    );
    testWidgets('a small phone keeps the next step in sight in $locale', (
      tester,
    ) async {
      Future<void> pump(Map<String, Object> bag) => garden.pump(
        tester,
        still: true,
        size: smallPhone,
        textScale: 2,
        locale: locale,
        bag: bag,
      );
      await pump(const {'welcomed': true});
      final button = find.byIcon(Icons.add);
      expect(tester.getRect(button).bottom, lessThan(smallPhone.height));
      await closeGarden(tester);

      await garden.haveBed('meadow_0_0', 'gourd', waterings: 6);
      await pump(const {
        'welcomed': true,
        'seeds': {'sunflower': 1},
      });
      final hint = tester.element(find.byType(PanelHint));
      expect(
        MediaQuery.textScalerOf(hint).scale(1),
        moreOrLessEquals(largestPanelHintScale),
      );
      expect(
        tester.getRect(seedArt).bottom,
        lessThanOrEqualTo(smallPhone.height),
      );
      await closeGarden(tester);
    });
  }

  // Reduced motion, since the stroll and the confetti are random.
  group('screens', skip: !Platform.isMacOS, () {
    testWidgets('Explore', (tester) async {
      await haveThirsty();
      await garden.pump(tester, route: appRoutes.explore, still: true);
      await _expectScreen('explore');
      await closeGarden(tester);
    });

    testWidgets('the first visit', (tester) async {
      await garden.pump(tester, still: true, bag: const {});
      await _expectScreen('first_visit');
      await closeGarden(tester);
    });

    testWidgets('no seed and no points', (tester) async {
      await garden.pump(tester, still: true, bag: const {'welcomed': true});
      await _expectScreen('empty_bag');
      await closeGarden(tester);
    });

    testWidgets('no seed, but points for one', (tester) async {
      await haveGrown();
      await garden.pump(
        tester,
        still: true,
        points: seedPrice,
        bag: const {'welcomed': true},
      );
      await _expectScreen('at_rest_shop');
      await closeGarden(tester);
    });

    testWidgets('the walkthrough', (tester) async {
      await garden.pump(
        tester,
        still: true,
        bag: const {},
        toFind: [WalkthroughItem.garden],
      );
      await settle(tester, 20);
      await _expectScreen('walkthrough_start');
      await tester.tap(find.text('Next'));
      await settle(tester);
      await _expectScreen('walkthrough_gift');
      for (final page in ['plant', 'water', 'shop']) {
        await tester.tap(find.text('Next'));
        await settle(tester);
        await _expectScreen('walkthrough_$page');
      }
      await closeGarden(tester);
    });

    for (final brightness in Brightness.values) {
      testWidgets('a grown garden, ${brightness.name}', (tester) async {
        await haveGrown();
        await garden.pump(tester, still: true, brightness: brightness);
        await _expectScreen('garden_${brightness.name}');
        await closeGarden(tester);
      });

      testWidgets('a mystery plant, ${brightness.name}', (tester) async {
        await haveGrown();
        await garden.haveBed('meadow_1_1', 'moonflower');
        await garden.pump(tester, still: true, brightness: brightness);
        await tapBed(tester, (x: 3, y: 3));
        await _expectScreen('mystery_${brightness.name}');
        await tester.tap(find.byTooltip('Garden map'));
        await settle(tester);
        await _expectScreen('mystery_map_${brightness.name}');
        await closeGarden(tester);
      });

      testWidgets('a golden drop, ${brightness.name}', (tester) async {
        for (final (bed, kind) in const [
          ('meadow_0_1', 'strawberry'),
          ('meadow_1_1', 'pinwheel'),
          ('meadow_2_1', 'sunflower'),
        ]) {
          await garden.haveBed(bed, kind, waterings: 3);
        }
        await garden.haveGarden(goldenDropOn('meadow_1_1', 'pinwheel'));
        await garden.pump(
          tester,
          still: true,
          brightness: brightness,
          bag: const {'welcomed': true},
        );
        await _expectScreen('golden_drop_${brightness.name}');
        await tester.tap(find.byTooltip('Garden map'));
        await settle(tester);
        await _expectScreen('golden_drop_map_${brightness.name}');
        await closeGarden(tester);
      });

      testWidgets('the shop, ${brightness.name}', (tester) async {
        await haveGrown();
        await garden.pump(
          tester,
          route: appRoutes.gardenShop,
          still: true,
          brightness: brightness,
          points: 130,
          actionCounts: const {'transport': 12, 'recycling': 6},
          birth: DateTime(2025, 3, 14),
        );
        await _expectScreen('shop_${brightness.name}');
        if (brightness == Brightness.dark) {
          await garden.haveGarden(const {
            'biomes': {
              'coast': {'cols': 3, 'rows': 2},
            },
          });
          await settle(tester);
        }
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(0, -2000),
        );
        await settle(tester);
        await _expectScreen('shop_sizes_${brightness.name}');
        await closeGarden(tester);
      });
    }

    testWidgets('a thirsty garden and its panel', (tester) async {
      await haveThirsty();
      await garden.pump(tester, still: true, bag: const {'welcomed': true});
      await _expectScreen('thirsty');
      await tapBed(tester, (x: 3, y: 1));
      await _expectScreen('panel_watered');
      await tester.tap(find.byIcon(Icons.map_outlined));
      await settle(tester);
      await _expectScreen('thirsty_map');
      await closeGarden(tester);
    });

    for (final (name, kind) in const [
      ('buyable', PlantKind.sunflower),
      ('owned', PlantKind.strawberry),
      ('locked', PlantKind.pinwheel),
      ('gift', PlantKind.lavender),
    ]) {
      testWidgets('the detail of a seed: $name', (tester) async {
        await garden.pump(
          tester,
          route: appRoutes.gardenSeed(kind),
          still: true,
          points: 300,
          bag: const {
            'welcomed': true,
            'seeds': {'strawberry': 2},
          },
          actionCounts: const {'recycling': 6, 'transport': 12, 'food': 11},
          birth: DateTime(2025, 3, 14),
        );
        await _expectScreen('seed_$name');
        await closeGarden(tester);
      });
    }

    testWidgets('a purchase', (tester) async {
      await garden.pump(
        tester,
        route: appRoutes.gardenSeed(PlantKind.sunflower),
        still: true,
        points: 300,
      );
      final buy = find.byType(ShopBuyButton);
      await tester.ensureVisible(buy);
      await tester.tap(buy);
      await settle(tester);
      await _expectScreen('shop_confirm');
      await tester.tap(find.text('Buy'));
      await settle(tester, 26);
      await _expectScreen('shop_bought');
      await closeGarden(tester);
    });

    testWidgets('the seed picker and the map', (tester) async {
      await haveGrown();
      await garden.pump(tester, still: true);
      await tapBed(tester, (x: 5, y: 5));
      await _expectScreen('seed_picker');
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      await tester.tap(find.text('Sunflower'));
      await settle(tester);
      await _expectScreen('map');
      await closeGarden(tester);
    });

    testWidgets('a wide meadow shows whole', (tester) async {
      await garden.haveGarden({
        'biomes': {
          'meadow': {'cols': 4, 'rows': 3},
        },
      });
      await haveGrown();
      await garden.pump(tester, still: true);
      await _expectScreen('meadow_4x3');
      await closeGarden(tester);
    });

    for (final locale in AppLocalizations.supportedLocales) {
      for (final scale in const [1.0, 2.0]) {
        final name = 'small_${locale.languageCode}_x${scale.round()}';
        testWidgets('a small phone, $name', (tester) async {
          final l10n = lookupAppLocalizations(locale);
          Future<void> pump({
            Map<String, Object> bag = const {},
            List<WalkthroughItem> toFind = const [],
            DateTime? birth,
            String? route,
          }) => garden.pump(
            tester,
            route: route,
            points: 130,
            actionCounts: const {'recycling': 6},
            still: true,
            locale: locale,
            size: const Size(320, 568),
            textScale: scale,
            bag: bag,
            toFind: toFind,
            birth: birth,
          );
          await pump(toFind: [WalkthroughItem.garden]);
          await settle(tester, 20);
          await tester.tap(find.text(l10n.walkthroughNext));
          await settle(tester);
          await _expectScreen('${name}_gift_page');
          await closeGarden(tester);

          await haveThirsty();
          await pump(birth: DateTime(2025, 1, 2));
          await _expectScreen('${name}_birthday');
          await tester.tap(find.byType(BirthdayGift));
          await settle(tester);
          final seed = tester.getRect(
            find.descendant(
              of: find.byType(CelebrationOverlay),
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is CustomPaint && widget.painter is SeedPortrait,
              ),
            ),
          );
          final title = tester.getRect(find.byType(CelebrationTitle));
          expect(title.bottom, lessThanOrEqualTo(seed.top));
          final button = tester.getRect(find.byType(CelebrationButton));
          expect(seed.bottom, lessThanOrEqualTo(button.top));
          await _expectScreen('${name}_birthday_open');
          await closeGarden(tester);

          await pump();
          await tapBed(tester, (x: 5, y: 3));
          await _expectScreen('${name}_panel');
          await closeGarden(tester);

          for (final (screen, route) in [
            ('shop', appRoutes.gardenShop),
            ('seed_locked', appRoutes.gardenSeed(PlantKind.pinwheel)),
          ]) {
            await pump(route: route);
            await _expectScreen('${name}_$screen');
            await closeGarden(tester);
          }
        });
      }
    }

    testWidgets('three biomes', (tester) async {
      await garden.haveGarden(_threeBiomes);
      await haveGrown();
      await garden.haveBed('coast_1_0', 'gourd', waterings: 6);
      await garden.pump(tester, still: true);
      await _expectScreen('world_zoomed');
      tester
          .widget<GardenScene>(find.byType(GardenScene))
          .camera
          .drag(Offset.zero, at: const Offset(195, 250), zoom: 0.01);
      await settle(tester);
      await _expectScreen('world_overview');
      await tester.tap(find.byTooltip('Garden map'));
      await settle(tester);
      await _expectScreen('world_map');
      await closeGarden(tester);
    });

    testWidgets('the map of three biomes, dark', (tester) async {
      await garden.haveGarden(_threeBiomes);
      for (final biome in Biome.values) {
        for (final (bed, kind, waterings, day) in const [
          ('0_0', 'sunflower', 6, _today),
          ('1_0', 'lantern', 6, '2026-01-01'),
          ('0_1', 'gourd', 6, '2025-12-28'),
          ('1_1', 'strawberry', 0, ''),
          ('0_2', 'trumpet', 6, '2025-06-01'),
        ]) {
          await garden.haveBed(
            '${biome.name}_$bed',
            kind,
            waterings: waterings,
            lastWatered: day,
          );
        }
      }
      await garden.pump(tester, still: true, brightness: Brightness.dark);
      await tester.tap(find.byTooltip('Garden map'));
      await settle(tester);
      await _expectScreen('world_map_dark');
      await closeGarden(tester);
    });

    testWidgets('the birthday gift', (tester) async {
      await haveGrown();
      debugDisableShadows = false;
      await garden.pump(tester, still: true, birth: DateTime(2025, 1, 2));
      await _expectScreen('birthday');
      debugDisableShadows = true;
      await tester.tap(find.byType(BirthdayGift));
      await settle(tester);
      await _expectScreen('birthday_open');
      await closeGarden(tester);
    });

    testWidgets('the rain', (tester) async {
      sizeViewport(tester, size: const Size(390, 640));
      final animator = GardenAnimator(random: math.Random(1));
      final camera = GardenCamera();
      addTearDown(animator.dispose);
      addTearDown(camera.dispose);
      final world = GardenWorld();
      const plants = {
        (x: 1, y: 1): (
          kind: PlantKind.sunflower,
          waterings: 6,
          lastWatered: _today,
        ),
        (x: 3, y: 3): (
          kind: PlantKind.strawberry,
          waterings: 6,
          lastWatered: _today,
        ),
      };
      animator
        ..sync(plants, world: world, today: _day)
        ..rain();
      await tester.pumpWidget(
        createTestWidget(
          child: GardenScene(
            animator: animator,
            camera: camera,
            mascot: (speciesId: 'seed', stage: 2),
            world: world,
            garden: plants,
            today: _day,
            openBeds: const {},
            liveBeds: plants.keys.toSet(),
            selected: null,
            onBed: (_) {},
            onShop: () {},
            butterflies: 0,
          ),
        ),
      );
      for (var t = 0.0; t < rainSeconds / 2; t += 0.05) {
        animator.tick(0.05);
      }
      await tester.pump();
      await _expectScreen('rain', screen: GardenScene);
    });
  });
}
