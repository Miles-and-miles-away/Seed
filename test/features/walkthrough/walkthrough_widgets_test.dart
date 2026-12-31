import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/features/settings/data/models/user_settings_model.dart';
import 'package:seed_app/features/settings/data/repositories/settings_repository.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';
import 'package:seed_app/shared/widgets/confetti_painter.dart';

import '../../helpers/test_helpers.dart';
import 'walkthrough_test_support.dart';

const _uid = walkthroughTestUid;
const _allButQuiz = [
  WalkthroughItem.intro,
  WalkthroughItem.logAction,
  WalkthroughItem.dailyChallenge,
  WalkthroughItem.sdg,
  WalkthroughItem.ecoFact,
  WalkthroughItem.calculators,
  WalkthroughItem.progress,
];

void main() {
  late FakeFirebaseFirestore firestore;
  late SettingsRepository repo;
  late RecordingWalkthroughAnalytics analytics;

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    repo = SettingsRepository(firestore: firestore);
    analytics = RecordingWalkthroughAnalytics();
    await firestore.collection(AppConstants.collectionUsers).doc(_uid).set({
      'uid': _uid,
      AppConstants.fieldSettings: <String, dynamic>{},
    });
  });

  Future<void> seedFound(Iterable<WalkthroughItem> items) async {
    for (final item in items) {
      await repo.markWalkthroughFound(_uid, item.name);
    }
  }

  Widget wrap(Widget child, {Stream<UserSettingsModel>? settings}) =>
      createTestWidget(
        scaffold: true,
        locale: const Locale('en'),
        overrides: walkthroughOverrides(
          settings: settings ?? repo.watchSettings(_uid),
          firestore: firestore,
          analytics: analytics,
        ),
        child: WarmUser(child: child),
      );

  Future<void> pumpTrigger(
    WidgetTester tester,
    WalkthroughItem item, {
    Stream<UserSettingsModel>? settings,
    Size size = const Size(1200, 2400),
  }) async {
    sizeViewport(tester, size: size);
    await tester.pumpWidget(
      wrap(
        WalkthroughTrigger(item: item, child: const Text('screen')),
        settings: settings,
      ),
    );
    await pumpUntilFound(tester, find.byType(WalkthroughOverlay));
  }

  Future<void> tapButton(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pump();
    await tester.pump();
  }

  group('WalkthroughShimmer', () {
    Widget shimmer(Iterable<WalkthroughItem> found, {Widget? child}) => wrap(
      child ??
          const WalkthroughShimmer(
            item: WalkthroughItem.quiz,
            child: Text('anchor'),
          ),
      settings: Stream.value(settingsWith(found)),
    );

    testWidgets('sweeps once, then requests no frames until the gap ends', (
      tester,
    ) async {
      await tester.pumpWidget(shimmer([WalkthroughItem.intro]));
      await tester.pump();
      expect(find.byType(Animate), findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isTrue);

      // Past the sweep: the controller is idle, so nothing asks to paint.
      await tester.pump(const Duration(milliseconds: 1100));
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);

      // The gap ends and the next sweep starts.
      await tester.pump(const Duration(seconds: 1));
      expect(tester.binding.hasScheduledFrame, isTrue);
      await flushOverlayTimers(tester);
    });

    testWidgets('rests after ten sweeps', (tester) async {
      await tester.pumpWidget(shimmer([WalkthroughItem.intro]));
      await tester.pump();
      var sweeps = 0;
      for (var second = 0; second < 40; second++) {
        await tester.pump(const Duration(milliseconds: 1100));
        await tester.pump();
        final resting = !tester.binding.hasScheduledFrame;
        await tester.pump(const Duration(seconds: 1));
        if (resting && tester.binding.hasScheduledFrame) sweeps++;
      }
      expect(sweeps, 9);
      expect(tester.binding.hasScheduledFrame, isFalse);
      await flushOverlayTimers(tester);
    });

    testWidgets('sweeps again when its tab or page is shown again', (
      tester,
    ) async {
      final tab = ValueNotifier(0);
      addTearDown(tab.dispose);
      await tester.pumpWidget(
        shimmer(
          [WalkthroughItem.intro],
          child: ValueListenableBuilder(
            valueListenable: tab,
            builder: (_, index, _) => IndexedStack(
              index: index,
              children: [
                for (var i = 0; i < 2; i++)
                  TickerMode(
                    enabled: i == index,
                    child: i == 0
                        ? const WalkthroughShimmer(
                            item: WalkthroughItem.quiz,
                            child: Text('anchor'),
                          )
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
        ),
      );
      await restSweeps(tester);

      tab.value = 1;
      await tester.pump();
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
      tab.value = 0;
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isTrue);
      await restSweeps(tester);

      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(builder: (_) => const SizedBox.shrink()),
        ),
      );
      await tester.pumpAndSettle();
      navigator.pop();
      await tester.pumpAndSettle();
      // Past the pop: only a sweep's own gap can ask for the next frame.
      await tester.pump(const Duration(seconds: 1));
      expect(tester.binding.hasScheduledFrame, isTrue);
      await flushOverlayTimers(tester);
    });

    testWidgets('is the identity once found, and before the intro', (
      tester,
    ) async {
      await tester.pumpWidget(
        shimmer([WalkthroughItem.intro, WalkthroughItem.quiz]),
      );
      await tester.pump();
      expect(find.byType(Animate), findsNothing);
      expect(find.text('anchor'), findsOneWidget);

      await tester.pumpWidget(shimmer(const []));
      await tester.pump();
      expect(find.byType(Animate), findsNothing);
    });

    testWidgets('one of orItems keeps the sweep while only it is pending', (
      tester,
    ) async {
      const both = WalkthroughShimmer(
        item: WalkthroughItem.calculators,
        orItems: [WalkthroughItem.quiz],
        child: Text('anchor'),
      );
      await tester.pumpWidget(shimmer(_allButQuiz, child: both));
      await tester.pump();
      expect(find.byType(Animate), findsOneWidget);
      await flushOverlayTimers(tester);

      await tester.pumpWidget(
        shimmer([..._allButQuiz, WalkthroughItem.quiz], child: both),
      );
      await tester.pump();
      expect(find.byType(Animate), findsNothing);
      expect(find.text('anchor'), findsOneWidget);
    });

    testWidgets('draws a static border under reduced motion', (tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: shimmer([WalkthroughItem.intro]),
        ),
      );
      await tester.pump();
      expect(find.byType(Animate), findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox && w.position == DecorationPosition.foreground,
        ),
        findsOneWidget,
      );
    });
  });

  group('WalkthroughTrigger', () {
    testWidgets('pops once, marks the item found, then stays quiet', (
      tester,
    ) async {
      await seedFound([WalkthroughItem.intro]);
      final haptics = recordHaptics(tester);
      late StateSetter rebuild;
      sizeViewport(tester);
      await tester.pumpWidget(
        wrap(
          StatefulBuilder(
            builder: (_, setState) {
              rebuild = setState;
              return const WalkthroughTrigger(
                item: WalkthroughItem.quiz,
                child: Text('screen'),
              );
            },
          ),
        ),
      );
      await pumpUntilFound(tester, find.byType(WalkthroughOverlay));
      expect(haptics, isEmpty);

      rebuild(() {});
      await tester.pump();
      await tester.pump();
      expect(find.byType(WalkthroughOverlay), findsOneWidget);

      await tapButton(tester, 'Got it');
      expect(find.byType(WalkthroughOverlay), findsNothing);
      await settleWrites(tester);
      expect(await foundInFirestore(firestore, _uid), ['intro', 'quiz']);
      expect(analytics.events, ['found:quiz']);
      await flushOverlayTimers(tester);
    });

    testWidgets('does nothing when the item is already found', (tester) async {
      await seedFound([WalkthroughItem.intro, WalkthroughItem.quiz]);
      sizeViewport(tester);
      await tester.pumpWidget(
        wrap(
          const WalkthroughTrigger(
            item: WalkthroughItem.quiz,
            child: Text('screen'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final container = ProviderScope.containerOf(
        tester.element(find.text('screen')),
      );
      expect(container.read(walkthroughFoundProvider), {'intro', 'quiz'});
      expect(find.byType(WalkthroughOverlay), findsNothing);
    });

    testWidgets('waits while offstage and re-arms after a reset', (
      tester,
    ) async {
      final settings = StreamController<UserSettingsModel>();
      final onstage = ValueNotifier(false);
      addTearDown(settings.close);
      addTearDown(onstage.dispose);
      sizeViewport(tester);
      await tester.pumpWidget(
        wrap(
          ValueListenableBuilder<bool>(
            valueListenable: onstage,
            builder: (_, enabled, _) => TickerMode(
              enabled: enabled,
              child: const WalkthroughTrigger(
                item: WalkthroughItem.quiz,
                child: Text('screen'),
              ),
            ),
          ),
          settings: settings.stream,
        ),
      );
      settings.add(settingsWith([WalkthroughItem.intro]));
      await tester.pump();
      await tester.pump();
      expect(find.byType(WalkthroughOverlay), findsNothing);

      onstage.value = true;
      await pumpUntilFound(tester, find.byType(WalkthroughOverlay));

      await tapButton(tester, 'Got it');
      settings.add(settingsWith([WalkthroughItem.intro, WalkthroughItem.quiz]));
      await tester.pump();
      expect(find.byType(WalkthroughOverlay), findsNothing);

      settings.add(settingsWith([WalkthroughItem.intro]));
      await pumpUntilFound(tester, find.byType(WalkthroughOverlay));
      expect(find.byType(WalkthroughOverlay), findsOneWidget);
      await flushOverlayTimers(tester);
    });

    testWidgets('a screen reader hears each page', (tester) async {
      final semantics = tester.ensureSemantics();
      await seedFound([WalkthroughItem.intro]);
      await pumpTrigger(tester, WalkthroughItem.calculators);

      Future<void> fadeIn() async {
        for (var i = 0; i < 3; i++) {
          await tester.pump(durationSlow);
        }
      }

      final live = find.semantics.byPredicate(
        (node) => node.flagsCollection.isLiveRegion,
      );
      await fadeIn();
      final first = live.evaluate().single.label;
      await tapButton(tester, 'Next');
      await fadeIn();
      final second = live.evaluate().single.label;

      expect(first, isNotEmpty);
      expect(second, isNotEmpty);
      expect(second, isNot(first));
      semantics.dispose();
      await flushOverlayTimers(tester);
    });

    for (final still in const [false, true]) {
      testWidgets('an arrow scrolls on, reduced motion: $still', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        tester.platformDispatcher
          ..textScaleFactorTestValue = 2
          ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
            disableAnimations: still,
          );
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await seedFound([WalkthroughItem.intro]);
        await pumpTrigger(
          tester,
          WalkthroughItem.sdg,
          size: const Size(320, 568),
        );
        await tester.pump();
        while (find.text('Next').evaluate().isNotEmpty) {
          await tapButton(tester, 'Next');
        }
        for (var i = 0; i < 5; i++) {
          await tester.pump(durationNormal);
        }

        final arrow = find.byIcon(Icons.arrow_downward);
        expect(arrow, findsOneWidget);
        final view = find.descendant(
          of: find.byType(WalkthroughOverlay),
          matching: find.byType(SingleChildScrollView),
        );
        final tappable = find.semantics.byAction(SemanticsAction.tap);
        expect(
          [for (final node in tappable.evaluate()) node.label],
          ['Got it', 'Skip the tour'],
        );
        final strip = find.ancestor(
          of: arrow,
          matching: find.byType(GestureDetector),
        );
        final stripHeight = tester.getSize(strip.first).height;
        expect(stripHeight, greaterThanOrEqualTo(kMinInteractiveDimension));
        final position = tester
            .state<ScrollableState>(
              find.descendant(of: view, matching: find.byType(Scrollable)),
            )
            .position;

        // Beside the arrow, just above the button.
        await tester.tapAt(
          tester.getRect(view).bottomLeft + const Offset(4, -4),
        );
        await tester.pump();
        final step = position.viewportDimension - stripHeight;
        expect(position.pixels, still ? step : 0);
        await tester.pump(durationNormal * 2);
        await tester.pump();
        expect(position.pixels, step);
        expect(find.byType(WalkthroughOverlay), findsOneWidget);

        position.jumpTo(position.maxScrollExtent);
        await tester.pump();
        await tester.pump();
        expect(arrow, findsNothing);
        semantics.dispose();
        await flushOverlayTimers(tester);
      });
    }

    testWidgets('system back does not dismiss the overlay', (tester) async {
      await seedFound([WalkthroughItem.intro]);
      await pumpTrigger(tester, WalkthroughItem.quiz);

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(WalkthroughOverlay), findsOneWidget);
      await flushOverlayTimers(tester);
    });
  });

  group('CelebrationOverlay', () {
    final backdrop = find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.color == Colors.black.withValues(alpha: opacityNearOpaque),
    );

    Future<void> pumpOverlay(WidgetTester tester, {Rect? clearRect}) async {
      sizeViewport(tester, size: const Size(400, 800));
      await tester.pumpWidget(
        MaterialApp(
          home: CelebrationOverlay(clearRect: clearRect, children: const []),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('a clear rect splits the backdrop above and below it', (
      tester,
    ) async {
      const clear = Rect.fromLTRB(0, 100, 400, 180);
      await pumpOverlay(tester, clearRect: clear);

      expect(backdrop, findsNWidgets(2));
      expect(
        tester.getRect(backdrop.first),
        const Rect.fromLTRB(0, 0, 400, 100),
      );
      expect(
        tester.getRect(backdrop.last),
        const Rect.fromLTRB(0, 180, 400, 800),
      );
    });

    testWidgets('without one, a single backdrop covers the screen', (
      tester,
    ) async {
      await pumpOverlay(tester);

      expect(backdrop, findsOneWidget);
      expect(tester.getRect(backdrop), const Rect.fromLTRB(0, 0, 400, 800));
    });
  });

  group('WalkthroughOverlay', () {
    testWidgets('steps through pages without the checklist', (tester) async {
      await seedFound([
        WalkthroughItem.intro,
        WalkthroughItem.sdg,
        WalkthroughItem.ecoFact,
      ]);
      await pumpTrigger(tester, WalkthroughItem.calculators);

      await expectCentred(tester, find.text('Next'));
      await tapButton(tester, 'Next');
      await tapButton(tester, 'Next');
      await tapButton(tester, 'Next');
      expect(find.text('Got it'), findsOneWidget);
      expect(find.text('THINGS TO FIND'), findsNothing);
      expect(find.byType(TimedConfettiLayer), findsNothing);

      await tapButton(tester, 'Got it');
      await flushOverlayTimers(tester);
    });

    for (final still in const [false, true]) {
      testWidgets('an arrow scrolls on, reduced motion: $still', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        tester.platformDispatcher
          ..textScaleFactorTestValue = 2
          ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
            disableAnimations: still,
          );
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await seedFound([WalkthroughItem.intro]);
        await pumpTrigger(
          tester,
          WalkthroughItem.sdg,
          size: const Size(320, 568),
        );
        await tester.pump();
        while (find.text('Next').evaluate().isNotEmpty) {
          await tapButton(tester, 'Next');
        }
        for (var i = 0; i < 5; i++) {
          await tester.pump(durationNormal);
        }

        final arrow = find.byIcon(Icons.arrow_downward);
        expect(arrow, findsOneWidget);
        final view = find.descendant(
          of: find.byType(WalkthroughOverlay),
          matching: find.byType(SingleChildScrollView),
        );
        final tappable = find.semantics.byAction(SemanticsAction.tap);
        expect(
          [for (final node in tappable.evaluate()) node.label],
          ['Got it', 'Skip the tour'],
        );
        final strip = find.ancestor(
          of: arrow,
          matching: find.byType(GestureDetector),
        );
        expect(
          tester.getSize(strip.first).height,
          greaterThanOrEqualTo(kMinInteractiveDimension),
        );
        final position = tester
            .state<ScrollableState>(
              find.descendant(of: view, matching: find.byType(Scrollable)),
            )
            .position;

        // Beside the arrow, just above the button.
        await tester.tapAt(
          tester.getRect(view).bottomLeft + const Offset(4, -4),
        );
        await tester.pump();
        final step =
            position.viewportDimension - tester.getSize(strip.first).height;
        expect(position.pixels, still ? step : 0);
        await tester.pump(durationNormal * 2);
        await tester.pump();
        expect(position.pixels, step);
        expect(find.byType(WalkthroughOverlay), findsOneWidget);

        position.jumpTo(position.maxScrollExtent);
        await tester.pump();
        await tester.pump();
        expect(arrow, findsNothing);
        semantics.dispose();
        await flushOverlayTimers(tester);
      });
    }

    testWidgets('the last item ends with confetti and a completed event', (
      tester,
    ) async {
      await seedFound([..._allButQuiz, WalkthroughItem.garden]);
      await pumpTrigger(tester, WalkthroughItem.quiz);

      expect(find.text('Next'), findsOneWidget);
      await tapButton(tester, 'Next');
      expect(find.textContaining("That's everything"), findsOneWidget);
      expect(find.byType(TimedConfettiLayer), findsOneWidget);
      expect(find.text('THINGS TO FIND'), findsNothing);
      expect(find.text('Skip the tour'), findsNothing);

      await tapButton(tester, 'Got it');
      expect(find.byType(WalkthroughOverlay), findsNothing);
      await settleWrites(tester);
      expect(analytics.events, ['found:quiz', 'completed']);
      await flushOverlayTimers(tester);
    });

    testWidgets("the intro greets by name, ends on Let's go, ticks nothing", (
      tester,
    ) async {
      await pumpTrigger(tester, WalkthroughItem.intro);
      await pumpUntilFound(tester, find.textContaining("Hi, I'm Pip"));

      expect(find.textContaining("Hi, I'm Pip"), findsOneWidget);
      expect(find.text('Pip'), findsOneWidget);
      await tapButton(tester, 'Next');
      expect(find.text("Let's go"), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsNothing);
      expect(find.byIcon(Icons.radio_button_unchecked), findsNWidgets(8));

      await tapButton(tester, "Let's go");
      expect(find.byType(WalkthroughOverlay), findsNothing);
      await settleWrites(tester);
      expect(await foundInFirestore(firestore, _uid), ['intro']);
      await flushOverlayTimers(tester);
    });

    testWidgets('skip ends the tour, and finds nothing', (tester) async {
      final pages = <int?>[];
      sizeViewport(tester);
      await tester.pumpWidget(
        wrap(
          WalkthroughTrigger(
            item: WalkthroughItem.intro,
            onPage: pages.add,
            child: const WalkthroughTrigger(
              item: WalkthroughItem.quiz,
              child: Text('screen'),
            ),
          ),
        ),
      );
      await pumpUntilFound(tester, find.byType(WalkthroughOverlay));

      await tapButton(tester, 'Skip the tour');
      await settleWrites(tester);

      expect(find.byType(WalkthroughOverlay), findsNothing);
      expect(pages.last, isNull);
      expect(await foundInFirestore(firestore, _uid), [walkthroughSkipped]);
      expect(analytics.events, isEmpty);
      await flushOverlayTimers(tester);
    });

    testWidgets('a replayed intro never shows the completion page', (
      tester,
    ) async {
      await seedFound(WalkthroughItem.checklist);
      await pumpTrigger(tester, WalkthroughItem.intro);

      await tapButton(tester, 'Next');
      expect(find.text("Let's go"), findsOneWidget);
      expect(find.byType(TimedConfettiLayer), findsNothing);
      await flushOverlayTimers(tester);
    });
  });
}
