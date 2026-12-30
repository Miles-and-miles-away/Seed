import 'dart:async';

import 'package:flutter/material.dart' show DateUtils;
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:seed_app/core/utils/date_helpers.dart';
import 'package:seed_app/features/actions/presentation/providers/outbox_providers.dart'
    show summaryOverlayProvider;
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/progress/data/impact_equivalencies_data.dart';
import 'package:seed_app/features/progress/data/models/daily_summary_model.dart';
import 'package:seed_app/features/progress/data/repositories/progress_repository.dart';
import 'package:seed_app/features/progress/domain/entities/calendar_day_data.dart';
import 'package:seed_app/features/progress/domain/entities/time_period.dart';
import 'package:seed_app/features/progress/domain/services/time_period_range.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';

part 'progress_providers.g.dart';

@riverpod
ProgressRepository progressRepository(Ref ref) {
  return ProgressRepository(
    ref.watch(firestoreProvider),
    clock: ref.watch(clockProvider),
    overlay: ref.watch(summaryOverlayProvider),
  );
}

/// Loads and caches impact equivalency metadata (conversion factors
/// and source URLs) from the bundled JSON asset. Cached for the
/// lifetime of the app -- factors are static scientific constants.
@Riverpod(keepAlive: true)
Future<List<EquivalencyMetadata>> impactEquivalenciesData(Ref ref) =>
    loadImpactEquivalencies();

/// The server's summaries of one month, live.
///
/// Built without the waiting logs, so a log does not restart the listener.
/// Keyed by account, so no account sees the days of another.
@riverpod
Stream<List<DailySummaryModel>> serverMonthSummaries(
  Ref ref,
  String userId,
  DateTime month,
) {
  final repository = ProgressRepository(ref.watch(firestoreProvider));
  var kept = false;
  return repository.watchMonthSummaries(userId, month).map((summaries) {
    if (!kept) ref.keepBriefly();
    kept = true;
    return summaries;
  });
}

/// The summaries of one month, with the logs that wait on this device.
@riverpod
AsyncValue<List<DailySummaryModel>> monthSummaries(Ref ref, DateTime month) {
  final userId = ref.watch(userIdProvider);
  if (userId == null) return const AsyncData([]);

  final overlay = ref.watch(summaryOverlayProvider);
  final (:from, :to) = monthDateKeys(month);
  final server = ref.watch(serverMonthSummariesProvider(userId, month));
  final last = server.value;
  // A listener that fails keeps the days it has read.
  if (server.hasError && last != null) {
    return AsyncData(overlay(last, from, to));
  }
  return server.whenData((days) => overlay(days, from, to));
}

/// All summaries of the months that the Impact page shows for [period],
/// out of the same month listeners as the calendar; dayChangeProvider
/// invalidates it at midnight.
@riverpod
AsyncValue<List<DailySummaryModel>> impactSummaries(
  Ref ref,
  TimePeriod period,
) {
  final now = ref.watch(clockProvider)();
  final previous = TimePeriodRange.previous(period, now: now).start;
  final window = TimePeriodRange.trendWindow(period, now: now).start;
  final first = previous.isBefore(window) ? previous : window;

  final months = [
    for (
      var month = DateTime(first.year, first.month);
      !month.isAfter(now);
      month = DateTime(month.year, month.month + 1)
    )
      ref.watch(monthSummariesProvider(month)),
  ];
  final missing = months.where((month) => !month.hasValue);
  if (missing.isEmpty) {
    return AsyncData([for (final month in months) ...month.requireValue]);
  }
  final failed = missing.where((month) => month.hasError).firstOrNull;
  return failed == null
      ? const AsyncLoading()
      : AsyncError(failed.error!, failed.stackTrace!);
}

/// The [summaries] of the days inside [range].
Iterable<DailySummaryModel> summariesIn(
  DateRange range,
  List<DailySummaryModel> summaries,
) {
  final from = formatDateKey(range.start);
  final end = formatDateKey(range.end);
  return summaries.where(
    (s) => s.date.compareTo(from) >= 0 && s.date.compareTo(end) < 0,
  );
}

/// Today's summary for the Rainbow Sun visualization, out of the same
/// month as the calendar; dayChangeProvider invalidates it at midnight.
@riverpod
AsyncValue<DailySummaryModel?> todaySummary(Ref ref) {
  final now = ref.watch(clockProvider)();
  final today = formatDateKey(now);
  return ref
      .watch(monthSummariesProvider(DateTime(now.year, now.month)))
      .whenData((days) => days.where((s) => s.date == today).firstOrNull);
}

/// User's daily goal target from their profile.
@riverpod
int? dailyGoalTarget(Ref ref) {
  return ref.watch(
    currentUserProvider.select((user) => user.value?.dailyGoalTarget),
  );
}

/// Daily goal target used until the user sets their own.
const defaultDailyGoalTarget = 3;

/// The daily goal target in effect: the user's own, else the default.
@riverpod
int effectiveDailyGoalTarget(Ref ref) =>
    ref.watch(dailyGoalTargetProvider) ?? defaultDailyGoalTarget;

/// Whether the user needs to set up their daily goal target.
@riverpod
bool needsDailyTargetSetup(Ref ref) {
  final hasUser = ref.watch(
    currentUserProvider.select((user) => user.value != null),
  );
  if (!hasUser) return false;
  return ref.watch(dailyGoalTargetProvider) == null;
}

/// Currently selected month for the calendar view.
@riverpod
class SelectedMonth extends _$SelectedMonth {
  @override
  DateTime build() {
    final now = ref.watch(clockProvider)();
    return DateTime(now.year, now.month);
  }

  void goToPreviousMonth() {
    state = DateTime(state.year, state.month - 1);
  }

  void goToNextMonth() {
    final now = ref.read(clockProvider)();
    final nextMonth = DateTime(state.year, state.month + 1);
    // Don't allow navigating to future months
    if (nextMonth.year < now.year ||
        (nextMonth.year == now.year && nextMonth.month <= now.month)) {
      state = nextMonth;
    }
  }

  bool get canGoToNextMonth {
    final now = ref.read(clockProvider)();
    return state.year < now.year ||
        (state.year == now.year && state.month < now.month);
  }
}

const _summaryCacheDuration = Duration(minutes: 5);

extension SummaryCache on Ref {
  /// Keeps a loaded period for a few minutes, so switching back to it
  /// reads nothing. The limit lets logs from another device show.
  void keepBriefly() {
    if (!mounted) return;
    final timer = Timer(_summaryCacheDuration, keepAlive().close);
    onDispose(timer.cancel);
  }
}

/// One [CalendarDayData] for each day of [month].
List<CalendarDayData> calendarDays(
  List<DailySummaryModel> summaries, {
  required DateTime month,
  required DateTime today,
  required int goalTarget,
}) {
  final byDay = {for (final s in summaries) s.date: s};
  return List.generate(DateUtils.getDaysInMonth(month.year, month.month), (i) {
    final date = DateTime(month.year, month.month, i + 1);
    final summary = byDay[formatDateKey(date)];
    return CalendarDayData(
      date: date,
      goalCount: summary?.goalCount ?? 0,
      goalTarget: goalTarget,
      completedSdgs: summary?.completedSdgs ?? const [],
      isToday: isSameCalendarDay(date, today),
      isFuture: date.isAfter(today),
    );
  });
}

/// Calendar data for the selected month; dayChangeProvider invalidates it
/// at midnight.
@riverpod
AsyncValue<List<CalendarDayData>> monthCalendarData(Ref ref) {
  final month = ref.watch(selectedMonthProvider);
  final today = ref.watch(clockProvider)();
  final goalTarget = ref.watch(effectiveDailyGoalTargetProvider);
  return ref
      .watch(monthSummariesProvider(month))
      .whenData(
        (summaries) => calendarDays(
          summaries,
          month: month,
          today: today,
          goalTarget: goalTarget,
        ),
      );
}

/// Notifier to save the daily goal target.
@riverpod
class DailyTargetNotifier extends _$DailyTargetNotifier {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  Future<void> saveTarget(int target) async {
    state = const AsyncValue.loading();
    final result = await AsyncValue.guard(() async {
      final user = ref.read(currentUserProvider).value;
      if (user == null) throw Exception('Not logged in');

      final repository = ref.read(progressRepositoryProvider);
      await repository.saveDailyGoalTarget(user.uid, target);
    });

    // Only update state if provider is still mounted
    if (ref.mounted) {
      state = result;
    }
  }
}
