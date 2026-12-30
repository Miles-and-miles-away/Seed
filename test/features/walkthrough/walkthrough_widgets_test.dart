import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:seed_app/app/app_bottom_nav.dart';
import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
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
const _titles = [
  "Hi, I'm Pip",
  'Log what you do',
  'One challenge a day',
  'More to explore',
];

/// Applies writes locally, but the server never acknowledges them.
class _OfflineSettingsRepository extends SettingsRepository {
  _OfflineSettingsRepository({required super.firestore});

  @override
  Future<void> markWalkthroughFound(String uid, List<String> itemIds) {
    unawaited(super.markWalkthroughFound(uid, itemIds));
    return Completer<void>().future;
  }
}

/// The parts of Home that the walkthrough lights up, in their places. The
/// challenge starts below the fold of a small phone.
class _Home extends StatelessWidget {
  const _Home();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SingleChildScrollView(
      child: Column(
        children: [
          const SizedBox(width: double.infinity),
          SizedBox(key: WalkthroughTarget.mascot.key, width: 200, height: 300),
          const SizedBox(height: 250),
          SizedBox(
            key: WalkthroughTarget.challenge.key,
            width: 300,
            height: 100,
          ),
          const SizedBox(height: 900),
        ],
      ),
    ),
    bottomNavigationBar: AppBottomNav(
      currentIndex: 0,
      onTabSelected: (_) {},
      onActionPressed: () {},
    ),
  );
}

void main() {
  late FakeFirebaseFirestore firestore;
  late RecordingWalkthroughAnalytics analytics;
  late ValueNotifier<bool> onScreen;

  setUpAll(loadTestFonts);

  setUp(() {
    firestore = FakeFirebaseFirestore();
    analytics = RecordingWalkthroughAnalytics();
    onScreen = ValueNotifier(true);
    addTearDown(onScreen.dispose);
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
  }) async {
    sizeViewport(tester, size: size);
    tester.platformDispatcher
      ..textScaleFactorTestValue = textScale
      ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
        disableAnimations: still,
      );
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final repository = _OfflineSettingsRepository(firestore: firestore);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => ValueListenableBuilder(
            valueListenable: onScreen,
            builder: (_, enabled, child) =>
                TickerMode(enabled: enabled, child: child!),
            child: const WarmUser(child: WalkthroughTrigger(child: _Home())),
          ),
        ),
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

  void expectLit(WidgetTester tester, WalkthroughTarget target) {
    final lit = tester.getRect(find.byKey(target.key)).inflate(spacingXs);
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

  group('the tour', () {
    testWidgets('has four steps, each with its light, then ends', (
      tester,
    ) async {
      await store([]);
      final haptics = recordHaptics(tester);
      await pumpHome(tester);

      final place = tester.getRect(card);
      final next = tester.getRect(find.byType(FilledButton));
      for (final (page, target) in WalkthroughTarget.values.indexed) {
        expect(
          tester
              .widget<Opacity>(
                find.ancestor(
                  of: find.text(_titles[page]),
                  matching: find.byType(Opacity),
                ),
              )
              .opacity,
          1,
        );
        expectLit(tester, target);
        expect(tester.getRect(card), place, reason: 'step $page');
        if (page < 3) {
          expect(tester.getRect(find.byType(FilledButton)), next);
          expect(
            tester.getRect(find.byKey(target.key)).bottom <= place.top ||
                tester.getRect(find.byKey(target.key)).top >= place.bottom,
            isTrue,
            reason: 'the card covers step $page',
          );
          await tap(tester, 'Next');
        }
      }
      expect(haptics, isEmpty);
      expect(find.text('Skip').hitTestable(), findsNothing);
      await tap(tester, "Let's go");

      expect(overlay, findsNothing);
      expect(await stored(), ['tour', 'garden']);
      expect(analytics.events, ['completed']);
    });

    testWidgets('one tap on Skip ends it, with the news of today', (
      tester,
    ) async {
      await store([]);
      await pumpHome(tester);
      await tap(tester, 'Skip');

      expect(overlay, findsNothing);
      expect(await stored(), [walkthroughSkipped, 'garden']);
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
      expect(await stored(), [walkthroughSkipped, 'garden']);
    });

    testWidgets('the light glides, and a fast second tap skips no step', (
      tester,
    ) async {
      await store([]);
      await pumpHome(tester);
      await tester.tap(find.text('Next'));
      await tester.pump();
      await tester.pump(durationMedium ~/ 2);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expectLit(tester, WalkthroughTarget.action);
      await tap(tester, 'Skip');
    });

    testWidgets('without motion each step is there at once', (tester) async {
      await store([]);
      await pumpHome(tester, still: true, size: const Size(320, 568));
      await tester.tap(find.text('Next'));
      await tester.pump();
      expectLit(tester, WalkthroughTarget.action);
      await tap(tester, 'Skip');
    });

    testWidgets('scrolls to the challenge and back', (tester) async {
      await store([]);
      await pumpHome(tester, size: const Size(320, 568));
      final home = homeScroll(tester);
      await tap(tester, 'Next');
      expect(home.position.pixels, 0);
      await tap(tester, 'Next');
      expect(home.position.pixels, greaterThan(0));
      expectLit(tester, WalkthroughTarget.challenge);
      final challenge = find.byKey(WalkthroughTarget.challenge.key);
      expect(
        tester.getTopLeft(card).dy - tester.getBottomLeft(challenge).dy,
        spacingLg,
      );
      await tap(tester, 'Next');
      expect(home.position.pixels, 0);
      await tap(tester, "Let's go");
    });

    testWidgets('starts and ends at the top of Home', (tester) async {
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
      expect(home.position.pixels, 0);
      expectLit(tester, WalkthroughTarget.mascot);

      await tap(tester, 'Next');
      await tap(tester, 'Next');
      expect(home.position.pixels, greaterThan(0));
      await tap(tester, 'Skip');
      expect(home.position.pixels, 0);
    });

    testWidgets('the light follows a part that moves', (tester) async {
      await store([]);
      await pumpHome(tester);
      await tap(tester, 'Next');
      await tap(tester, 'Next');
      final home = homeScroll(tester).position;
      home.jumpTo(home.pixels - 40);
      await tester.pumpAndSettle();
      expectLit(tester, WalkthroughTarget.challenge);
      await tap(tester, 'Skip');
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
      for (var i = 0; i < 3; i++) {
        await tap(tester, '次へ');
        expect(tester.getRect(card), place);
      }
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
      await tap(tester, 'Skip');
      semantics.dispose();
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
      expect(await stored(), ['intro', 'quiz', 'garden']);
      expect(analytics.events, ['found:garden']);
    });

    testWidgets('goes away for good with No thanks', (tester) async {
      await store([walkthroughSkipped]);
      await pumpHome(tester);
      await tap(tester, 'No thanks');

      expect(overlay, findsNothing);
      expect(find.byType(_Home), findsOneWidget);
      expect(await stored(), [walkthroughSkipped, 'garden']);
      expect(analytics.events, ['found:garden_$walkthroughSkipped']);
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
      await store(['intro', 'garden']);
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
