import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seed_app/core/utils/log_error_message.dart';
import 'package:seed_app/features/actions/data/models/action_log_model.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/data/repositories/action_log_repository.dart';
import 'package:seed_app/features/actions/presentation/providers/actions_providers.dart';
import 'package:seed_app/features/actions/presentation/providers/outbox_providers.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/progress/data/models/daily_summary_model.dart';
import 'package:seed_app/features/progress/data/repositories/progress_repository.dart';
import 'package:seed_app/features/progress/domain/entities/calendar_day_data.dart';
import 'package:seed_app/features/progress/domain/entities/co2_chart_data.dart';
import 'package:seed_app/features/progress/domain/entities/co2_stats.dart';
import 'package:seed_app/features/progress/domain/entities/time_period.dart';
import 'package:seed_app/features/progress/presentation/providers/co2_chart_data_provider.dart';
import 'package:seed_app/features/progress/presentation/providers/co2_stats_provider.dart';
import 'package:seed_app/features/progress/presentation/providers/progress_providers.dart';
import 'package:seed_app/shared/data/custom_action_repository.dart';
import 'package:seed_app/shared/models/custom_action_model.dart';
import 'package:seed_app/shared/providers/analytics_providers.dart';
import 'package:seed_app/shared/providers/custom_action_providers.dart';
import 'package:seed_app/shared/services/analytics_service.dart';

import '../../../../helpers/test_helpers.dart';

class _MockRepository extends Mock implements ActionLogRepository {}

class _MockProgress extends Mock implements ProgressRepository {}

class _RecordingOutbox extends ActionOutbox {
  int? goalCountBefore;

  @override
  OutboxState build() => OutboxState();

  @override
  Future<ActionLogResult> enqueue(
    OutboxEntry entry, {
    required FutureOr<int> goalCountBefore,
    bool offline = true,
  }) async {
    state = OutboxState(contents: OutboxContents(pending: [entry]));
    this.goalCountBefore = await goalCountBefore;
    return _result();
  }
}

class _MockTemplates extends Mock implements CustomActionRepository {}

class _RecordingAnalytics extends Fake implements AnalyticsService {
  final loggedActionIds = <String>[];
  final milestoneDays = <int>[];

  @override
  Future<void> logActionLogged({
    required String actionId,
    required String category,
    required int points,
    required int co2Grams,
    required List<String> sdgs,
  }) async => loggedActionIds.add(actionId);

  @override
  Future<void> logStreakMilestone({required int days}) async =>
      milestoneDays.add(days);

  final levelUps = <(int, int)>[];
  final brokenStreaks = <int>[];

  @override
  Future<void> logLevelUp({
    required int newLevel,
    required int totalPoints,
  }) async => levelUps.add((newLevel, totalPoints));

  @override
  Future<void> logStreakBroken({required int previousStreak}) async =>
      brokenStreaks.add(previousStreak);
}

const _action = ActionModel(
  id: 'walk',
  nameEn: 'Walk',
  nameJa: '歩く',
  category: 'transport',
  points: 20,
  co2Grams: 500,
  relatedSdgs: ['11'],
);

const _cycle = ActionModel(
  id: 'cycle',
  nameEn: 'Cycle',
  nameJa: '自転車',
  category: 'transport',
  points: 30,
  co2Grams: 800,
  relatedSdgs: ['11'],
);

const _user = AppUserModel(uid: 'u1', email: 'e');

const _template = CustomAction(
  id: 'tpl-1',
  name: 'Train over plane',
  co2Grams: 500,
  points: 12,
  category: 'transport',
  relatedSdgs: ['13'],
);

ActionLogResult _result({
  int? milestoneWeek,
  bool eggStreakReset = false,
  int? newLevel,
  int? brokenStreak,
}) => ActionLogResult(
  actionLog: ActionLogModel(
    id: 'log-1',
    actionId: 'walk',
    actionName: 'Walk',
    category: 'transport',
    points: 20,
    co2Grams: 500,
    loggedAt: DateTime(2026, 6),
  ),
  newStreakDays: 7,
  crossedMilestoneWeek: milestoneWeek,
  eggStreakReset: eggStreakReset,
  newPoints: 120,
  newLevel: newLevel,
  brokenStreak: brokenStreak,
);

void main() {
  late _MockRepository repo;
  late _RecordingAnalytics analytics;

  setUpAll(() => registerFallbackValue(_action));

  setUp(() {
    repo = _MockRepository();
    when(() => repo.newLogId(any())).thenReturn('log-1');
    analytics = _RecordingAnalytics();
  });

  tearDown(resetActionLogClock);

  When<Future<ActionLogResult>> whenLog() => when(
    () => repo.logAction(
      userId: any(named: 'userId'),
      action: any(named: 'action'),
      languageCode: any(named: 'languageCode'),
      note: any(named: 'note'),
      logId: any(named: 'logId'),
    ),
  );

  Future<ActionLogResult> logged(ActionModel action) => repo.logAction(
    userId: 'u1',
    action: action,
    languageCode: any(named: 'languageCode'),
    note: any(named: 'note'),
    logId: any(named: 'logId'),
  );

  Future<ProviderContainer> container({
    AppUserModel? user = _user,
    List<Override> extra = const [],
  }) => pumpedContainer([
    userOverride(user),
    actionLogRepositoryProvider.overrideWith((_) async => repo),
    analyticsServiceProvider.overrideWithValue(analytics),
    ...extra,
  ]);

  group('ActionLogNotifier.logAction', () {
    test('logs through the repository for the signed-in user', () async {
      final result = _result();
      whenLog().thenAnswer((_) async => result);
      final c = await container();

      final returned = await c
          .read(actionLogProvider.notifier)
          .logAction(_action, note: 'with a bag', languageCode: 'ja');

      expect(returned, same(result));
      expect(c.read(actionLogProvider).value, same(result));
      verify(
        () => repo.logAction(
          userId: 'u1',
          action: _action,
          languageCode: 'ja',
          note: 'with a bag',
          logId: 'log-1',
        ),
      ).called(1);
    });

    test('counts the goal from the repository, not a paused screen', () async {
      final progress = _MockProgress();
      when(() => progress.watchTodaySummary('u1')).thenAnswer(
        (_) => Stream.value(
          const DailySummaryModel(date: '2026-06-17', goalCount: 4),
        ),
      );
      final outbox = _RecordingOutbox();
      final c = await container(
        extra: [
          progressRepositoryProvider.overrideWithValue(progress),
          todaySummaryProvider.overrideWith((_) => const Stream.empty()),
          actionOutboxProvider.overrideWith(() => outbox),
        ],
      );

      await c.read(actionLogProvider.notifier).logAction(_action);

      expect(outbox.goalCountBefore, 4);
    });

    test('a queued log keeps the mascot that was active', () async {
      final c = await container(
        user: _user.copyWith(activeMascotId: 'm1'),
        extra: [actionOutboxProvider.overrideWith(_RecordingOutbox.new)],
      );

      await c.read(actionLogProvider.notifier).logAction(_action);

      final pending = c.read(actionOutboxProvider).pending;
      expect(pending.single.mascotId, 'm1');
    });

    test('a live custom log writes its template first', () async {
      whenLog().thenAnswer((_) async => _result());
      final templates = _MockTemplates();
      when(
        () => templates.create('u1', _template),
      ).thenAnswer((_) async => _template);
      final c = await container(
        extra: [customActionRepositoryProvider.overrideWithValue(templates)],
      );

      await c
          .read(actionLogProvider.notifier)
          .logAction(_template.toActionModel(), customAction: _template);

      verify(() => templates.create('u1', _template)).called(1);
      verify(() => logged(_template.toActionModel())).called(1);
    });

    test('refreshes every chart and stats provider after a log', () async {
      whenLog().thenAnswer((_) async => _result());
      final builds = <String, int>{};
      void built(String name) => builds[name] = (builds[name] ?? 0) + 1;
      final c = await container(
        extra: [
          co2StatsProvider.overrideWith((ref, period) async {
            built('stats');
            return Co2Stats(
              totalGrams: 0,
              previousTotalGrams: 0,
              percentChange: 0,
              period: period,
            );
          }),
          trendWindowSummariesProvider.overrideWith((ref, period) async {
            built('summaries');
            return const <DailySummaryModel>[];
          }),
          co2TrendDataProvider.overrideWith((ref, period) async {
            built('trend');
            return Co2TrendData(
              points: const [],
              averageGrams: 0,
              windowStart: DateTime(2026, 6),
              windowEnd: DateTime(2026, 6, 8),
            );
          }),
          co2CategoryDataProvider.overrideWith((ref, period) async {
            built('category');
            return const Co2CategoryData(slices: [], totalGrams: 0);
          }),
          monthCalendarDataProvider.overrideWith((ref) async {
            built('calendar');
            return const <CalendarDayData>[];
          }),
        ],
      );
      c
        ..listen(co2StatsProvider(TimePeriod.today), (_, _) {})
        ..listen(trendWindowSummariesProvider(TimePeriod.today), (_, _) {})
        ..listen(co2TrendDataProvider(TimePeriod.today), (_, _) {})
        ..listen(co2CategoryDataProvider(TimePeriod.today), (_, _) {})
        ..listen(monthCalendarDataProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);
      expect(builds.values, everyElement(1));

      await c.read(actionLogProvider.notifier).logAction(_action);
      await Future<void>.delayed(Duration.zero);

      expect(builds, {
        'stats': 2,
        'summaries': 2,
        'trend': 2,
        'category': 2,
        'calendar': 2,
      });
    });

    test('reports the action and a crossed milestone to analytics', () async {
      whenLog().thenAnswer((_) async => _result(milestoneWeek: 1));
      final c = await container();

      await c.read(actionLogProvider.notifier).logAction(_action);
      await Future<void>.delayed(Duration.zero);

      expect(analytics.loggedActionIds, ['walk']);
      expect(analytics.milestoneDays, [7]);
    });

    test('does not report a milestone when none was crossed', () async {
      whenLog().thenAnswer((_) async => _result());
      final c = await container();

      await c.read(actionLogProvider.notifier).logAction(_action);
      await Future<void>.delayed(Duration.zero);

      expect(analytics.loggedActionIds, ['walk']);
      expect(analytics.milestoneDays, isEmpty);
      expect(analytics.levelUps, isEmpty);
      expect(analytics.brokenStreaks, isEmpty);
    });

    test('reports a level rise and a broken streak to analytics', () async {
      whenLog().thenAnswer((_) async => _result(newLevel: 2, brokenStreak: 4));
      final c = await container();

      await c.read(actionLogProvider.notifier).logAction(_action);
      await Future<void>.delayed(Duration.zero);

      expect(analytics.levelUps, [(2, 120)]);
      expect(analytics.brokenStreaks, [4]);
    });

    test('signed out: returns null, errors, and never hits the repo', () async {
      final c = await container(user: null);

      final returned = await c
          .read(actionLogProvider.notifier)
          .logAction(_action);

      expect(returned, isNull);
      expect(c.read(actionLogProvider).hasError, isTrue);
      verifyNever(
        () => repo.logAction(
          userId: any(named: 'userId'),
          action: any(named: 'action'),
          languageCode: any(named: 'languageCode'),
          note: any(named: 'note'),
          logId: any(named: 'logId'),
        ),
      );
    });

    test('a second call while the first is in flight is dropped', () async {
      final gate = Completer<ActionLogResult>();
      whenLog().thenAnswer((_) => gate.future);
      final c = await container();
      final notifier = c.read(actionLogProvider.notifier);

      final first = notifier.logAction(_action);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(actionLogProvider).isLoading, isTrue);
      expect(notifier.isPending(_action.id), isTrue);

      expect(await notifier.logAction(_action), isNull);

      gate.complete(_result());
      expect(await first, isNotNull);
      expect(notifier.isBusy, isFalse);
      verify(
        () => repo.logAction(
          userId: any(named: 'userId'),
          action: any(named: 'action'),
          languageCode: any(named: 'languageCode'),
          note: any(named: 'note'),
          logId: any(named: 'logId'),
        ),
      ).called(1);
    });

    test('a repository failure lands in state and skips analytics', () async {
      whenLog().thenThrow(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      );
      final c = await container();

      final returned = await c
          .read(actionLogProvider.notifier)
          .logAction(_action);
      await Future<void>.delayed(Duration.zero);

      expect(returned, isNull);
      final state = c.read(actionLogProvider);
      expect(state.hasError, isTrue);
      expect((state.error! as FirebaseException).code, 'permission-denied');
      expect(analytics.loggedActionIds, isEmpty);
    });

    test('can log again after a failure', () async {
      whenLog().thenThrow(Exception('offline'));
      final c = await container();
      final notifier = c.read(actionLogProvider.notifier);
      await notifier.logAction(_action);

      whenLog().thenAnswer((_) async => _result());
      expect(await notifier.logAction(_action), isNotNull);
    });

    test('another action queues behind the one in flight', () async {
      final gate = Completer<ActionLogResult>();
      whenLog().thenAnswer((_) => gate.future);
      final c = await container();
      final notifier = c.read(actionLogProvider.notifier);

      final first = notifier.logAction(_action);
      final second = notifier.logAction(_cycle);
      await Future<void>.delayed(Duration.zero);
      verifyNever(() => logged(_cycle));

      gate.complete(_result());
      expect(await first, isNotNull);
      // The queued log is still owed, so the state stays loading.
      expect(c.read(actionLogProvider).isLoading, isTrue);
      expect(await second, isNotNull);

      expect(c.read(actionLogProvider).hasValue, isTrue);
      verifyInOrder([() => logged(_action), () => logged(_cycle)]);
    });

    test('an egg count restart is signalled, even with a log queued', () async {
      final gate = Completer<ActionLogResult>();
      whenLog().thenAnswer((_) => gate.future);
      final c = await container();
      final notifier = c.read(actionLogProvider.notifier);
      final signals = <int>[];
      c.listen(eggStreakResetSignalProvider, (_, next) => signals.add(next));

      final first = notifier.logAction(_action);
      final second = notifier.logAction(_cycle);
      await Future<void>.delayed(Duration.zero);
      whenLog().thenAnswer((_) async => _result());
      gate.complete(_result(eggStreakReset: true));
      await first;

      expect(signals, [1]);
      resetActionLogClock();
      await second;
      expect(signals, [1]);
    });

    test('a failure ahead in the queue does not stop the next log', () async {
      final gate = Completer<ActionLogResult>();
      whenLog().thenAnswer((_) => gate.future);
      final c = await container();
      final notifier = c.read(actionLogProvider.notifier);

      final first = notifier.logAction(_action);
      final second = notifier.logAction(_cycle);
      await Future<void>.delayed(Duration.zero);
      whenLog().thenAnswer((_) async => _result());

      gate.completeError(Exception('offline'));
      expect(await first, isNull);
      expect(c.read(actionLogProvider).hasError, isTrue);
      expect(await second, isNotNull);
      expect(c.read(actionLogProvider).hasValue, isTrue);
    });

    test('a log inside the rules gap waits it out', () {
      fakeAsync((async) {
        whenLog().thenAnswer((_) async => _result());
        late final ProviderContainer c;
        unawaited(container().then((value) => c = value));
        async.elapse(Duration.zero);

        markActionLogged();
        unawaited(c.read(actionLogProvider.notifier).logAction(_action));
        // The gap runs on a real stopwatch, so leave room for a slow run.
        async.elapse(const Duration(seconds: 3));
        verifyNever(() => logged(_action));
        expect(c.read(actionLogProvider).isLoading, isTrue);

        async.elapse(const Duration(seconds: 2));
        verify(() => logged(_action)).called(1);
        expect(c.read(actionLogProvider).hasValue, isTrue);
      });
    });
  });
}
