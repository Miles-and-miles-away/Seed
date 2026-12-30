import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/features/actions/presentation/providers/outbox_providers.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/progress/data/models/daily_summary_model.dart';
import 'package:seed_app/features/progress/data/repositories/progress_repository.dart';
import 'package:seed_app/features/progress/domain/entities/calendar_day_data.dart';
import 'package:seed_app/features/progress/presentation/providers/progress_providers.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';

import '../../../../helpers/test_helpers.dart';

final _now = DateTime(2026, 6, 17, 12);
final _clock = clockProvider.overrideWithValue(() => _now);

class _Waiting extends Notifier<int> {
  @override
  int build() => 0;

  void log() => state++;
}

void main() {
  group('dailyGoalTargetProvider', () {
    test('returns null when user is null', () async {
      final c = await pumpedContainer([_clock, userOverride(null)]);

      expect(c.read(dailyGoalTargetProvider), isNull);
    });

    test('returns null when user has no target set', () async {
      final c = await pumpedContainer([
        _clock,
        userOverride(const AppUserModel(uid: 'u', email: 'e')),
      ]);

      expect(c.read(dailyGoalTargetProvider), isNull);
    });

    test('returns the target when user has one', () async {
      final c = await pumpedContainer([
        _clock,
        userOverride(
          const AppUserModel(uid: 'u', email: 'e', dailyGoalTarget: 5),
        ),
      ]);

      expect(c.read(dailyGoalTargetProvider), 5);
    });
  });

  group('needsDailyTargetSetupProvider', () {
    test('returns false when no user', () async {
      final c = await pumpedContainer([_clock, userOverride(null)]);

      expect(c.read(needsDailyTargetSetupProvider), isFalse);
    });

    test('returns true when user has no target', () async {
      final c = await pumpedContainer([
        _clock,
        userOverride(const AppUserModel(uid: 'u', email: 'e')),
      ]);

      expect(c.read(needsDailyTargetSetupProvider), isTrue);
    });

    test('returns false when user has a target', () async {
      final c = await pumpedContainer([
        _clock,
        userOverride(
          const AppUserModel(uid: 'u', email: 'e', dailyGoalTarget: 3),
        ),
      ]);

      expect(c.read(needsDailyTargetSetupProvider), isFalse);
    });
  });

  group('SelectedMonth notifier', () {
    test('defaults to the first day of the current month', () {
      final c = ProviderContainer(overrides: [_clock]);
      addTearDown(c.dispose);

      final state = c.read(selectedMonthProvider);
      final now = _now;
      expect(state.year, now.year);
      expect(state.month, now.month);
      expect(state.day, 1);
    });

    test('goToPreviousMonth wraps across year boundary', () {
      final c = ProviderContainer(overrides: [_clock]);
      addTearDown(c.dispose);

      // Force to Jan to exercise the December wrap.
      c.read(selectedMonthProvider.notifier)
        ..state = DateTime(2026)
        ..goToPreviousMonth();

      final state = c.read(selectedMonthProvider);
      expect(state.year, 2025);
      expect(state.month, 12);
    });

    test('goToNextMonth stops at the current month', () {
      final c = ProviderContainer(overrides: [_clock]);
      addTearDown(c.dispose);

      final notifier = c.read(selectedMonthProvider.notifier);
      final now = _now;
      // Start at current month.
      notifier
        ..state = DateTime(now.year, now.month)
        ..goToNextMonth();

      // Cannot advance past the current month.
      final state = c.read(selectedMonthProvider);
      expect(state.month, now.month);
      expect(state.year, now.year);
    });

    test('canGoToNextMonth is false at current month, true in the past', () {
      final c = ProviderContainer(overrides: [_clock]);
      addTearDown(c.dispose);

      final notifier = c.read(selectedMonthProvider.notifier);
      final now = _now;

      notifier.state = DateTime(now.year, now.month);
      expect(notifier.canGoToNextMonth, isFalse);

      // Two months ago.
      notifier.state = DateTime(now.year, now.month - 2);
      expect(notifier.canGoToNextMonth, isTrue);
    });
  });

  group('SelectedMonth notifier (behind today)', () {
    test('goToNextMonth advances one month at a time up to today', () {
      final c = ProviderContainer(overrides: [_clock]);
      addTearDown(c.dispose);
      final now = _now;

      final notifier = c.read(selectedMonthProvider.notifier)
        ..state = DateTime(now.year, now.month - 2)
        ..goToNextMonth();
      expect(c.read(selectedMonthProvider), DateTime(now.year, now.month - 1));

      notifier.goToNextMonth();
      expect(c.read(selectedMonthProvider), DateTime(now.year, now.month));
    });
  });

  group('calendarDays', () {
    List<CalendarDayData> days(
      DateTime month, [
      List<DailySummaryModel> summaries = const [],
    ]) => calendarDays(summaries, month: month, today: _now, goalTarget: 3);

    test('gives one day per day of the month', () {
      final april = days(DateTime(2026, 4));

      expect(april, hasLength(30));
      expect(april.first.date, DateTime(2026, 4));
      expect(april.last.date, DateTime(2026, 4, 30));
      expect(april.first.goalTarget, 3);
      expect(days(DateTime(2024, 2)), hasLength(29));
    });

    test('puts each summary on its day', () {
      final april = days(DateTime(2026, 4), const [
        DailySummaryModel(
          date: '2026-04-05',
          goalCount: 2,
          completedSdgs: [3, 11],
        ),
      ]);

      expect(april[4].goalCount, 2);
      expect(april[4].completedSdgs, [3, 11]);
      expect(april[3].goalCount, 0);
      expect(april[3].completedSdgs, isEmpty);
    });

    test('flags today and the days after it', () {
      final june = days(DateTime(2026, 6));

      expect(june.where((d) => d.isToday).single.date.day, 17);
      expect(june.where((d) => d.isFuture).first.date.day, 18);
      expect(june.where((d) => d.isFuture), hasLength(13));
    });
  });

  group('the month listener', () {
    late List<DateTime> listens;
    late StreamController<List<DailySummaryModel>> server;
    late StreamController<AppUserModel?> user;

    DailySummaryModel day(String date, int goalCount) =>
        DailySummaryModel(date: date, goalCount: goalCount);

    Future<ProviderContainer> liveContainer({
      List<Override> extra = const [],
    }) async {
      listens = [];
      server = StreamController.broadcast();
      user = StreamController();
      addTearDown(() {
        unawaited(server.close());
        unawaited(user.close());
      });
      final c = await pumpedContainer([
        _clock,
        currentUserProvider.overrideWith((_) => user.stream),
        serverMonthSummariesProvider.overrideWith((ref, month) {
          listens.add(month);
          ref.keepBriefly();
          return server.stream;
        }),
        ...extra,
      ]);
      user.add(const AppUserModel(uid: 'u', email: 'e'));
      await pumpEventQueue();
      c
        ..listen(todaySummaryProvider, (_, _) {})
        ..listen(monthCalendarDataProvider, (_, _) {});
      return c;
    }

    List<CalendarDayData> shown(ProviderContainer c) =>
        c.read(monthCalendarDataProvider).requireValue;

    test('feeds today and the calendar with one read', () async {
      final c = await liveContainer();
      expect(c.read(todaySummaryProvider).isLoading, isTrue);
      expect(c.read(monthCalendarDataProvider).isLoading, isTrue);

      server.add([day('2026-06-16', 1), day('2026-06-17', 2)]);
      await pumpEventQueue();

      expect(c.read(todaySummaryProvider).value?.goalCount, 2);
      expect(shown(c)[16].goalCount, 2);
      expect(shown(c)[15].goalCount, 1);
      expect(shown(c).first.goalTarget, defaultDailyGoalTarget);
      expect(listens, [DateTime(2026, 6)]);
    });

    test('a new goal keeps the days and the listener', () async {
      final c = await liveContainer();
      server.add([day('2026-06-17', 2)]);
      await pumpEventQueue();
      final states = <AsyncValue<List<CalendarDayData>>>[];
      c.listen(monthCalendarDataProvider, (_, next) => states.add(next));

      user.add(const AppUserModel(uid: 'u', email: 'e', dailyGoalTarget: 5));
      await pumpEventQueue();

      expect(shown(c)[16].goalTarget, 5);
      expect(shown(c)[16].goalCount, 2);
      expect(states.where((s) => s.isLoading), isEmpty);
      expect(listens, hasLength(1));
    });

    test('a waiting log shows at once and keeps the listener', () async {
      final waiting = NotifierProvider<_Waiting, int>(_Waiting.new);
      final c = await liveContainer(
        extra: [
          summaryOverlayProvider.overrideWith((ref) {
            final logs = ref.watch(waiting);
            return (days, from, to) {
              expect((from, to), ('2026-06-01', '2026-06-30'));
              return logs == 0 ? days : [...days, day('2026-06-17', logs)];
            };
          }),
        ],
      );
      server.add(const []);
      await pumpEventQueue();
      expect(c.read(todaySummaryProvider).value, isNull);
      expect(shown(c)[16].goalCount, 0);

      c.read(waiting.notifier).log();

      expect(c.read(todaySummaryProvider).value?.goalCount, 1);
      expect(shown(c)[16].goalCount, 1);
      expect(listens, hasLength(1));
    });

    test('a month seen before shows with no new read', () async {
      final c = await liveContainer();
      server.add([day('2026-06-17', 2)]);
      await pumpEventQueue();
      final month = c.read(selectedMonthProvider.notifier)..goToPreviousMonth();
      expect(c.read(monthCalendarDataProvider).isLoading, isTrue);
      await pumpEventQueue();
      server.add([day('2026-05-31', 4)]);
      await pumpEventQueue();
      expect(shown(c).last.goalCount, 4);
      month.goToNextMonth();
      await pumpEventQueue();
      month.goToPreviousMonth();

      expect(shown(c).last.goalCount, 4);
      expect(listens, [DateTime(2026, 6), DateTime(2026, 5)]);
    });
  });

  test('serverMonthSummaries reads the month of the signed-in user', () async {
    final firestore = FakeFirebaseFirestore();
    final days = firestore
        .collection(AppConstants.collectionUsers)
        .doc('u')
        .collection(AppConstants.collectionDailySummaries);
    for (final date in ['2026-05-31', '2026-06-17']) {
      await days
          .doc(date)
          .set(DailySummaryModel(date: date, goalCount: 1).toJson());
    }
    final waiting = NotifierProvider<_Waiting, int>(_Waiting.new);
    final c = await pumpedContainer([
      _clock,
      userOverride(const AppUserModel(uid: 'u', email: 'e')),
      userIdProvider.overrideWithValue('u'),
      firestoreProvider.overrideWithValue(firestore),
      summaryOverlayProvider.overrideWith((ref) {
        ref.watch(waiting);
        return (days, _, _) => days;
      }),
    ]);
    c.listen(todaySummaryProvider, (_, _) {});
    await pumpEventQueue();
    expect(c.read(todaySummaryProvider).value?.goalCount, 1);

    await days.doc('2026-06-17').update({'goalCount': 2});
    await pumpEventQueue();

    expect(c.read(todaySummaryProvider).value?.goalCount, 2);
    final june = c.read(monthSummariesProvider(DateTime(2026, 6)));
    expect(june.value?.map((s) => s.date), ['2026-06-17']);

    var changes = 0;
    c.listen(
      serverMonthSummariesProvider(DateTime(2026, 6)),
      (_, _) => changes++,
    );
    c.read(waiting.notifier).log();
    await pumpEventQueue();
    expect(changes, 0, reason: 'a log must not restart the listener');
  });

  group('DailyTargetNotifier', () {
    test('saveTarget writes dailyGoalTarget for the signed-in user', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection(AppConstants.collectionUsers).doc('u').set({
        'uid': 'u',
      });
      final c = await pumpedContainer([
        _clock,
        userOverride(const AppUserModel(uid: 'u', email: 'e')),
        progressRepositoryProvider.overrideWith(
          (_) => ProgressRepository(firestore),
        ),
      ]);

      await c.read(dailyTargetProvider.notifier).saveTarget(4);

      final doc = await firestore
          .collection(AppConstants.collectionUsers)
          .doc('u')
          .get();
      expect(doc.data()![AppConstants.fieldDailyGoalTarget], 4);
      expect(c.read(dailyTargetProvider).hasValue, isTrue);
    });

    test('saveTarget errors when signed out', () async {
      final firestore = FakeFirebaseFirestore();
      final c = await pumpedContainer([
        _clock,
        userOverride(null),
        progressRepositoryProvider.overrideWith(
          (_) => ProgressRepository(firestore),
        ),
      ]);

      await c.read(dailyTargetProvider.notifier).saveTarget(4);

      expect(c.read(dailyTargetProvider).hasError, isTrue);
    });
  });
}
