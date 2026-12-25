import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/actions/actions.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/garden/data/garden_repository.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/garden.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/garden_labels.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_panel.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_scene.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_image.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';

import '../../helpers/test_helpers.dart';

class _MockRouter extends Mock implements GoRouter {}

class _MockGardenRepository extends Mock implements GardenRepository {}

const _uid = 'u1';
const GardenTile _bed = (x: 3, y: 3);
const GardenTile _other = (x: 5, y: 1);

void main() {
  late FakeFirebaseFirestore firestore;

  setUpAll(loadTestFonts);
  late DateTime now;
  late _MockRouter router;
  setUp(() {
    router = _MockRouter();
    when(() => router.push<Object?>(any())).thenAnswer((_) async => null);
    firestore = FakeFirebaseFirestore();
    now = DateTime(2026, 1, 2, 12);
  });

  CollectionReference<Map<String, dynamic>> beds() =>
      firestore.collection('users').doc(_uid).collection('gardenBeds');

  Future<Map<String, Map<String, dynamic>>> stored() async => {
    for (final doc in (await beds().get()).docs) doc.id: doc.data(),
  };

  Future<void> settle(WidgetTester tester, [int frames = 5]) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pumpGarden(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    Locale? locale,
    double textScale = 1,
    bool still = false,
    GardenRepository? repository,
    int logged = 0,
  }) async {
    sizeViewport(tester, size: size);
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: size,
          disableAnimations: still,
          textScaler: TextScaler.linear(textScale),
        ),
        child: createTestWidget(
          firestore: firestore,
          locale: locale,
          overrides: [
            userOverride(const AppUserModel(uid: _uid, email: 'e')),
            userIdProvider.overrideWithValue(_uid),
            if (repository != null)
              gardenRepositoryProvider.overrideWithValue(repository),
            clockProvider.overrideWithValue(() => now),
            todayActionsProvider.overrideWith(
              (_) => Stream.value([
                for (var i = 0; i < logged; i++)
                  ActionLogModel(
                    id: '$i',
                    actionId: 'walk',
                    actionName: 'Walk',
                    category: 'transport',
                    points: 1,
                    loggedAt: now,
                  ),
              ]),
            ),
            activeMascotAssetPathProvider.overrideWithValue(
              drawnMascotPath('seed', 2),
            ),
          ],
          child: InheritedGoRouter(
            goRouter: router,
            child: const GardenScreen(),
          ),
        ),
      ),
    );
    await settle(tester);
  }

  // The day provider holds a midnight timer and a resume listener.
  Future<void> close(WidgetTester tester) =>
      tester.pumpWidget(const SizedBox.shrink());

  Future<void> tapBed(WidgetTester tester, GardenTile bed) async {
    final scene = find.byType(GardenScene);
    final view = GardenView.fit(tester.getSize(scene));
    await tester.tapAt(tester.getTopLeft(scene) + view.bedCentre(bed));
    await settle(tester);
  }

  // The mascot needs a few seconds for each task.
  Future<void> letMascotWork(WidgetTester tester) => settle(tester, 200);

  VoidCallback? actionOf(WidgetTester tester, String label) => tester
      .widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text(label),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
      )
      .onPressed;

  testWidgets('a seed goes into the bed that the user taps', (tester) async {
    await pumpGarden(tester);
    expect(find.text('Choose a seed to plant'), findsOneWidget);

    await tester.tap(find.text('Lavender'));
    await settle(tester);
    expect(find.text('Tap a flowerbed to plant it there'), findsOneWidget);

    await tapBed(tester, _bed);
    expect(await stored(), {
      '3_3': {'kind': 'lavender', 'waterings': 0},
    });
    expect(find.text('Lavender'), findsNothing);
    expect(find.text('Sunflower'), findsOneWidget);
    await close(tester);
  });

  testWidgets('an empty bed can be chosen before the seed', (tester) async {
    await pumpGarden(tester);
    await tapBed(tester, _bed);
    expect(find.text('Choose a seed for this flowerbed'), findsOneWidget);

    await tester.tap(find.text('Sunflower'));
    await settle(tester);
    expect((await stored()).keys, ['3_3']);
    await close(tester);
  });

  testWidgets('a plant gets one watering a day', (tester) async {
    await beds().doc('3_3').set({'kind': 'lavender', 'waterings': 0});
    await pumpGarden(tester);
    await tapBed(tester, _bed);
    expect(find.textContaining('Seedling'), findsOneWidget);
    expect(await stored(), {
      '3_3': {'kind': 'lavender', 'waterings': 1, 'lastWatered': '2026-01-02'},
    });
    expect(actionOf(tester, 'Water'), isNull);
    expect(find.text('Watered today'), findsNothing);

    await letMascotWork(tester);
    expect(find.textContaining('Young plant'), findsOneWidget);
    expect(find.text('Watered today'), findsOneWidget);
    expect(find.text('Water'), findsNothing);
    await tapBed(tester, _bed);
    expect((await stored())['3_3']!['waterings'], 1);
    await close(tester);
  });

  testWidgets('a plant keeps its growth when it moves', (tester) async {
    const data = {
      'kind': 'strawberry',
      'waterings': 4,
      'lastWatered': '2026-01-02',
    };
    await beds().doc('3_3').set(data);
    await pumpGarden(tester);
    await tapBed(tester, _bed);
    await tester.tap(find.text('Move'));
    await settle(tester);
    await tapBed(tester, _other);
    expect(await stored(), {'5_1': data});

    // The old bed still looks planted here and must not take a seed yet.
    await tester.tap(find.text('Lavender'));
    await settle(tester);
    await tapBed(tester, _bed);
    expect((await stored()).keys, ['5_1']);

    await letMascotWork(tester);
    await tester.tap(find.text('Lavender'));
    await settle(tester);
    await tapBed(tester, _bed);
    expect((await stored()).keys, unorderedEquals(['3_3', '5_1']));
    await close(tester);
  });

  testWidgets('a double tap on a seed plants it once', (tester) async {
    await pumpGarden(tester);
    await tapBed(tester, _bed);
    await tester.tap(find.text('Lavender'));
    await tester.tap(find.text('Lavender'), warnIfMissed: false);
    await settle(tester);
    await tapBed(tester, _other);
    expect((await stored()).keys, ['3_3']);
    await close(tester);
  });

  testWidgets('a double tap on Water waters once', (tester) async {
    await pumpGarden(tester);
    await tester.tap(find.text('Lavender'));
    await settle(tester);
    await tapBed(tester, _bed);
    await tapBed(tester, _bed);
    await letMascotWork(tester);
    await tester.tap(find.text('Water'));
    await tester.tap(find.text('Water'), warnIfMissed: false);
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect((await stored())['3_3']!['waterings'], 1);
    await close(tester);
  });

  testWidgets('a new plant takes no water or move until it is planted', (
    tester,
  ) async {
    await pumpGarden(tester);
    await tester.tap(find.text('Lavender'));
    await settle(tester);
    await tapBed(tester, _bed);
    await tapBed(tester, _bed);
    expect(actionOf(tester, 'Water'), isNull);
    expect(actionOf(tester, 'Move'), isNull);

    await letMascotWork(tester);
    expect(actionOf(tester, 'Water'), isNotNull);
    expect(actionOf(tester, 'Move'), isNotNull);
    await close(tester);
  });

  testWidgets('a plant can get water again the next day', (tester) async {
    await beds().doc('3_3').set({
      'kind': 'lavender',
      'waterings': 1,
      'lastWatered': '2026-01-02',
    });
    now = DateTime(2026, 1, 3, 12);
    await pumpGarden(tester);
    expect(
      find.text('Tap a plant with a water drop to water it'),
      findsOneWidget,
    );
    await tapBed(tester, _bed);
    expect((await stored())['3_3']!['lastWatered'], '2026-01-03');
    await close(tester);
  });

  testWidgets('a garden left open over midnight wants water again', (
    tester,
  ) async {
    await beds().doc('3_3').set({
      'kind': 'lavender',
      'waterings': 1,
      'lastWatered': '2026-01-02',
    });
    now = DateTime(2026, 1, 2, 23, 59);
    await pumpGarden(tester);
    await tapBed(tester, _bed);
    expect((await stored())['3_3']!['waterings'], 1);
    now = DateTime(2026, 1, 3, 0, 1);
    await tester.pump(const Duration(minutes: 2));
    await settle(tester);
    await tester.tap(find.text('Water'));
    await settle(tester);
    expect((await stored())['3_3'], {
      'kind': 'lavender',
      'waterings': 2,
      'lastWatered': '2026-01-03',
    });
    await close(tester);
  });

  testWidgets('a save that fails tells the user and returns the seed', (
    tester,
  ) async {
    final repository = _MockGardenRepository();
    when(
      () => repository.watch(_uid),
    ).thenAnswer((_) => Stream.value(const {}));
    when(
      () => repository.plant(_uid, _bed, PlantKind.lavender),
    ).thenAnswer((_) async => throw StateError('refused'));
    await pumpGarden(tester, repository: repository);
    await tester.tap(find.text('Lavender'));
    await settle(tester);
    await tapBed(tester, _bed);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Lavender'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a watering that fails tells the user and can go again', (
    tester,
  ) async {
    const GardenPlant dry = (
      kind: PlantKind.lavender,
      waterings: 1,
      lastWatered: '2026-01-01',
    );
    final repository = _MockGardenRepository();
    when(
      () => repository.watch(_uid),
    ).thenAnswer((_) => Stream.value({_bed: dry}));
    when(
      () => repository.water(_uid, _bed, dry, '2026-01-02'),
    ).thenAnswer((_) async => throw StateError('refused'));
    await pumpGarden(tester, repository: repository);
    await tapBed(tester, _bed);
    expect(find.byType(SnackBar), findsOneWidget);
    await letMascotWork(tester);
    expect(actionOf(tester, 'Water'), isNotNull);
    await close(tester);
  });

  testWidgets('Close and a tap beside the beds both clear the choice', (
    tester,
  ) async {
    await beds().doc('3_3').set({'kind': 'lavender', 'waterings': 0});
    await pumpGarden(tester);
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
    await close(tester);
  });

  testWidgets('a chosen seed can go back without a shift of the garden', (
    tester,
  ) async {
    await pumpGarden(tester);
    final before = tester.getRect(find.byType(GardenScene));
    expect(find.text('Cancel'), findsNothing);
    await tester.tap(find.text('Lavender'));
    await settle(tester);
    expect(tester.getRect(find.byType(GardenScene)), before);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(find.text('Choose a seed to plant'), findsOneWidget);
    await tapBed(tester, _bed);
    expect(await stored(), isEmpty);
    await close(tester);
  });

  testWidgets('the panel never calls new dry plants watered', (tester) async {
    await beds().doc('1_1').set({'kind': 'lavender', 'waterings': 0});
    await beds().doc('3_1').set({'kind': 'sunflower', 'waterings': 0});
    await pumpGarden(tester);
    for (final bed in const [(x: 1, y: 1), (x: 3, y: 1)]) {
      await tapBed(tester, bed);
    }
    await tester.tap(find.byType(CloseButton));
    await letMascotWork(tester);
    await tester.tap(find.text('Strawberry'));
    await settle(tester);
    await tapBed(tester, _bed);
    expect(find.byType(GardenAtRest), findsNothing);
    expect(
      find.text('Tap a plant with a water drop to water it'),
      findsOneWidget,
    );
    await close(tester);
  });

  group('with every plant watered', () {
    Future<void> plantAll(int waterings) async {
      for (final (bed, kind) in [
        ('1_1', 'lavender'),
        ('3_1', 'sunflower'),
        ('5_1', 'strawberry'),
      ]) {
        await beds().doc(bed).set({
          'kind': kind,
          'waterings': kind == 'sunflower' ? waterings : 5,
          'lastWatered': '2026-01-02',
        });
      }
    }

    testWidgets('the panel looks ahead and invites a butterfly', (
      tester,
    ) async {
      await plantAll(4);
      await pumpGarden(tester);
      expect(
        find.text(
          "Everything is watered. Your sunflower grows with tomorrow's water!",
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Log Action'));
      verify(() => router.push<Object?>(appRoutes.actionLog)).called(1);
      expect(
        tester.widget<GardenScene>(find.byType(GardenScene)).butterflies,
        0,
      );
      await close(tester);
    });

    testWidgets('the panel claims no growth that takes longer', (tester) async {
      await plantAll(3);
      await pumpGarden(tester);
      expect(
        find.text('Everything is watered. See you tomorrow!'),
        findsOneWidget,
      );
      await close(tester);
    });

    testWidgets('the text counts the butterflies that show', (tester) async {
      await plantAll(5);
      await pumpGarden(tester, logged: 9);
      expect(find.textContaining('5 butterflies'), findsOneWidget);
      await close(tester);
    });

    testWidgets('butterflies answer the eco actions of today', (tester) async {
      await plantAll(5);
      await pumpGarden(tester, logged: 2);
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
      await close(tester);
    });
  });

  testWidgets('a move can be cancelled', (tester) async {
    await beds().doc('3_3').set({
      'kind': 'lavender',
      'waterings': 1,
      'lastWatered': '2026-01-02',
    });
    await pumpGarden(tester);
    await tapBed(tester, _bed);
    await tester.tap(find.text('Move'));
    await settle(tester);
    expect(
      find.text(
        'Tap a flowerbed to move your lavender there. It keeps its growth.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(find.byType(SeedTray), findsOneWidget);
    expect((await stored()).keys, ['3_3']);
    await close(tester);
  });

  testWidgets('with reduced motion, a plant shows at once', (tester) async {
    await beds().doc('3_3').set({'kind': 'lavender', 'waterings': 0});
    await pumpGarden(tester, still: true);
    await tapBed(tester, _bed);
    expect(find.textContaining('Young plant'), findsOneWidget);
    await settle(tester, 20);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await close(tester);
  });

  testWidgets('a screen reader can choose, plant and water', (tester) async {
    final semantics = tester.ensureSemantics();
    await beds().doc('1_1').set({'kind': 'lavender', 'waterings': 0});
    await pumpGarden(tester);
    expect(
      find.bySemanticsLabel('Flowerbed 1: Lavender, Seedling. Ready for water'),
      findsOneWidget,
    );
    tester.semantics.tap(find.semantics.byLabel('Empty flowerbed 5'));
    await settle(tester);
    tester.semantics.tap(find.semantics.byLabel('Sunflower seed'));
    await settle(tester);
    expect((await stored()).keys, containsAll(['1_1', '3_3']));
    tester.semantics.tap(
      find.semantics.byLabel(
        'Flowerbed 1: Lavender, Seedling. Ready for water',
      ),
    );
    await settle(tester);
    expect((await stored())['1_1']!['waterings'], 1);
    await close(tester);
    semantics.dispose();
  });

  testWidgets('a screen reader reads the beds in order', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpGarden(tester);
    final labels = tester.semantics.simulatedAccessibilityTraversal().map(
      (node) => node.label,
    );
    expect(labels.where((label) => label.startsWith('Empty flowerbed')), [
      for (var number = 1; number <= gardenBeds.length; number++)
        'Empty flowerbed $number',
    ]);
    await close(tester);
    semantics.dispose();
  });

  testWidgets('beds with nothing to do are off for a screen reader', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    for (final (bed, kind) in [
      ('1_1', 'lavender'),
      ('3_1', 'sunflower'),
      ('5_1', 'strawberry'),
    ]) {
      await beds().doc(bed).set({'kind': kind, 'waterings': 0});
    }
    await pumpGarden(tester);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Empty flowerbed 5')),
      isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
    );
    expect(
      tester.getSemantics(
        find.bySemanticsLabel('Tap a plant with a water drop to water it'),
      ),
      isSemantics(isLiveRegion: true),
    );
    await close(tester);
    semantics.dispose();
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
    await close(tester);
  });

  for (final language in ['en', 'ja', 'es']) {
    for (final (width, textScale) in [
      (320.0, 1.0),
      (320.0, 2.0),
      (393.0, 1.3),
    ]) {
      testWidgets('fits $language at $width, text x$textScale', (tester) async {
        await beds().doc('3_3').set({'kind': 'strawberry', 'waterings': 1});
        await pumpGarden(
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
        await close(tester);
      });
    }
  }
}
