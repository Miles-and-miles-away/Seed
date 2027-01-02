import 'dart:async';
import 'dart:math' as math;

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/helpers.dart';
import 'package:seed_app/core/utils/log_error_message.dart';
import 'package:seed_app/features/actions/data/models/action_log_model.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/presentation/providers/actions_providers.dart';
import 'package:seed_app/features/actions/presentation/utils/handle_action_tap.dart';
import 'package:seed_app/features/actions/presentation/utils/log_reaction.dart';
import 'package:seed_app/features/actions/presentation/widgets/learn_only_info_dialog.dart';
import 'package:seed_app/features/actions/presentation/widgets/points_animation_overlay.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/eco_dex/presentation/providers/eco_dex_providers.dart';
import 'package:seed_app/features/eco_dex/presentation/screens/eco_dex_celebration_screen.dart';
import 'package:seed_app/features/mascot/data/models/egg_model.dart';
import 'package:seed_app/features/mascot/data/models/evolution_stage_model.dart';
import 'package:seed_app/features/mascot/data/models/mascot_model.dart';
import 'package:seed_app/features/mascot/data/models/mascot_species_model.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gesture.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_cheer.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_display.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_image.dart';
import 'package:seed_app/features/progress/presentation/providers/progress_providers.dart';
import 'package:seed_app/features/sdg/data/sdg_goals_loader.dart';
import 'package:seed_app/features/sdg/presentation/providers/sdg_providers.dart';
import 'package:seed_app/features/settings/data/models/user_settings_model.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/features/settings/presentation/widgets/streak_milestone_dialog.dart';
import 'package:seed_app/shared/models/custom_action_model.dart';
import 'package:seed_app/shared/providers/notification_providers.dart';
import 'package:seed_app/shared/services/fcm_service.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';

import '../../../../helpers/test_helpers.dart';
import '../../../eco_dex/eco_dex_fixtures.dart';

/// Stands in for the real notifier: returns [result], or fails with
/// [error], or parks in loading (the in-flight guard case). A [gate]
/// holds the log open; [earlierInFlight] stands for a log before it.
class _FakeActionLog extends ActionLogNotifier {
  ActionLogResult? result;
  Object? error;
  bool stayLoading = false;
  Completer<void>? gate;
  bool earlierInFlight = false;
  var _open = 0;
  final pendingIds = <String>{};
  final calls = <({ActionModel action, String? note, String lang})>[];

  @override
  bool get isBusy => earlierInFlight || _open > 0;

  @override
  bool isPending(String actionId) => pendingIds.contains(actionId);

  @override
  Future<ActionLogResult?> logAction(
    ActionModel action, {
    String? note,
    String languageCode = 'en',
    bool countsAsUnique = true,
    String? uniqueKey,
    CustomAction? customAction,
  }) async {
    calls.add((action: action, note: note, lang: languageCode));
    final gate = this.gate;
    if (gate != null) {
      state = const AsyncValue.loading();
      _open++;
      await gate.future;
      _open--;
      earlierInFlight = false;
    }
    if (stayLoading) {
      state = const AsyncValue.loading();
      return null;
    }
    if (error != null) {
      state = AsyncValue.error(error!, StackTrace.current);
      return null;
    }
    state = AsyncValue.data(result);
    return result;
  }
}

class _MockFcmService extends Mock implements FCMService {}

class _FakeDiscovery extends EcoDexDiscoveryNotifier {
  List<String> newIds = const [];
  int? receivedMinCount;
  bool fails = false;

  @override
  Future<({List<String> unlocked, List<String> claimed})> discoverNewEntries({
    int? minActionsCount,
  }) async {
    receivedMinCount = minActionsCount;
    if (fails) throw Exception('eco-dex evaluation failed');
    return (unlocked: newIds, claimed: newIds);
  }
}

const _uid = 'u';
const _inbox = 'inbox';
const _svg = 'assets/images/mascot/seed_stage1.svg';

const _walk = ActionModel(
  id: 'walk',
  nameEn: 'Walk instead of drive',
  nameJa: '歩く',
  category: 'transport',
  points: 20,
  co2Grams: 500,
  relatedSdgs: ['11'],
);

const _learn = ActionModel(
  id: 'learn',
  nameEn: 'Read about SDGs',
  nameJa: '読む',
  category: 'learning',
  points: 0,
  isLearnOnly: true,
);

final _species = MascotSpeciesModel(
  id: 'seed',
  nameEn: '',
  nameJa: '',
  descriptionEn: '',
  descriptionJa: '',
  evolutionStages: [
    for (final level in [1, 10, 25, 50])
      EvolutionStageModel(level: level, assetPath: '', nameEn: '', nameJa: ''),
  ],
);

ActionLogResult _result({
  int? milestoneWeek,
  bool challengeCompleted = false,
  int newTotalActionsCount = 1,
  int newGoalCount = 1,
  bool queuedOffline = false,
  bool magicDrop = false,
  int newStreakDays = 7,
  int? newMascotLevel,
  bool isLongestStreak = false,
  int? newLevel,
  String? hatchedMascotId,
  int points = 20,
}) => ActionLogResult(
  actionLog: ActionLogModel(
    id: 'log-1',
    actionId: 'walk',
    actionName: 'Walk instead of drive',
    category: 'transport',
    points: points,
    co2Grams: 500,
    loggedAt: DateTime(2026, 6),
  ),
  newStreakDays: newStreakDays,
  newMascotLevel: newMascotLevel,
  isLongestStreak: isLongestStreak,
  crossedMilestoneWeek: milestoneWeek,
  challengeCompleted: challengeCompleted,
  newTotalActionsCount: newTotalActionsCount,
  newGoalCount: newGoalCount,
  queuedOffline: queuedOffline,
  magicDrop: magicDrop,
  newLevel: newLevel,
  hatchedMascotId: hatchedMascotId,
);

/// Rolls [roll] for a chance and draws the first gesture of a pool.
class _Dice implements math.Random {
  const _Dice(this.roll);

  final double roll;

  @override
  double nextDouble() => roll;

  @override
  int nextInt(int max) => 0;

  @override
  bool nextBool() => false;
}

void main() {
  late FakeFirebaseFirestore firestore;
  late _FakeActionLog log;
  late _FakeDiscovery discovery;
  late _MockFcmService fcm;

  setUp(() async {
    logReactionRandom = const _Dice(1);
    firestore = FakeFirebaseFirestore();
    await firestore.collection(AppConstants.collectionUsers).doc(_uid).set({
      'uid': _uid,
      AppConstants.fieldSettings: <String, dynamic>{},
    });
    log = _FakeActionLog();
    discovery = _FakeDiscovery();
    fcm = _MockFcmService();
    when(
      fcm.permissionStatus,
    ).thenAnswer((_) async => AuthorizationStatus.notDetermined);
    when(
      fcm.requestPermissions,
    ).thenAnswer((_) async => AuthorizationStatus.authorized);
  });

  tearDown(resetActionLogClock);

  Future<void> pumpHost(
    WidgetTester tester, {
    ActionModel action = _walk,
    UserSettingsModel settings = const UserSettingsModel(),
    AppUserModel user = const AppUserModel(uid: _uid, email: 'e'),
    String? mascotAsset,
    int? stageLevel,
    bool celebrationPending = false,
    MascotModel? mascot,
  }) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: Consumer(
              builder: (context, ref, _) => ElevatedButton(
                onPressed: () => handleActionTap(
                  context,
                  ref,
                  action: action,
                  languageCode: 'en',
                ),
                child: const Text('tap'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: appRoutes.dailyFact,
          builder: (_, _) => const Scaffold(body: Text(_inbox)),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          languageStoreOverride(),
          firestoreProvider.overrideWithValue(firestore),
          fcmServiceProvider.overrideWithValue(fcm),
          userOverride(user),
          actionLogProvider.overrideWith(() => log),
          ecoDexDiscoveryProvider.overrideWith(() => discovery),
          ecoDexDataProvider.overrideWith(
            (_) async => ecoDexDataFor([ecoDexEntry('forests_01')]),
          ),
          ecoDexAvailableIconsProvider.overrideWith((_) async => <String>{}),
          userSettingsProvider.overrideWith((_) => Stream.value(settings)),
          activeMascotAssetPathProvider.overrideWith((_) => mascotAsset),
          activeStageDataProvider.overrideWith(
            (_) => stageLevel == null
                ? null
                : EvolutionStageModel(
                    level: stageLevel,
                    assetPath: mascotAsset!,
                    nameEn: '',
                    nameJa: '',
                  ),
          ),
          mascotCelebrationPendingProvider.overrideWith(
            (_) => celebrationPending,
          ),
          activeMascotProvider.overrideWith((_) => Stream.value(mascot)),
          activeSpeciesProvider.overrideWith((_) => _species),
          sdgGoalsDataProvider.overrideWith(
            (_) async => const SdgGoalsData(goals: [], goalMap: {}),
          ),
        ],
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    // The shell and SeedApp keep these alive; mirror that here.
    ProviderScope.containerOf(tester.element(find.byType(ElevatedButton)))
      ..listen(currentUserProvider, (_, _) {})
      ..listen(activeMascotProvider, (_, _) {})
      ..listen(userSettingsProvider, (_, _) {});
  }

  /// Pumps frames on the fake clock until [finder] matches (bounded).
  Future<void> pumpUntil(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 20 && finder.evaluate().isEmpty; i++) {
      await tester.pump();
    }
  }

  /// Confirms the dialog, then pumps until [until] appears (or a few
  /// frames when nothing is expected to appear).
  Future<void> tapAndConfirm(WidgetTester tester, {Finder? until}) async {
    await tester.tap(find.text('tap'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    if (until != null) {
      await pumpUntil(tester, until);
    } else {
      for (var i = 0; i < 6; i++) {
        await tester.pump();
      }
    }
  }

  /// Runs out the points overlay, snackbars and cheer timers.
  Future<void> drain(WidgetTester tester) async {
    await tester.pump(durationShowcase);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  }

  testWidgets('learn-only actions open the info dialog and never log', (
    tester,
  ) async {
    await pumpHost(tester, action: _learn);

    await tester.tap(find.text('tap'));
    await tester.pumpAndSettle();

    expect(find.byType(LearnOnlyInfoDialog), findsOneWidget);
    expect(log.calls, isEmpty);
    await tester.tap(find.text('Got It'));
    await tester.pumpAndSettle();
  });

  testWidgets('cancelling the confirmation logs nothing', (tester) async {
    await pumpHost(tester);

    await tester.tap(find.text('tap'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(log.calls, isEmpty);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('confirming logs with the note and celebrates', (tester) async {
    log.result = _result(newTotalActionsCount: 42);
    final haptics = recordHaptics(tester);
    await pumpHost(tester);

    await tester.tap(find.text('tap'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '  used my own bag ');
    await tester.tap(find.text('Confirm'));
    await pumpUntil(tester, find.text('Action logged!'));

    expect(log.calls.single.action, _walk);
    expect(log.calls.single.note, 'used my own bag');
    expect(log.calls.single.lang, 'en');
    expect(haptics, ['HapticFeedbackType.lightImpact']);
    expect(find.text('Action logged!'), findsOneWidget);
    expect(find.byType(PointsAnimationOverlay), findsOneWidget);
    expect(discovery.receivedMinCount, 42);
    expect(find.byType(StreakMilestoneDialog), findsNothing);
    expect(find.byType(EcoDexCelebrationScreen), findsNothing);
    await drain(tester);
  });

  testWidgets('a screen reader hears the points once', (tester) async {
    final semantics = tester.ensureSemantics();
    log.result = _result();
    await pumpHost(tester);
    await tapAndConfirm(tester, until: find.byType(PointsAnimationOverlay));
    await tester.pump(const Duration(milliseconds: 700));

    expect(
      tester.getSemantics(find.text('20 points')),
      isSemantics(label: '20 points', isLiveRegion: true),
    );
    expect(find.textContaining('20 points'), findsOneWidget);
    await drain(tester);
    semantics.dispose();
  });

  testWidgets('a log saved on this device says it will sync', (tester) async {
    log.result = _result(queuedOffline: true);
    await pumpHost(tester);

    await tester.tap(find.text('tap'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    const message =
        'Action logged!\n'
        'Saved on this device. It will sync automatically.';
    await pumpUntil(tester, findMessage(message));

    expect(findMessage(message), findsOneWidget);
    expect(find.byType(PointsAnimationOverlay), findsOneWidget);
    await drain(tester);
  });

  testWidgets('a log that brings a magic drop says so', (tester) async {
    log.result = _result(magicDrop: true);
    await pumpHost(tester);

    await tester.tap(find.text('tap'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    final news = find.text('Your action brought your garden a magic drop!');
    await pumpUntil(tester, find.text('Action logged!'));
    expect(find.text('Action logged!'), findsOneWidget);
    for (var i = 0; i < 20 && news.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }

    expect(news, findsOneWidget);
    await drain(tester);
  });

  testWidgets('a magic drop is said once the celebration closes', (
    tester,
  ) async {
    log.result = _result(magicDrop: true);
    discovery.newIds = ['forests_01'];
    await pumpHost(tester);
    final news = find.text(
      'Your action brought your garden a magic drop!',
      skipOffstage: false,
    );

    await tapAndConfirm(tester, until: find.byType(EcoDexCelebrationScreen));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 500));
      expect(news, findsNothing);
    }
    await tester.tap(find.text('Awesome!'));
    for (var i = 0; i < 20 && news.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }

    expect(news, findsOneWidget);
    await drain(tester);
  });

  group('the sync line under a celebration', () {
    final line = findMessage(
      'Saved on this device. It will sync automatically.',
    );

    Future<void> pumpSeconds(WidgetTester tester, int seconds) async {
      for (var i = 0; i < seconds * 2 && line.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
    }

    testWidgets('shows again once an Eco-Dex celebration closes', (
      tester,
    ) async {
      log.result = _result(queuedOffline: true);
      discovery.newIds = ['forests_01'];
      await pumpHost(tester);

      await tapAndConfirm(tester, until: find.byType(EcoDexCelebrationScreen));
      await pumpSeconds(tester, 10);
      expect(line, findsNothing);
      await tester.tap(find.text('Awesome!'));
      await pumpSeconds(tester, 10);

      expect(line, findsOneWidget);
      await drain(tester);
    });

    testWidgets('shows again once a celebration of the shell closes', (
      tester,
    ) async {
      log.result = _result(queuedOffline: true);
      await pumpHost(tester);

      await tester.tap(find.text('tap'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      late VoidCallback dismiss;
      unawaited(
        showCelebrationOverlay(tester.element(find.text('tap')), (onDismiss) {
          dismiss = onDismiss;
          return const SizedBox.expand();
        }),
      );
      await pumpSeconds(tester, 10);
      expect(line, findsNothing);
      dismiss();
      await pumpSeconds(tester, 10);

      expect(line, findsOneWidget);
      await drain(tester);
    });

    testWidgets('does not repeat when nothing covered it', (tester) async {
      log.result = _result(queuedOffline: true);
      await pumpHost(tester);

      await tapAndConfirm(tester);
      await pumpSeconds(tester, 15);

      expect(line, findsNothing);
      await drain(tester);
    });

    testWidgets('is not said for a log that reached the server', (
      tester,
    ) async {
      log.result = _result();
      discovery.newIds = ['forests_01'];
      await pumpHost(tester);

      await tapAndConfirm(tester, until: find.byType(EcoDexCelebrationScreen));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Awesome!'));
      await pumpSeconds(tester, 15);

      expect(line, findsNothing);
      await drain(tester);
    });
  });

  testWidgets('a level-up is said once the celebration closes', (tester) async {
    log.result = _result(newLevel: 4);
    discovery.newIds = ['forests_01'];
    await pumpHost(tester);
    final reached = find.text('You reached Level 4!');

    await tapAndConfirm(tester, until: find.byType(EcoDexCelebrationScreen));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 500));
      expect(reached, findsNothing);
    }
    await tester.tap(find.text('Awesome!'));
    for (var i = 0; i < 20 && reached.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }

    expect(reached, findsOneWidget);
    await drain(tester);
  });

  testWidgets('quick logs share one level message with the newest level', (
    tester,
  ) async {
    await pumpHost(tester);
    for (final level in [4, 5, 6]) {
      log.result = _result(newLevel: level, newGoalCount: 9);
      await tester.tap(find.text('tap'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Confirm'));
      await tester.pump(const Duration(seconds: 1));
    }

    final reached = <String>[];
    for (var i = 0; i < 300; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      for (final text in tester.widgetList<Text>(
        find.textContaining('You reached Level'),
      )) {
        if (reached.lastOrNull != text.data) reached.add(text.data!);
      }
    }

    expect(reached, ['You reached Level 6!']);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a completed daily challenge queues a second snackbar', (
    tester,
  ) async {
    log.result = _result(challengeCompleted: true);
    await pumpHost(tester);

    await tapAndConfirm(tester, until: find.text('Action logged!'));
    expect(find.text('Action logged!'), findsOneWidget);
    // The first snackbar has to hide before the queued one animates in.
    final queued = find.text('Challenge completed! Eco-fact unlocked!');
    for (var i = 0; i < 20 && queued.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }

    expect(queued, findsOneWidget);
    await drain(tester);
  });

  testWidgets('the challenge message is one centred line over its button', (
    tester,
  ) async {
    await loadTestFonts();
    sizeViewport(tester, size: const Size(360, 640));
    log.result = _result(challengeCompleted: true);
    await pumpHost(tester);
    await tapAndConfirm(tester);
    final message = find.text('Challenge completed! Eco-fact unlocked!');
    final button = find.text("See today's eco-fact");
    for (var i = 0; i < 20 && button.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    await tester.pump(const Duration(milliseconds: 500));

    expect(renderedLines(tester, message), hasLength(1));
    await expectCentred(tester, message);
    await expectCentred(tester, button);
    final snackBar = find.byType(SnackBar);
    expect(
      tester.widget<SnackBar>(snackBar).backgroundColor,
      Theme.of(tester.element(snackBar)).colorScheme.primary,
    );

    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(_inbox), findsOneWidget);
    expect(snackBar, findsNothing);
    await drain(tester);
  });

  testWidgets('a crossed milestone is left to the shell', (tester) async {
    log.result = _result(milestoneWeek: 1);
    await pumpHost(tester);

    await tapAndConfirm(tester, until: find.text('Action logged!'));

    expect(find.byType(StreakMilestoneDialog), findsNothing);
    await drain(tester);
  });

  testWidgets('newly discovered Eco-Dex entries are celebrated', (
    tester,
  ) async {
    log.result = _result();
    discovery.newIds = ['forests_01', 'unknown-id'];
    await pumpHost(tester, mascotAsset: _svg);

    await tapAndConfirm(tester, until: find.byType(EcoDexCelebrationScreen));

    expect(find.byType(EcoDexCelebrationScreen), findsOneWidget);
    expect(find.text('Eco-Dex: forests_01'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(MascotCheer), findsNothing);
    await tester.tap(find.text('Awesome!'));
    await tester.pump();
    await tester.pump();

    // The unknown id has no entry, so only one celebration was queued.
    expect(find.byType(EcoDexCelebrationScreen), findsNothing);
    await tester.pump();
    expect(find.byType(MascotCheer), findsOneWidget);
    await drain(tester);
  });

  group('daily goal and challenge', () {
    Future<void> logWith(
      WidgetTester tester,
      ActionLogResult result, {
      AppUserModel user = const AppUserModel(uid: _uid, email: 'e'),
      bool celebrationPending = false,
      String mascotAsset = _svg,
      int? stageLevel,
      MascotModel? mascot,
    }) async {
      log.result = result;
      await pumpHost(
        tester,
        user: user,
        mascotAsset: mascotAsset,
        stageLevel: stageLevel,
        celebrationPending: celebrationPending,
        mascot: mascot,
      );
      await tapAndConfirm(tester, until: find.text('Action logged!'));
      await tester.pump();
    }

    testWidgets('the log that reaches the default goal cheers', (tester) async {
      await logWith(tester, _result(newGoalCount: defaultDailyGoalTarget));

      expect(find.byType(MascotCheer), findsOneWidget);
      expect(find.text(_inbox), findsNothing);
      await drain(tester);
      expect(find.byType(MascotCheer), findsNothing);
    });

    testWidgets("the day's first log dances and says the streak", (
      tester,
    ) async {
      await logWith(tester, _result());

      expect(find.byType(MascotCheer), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('7-day streak!'), findsOneWidget);
      await drain(tester);
      expect(find.byType(MascotCheer), findsNothing);
    });

    MascotCheer cheer(WidgetTester tester) =>
        tester.widget<MascotCheer>(find.byType(MascotCheer));

    // At stage 1 the everyday nod is one of few gestures, so any will do.
    testWidgets('an ordinary log gets a gesture, unless one just played', (
      tester,
    ) async {
      final drawn = drawnMascotPath('coral', 1);
      final ordinary = _result(newGoalCount: defaultDailyGoalTarget + 1);
      await logWith(tester, ordinary, mascotAsset: drawn);
      expect(cheer(tester).gesture, isNotNull);
      await drain(tester);

      await tapAndConfirm(tester);
      expect(find.byType(MascotCheer), findsNothing);
      await drain(tester);
    });

    testWidgets('a new mascot level makes it proud, before the streak', (
      tester,
    ) async {
      await logWith(tester, _result(newMascotLevel: 9, isLongestStreak: true));
      expect(cheer(tester).gesture, MascotGesture.proud);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Level 9'), findsOneWidget);
      await drain(tester);
    });

    testWidgets('the level that opens a stage shows its new gesture', (
      tester,
    ) async {
      final fungi = drawnMascotPath('fungi', 2);
      final risen = _result(newMascotLevel: 9);
      await logWith(tester, risen, mascotAsset: fungi, stageLevel: 9);
      expect(cheer(tester).gesture, MascotGesture.sporePuff);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Level 9'), findsOneWidget);
      await drain(tester);

      await logWith(tester, risen, mascotAsset: fungi, stageLevel: 8);
      expect(cheer(tester).gesture, MascotGesture.proud);
      await drain(tester);
    });

    for (final (level, points, growFrom) in const [
      (4, 20, 0.70 / 0.78),
      (5, 20, null),
      (5, 40, 0.70 / 0.78),
      (10, 200, null),
    ]) {
      testWidgets('reaching level $level with $points points grows '
          '${growFrom == null ? 'nothing' : 'the mascot'}', (tester) async {
        await logWith(
          tester,
          _result(newMascotLevel: level, points: points),
          mascot: MascotModel(
            id: 'm',
            speciesId: 'seed',
            mascotLevel: level,
            mascotPoints: calculatePointsForLevel(level),
          ),
        );
        expect(cheer(tester).growFrom, growFrom);
        await drain(tester);
      });
    }

    testWidgets('a lucky first log swaps the dance for a rare gesture', (
      tester,
    ) async {
      logReactionRandom = const _Dice(firstLogRareChance - 0.01);
      await logWith(tester, _result(), mascotAsset: drawnMascotPath('seed', 1));
      expect(cheer(tester).gesture, MascotGesture.sparkle);
      final mascot = find.descendant(
        of: find.byType(MascotCheer),
        matching: find.byType(MascotDisplay),
      );
      expect(tester.widget<MascotDisplay>(mascot).routine, isNull);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('7-day streak!'), findsOneWidget);
      await drain(tester);

      logReactionRandom = const _Dice(firstLogRareChance);
      await logWith(tester, _result(), mascotAsset: drawnMascotPath('seed', 1));
      expect(cheer(tester).gesture, isNull);
      await drain(tester);
    });

    testWidgets('the longest streak is said once a week', (tester) async {
      const words = '35 days: your longest streak yet!';
      await logWith(
        tester,
        _result(newStreakDays: 35, isLongestStreak: true),
        mascotAsset: drawnMascotPath('seed', 1),
      );
      expect(cheer(tester).gesture, MascotGesture.sparkle);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(words), findsOneWidget);
      await drain(tester);

      await logWith(tester, _result(newStreakDays: 36, isLongestStreak: true));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(words), findsNothing);
      expect(find.text('36-day streak!'), findsOneWidget);
      await drain(tester);
    });

    testWidgets('while there is an egg the cheer says the days left', (
      tester,
    ) async {
      final user = AppUserModel(
        uid: _uid,
        email: 'e',
        egg: EggModel(receivedAt: DateTime(2026), hatchingStreakDays: 4),
      );
      await logWith(tester, _result(), user: user);
      await tester.pump(const Duration(seconds: 1));

      expect(
        find.text('7-day streak!\nYour egg hatches in 3 more days.'),
        findsOneWidget,
      );
      await drain(tester);
    });

    testWidgets('the log that hatches the egg says no days left', (
      tester,
    ) async {
      final user = AppUserModel(
        uid: _uid,
        email: 'e',
        egg: EggModel(receivedAt: DateTime(2026), hatchingStreakDays: 6),
      );
      await logWith(tester, _result(hatchedMascotId: 'm2'), user: user);
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('7-day streak!'), findsOneWidget);
      expect(find.textContaining('Your egg hatches'), findsNothing);
      await drain(tester);
    });

    testWidgets('a first log that completes the challenge says the streak', (
      tester,
    ) async {
      await logWith(tester, _result(challengeCompleted: true));

      expect(cheer(tester).gesture, isNull);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('7-day streak!'), findsOneWidget);
      await drain(tester);
    });

    testWidgets('an ordinary log has no gesture without a drawn mascot', (
      tester,
    ) async {
      for (final count in [
        defaultDailyGoalTarget - 1,
        defaultDailyGoalTarget + 1,
      ]) {
        await logWith(tester, _result(newGoalCount: count));
        expect(find.byType(MascotCheer), findsNothing, reason: '$count');
        await drain(tester);
      }
    });

    testWidgets("the user's own target decides the crossing log", (
      tester,
    ) async {
      const user = AppUserModel(uid: _uid, email: 'e', dailyGoalTarget: 5);
      await logWith(tester, _result(newGoalCount: 3), user: user);
      expect(find.byType(MascotCheer), findsNothing);
      await drain(tester);

      await logWith(tester, _result(newGoalCount: 5), user: user);
      expect(find.byType(MascotCheer), findsOneWidget);
      await drain(tester);
    });

    testWidgets('a failed Eco-Dex discovery still cheers', (tester) async {
      discovery.fails = true;
      await logWith(tester, _result(newGoalCount: defaultDailyGoalTarget));

      expect(tester.takeException(), isNull);
      expect(find.byType(MascotCheer), findsOneWidget);
      await drain(tester);
    });

    testWidgets('a completed challenge gets a nod and offers the inbox', (
      tester,
    ) async {
      await logWith(
        tester,
        _result(newGoalCount: defaultDailyGoalTarget, challengeCompleted: true),
      );
      expect(cheer(tester).gesture, MascotGesture.nod);
      expect(find.text(_inbox), findsNothing);

      final seeFact = find.text("See today's eco-fact");
      for (var i = 0; i < 20 && seeFact.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      await tester.pumpAndSettle();
      await tester.tap(seeFact);
      await tester.pumpAndSettle();
      expect(find.text(_inbox), findsOneWidget);
      await drain(tester);
    });

    testWidgets('a completed challenge asks for reminder permission once', (
      tester,
    ) async {
      await logWith(tester, _result(challengeCompleted: true));
      await drain(tester);

      verify(fcm.requestPermissions).called(1);
      await drain(tester);
    });

    testWidgets('an uncompleted challenge does not ask for permission', (
      tester,
    ) async {
      await logWith(tester, _result());
      await tester.pumpAndSettle();

      verifyNever(fcm.requestPermissions);
      await drain(tester);
    });

    testWidgets('a pending celebration holds back the cheer and question', (
      tester,
    ) async {
      await logWith(
        tester,
        _result(newGoalCount: defaultDailyGoalTarget),
        celebrationPending: true,
      );
      expect(find.byType(MascotCheer), findsNothing);
      await drain(tester);

      await logWith(
        tester,
        _result(challengeCompleted: true),
        celebrationPending: true,
      );
      await tester.pumpAndSettle();
      verifyNever(fcm.requestPermissions);
      await drain(tester);
    });
  });

  group('failure snackbars', () {
    Future<void> expectMessage(WidgetTester tester, String message) async {
      await pumpHost(tester);
      await tapAndConfirm(tester, until: findMessage(message));

      expect(findMessage(message), findsOneWidget);
      expect(find.byType(PointsAnimationOverlay), findsNothing);
      await drain(tester);
    }

    testWidgets('permission-denied reads as the rate limit', (tester) async {
      markActionLogged();
      log.error = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );
      await expectMessage(tester, 'Please wait a few seconds between actions.');
    });

    testWidgets('unavailable reads as offline', (tester) async {
      log.error = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unavailable',
      );
      await expectMessage(
        tester,
        'Cannot log an action while offline. Check your connection and try again.',
      );
    });

    testWidgets('offline Retry logs the same action and note again', (
      tester,
    ) async {
      log.error = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unavailable',
      );
      await pumpHost(tester);
      await tapAndConfirm(tester, until: find.text('Retry'));

      await tester.pumpAndSettle();
      log
        ..error = null
        ..result = _result();
      await tester.tap(find.text('Retry'));
      await tester.pump();

      expect(log.calls, hasLength(2));
      expect(log.calls.last.action, log.calls.first.action);
      expect(log.calls.last.note, log.calls.first.note);
      expect(find.byType(PointsAnimationOverlay), findsOneWidget);
      await drain(tester);
    });

    testWidgets('anything else reads as the generic error', (tester) async {
      log.error = Exception('boom');
      await expectMessage(tester, 'Something went wrong. Please try again.');
      expect(find.text('Retry'), findsNothing);
    });

    testWidgets('a dropped in-flight duplicate shows nothing', (tester) async {
      log.stayLoading = true;
      final haptics = recordHaptics(tester);
      await pumpHost(tester);

      await tapAndConfirm(tester);

      expect(haptics, isEmpty);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(PointsAnimationOverlay), findsNothing);
    });
  });

  group('a log that waits for the log before it', () {
    const logging = 'Logging your action...';
    const logged = 'Action logged!';

    /// Runs the hide of one snackbar and the entrance of the next.
    Future<void> swapSnackBars(WidgetTester tester) async {
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
    }

    testWidgets('a log right after the last one shows no wait message', (
      tester,
    ) async {
      markActionLogged();
      log
        ..gate = Completer<void>()
        ..result = _result();
      await pumpHost(tester);

      await tapAndConfirm(tester);
      expect(find.text(logging), findsNothing);

      log.gate!.complete();
      await pumpUntil(tester, find.text(logged));
      expect(find.text(logged), findsOneWidget);
      await drain(tester);
    });

    testWidgets('says it is logging until the write lands', (tester) async {
      log
        ..earlierInFlight = true
        ..gate = Completer<void>()
        ..result = _result();
      await pumpHost(tester);

      await tapAndConfirm(tester, until: find.text(logging));
      expect(find.text(logging), findsOneWidget);
      expect(find.byType(PointsAnimationOverlay), findsNothing);

      log.gate!.complete();
      await swapSnackBars(tester);

      expect(find.text(logging), findsNothing);
      expect(find.text(logged), findsOneWidget);
      await drain(tester);
    });

    testWidgets('takes the place of the snackbar of the log before it', (
      tester,
    ) async {
      log.result = _result();
      await pumpHost(tester);
      await tapAndConfirm(tester, until: find.text(logged));
      expect(find.text(logged), findsOneWidget);

      log
        ..earlierInFlight = true
        ..gate = Completer<void>();
      await tapAndConfirm(tester, until: find.text(logging));

      expect(find.text(logging), findsOneWidget);
      expect(find.text(logged), findsNothing);

      log.gate!.complete();
      await swapSnackBars(tester);

      expect(find.text(logging), findsNothing);
      expect(find.text(logged), findsOneWidget);
      await drain(tester);
    });

    group('with the egg reset message', () {
      const reset = "You missed a day, so your egg's count started again.";

      Future<void> showReset(WidgetTester tester) async {
        final context = tester.element(find.byType(ElevatedButton));
        showEggResetMessage(
          ScaffoldMessenger.of(context),
          AppLocalizations.of(context),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.text(reset), findsOneWidget);
      }

      Future<void> logInsideTheGap(WidgetTester tester) async {
        log
          ..earlierInFlight = true
          ..gate = Completer<void>();
        await tapAndConfirm(tester, until: find.text(logging));
        expect(find.text(reset), findsNothing);
        log.gate!.complete();
        await swapSnackBars(tester);
      }

      testWidgets('shows it again when the wait cut it short', (tester) async {
        log.result = _result();
        await pumpHost(tester);
        await showReset(tester);

        await logInsideTheGap(tester);

        expect(find.text(reset), findsOneWidget);
        await drain(tester);
      });

      testWidgets('does not repeat it once it ran its time', (tester) async {
        log.result = _result();
        await pumpHost(tester);
        await showReset(tester);
        await tester.pump(const Duration(seconds: 4));
        await tester.pump(const Duration(seconds: 1));
        expect(find.text(reset), findsNothing);

        await logInsideTheGap(tester);

        expect(find.text(logged), findsOneWidget);
        await drain(tester);
        expect(find.text(reset), findsNothing);
      });
    });

    testWidgets('a failed write swaps the message for the error', (
      tester,
    ) async {
      log
        ..earlierInFlight = true
        ..gate = Completer<void>()
        ..error = Exception('boom');
      await pumpHost(tester);
      await tapAndConfirm(tester, until: find.text(logging));
      expect(find.text(logging), findsOneWidget);

      log.gate!.complete();
      await swapSnackBars(tester);

      expect(find.text(logging), findsNothing);
      expect(
        find.text('Something went wrong. Please try again.'),
        findsOneWidget,
      );
      await drain(tester);
    });

    testWidgets('two waiting logs share one message', (tester) async {
      log.earlierInFlight = true;
      final first = log.gate = Completer<void>();
      log.result = _result();
      await pumpHost(tester);
      await tapAndConfirm(tester, until: find.text(logging));

      final second = log.gate = Completer<void>();
      await tapAndConfirm(tester);
      expect(log.calls, hasLength(2));
      expect(find.text(logging), findsOneWidget);

      first.complete();
      await swapSnackBars(tester);
      expect(find.byType(PointsAnimationOverlay), findsOneWidget);
      expect(find.text(logging), findsOneWidget);

      second.complete();
      await swapSnackBars(tester);
      expect(find.text(logging), findsNothing);
      expect(find.text(logged), findsOneWidget);
      await drain(tester);
      expect(find.text(logging), findsNothing);
    });

    testWidgets('a repeat of a log still waiting changes nothing', (
      tester,
    ) async {
      log
        ..earlierInFlight = true
        ..gate = Completer<void>()
        ..result = _result();
      await pumpHost(tester);
      await tapAndConfirm(tester, until: find.text(logging));

      log.pendingIds.add(_walk.id);
      await tapAndConfirm(tester);

      expect(log.calls, hasLength(1));
      expect(find.text(logging), findsOneWidget);

      log.gate!.complete();
      await swapSnackBars(tester);
      expect(find.text(logged), findsOneWidget);
      await drain(tester);
    });
  });
}
