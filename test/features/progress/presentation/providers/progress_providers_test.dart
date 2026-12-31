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
import 'package:seed_app/features/progress/domain/entities/time_period.dart';
import 'package:seed_app/features/progress/presentation/providers/co2_chart_data_provider.dart';
import 'package:seed_app/features/progress/presentation/providers/co2_stats_provider.dart';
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
        userIdProvider.overrideWithValue('u'),
        serverMonthSummariesProvider.overrideWith((ref, key) {
          listens.add(key.$2);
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

  group('a listener that fails', () {
    final june = DateTime(2026, 6);
    const days = [DailySummaryModel(date: '2026-06-17', goalCount: 2)];
    late List<StreamController<List<DailySummaryModel>>> reads;
    late StreamController<String?> userId;
    late ProviderSubscription<Object?> page;

    Future<ProviderContainer> container() async {
      reads = [];
      userId = StreamController();
      addTearDown(() => unawaited(userId.close()));
      final id = StreamProvider<String?>((_) => userId.stream);
      final c = await pumpedContainer([
        _clock,
        userOverride(const AppUserModel(uid: 'u', email: 'e')),
        userIdProvider.overrideWith((ref) => ref.watch(id).value),
        serverMonthSummariesProvider.overrideWith((ref, _) {
          final read = StreamController<List<DailySummaryModel>>();
          reads.add(read);
          addTearDown(() => unawaited(read.close()));
          return read.stream.map((days) {
            ref.keepBriefly();
            return days;
          });
        }),
      ], retry: (count, _) => count < 1 ? Duration.zero : null);
      userId.add('a');
      c.listen(userIdProvider, (_, _) {});
      await pumpEventQueue();
      page = c.listen(monthSummariesProvider(june), (_, _) {});
      await pumpEventQueue();
      return c;
    }

    test('keeps the days it has read, also after the last retry', () async {
      final c = await container();
      AsyncValue<List<DailySummaryModel>> month() =>
          c.read(monthSummariesProvider(june));
      reads.last.add(days);
      await pumpEventQueue();

      reads.last.addError(Exception('gone'));
      await pumpEventQueue();
      expect(reads, hasLength(2));
      expect(month(), const AsyncData(days));

      reads.last.addError(Exception('gone'));
      await pumpEventQueue();
      expect(reads, hasLength(2));
      expect(month(), const AsyncData(days));
      expect(c.read(todaySummaryProvider).value?.goalCount, 2);
    });

    test('shows the error when it has read nothing', () async {
      final c = await container();
      for (var i = 0; i < 2; i++) {
        reads.last.addError(Exception('gone'));
        await pumpEventQueue();
      }

      expect(c.read(monthSummariesProvider(june)).hasError, isTrue);
    });

    for (final open in [true, false]) {
      test('another account does not see the days, open: $open', () async {
        final c = await container();
        reads.last.add(days);
        await pumpEventQueue();
        if (!open) {
          page.close();
          reads.last.addError(Exception('signed out'));
        }
        await pumpEventQueue();

        userId.add('b');
        await pumpEventQueue();
        c.listen(monthSummariesProvider(june), (_, _) {});

        expect(c.read(monthSummariesProvider(june)).hasValue, isFalse);

        for (var i = 0; i < 2; i++) {
          reads.last.addError(Exception('gone'));
          await pumpEventQueue();
        }
        final month = c.read(monthSummariesProvider(june));
        expect(month.hasError, isTrue);
        expect(month.hasValue, isFalse);
      });
    }
  });

  group('the Impact months', () {
    late List<DateTime> listens;
    late Map<DateTime, StreamController<List<DailySummaryModel>>> server;
    final waiting = NotifierProvider<_Waiting, int>(_Waiting.new);
    final june = DateTime(2026, 6);
    final may = DateTime(2026, 5);

    DailySummaryModel day(String date, int grams) =>
        DailySummaryModel(date: date, totalCo2Grams: grams);

    Future<ProviderContainer> impactContainer(DateTime now) async {
      listens = [];
      server = {};
      return pumpedContainer([
        clockProvider.overrideWithValue(() => now),
        userOverride(const AppUserModel(uid: 'u', email: 'e')),
        userIdProvider.overrideWithValue('u'),
        serverMonthSummariesProvider.overrideWith((ref, key) {
          final (_, month) = key;
          listens.add(month);
          final controller = StreamController<List<DailySummaryModel>>();
          addTearDown(() => unawaited(controller.close()));
          server[month] = controller;
          ref.keepBriefly();
          return controller.stream;
        }),
        summaryOverlayProvider.overrideWith((ref) {
          final logs = ref.watch(waiting);
          return (days, from, _) => logs == 0 || from != '2026-06-01'
              ? days
              : [...days, day('2026-06-17', logs)];
        }),
      ]);
    }

    int? grams(ProviderContainer c, TimePeriod period) =>
        c.read(co2StatsProvider(period)).value?.totalGrams;

    test('an open calendar month gives Impact with no new read', () async {
      final c = await impactContainer(_now);
      c.listen(monthCalendarDataProvider, (_, _) {});
      await pumpEventQueue();
      server[june]!.add([day('2026-06-17', 300)]);
      await pumpEventQueue();

      c.listen(co2StatsProvider(TimePeriod.today), (_, _) {});

      expect(grams(c, TimePeriod.today), 300);
      expect(listens, [june]);
    });

    test('numbers and charts wait for every month they need', () async {
      final c = await impactContainer(DateTime(2026, 6, 1, 12));
      c
        ..listen(co2StatsProvider(TimePeriod.today), (_, _) {})
        ..listen(co2TrendDataProvider(TimePeriod.today), (_, _) {});
      await pumpEventQueue();
      expect(listens, [may, june]);

      server[june]!.add([day('2026-06-01', 200)]);
      await pumpEventQueue();
      expect(c.read(co2StatsProvider(TimePeriod.today)).isLoading, isTrue);

      server[may]!.add([day('2026-05-31', 100)]);
      await pumpEventQueue();
      final stats = c.read(co2StatsProvider(TimePeriod.today)).requireValue;
      expect((stats.totalGrams, stats.previousTotalGrams), (200, 100));
      final trend = c.read(co2TrendDataProvider(TimePeriod.today));
      expect(trend.requireValue.points.map((p) => p.grams), [100, 200]);
    });

    test('the week before counts from the previous month', () async {
      final c = await impactContainer(DateTime(2026, 7, 8, 12));
      c.listen(co2StatsProvider(TimePeriod.thisWeek), (_, _) {});
      await pumpEventQueue();
      server[DateTime(2026, 7)]!.add([day('2026-07-06', 300)]);
      server[june]!.add([day('2026-06-28', 1), day('2026-06-29', 100)]);
      await pumpEventQueue();

      final stats = c.read(co2StatsProvider(TimePeriod.thisWeek)).requireValue;
      expect((stats.totalGrams, stats.previousTotalGrams), (300, 100));
    });

    test('periods share the months, back and forth', () async {
      final c = await impactContainer(_now);
      Future<void> open(TimePeriod period) async {
        final open = [
          c.listen(co2StatsProvider(period), (_, _) {}),
          c.listen(co2TrendDataProvider(period), (_, _) {}),
        ];
        await pumpEventQueue();
        for (final month in server.values.where((m) => !m.isClosed)) {
          month.add(const []);
        }
        await pumpEventQueue();
        expect(c.read(co2TrendDataProvider(period)).hasValue, isTrue);
        for (final sub in open) {
          sub.close();
        }
        await pumpEventQueue();
      }

      for (final period in [...TimePeriod.values, ...TimePeriod.values]) {
        await open(period);
      }

      expect(listens, hasLength(4));
      expect(listens.toSet(), {
        june,
        may,
        DateTime(2026, 4),
        DateTime(2026, 3),
      });
    });

    test('a waiting log counts at once and restarts nothing', () async {
      final c = await impactContainer(_now);
      c.listen(co2StatsProvider(TimePeriod.today), (_, _) {});
      await pumpEventQueue();
      server[june]!.add(const []);
      await pumpEventQueue();
      expect(grams(c, TimePeriod.today), 0);

      c.read(waiting.notifier).log();

      expect(grams(c, TimePeriod.today), 1);
      expect(listens, [june]);
    });

    test('a month that fails later keeps the total', () async {
      final c = await impactContainer(_now);
      c.listen(co2StatsProvider(TimePeriod.today), (_, _) {});
      await pumpEventQueue();
      server[june]!.add([day('2026-06-17', 300)]);
      await pumpEventQueue();

      server[june]!.addError(StateError('no access'));
      await pumpEventQueue();

      expect(grams(c, TimePeriod.today), 300);
    });

    test('a month that fails is an error, not zeros', () async {
      final c = await impactContainer(DateTime(2026, 6, 1, 12));
      c.listen(impactSummariesProvider(TimePeriod.today), (_, _) {});
      await pumpEventQueue();
      server[june]!.add([day('2026-06-01', 200)]);
      server[may]!.addError(StateError('no access'));
      await pumpEventQueue();

      expect(c.read(co2StatsProvider(TimePeriod.today)).hasError, isTrue);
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
      serverMonthSummariesProvider('u', DateTime(2026, 6)),
      (_, _) => changes++,
    );
    c.read(waiting.notifier).log();
    await pumpEventQueue();
    expect(changes, 0, reason: 'a log must not restart the listener');
  });

  testWidgets('serverMonthSummaries is kept for a few minutes', (tester) async {
    final provider = serverMonthSummariesProvider('u', DateTime(2026, 6));
    final c = ProviderContainer(
      overrides: [
        userIdProvider.overrideWithValue('u'),
        firestoreProvider.overrideWithValue(FakeFirebaseFirestore()),
      ],
    );
    bool visitShowsDays() {
      final page = c.listen(provider, (_, _) {});
      final shows = page.read().hasValue;
      page.close();
      return shows;
    }

    final page = c.listen(provider, (_, _) {});
    await tester.pump();
    page.close();

    await tester.pump(const Duration(minutes: 4));
    expect(visitShowsDays(), isTrue);
    await tester.pump(const Duration(minutes: 2));
    expect(visitShowsDays(), isFalse);
    c.dispose();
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
