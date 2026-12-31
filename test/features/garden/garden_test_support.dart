import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/app_theme.dart';
import 'package:seed_app/features/actions/actions.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/explore/explore.dart';
import 'package:seed_app/features/garden/data/garden_repository.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/garden.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_purchase.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_map.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_scene.dart';
import 'package:seed_app/features/mascot/data/models/mascot_model.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_image.dart';
import 'package:seed_app/features/settings/data/models/user_settings_model.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';
import 'package:seed_app/shared/providers/analytics_providers.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';
import 'package:seed_app/shared/services/analytics_service.dart';

import '../../helpers/test_helpers.dart';

const gardenTestUid = 'u1';
const threeSeeds = {'sunflower': 1, 'lavender': 1, 'strawberry': 1};

/// The garden field of a magic drop that waits in [bed].
Map<String, Object> magicDropOn(
  String bed,
  String kind, {
  String day = '2026-01-02',
}) => {
  'magicDrop': {'day': day, 'bed': bed, 'kind': kind},
};

class RecordingAnalytics implements AnalyticsService {
  final List<String> events = [];

  @override
  Future<void> logShopItemPurchased({
    required String itemId,
    required String itemType,
    required int pointsSpent,
  }) async => events.add('bought $itemType $itemId for $pointsSpent');

  @override
  Future<void> logSeedPlanted({required String kind}) async =>
      events.add('planted $kind');

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

/// Explore, the garden and the shop on their real routes, over a fake
/// database that answers like the server.
class GardenHarness {
  final FakeFirebaseFirestore firestore = FakeFirebaseFirestore();
  DateTime now = DateTime(2026, 1, 2, 12);
  bool offline = false;
  final RecordingAnalytics analytics = RecordingAnalytics();

  DocumentReference<Map<String, dynamic>> get user =>
      firestore.collection('users').doc(gardenTestUid);

  DocumentReference<Map<String, dynamic>> get garden =>
      user.collection('garden').doc('state');

  Future<void> haveGarden(Map<String, Object> fields) =>
      garden.set(fields, SetOptions(merge: true));

  Future<void> haveBed(
    String id,
    String kind, {
    int waterings = 1,
    String lastWatered = '2026-01-01',
  }) => haveGarden({
    'beds': {
      id: {'kind': kind, 'waterings': waterings, 'lastWatered': lastWatered},
    },
  });

  Future<Map<String, dynamic>> storedMap(String field) async =>
      (await garden.get()).data()?[field] as Map<String, dynamic>? ?? {};

  Future<Map<String, dynamic>> bag() => storedMap('seeds');

  Future<Map<String, Map<String, dynamic>>> beds() async =>
      (await storedMap('beds')).cast();

  Future<int> spent() async =>
      (await user.get()).data()?['pointsSpent'] as int? ?? 0;

  Future<void> pump(
    WidgetTester tester, {
    String? route,
    Size size = const Size(390, 844),
    Locale locale = const Locale('en'),
    Brightness brightness = Brightness.light,
    double textScale = 1,
    bool still = false,
    bool screenReader = false,
    GardenRepository? repository,
    int logged = 0,
    String lastActionDay = '',
    int points = 0,
    Map<String, int> actionCounts = const {},
    Map<String, Object> bag = const {'welcomed': true, 'seeds': threeSeeds},
    List<WalkthroughItem> toFind = const [],
    bool skippedTour = false,
    int onDevice = 0,
    List<String> discovered = const [],
    DateTime? birth,
    (String, int) drawn = ('seed', 2),
    Stream<Map<String, dynamic>?> Function()? userData,
    List<Override> overrides = const [],
  }) async {
    await user.set({
      'points': points,
      'categoryActionCounts': actionCounts,
    }, SetOptions(merge: true));
    if (bag.isNotEmpty) await haveGarden(bag);
    sizeViewport(tester, size: size);
    final router = GoRouter(
      initialLocation: route ?? appRoutes.garden,
      routes: [
        GoRoute(
          path: appRoutes.explore,
          builder: (_, _) => const ExploreScreen(),
          routes: [
            GoRoute(
              path: 'garden',
              builder: (_, state) => GardenScreen(
                seed: PlantKind.values
                    .asNameMap()[state.uri.queryParameters['plant']],
              ),
              routes: [
                GoRoute(
                  path: 'shop',
                  builder: (_, _) => const GardenShopScreen(),
                  routes: [
                    GoRoute(
                      path: 'seed/:kind',
                      builder: (_, state) => GardenSeedScreen(
                        kind: PlantKind.values.byName(
                          state.pathParameters['kind']!,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: appRoutes.actionLog,
          builder: (_, state) => Text(
            [
              'the action log',
              ?state.uri.queryParameters['category'],
            ].join(': '),
          ),
        ),
        GoRoute(
          path: appRoutes.mascotSelection,
          builder: (_, _) => const Text('the mascots'),
        ),
      ],
    );
    addTearDown(router.dispose);
    final mascot = MascotModel(
      id: 'm',
      speciesId: 'seed',
      name: 'Pip',
      createdAt: birth,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          languageStoreOverride(),
          ...outboxOverrides(),
          firestoreProvider.overrideWithValue(firestore),
          userOverride(
            AppUserModel(
              uid: gardenTestUid,
              email: 'e',
              mascots: [mascot],
              activeMascotId: mascot.id,
              ecodexDiscovered: discovered,
              lastActionDay: lastActionDay,
              points: onDevice,
            ),
          ),
          userIdProvider.overrideWithValue(gardenTestUid),
          currentUserDataProvider.overrideWith(
            (_) => userData == null
                ? user.snapshots().map((doc) => doc.data())
                : userData(),
          ),
          if (repository != null)
            gardenRepositoryProvider.overrideWithValue(repository),
          clockProvider.overrideWithValue(() => now),
          analyticsServiceProvider.overrideWithValue(analytics),
          offlineProbeProvider.overrideWithValue(() async => offline),
          userSettingsProvider.overrideWith(
            (_) => Stream.value(
              UserSettingsModel(
                walkthroughFound: [
                  for (final item in WalkthroughItem.values)
                    if (!toFind.contains(item)) item.name,
                  if (skippedTour) walkthroughSkipped,
                ],
              ),
            ),
          ),
          hasMascotProvider.overrideWithValue(true),
          hasNewEvolutionProvider.overrideWithValue(false),
          shouldShowEggDiscoveryProvider.overrideWithValue(false),
          activeMascotProvider.overrideWith((_) => Stream.value(mascot)),
          activeMascotAssetPathProvider.overrideWithValue(
            drawnMascotPath(drawn.$1, drawn.$2),
          ),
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
          ...overrides,
        ],
        child: MaterialApp.router(
          routerConfig: router,
          debugShowCheckedModeBanner: false,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: locale,
          theme: appTheme(brightness),
          darkTheme: appTheme(Brightness.dark),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations:
                  still || MediaQuery.disableAnimationsOf(context),
              accessibleNavigation:
                  screenReader || MediaQuery.accessibleNavigationOf(context),
              textScaler: TextScaler.linear(textScale),
            ),
            child: child!,
          ),
        ),
      ),
    );
    await settle(tester);
  }
}

/// Lets writes, routes and sheets finish. The garden itself never settles.
Future<void> settle(WidgetTester tester, [int frames = 6]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// The mascot needs a few seconds for each task.
Future<void> letMascotWork(WidgetTester tester) => settle(tester, 200);

/// The day provider holds a midnight timer and a resume listener.
Future<void> closeGarden(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 5));
}

/// How many images [run] makes.
Future<int> newImages(Future<void> Function() run) async {
  final before = ui.Image.onCreate;
  var count = 0;
  ui.Image.onCreate = (_) => count++;
  await run().whenComplete(() => ui.Image.onCreate = before);
  return count;
}

/// Where the camera shows [point] of the scene.
Offset onScreen(WidgetTester tester, Offset Function(GardenView view) point) {
  final finder = find.byType(GardenScene);
  final GardenScene(:camera, :world) = tester.widget(finder);
  final view = GardenView.fit(tester.getSize(finder), world);
  return tester.getTopLeft(finder) +
      (point(view) - camera.value.topLeft) * camera.zoom;
}

/// Taps a bed, once the camera shows it.
Future<void> tapBed(WidgetTester tester, GardenTile bed) async {
  Offset at() => onScreen(tester, (view) => view.bedCentre(bed));
  final scene = tester.getRect(find.byType(GardenScene));
  if (!scene.deflate(kMinInteractiveDimension).contains(at())) {
    tester
        .widget<GardenScene>(find.byType(GardenScene))
        .camera
        .lookAt(Offset(bed.x.toDouble(), bed.y.toDouble()));
    await settle(tester, 30);
  }
  await tester.tapAt(at());
  await settle(tester);
}

/// Opens the shop like a tap on the hut, wherever the camera is.
void tapHut(WidgetTester tester) =>
    tester.widget<GardenScene>(find.byType(GardenScene)).onShop();

/// The bed on the map, by the words of a screen reader.
Finder mapBed(String label) => find.descendant(
  of: find.byType(GardenMap),
  matching: find.byWidgetPredicate(
    (widget) => widget is Semantics && widget.properties.label == label,
  ),
);

/// Taps a bed on the map, which opens around the mascot.
Future<void> tapMapBed(WidgetTester tester, String label) async {
  final map = tester.getRect(find.byType(GardenMap));
  final away = map.center - tester.getCenter(mapBed(label));
  if (!map.deflate(kMinInteractiveDimension / 2).contains(map.center - away)) {
    await tester.dragFrom(map.center, away);
    await settle(tester);
  }
  await tester.tap(mapBed(label));
}

VoidCallback? actionOf(WidgetTester tester, String label) => tester
    .widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text(label),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    )
    .onPressed;
