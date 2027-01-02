import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/actions/data/models/action_log_model.dart';
import 'package:seed_app/features/actions/presentation/providers/actions_providers.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/challenge/presentation/providers/challenge_providers.dart';
import 'package:seed_app/features/eco_fact/presentation/providers/eco_fact_providers.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/progress/data/models/daily_summary_model.dart';
import 'package:seed_app/features/progress/data/repositories/progress_repository.dart';
import 'package:seed_app/features/progress/domain/entities/time_period.dart';
import 'package:seed_app/features/progress/presentation/providers/co2_chart_data_provider.dart';
import 'package:seed_app/features/progress/presentation/providers/co2_stats_provider.dart';
import 'package:seed_app/features/progress/presentation/providers/progress_providers.dart';
import 'package:seed_app/features/settings/data/models/action_reminder_model.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';
import 'package:seed_app/shared/providers/day_change_provider.dart';

import '../../helpers/test_helpers.dart';

/// Counts builds of the dialog-shown notifier like the other overrides.
class _CountingDialogShown extends ChallengeDialogShown {
  _CountingDialogShown(this.onBuild);
  final void Function() onBuild;

  @override
  bool build() {
    onBuild();
    return false;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const testUser = AppUserModel(uid: 'test-uid', email: 'test@example.com');
  const period = TimePeriod.today;

  /// Every provider the notifier refreshes, overridden to count builds.
  (ProviderContainer, Map<String, int>) createContainer(
    DateTime Function() clock,
  ) {
    final builds = <String, int>{};
    void built(String name) => builds[name] = (builds[name] ?? 0) + 1;
    final container = ProviderContainer(
      overrides: [
        userOverride(testUser),
        clockProvider.overrideWithValue(clock),
        todayChallengeProvider.overrideWith((_) async {
          built('todayChallenge');
          return null;
        }),
        isTodayChallengeCompletedProvider.overrideWith((_) {
          built('isTodayChallengeCompleted');
          return false;
        }),
        challengeStreakProvider.overrideWith((_) {
          built('challengeStreak');
          return 0;
        }),
        todayEcoFactProvider.overrideWith((_) async {
          built('todayEcoFact');
          return null;
        }),
        isTodayFactViewedProvider.overrideWith((_) {
          built('isTodayFactViewed');
          return false;
        }),
        isEcoFactLockedProvider.overrideWith((_) {
          built('isEcoFactLocked');
          return true;
        }),
        hasUnreadFactProvider.overrideWith((_) {
          built('hasUnreadFact');
          return false;
        }),
        ecoFactInboxProvider.overrideWith((_) async {
          built('ecoFactInbox');
          return const [];
        }),
        activeMultiDayChallengeProvider.overrideWith((_) {
          built('activeMultiDayChallenge');
          return null;
        }),
        shouldShowChallengeDialogProvider.overrideWith((_) {
          built('shouldShowChallengeDialog');
          return false;
        }),
        challengeDialogShownProvider.overrideWith(
          () => _CountingDialogShown(() => built('challengeDialogShown')),
        ),
        todayActionsProvider.overrideWith((_) {
          built('todayActions');
          return Stream.value(const <ActionLogModel>[]);
        }),
        todaySummaryProvider.overrideWith((_) {
          built('todaySummary');
          return const AsyncData(null);
        }),
        monthCalendarDataProvider.overrideWith((_) {
          built('monthCalendarData');
          return const AsyncData([]);
        }),
        impactSummariesProvider.overrideWith((_, _) {
          built('impactSummaries');
          return const AsyncData([]);
        }),
        actionRemindersProvider.overrideWith((_) {
          built('actionReminders');
          return const <String, ActionReminder>{};
        }),
        dailyGreetingDueProvider.overrideWith((_) {
          built('dailyGreetingDue');
          return false;
        }),
        returningAfterBreakProvider.overrideWith((_) {
          built('returningAfterBreak');
          return false;
        }),
      ],
    );
    addTearDown(container.dispose);
    container
      ..listen(dayChangeProvider, (_, _) {})
      ..listen(todayChallengeProvider, (_, _) {})
      ..listen(isTodayChallengeCompletedProvider, (_, _) {})
      ..listen(challengeStreakProvider, (_, _) {})
      ..listen(todayEcoFactProvider, (_, _) {})
      ..listen(isTodayFactViewedProvider, (_, _) {})
      ..listen(isEcoFactLockedProvider, (_, _) {})
      ..listen(hasUnreadFactProvider, (_, _) {})
      ..listen(ecoFactInboxProvider, (_, _) {})
      ..listen(activeMultiDayChallengeProvider, (_, _) {})
      ..listen(shouldShowChallengeDialogProvider, (_, _) {})
      ..listen(challengeDialogShownProvider, (_, _) {})
      ..listen(todayActionsProvider, (_, _) {})
      ..listen(todaySummaryProvider, (_, _) {})
      ..listen(monthCalendarDataProvider, (_, _) {})
      ..listen(impactSummariesProvider(period), (_, _) {})
      ..listen(actionRemindersProvider, (_, _) {})
      ..listen(dailyGreetingDueProvider, (_, _) {})
      ..listen(returningAfterBreakProvider, (_, _) {});
    return (container, builds);
  }

  group('DayChangeNotifier', () {
    test('build returns the date key of the clock', () {
      final (container, _) = createContainer(() => DateTime(2026, 6, 17, 9));

      expect(container.read(dayChangeProvider), '2026-06-17');
    });

    test('checkDayChanged does nothing on the same day', () async {
      var current = DateTime(2026, 6, 17, 9);
      final (container, builds) = createContainer(() => current);
      expect(builds, hasLength(18));

      current = DateTime(2026, 6, 17, 23, 59);
      container.read(dayChangeProvider.notifier).checkDayChanged();
      await Future<void>.delayed(Duration.zero);

      expect(container.read(dayChangeProvider), '2026-06-17');
      expect(builds.values, everyElement(1));
    });

    test('checkDayChanged refreshes all 18 day-sensitive providers', () async {
      var current = DateTime(2026, 6, 17, 23, 59);
      final (container, builds) = createContainer(() => current);
      expect(builds.values, everyElement(1));

      current = DateTime(2026, 6, 18, 0, 0, 1);
      container.read(dayChangeProvider.notifier).checkDayChanged();
      await Future<void>.delayed(Duration.zero);

      expect(container.read(dayChangeProvider), '2026-06-18');
      expect(builds, hasLength(18));
      expect(builds.values, everyElement(2), reason: '$builds');
    });
  });

  group('the calendar over midnight', () {
    late DateTime current;

    Future<ProviderContainer> calendarAt(DateTime now) async {
      current = now;
      final c = await pumpedContainer([
        clockProvider.overrideWithValue(() => current),
        userOverride(testUser),
        userIdProvider.overrideWithValue('u'),
        serverMonthSummariesProvider.overrideWith(
          (_, key) => Stream.value([
            DailySummaryModel(date: monthDateKeys(key.$2).from, goalCount: 9),
            DailySummaryModel(date: monthDateKeys(key.$2).to, goalCount: 4),
          ]),
        ),
      ]);
      c
        ..listen(todaySummaryProvider, (_, _) {})
        ..listen(monthCalendarDataProvider, (_, _) {})
        ..read(dayChangeProvider);
      await pumpEventQueue();
      return c;
    }

    int? todayCount(ProviderContainer c) =>
        c.read(todaySummaryProvider).value?.goalCount;

    DateTime todayCell(ProviderContainer c) => c
        .read(monthCalendarDataProvider)
        .requireValue
        .singleWhere((d) => d.isToday)
        .date;

    test('a new month opens the calendar on that month', () async {
      final c = await calendarAt(DateTime(2026, 6, 30, 23, 59));
      expect(todayCount(c), 4);
      expect(todayCell(c), DateTime(2026, 6, 30));

      current = DateTime(2026, 7, 1, 0, 0, 1);
      c.read(dayChangeProvider.notifier).checkDayChanged();
      await pumpEventQueue();

      expect(c.read(selectedMonthProvider), DateTime(2026, 7));
      expect(todayCount(c), 9);
      expect(todayCell(c), DateTime(2026, 7));
    });

    test('a new day in the same month keeps the month on screen', () async {
      final c = await calendarAt(DateTime(2026, 6, 29, 23, 59));
      expect(todayCount(c), isNull);
      c.read(selectedMonthProvider.notifier).goToPreviousMonth();

      current = DateTime(2026, 6, 30, 0, 0, 1);
      c.read(dayChangeProvider.notifier).checkDayChanged();
      await pumpEventQueue();

      expect(todayCount(c), 4);
      expect(c.read(selectedMonthProvider), DateTime(2026, 5));
      c.read(selectedMonthProvider.notifier).goToNextMonth();
      await pumpEventQueue();
      expect(todayCell(c), DateTime(2026, 6, 30));
    });
  });

  test('Impact counts the new day after midnight', () async {
    var current = DateTime(2026, 6, 17, 23, 59);
    final c = await pumpedContainer([
      clockProvider.overrideWithValue(() => current),
      userOverride(testUser),
      userIdProvider.overrideWithValue('u'),
      serverMonthSummariesProvider.overrideWith(
        (_, _) => Stream.value([
          for (final (day, grams) in [('17', 100), ('18', 50)])
            DailySummaryModel(
              date: '2026-06-$day',
              totalCo2Grams: grams,
              categoryCo2Grams: {'food': grams},
            ),
        ]),
      ),
    ]);
    c
      ..listen(co2StatsProvider(period), (_, _) {})
      ..listen(co2TrendDataProvider(period), (_, _) {})
      ..listen(co2CategoryDataProvider(period), (_, _) {})
      ..read(dayChangeProvider);
    await pumpEventQueue();
    (int, int, int) shown() => (
      c.read(co2StatsProvider(period)).requireValue.totalGrams,
      c.read(co2TrendDataProvider(period)).requireValue.points.length,
      c.read(co2CategoryDataProvider(period)).requireValue.totalGrams,
    );
    expect(shown(), (100, 1, 100));

    current = DateTime(2026, 6, 18, 0, 0, 1);
    c.read(dayChangeProvider.notifier).checkDayChanged();
    await pumpEventQueue();

    expect(shown(), (50, 2, 150));
    expect(
      c.read(co2StatsProvider(period)).requireValue.previousTotalGrams,
      100,
    );
  });

  test('an egg earned today shows after midnight', () async {
    var current = DateTime(2026, 6, 17, 23, 59);
    final container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => current),
        userOverride(
          testUser.copyWith(
            eggPendingDiscovery: true,
            eggPendingDiscoverySince: DateTime(2026, 6, 17, 12),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    container
      ..listen(currentUserProvider, (_, _) {})
      ..listen(shouldShowEggDiscoveryProvider, (_, _) {});
    final dayChange = container.read(dayChangeProvider.notifier);
    await container.read(currentUserProvider.future);
    expect(container.read(shouldShowEggDiscoveryProvider), isFalse);

    current = DateTime(2026, 6, 18, 0, 0, 1);
    dayChange.checkDayChanged();

    expect(container.read(shouldShowEggDiscoveryProvider), isTrue);
  });
}
