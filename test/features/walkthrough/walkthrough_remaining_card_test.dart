import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/features/settings/data/models/user_settings_model.dart';
import 'package:seed_app/features/settings/data/repositories/settings_repository.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';

import '../../helpers/test_helpers.dart';
import 'walkthrough_test_support.dart';

/// Applies writes locally, but the server never acknowledges them.
class _OfflineSettingsRepository extends SettingsRepository {
  _OfflineSettingsRepository({required super.firestore});

  Future<void> _unacknowledged(Future<void> write) {
    unawaited(write);
    return Completer<void>().future;
  }

  @override
  Future<void> markWalkthroughFound(String uid, String itemId) =>
      _unacknowledged(super.markWalkthroughFound(uid, itemId));

  @override
  Future<void> resetWalkthrough(String uid) =>
      _unacknowledged(super.resetWalkthrough(uid));
}

void main() {
  Widget build(
    Stream<UserSettingsModel> settings, {
    Locale locale = const Locale('en'),
    ThemeData? theme,
    bool hasMascot = true,
    bool hasNewEvolution = false,
    bool eggPending = false,
  }) => createTestWidget(
    scaffold: true,
    locale: locale,
    theme: theme,
    overrides: walkthroughOverrides(
      settings: settings,
      hasMascot: hasMascot,
      hasNewEvolution: hasNewEvolution,
      eggPending: eggPending,
    ),
    child: const SingleChildScrollView(child: WalkthroughRemainingCard()),
  );

  testWidgets('lists only what is left, and shrinks as items are found', (
    tester,
  ) async {
    final settings = StreamController<UserSettingsModel>();
    addTearDown(settings.close);
    await tester.pumpWidget(build(settings.stream));

    settings.add(settingsWith([WalkthroughItem.intro]));
    await tester.pumpAndSettle();
    expect(find.text('THINGS TO FIND'), findsOneWidget);
    expect(find.text('0/8'), findsOneWidget);
    expect(find.byIcon(Icons.radio_button_unchecked), findsNWidgets(8));

    settings.add(settingsWith([WalkthroughItem.intro, WalkthroughItem.quiz]));
    await tester.pumpAndSettle();
    expect(find.text('1/8'), findsOneWidget);
    expect(find.text('Play Higher or lower'), findsNothing);
    expect(find.text('Track your progress'), findsOneWidget);

    settings.add(settingsWith(WalkthroughItem.values));
    await tester.pumpAndSettle();
    expect(find.byType(Card), findsNothing);
  });

  for (final (name, settings) in [
    ('before the intro', const UserSettingsModel()),
    (
      'after a skip',
      UserSettingsModel(
        walkthroughFound: [WalkthroughItem.intro.name, walkthroughSkipped],
      ),
    ),
  ]) {
    testWidgets('is hidden $name', (tester) async {
      await tester.pumpWidget(build(Stream.value(settings)));
      await tester.pumpAndSettle();
      expect(find.byType(Card), findsNothing);
    });
  }

  for (final (name, hasMascot, hasNewEvolution, eggPending) in [
    ('without a mascot', false, false, false),
    ('while an evolution waits', true, true, false),
    ('while an egg waits', true, false, true),
  ]) {
    testWidgets('is hidden $name', (tester) async {
      await tester.pumpWidget(
        build(
          Stream.value(settingsWith([WalkthroughItem.intro])),
          hasMascot: hasMascot,
          hasNewEvolution: hasNewEvolution,
          eggPending: eggPending,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Card), findsNothing);
    });
  }

  group('offline', () {
    final card = find.descendant(
      of: find.byType(WalkthroughRemainingCard),
      matching: find.byType(Card),
    );
    late FakeFirebaseFirestore firestore;

    Future<void> store(List<String> found) async {
      firestore = FakeFirebaseFirestore();
      await firestore
          .collection(AppConstants.collectionUsers)
          .doc(walkthroughTestUid)
          .set({
            'uid': walkthroughTestUid,
            AppConstants.fieldSettings: {
              AppConstants.fieldWalkthroughFound: found,
            },
          });
    }

    /// Starts the app afresh on the stored data, on the page of [item].
    Future<void> open(WidgetTester tester, WalkthroughItem item) async {
      await flushOverlayTimers(tester);
      final repository = _OfflineSettingsRepository(firestore: firestore);
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          locale: const Locale('en'),
          overrides: [
            ...walkthroughOverrides(
              settings: repository.watchSettings(walkthroughTestUid),
              firestore: firestore,
              analytics: RecordingWalkthroughAnalytics(),
            ),
            settingsRepositoryProvider.overrideWithValue(repository),
          ],
          child: WarmUser(
            child: WalkthroughTrigger(
              item: item,
              child: const WalkthroughRemainingCard(),
            ),
          ),
        ),
      );
      await settleWrites(tester);
    }

    for (final (name, found, count) in [
      ('finished', [for (final i in WalkthroughItem.values) i.name], null),
      ('skipped', ['intro', 'quiz', walkthroughSkipped], null),
      ('half-done', ['intro', 'quiz', 'sdg'], '2/8'),
    ]) {
      testWidgets('replay restarts a $name tour', (tester) async {
        sizeViewport(tester);
        await store(found);
        await open(tester, WalkthroughItem.intro);
        expect(card, count == null ? findsNothing : findsOneWidget);
        if (count != null) expect(find.text(count), findsOneWidget);

        final container = ProviderScope.containerOf(
          tester.element(find.byType(WalkthroughRemainingCard)),
        );
        unawaited(container.read(settingsProvider.notifier).resetWalkthrough());
        await settleWrites(tester);
        await pumpUntilFound(tester, find.byType(WalkthroughOverlay));
        expect(card, findsNothing);

        await tester.tap(find.text('Next'));
        await settleWrites(tester);
        await tester.tap(find.text("Let's go"));
        await settleWrites(tester);
        expect(find.byType(WalkthroughOverlay), findsNothing);
        expect(find.text('0/8'), findsOneWidget);
        await flushOverlayTimers(tester);
      });
    }

    testWidgets('its skip button ends the tour', (tester) async {
      sizeViewport(tester);
      await store(['intro', 'sdg']);
      await open(tester, WalkthroughItem.intro);
      await tester.tap(find.text('Skip the tour'));
      await settleWrites(tester);
      expect(card, findsNothing);
      expect(await foundInFirestore(firestore, walkthroughTestUid), [
        'intro',
        'sdg',
        walkthroughSkipped,
      ]);
      await flushOverlayTimers(tester);
    });

    testWidgets('finds survive a restart, unread explanations do not', (
      tester,
    ) async {
      sizeViewport(tester);
      await store(['intro', 'sdg']);
      await open(tester, WalkthroughItem.quiz);
      await pumpUntilFound(tester, find.byType(WalkthroughOverlay));
      expect(find.text('1/8'), findsOneWidget);
      await tester.tap(find.text('Got it'));
      await settleWrites(tester);
      expect(find.byType(WalkthroughOverlay), findsNothing);
      expect(find.text('2/8'), findsOneWidget);

      await open(tester, WalkthroughItem.progress);
      await pumpUntilFound(tester, find.byType(WalkthroughOverlay));
      expect(find.text('2/8'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await settleWrites(tester);
      expect(find.textContaining('Impact:'), findsOneWidget);

      await open(tester, WalkthroughItem.progress);
      await pumpUntilFound(tester, find.byType(WalkthroughOverlay));
      expect(find.text('2/8'), findsOneWidget);
      expect(find.textContaining('Calendar:'), findsOneWidget);
      await flushOverlayTimers(tester);
    });
  });

  stressWidthLayoutTests(
    (locale, theme) => build(
      Stream.value(settingsWith([WalkthroughItem.intro])),
      locale: locale,
      theme: theme,
    ),
    act: (_, _) async => expect(find.text('0/8'), findsOneWidget),
  );
}
