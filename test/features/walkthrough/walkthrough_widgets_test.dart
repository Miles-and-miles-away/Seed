import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:seed_app/app/app_bottom_nav.dart';
import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/core/theme/app_theme.dart';
import 'package:seed_app/features/settings/data/models/user_settings_model.dart';
import 'package:seed_app/features/settings/data/repositories/settings_repository.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';

import '../../helpers/test_helpers.dart';
import 'walkthrough_test_support.dart';

const _uid = walkthroughTestUid;
const _phone = Size(390, 844);
const _titles = ["Hi, I'm Pip", '4 things to find'];
const _found = {
  WalkthroughItem.action: 'Log a sustainable action',
  WalkthroughItem.challenge: 'Do a daily challenge',
  WalkthroughItem.explore: 'Explore the mini games',
  WalkthroughItem.garden: 'Tend the garden',
};
const _explorePath = '/explore-page';

/// Applies writes locally, but the server never acknowledges them, or
/// [refuses] them.
class _OfflineSettingsRepository extends SettingsRepository {
  _OfflineSettingsRepository({required super.firestore, this.refuses = false});

  final bool refuses;

  @override
  Future<void> markWalkthroughFound(String uid, List<String> itemIds) {
    if (refuses) return Future.error(Exception('refused'));
    unawaited(super.markWalkthroughFound(uid, itemIds));
    return Completer<void>().future;
  }

  @override
  Future<void> resetWalkthrough(String uid) {
    unawaited(super.resetWalkthrough(uid));
    return Completer<void>().future;
  }
}

/// The parts of Home that the walkthrough lights up, in their places. The
/// challenge starts below the fold of a small phone.
class _Home extends StatelessWidget {
  const _Home(this.challengeHeight, this.onNavTap);

  final ValueNotifier<double> challengeHeight;
  final VoidCallback onNavTap;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SingleChildScrollView(
      child: Column(
        children: [
          const SizedBox(width: double.infinity),
          const SizedBox(height: 120),
          SizedBox.square(key: WalkthroughTarget.mascot.key, dimension: 160),
          const WalkthroughProgress(),
          const SizedBox(height: 270),
          ValueListenableBuilder(
            valueListenable: challengeHeight,
            builder: (_, height, _) => WalkthroughFind(
              item: WalkthroughItem.challenge,
              child: SizedBox(
                key: WalkthroughTarget.challenge.key,
                width: 300,
                height: height,
              ),
            ),
          ),
          const SizedBox(height: 900),
        ],
      ),
    ),
    bottomNavigationBar: AppBottomNav(
      currentIndex: 0,
      onTabSelected: (_) => onNavTap(),
      onActionPressed: onNavTap,
    ),
  );
}

/// Explore, with a garden card as high as the real one.
class _Explore extends StatelessWidget {
  const _Explore();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(spacingLg),
      child: Column(
        children: [
          WalkthroughFind(
            item: WalkthroughItem.garden,
            child: SizedBox(
              key: WalkthroughTarget.garden.key,
              width: double.infinity,
              height: 96,
            ),
          ),
          const SizedBox(height: 900),
        ],
      ),
    ),
    bottomNavigationBar: AppBottomNav(
      currentIndex: null,
      onTabSelected: (_) {},
      onActionPressed: () {},
    ),
  );
}

void main() {
  late FakeFirebaseFirestore firestore;
  late RecordingWalkthroughAnalytics analytics;
  late ValueNotifier<bool> onScreen;
  late ValueNotifier<double> challengeHeight;
  late int navTaps;

  setUpAll(loadTestFonts);

  setUp(() {
    navTaps = 0;
    firestore = FakeFirebaseFirestore();
    analytics = RecordingWalkthroughAnalytics();
    onScreen = ValueNotifier(true);
    addTearDown(onScreen.dispose);
    challengeHeight = ValueNotifier(100);
    addTearDown(challengeHeight.dispose);
  });

  Future<void> store(List<String> found) =>
      firestore.collection(AppConstants.collectionUsers).doc(_uid).set({
        'uid': _uid,
        AppConstants.fieldSettings: {AppConstants.fieldWalkthroughFound: found},
      });

  Future<List<String>> stored() => foundInFirestore(firestore, _uid);

  Future<void> pumpHome(
    WidgetTester tester, {
    Size size = _phone,
    double textScale = 1,
    bool still = false,
    Locale locale = const Locale('en'),
    Stream<UserSettingsModel>? settings,
    bool refuses = false,
    List<Override> overrides = const [],
  }) async {
    sizeViewport(tester, size: size);
    tester.platformDispatcher
      ..textScaleFactorTestValue = textScale
      ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
        disableAnimations: still,
      );
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final repository = _OfflineSettingsRepository(
      firestore: firestore,
      refuses: refuses,
    );
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => ValueListenableBuilder(
            valueListenable: onScreen,
            builder: (_, enabled, child) =>
                TickerMode(enabled: enabled, child: child!),
            child: WarmUser(
              child: WalkthroughTrigger(
                child: _Home(challengeHeight, () => navTaps++),
              ),
            ),
          ),
        ),
        GoRoute(path: _explorePath, builder: (_, _) => const _Explore()),
        GoRoute(
          path: appRoutes.garden,
          builder: (_, _) => const Scaffold(body: Text('the garden')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      createTestWidget(
        locale: locale,
        theme: appTheme(Brightness.light),
        router: router,
        overrides: [
          ...walkthroughOverrides(
            settings: settings ?? repository.watchSettings(_uid),
            firestore: firestore,
            analytics: analytics,
          ),
          settingsRepositoryProvider.overrideWithValue(repository),
          ...overrides,
        ],
        child: const SizedBox.shrink(),
      ),
    );
    await pumpUntilFound(tester, find.byType(WalkthroughOverlay));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
    await settleWrites(tester);
  }

  final overlay = find.byType(WalkthroughOverlay);
  final card = find.descendant(
    of: overlay,
    matching: find.byWidgetPredicate(
      (w) => w is Material && w.borderRadius == borderRadiusXl,
    ),
  );

  ScrollableState homeScroll(WidgetTester tester) => tester.state(
    find.descendant(of: find.byType(_Home), matching: find.byType(Scrollable)),
  );

  void expectClear(WidgetTester tester, WalkthroughTarget target) => expect(
    tester.getRect(card).overlaps(tester.getRect(find.byKey(target.key))),
    isFalse,
    reason: 'the card covers the ${target.name}',
  );

  void expectLit(WidgetTester tester, WalkthroughTarget target) {
    final lit = tester.getRect(find.byKey(target.key));
    final paint = find.descendant(
      of: overlay,
      matching: find.byWidgetPredicate(
        (w) =>
            w is CustomPaint &&
            w.painter.runtimeType.toString() == '_ScrimPainter',
      ),
    );
    expect(
      tester.renderObject(paint),
      paints
        ..path(
          includes: [lit.topLeft - const Offset(2, -20)],
          excludes: [lit.center],
        )
        ..rrect(
          rrect: borderRadiusLg.toRRect(
            lit.intersect(Offset.zero & tester.view.physicalSize),
          ),
        ),
    );
  }

  /// The part that glows for [item].
  Finder glow(WalkthroughItem item) => find.descendant(
    of: find.byWidgetPredicate((w) => w is WalkthroughFind && w.item == item),
    matching: find.byType(AbsorbPointer),
  );

  Future<void> toExplore(WidgetTester tester) async {
    unawaited(
      GoRouter.of(tester.element(find.byType(_Home))).push(_explorePath),
    );
    await tester.pumpAndSettle();
  }

  Future<void> toHome(WidgetTester tester) async {
    GoRouter.of(tester.element(find.byType(_Explore))).pop();
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, WalkthroughItem item) async {
    await tester.ensureVisible(glow(item));
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getTopLeft(glow(item)) + const Offset(20, 20));
    await tester.pumpAndSettle();
  }

  group('the hello', () {
    testWidgets('has two steps over the mascot, then starts the hunt', (
      tester,
    ) async {
      await store([]);
      final haptics = recordHaptics(tester);
      await pumpHome(tester);

      final place = tester.getRect(card);
      final next = tester.getRect(find.byType(FilledButton));
      for (final (page, title) in _titles.indexed) {
        expect(
          tester
              .widget<Opacity>(
                find.ancestor(
                  of: find.text(title),
                  matching: find.byType(Opacity),
                ),
              )
              .opacity,
          1,
        );
        expectLit(tester, WalkthroughTarget.mascot);
        expectClear(tester, WalkthroughTarget.mascot);
        expect(tester.getRect(card), place, reason: 'step $page');
        if (page == 0) {
          expect(tester.getRect(find.byType(FilledButton)), next);
          await tap(tester, 'Next');
        }
      }
      for (final title in _found.values) {
        expect(find.text(title), findsOneWidget);
      }
      expect(haptics, isEmpty);
      expect(find.byType(AbsorbPointer).evaluate(), isNotEmpty);
      await tap(tester, "Let's go");

      expect(overlay, findsNothing);
      expect(await stored(), [walkthroughWelcomed]);
      expect(analytics.events, ['found:$walkthroughWelcomed']);
      expect(find.text('0 of 4 found'), findsOneWidget);
    });

    testWidgets('one tap on Skip ends it, with the news of today', (
      tester,
    ) async {
      await store([]);
      await pumpHome(tester);
      await tap(tester, 'Skip');

      expect(overlay, findsNothing);
      expect(await stored(), [walkthroughSkipped, 'gardenNews']);
      expect(analytics.events, ['found:$walkthroughSkipped']);
    });

    testWidgets('system back skips it and stays on Home', (tester) async {
      await store([]);
      await pumpHome(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await settleWrites(tester);

      expect(overlay, findsNothing);
      expect(find.byType(_Home), findsOneWidget);
      expect(await stored(), [walkthroughSkipped, 'gardenNews']);
    });

    testWidgets('without motion each step is there at once', (tester) async {
      final platform = tester.platformDispatcher
        ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
          disableAnimations: true,
        );
      addTearDown(platform.clearAccessibilityFeaturesTestValue);
      await store([]);
      await pumpHome(tester, still: true, size: const Size(320, 568));
      await tester.tap(find.text('Next'));
      await tester.pump();
      final title = find.ancestor(
        of: find.text(_titles[1]),
        matching: find.byType(Opacity),
      );
      expect(tester.widget<Opacity>(title).opacity, 1);
      await tester.pump(const Duration(milliseconds: 100));
      // A fast second tap does not end it.
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(overlay, findsOneWidget);
      await tap(tester, 'Skip');
    });

    testWidgets('each step starts at the top of a text that scrolls', (
      tester,
    ) async {
      await store([]);
      await pumpHome(tester, size: const Size(320, 568), textScale: 3);
      final text = tester
          .state<ScrollableState>(
            find.descendant(of: card, matching: find.byType(Scrollable)),
          )
          .position;
      expect(text.maxScrollExtent, greaterThan(0));
      await tester.drag(find.text(_titles[0]), const Offset(0, -60));
      await tester.pumpAndSettle();
      expect(text.pixels, greaterThan(0));
      await tap(tester, 'Next');
      expect(text.pixels, 0);
      await tap(tester, 'Skip');
    });

    testWidgets('scrolls back to the mascot, and ends at the top of Home', (
      tester,
    ) async {
      final settings = StreamController<UserSettingsModel>();
      addTearDown(settings.close);
      await store([]);
      await pumpHome(
        tester,
        size: const Size(320, 568),
        settings: settings.stream,
      );
      final home = homeScroll(tester);
      home.position.jumpTo(200);
      settings.add(const UserSettingsModel());
      await tester.pumpAndSettle();
      expect(home.position.pixels, lessThan(200));
      expectLit(tester, WalkthroughTarget.mascot);
      expectClear(tester, WalkthroughTarget.mascot);

      await tap(tester, 'Skip');
      expect(home.position.pixels, 0);
    });

    testWidgets('texts of unequal length keep the card in place', (
      tester,
    ) async {
      await store([]);
      await pumpHome(tester, locale: const Locale('ja'), textScale: 1.3);
      final heights = {
        for (final step in tester.renderObjectList<RenderBox>(
          find.descendant(of: card, matching: find.byType(Opacity)),
        ))
          step.size.height,
      };
      expect(heights.length, greaterThan(1));
      final place = tester.getRect(card);
      await tap(tester, '次へ');
      expect(tester.getRect(card), place);
      await tap(tester, 'はじめる');
    });

    testWidgets('a screen reader hears one step at a time', (tester) async {
      final semantics = tester.ensureSemantics();
      await store([]);
      await pumpHome(tester);
      final live = find.semantics.byPredicate(
        (node) => node.flagsCollection.isLiveRegion,
      );
      expect(live.evaluate().single.label, contains(_titles[0]));
      await tap(tester, 'Next');
      expect(live.evaluate().single.label, contains(_titles[1]));
      expect(find.bySemanticsLabel('Step 2 of 2'), findsOneWidget);
      await tap(tester, 'Skip');
      semantics.dispose();
    });
  });

  group('the hunt', () {
    testWidgets('each glowing part explains itself once, in any order', (
      tester,
    ) async {
      await store([walkthroughWelcomed]);
      await pumpHome(tester);
      const order = [
        WalkthroughItem.explore,
        WalkthroughItem.challenge,
        WalkthroughItem.action,
        WalkthroughItem.garden,
      ];
      for (final (i, item) in order.indexed) {
        expect(find.text('$i of 4 found'), findsOneWidget);
        if (item == WalkthroughItem.garden) await toExplore(tester);
        await open(tester, item);
        expect(find.text(_found[item]!), findsOneWidget);
        expectLit(tester, item.target);
        expectClear(tester, item.target);
        await tap(tester, 'Got it');
        expect(overlay, findsNothing);
        expect(glow(item), findsNothing);
      }
      await toHome(tester);
      expect(navTaps, 0);
      expect(find.textContaining('of 4 found'), findsNothing);
      expect(await stored(), [
        walkthroughWelcomed,
        'explore',
        'challenge',
        'action',
        'garden',
        'tour',
        'gardenNews',
      ]);
      expect(analytics.events, [
        'found:explore',
        'found:challenge',
        'found:action',
        'found:garden',
        'completed',
      ]);
      await tester.tap(find.byIcon(Icons.explore_outlined));
      expect(navTaps, 1);
    });

    testWidgets('two quick taps open one card', (tester) async {
      await store([walkthroughWelcomed]);
      await pumpHome(tester);
      final part = tester.widget<GestureDetector>(
        find
            .descendant(
              of: find.widgetWithIcon(WalkthroughFind, Icons.explore_outlined),
              matching: find.byType(GestureDetector),
            )
            .first,
      );
      // Both taps in one frame, before the first card covers the part.
      part.onTap!();
      part.onTap!();
      await tester.pumpAndSettle();
      await tap(tester, 'Got it');
      expect(overlay, findsNothing);
      expect(analytics.events, ['found:explore']);
    });

    testWidgets('finds nothing when something else closes the card', (
      tester,
    ) async {
      await store([walkthroughWelcomed]);
      await pumpHome(tester);
      await open(tester, WalkthroughItem.explore);
      Navigator.of(tester.element(overlay)).pop();
      await tester.pumpAndSettle();
      await settleWrites(tester);
      expect(await stored(), [walkthroughWelcomed]);
      expect(analytics.events, isEmpty);
    });

    testWidgets('goes on where it was after a restart', (tester) async {
      await store([walkthroughWelcomed, 'action']);
      await pumpHome(tester);
      expect(overlay, findsNothing);
      expect(find.text('1 of 4 found'), findsOneWidget);
      expect(glow(WalkthroughItem.action), findsNothing);
      expect(glow(WalkthroughItem.explore), findsOneWidget);
    });

    testWidgets('Skip ends it, with the news of today', (tester) async {
      await store([walkthroughWelcomed]);
      await pumpHome(tester);
      await tap(tester, 'Skip');
      for (final item in WalkthroughItem.finds) {
        expect(glow(item), findsNothing);
      }
      expect(overlay, findsNothing);
      expect(await stored(), [
        walkthroughWelcomed,
        walkthroughSkipped,
        'gardenNews',
      ]);
      expect(analytics.events, ['found:$walkthroughSkipped']);
    });

    testWidgets('a screen reader opens a part by its name', (tester) async {
      final semantics = tester.ensureSemantics();
      await store([walkthroughWelcomed]);
      await pumpHome(tester);
      tester.semantics.tap(find.semantics.byLabel('Explore the mini games'));
      await tester.pumpAndSettle();
      expect(overlay, findsOneWidget);
      await tap(tester, 'Got it');
      semantics.dispose();
    });

    testWidgets('without motion the gold stands still', (tester) async {
      await store([walkthroughWelcomed]);
      await pumpHome(tester, still: true);
      expect(glow(WalkthroughItem.action), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('the light moves in the same frame as a scroll', (
      tester,
    ) async {
      await store([walkthroughWelcomed]);
      await pumpHome(tester, size: const Size(375, 667));
      await open(tester, WalkthroughItem.challenge);
      final home = homeScroll(tester).position;
      home.jumpTo(home.pixels - 20);
      await tester.pump();

      final edge = tester
          .getRect(find.byKey(WalkthroughTarget.challenge.key))
          .topCenter;
      final pixel = await tester.runAsync(() async {
        final image = await captureImage(
          tester.element(find.byType(Navigator)),
        );
        final bytes = (await image.toByteData())!;
        final row = edge.dy.floor() - 1;
        final at = (row * image.width + edge.dx.floor()) * 4;
        image.dispose();
        return [for (var i = 0; i < 3; i++) bytes.getUint8(at + i)];
      });
      final gold = AppColors.gold.toARGB32();
      expect(pixel, [gold >> 16 & 0xff, gold >> 8 & 0xff, gold & 0xff]);
      await tap(tester, 'Got it');
    });

    testWidgets('lifts a challenge that grows, and drops one that shrinks', (
      tester,
    ) async {
      await store([walkthroughWelcomed]);
      await pumpHome(tester, size: const Size(375, 667));
      await open(tester, WalkthroughItem.challenge);
      final before = homeScroll(tester).position.pixels;

      challengeHeight.value = 200;
      await tester.pumpAndSettle();
      expect(homeScroll(tester).position.pixels, greaterThan(before));
      expectLit(tester, WalkthroughTarget.challenge);
      expectClear(tester, WalkthroughTarget.challenge);

      challengeHeight.value = 100;
      await tester.pumpAndSettle();
      expect(homeScroll(tester).position.pixels, before);
      await tap(tester, 'Got it');
    });

    testWidgets('a challenge taller than the screen shows its top', (
      tester,
    ) async {
      challengeHeight.value = 700;
      await store([walkthroughWelcomed]);
      await pumpHome(tester, size: const Size(320, 568));
      await open(tester, WalkthroughItem.challenge);
      final challenge = find.byKey(WalkthroughTarget.challenge.key);
      expect(tester.getTopLeft(challenge).dy, spacingLg);
      await tap(tester, 'Got it');
    });

    testWidgets('the garden goes to the top of Explore, under its bar', (
      tester,
    ) async {
      await store([walkthroughWelcomed]);
      await pumpHome(tester);
      await toExplore(tester);
      final explore =
          tester
              .state<ScrollableState>(
                find.descendant(
                  of: find.byType(_Explore),
                  matching: find.byType(Scrollable),
                ),
              )
              .position
            ..jumpTo(60);
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(200, 80));
      await tester.pumpAndSettle();
      expect(find.text('Tend the garden'), findsOneWidget);
      expect(explore.pixels, 0);
      expectLit(tester, WalkthroughTarget.garden);
      expectClear(tester, WalkthroughTarget.garden);
      await tap(tester, 'Got it');
    });

    testWidgets('the light follows a part that moves', (tester) async {
      await store([walkthroughWelcomed]);
      await pumpHome(tester);
      await open(tester, WalkthroughItem.challenge);
      final home = homeScroll(tester).position;
      home.jumpTo(home.pixels - 40);
      await tester.pumpAndSettle();
      expectLit(tester, WalkthroughTarget.challenge);
      await tap(tester, 'Got it');
    });
  });

  group('a new feature', () {
    testWidgets('shows once to a user of the older tour and opens', (
      tester,
    ) async {
      await store(['intro', 'quiz']);
      await pumpHome(tester);
      expect(find.text('New: our garden'), findsOneWidget);
      expectLit(tester, WalkthroughTarget.explore);
      await tap(tester, 'Visit the garden');

      expect(find.text('the garden'), findsOneWidget);
      expect(overlay, findsNothing);
      expect(await stored(), ['intro', 'quiz', 'gardenNews']);
      expect(analytics.events, ['found:gardenNews']);
    });

    testWidgets('goes away for good with No thanks', (tester) async {
      await store([walkthroughSkipped]);
      await pumpHome(tester);
      await tap(tester, 'No thanks');

      expect(overlay, findsNothing);
      expect(find.byType(_Home), findsOneWidget);
      expect(await stored(), [walkthroughSkipped, 'gardenNews']);
      expect(analytics.events, ['found:gardenNews_$walkthroughSkipped']);
    });

    testWidgets('shows one at each start, the oldest first', (tester) async {
      // Another item stands in for a second feature.
      final secondFeature = nextWalkthroughItemProvider.overrideWith((ref) {
        final found = ref.watch(walkthroughFoundProvider);
        return found == null
            ? null
            : WalkthroughItem.next(
                found,
                news: const [
                  WalkthroughItem.gardenNews,
                  WalkthroughItem.explore,
                ],
              );
      });
      await store(['tour']);
      await pumpHome(tester, overrides: [secondFeature]);
      expect(find.text('New: our garden'), findsOneWidget);
      await tap(tester, 'Visit the garden');
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('the garden'), findsOneWidget);
      expect(overlay, findsNothing);
      expect(await stored(), ['tour', 'gardenNews']);
      GoRouter.of(tester.element(find.text('the garden'))).go('/');
      await tester.pumpAndSettle();
      expect(overlay, findsNothing);
      await flushOverlayTimers(tester);

      await pumpHome(tester, overrides: [secondFeature]);
      expect(find.text(_found[WalkthroughItem.explore]!), findsOneWidget);
      await flushOverlayTimers(tester);
    });

    testWidgets('leaves the tour free to replay after a tab out of it', (
      tester,
    ) async {
      await store(['intro']);
      await pumpHome(tester);
      await tap(tester, 'Visit the garden');
      GoRouter.of(tester.element(find.text('the garden'))).go('/');
      await tester.pumpAndSettle();
      expect(overlay, findsNothing);

      await store([]);
      await tester.pumpAndSettle();
      expect(find.text(_titles[0]), findsOneWidget);
      await tap(tester, 'Skip');
    });
  });

  group('the trigger', () {
    testWidgets('shows nothing to a user who knows it all', (tester) async {
      await store(['intro', 'gardenNews']);
      await pumpHome(tester);
      expect(overlay, findsNothing);
    });

    testWidgets('waits off screen, and starts again after a reset', (
      tester,
    ) async {
      final settings = StreamController<UserSettingsModel>();
      addTearDown(settings.close);
      await store([]);
      onScreen.value = false;
      await pumpHome(tester, settings: settings.stream);
      settings.add(const UserSettingsModel());
      await tester.pumpAndSettle();
      expect(overlay, findsNothing);

      onScreen.value = true;
      await tester.pumpAndSettle();
      expect(overlay, findsOneWidget);
      await tap(tester, 'Skip');
      expect(overlay, findsNothing);

      settings.add(settingsWith(WalkthroughItem.values));
      await tester.pumpAndSettle();
      expect(overlay, findsNothing);
      settings.add(const UserSettingsModel());
      await tester.pumpAndSettle();
      expect(overlay, findsOneWidget);
      await tap(tester, 'Skip');
    });

    testWidgets('replays while the server is out of reach', (tester) async {
      await store([]);
      await pumpHome(tester);
      await tap(tester, 'Next');
      await tap(tester, 'Skip');
      expect(await stored(), [walkthroughSkipped, 'gardenNews']);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(_Home)),
      );
      unawaited(container.read(settingsProvider.notifier).resetWalkthrough());
      await tester.pumpAndSettle();
      expect(find.text(_titles[0]), findsOneWidget);
      await tap(tester, 'Skip');
      expect(overlay, findsNothing);
      expect(await stored(), [walkthroughSkipped, 'gardenNews']);
    });

    testWidgets('does not come back when the server refuses the save', (
      tester,
    ) async {
      final settings = StreamController<UserSettingsModel>();
      addTearDown(settings.close);
      await store([]);
      await pumpHome(tester, settings: settings.stream, refuses: true);
      settings.add(const UserSettingsModel());
      await tester.pumpAndSettle();
      await tap(tester, 'Skip');

      settings.add(settingsWith(WalkthroughItem.values));
      await tester.pumpAndSettle();
      settings.add(const UserSettingsModel());
      await tester.pumpAndSettle();
      expect(overlay, findsNothing);
    });

    testWidgets('saves nothing when something else closes the card', (
      tester,
    ) async {
      await store([]);
      await pumpHome(tester);
      onScreen.value = false;
      await tester.pump();
      Navigator.of(tester.element(overlay)).pop();
      await tester.pumpAndSettle();
      await settleWrites(tester);
      expect(await stored(), isEmpty);
      expect(analytics.events, isEmpty);

      onScreen.value = true;
      await tester.pumpAndSettle();
      expect(overlay, findsOneWidget);
      await tap(tester, 'Skip');
    });

    testWidgets('waits for a celebration, and for Home after it', (
      tester,
    ) async {
      final settings = StreamController<UserSettingsModel>();
      addTearDown(settings.close);
      await store([]);
      await pumpHome(tester, settings: settings.stream);
      late VoidCallback dismiss;
      unawaited(
        showCelebrationOverlay(tester.element(find.byType(_Home)), (onDismiss) {
          dismiss = onDismiss;
          return const SizedBox.expand();
        }),
      );
      await tester.pumpAndSettle();
      settings.add(const UserSettingsModel());
      await tester.pumpAndSettle();
      expect(overlay, findsNothing);

      onScreen.value = false;
      await tester.pump();
      dismiss();
      await tester.pumpAndSettle();
      expect(overlay, findsNothing);

      onScreen.value = true;
      await tester.pumpAndSettle();
      expect(overlay, findsOneWidget);
      await tap(tester, 'Skip');
    });
  });

  for (final locale in const [Locale('en'), Locale('ja'), Locale('es')]) {
    for (final size in const [Size(320, 568), Size(375, 667), _phone]) {
      testWidgets('leaves what it lights in sight in $locale on $size', (
        tester,
      ) async {
        for (final scale in const [1.3, 2.0, 3.0]) {
          await store([]);
          await pumpHome(tester, size: size, textScale: scale, locale: locale);
          final button = find.descendant(
            of: overlay,
            matching: find.byType(FilledButton),
          );
          for (final item in [
            WalkthroughItem.tour,
            WalkthroughItem.tour,
            ...WalkthroughItem.finds,
          ]) {
            if (item == WalkthroughItem.garden) await toExplore(tester);
            if (item != WalkthroughItem.tour) await open(tester, item);
            expectClear(tester, item.target);
            expect(button.hitTestable(), findsOneWidget);
            await tester.tap(button);
            await tester.pumpAndSettle();
            await settleWrites(tester);
          }
          expect(overlay, findsNothing);
          expect(await stored(), contains('tour'));
          await tester.pumpWidget(const SizedBox.shrink());
        }
      });
    }
    for (final found in const [
      <String>[],
      ['intro'],
    ]) {
      for (final scale in const [1.0, 2.0]) {
        testWidgets('fits a small phone in $locale at text scale $scale, '
            'found: $found', (tester) async {
          await store(found);
          await pumpHome(
            tester,
            size: const Size(320, 568),
            textScale: scale,
            locale: locale,
          );
          final screen = Offset.zero & const Size(320, 568);
          for (final type in [TextButton, FilledButton]) {
            final button = find.descendant(
              of: overlay,
              matching: find.byType(type),
            );
            final rect = tester.getRect(button);
            expect(screen.expandToInclude(rect), screen);
            expect(button.hitTestable(), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
