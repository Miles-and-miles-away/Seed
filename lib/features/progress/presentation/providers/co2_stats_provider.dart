import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/progress/domain/entities/co2_stats.dart';
import 'package:seed_app/features/progress/domain/entities/time_period.dart';
import 'package:seed_app/features/progress/domain/services/time_period_range.dart';
import 'package:seed_app/features/progress/presentation/providers/progress_providers.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';

part 'co2_stats_provider.g.dart';

/// Aggregated CO2 totals for the Impact dashboard.
///
/// Computes the sum of `totalCo2Grams` across daily summaries in the
/// requested period and the equivalent previous-period total used for
/// the period-over-period comparison badge.
///
/// For [TimePeriod.allTime] we read `user.totalCo2Grams` directly
/// (already aggregated on the user doc) and treat the previous period
/// as zero-width so the comparison badge stays hidden.
@riverpod
AsyncValue<Co2Stats> co2Stats(Ref ref, TimePeriod period) {
  if (period == TimePeriod.allTime) {
    // Watching just this field is cheap and keeps the total live.
    final total = ref.watch(
      currentUserProvider.select((user) => user.value?.totalCo2Grams ?? 0),
    );
    return AsyncData(
      Co2Stats(
        totalGrams: total,
        previousTotalGrams: 0,
        percentChange: 0,
        period: period,
      ),
    );
  }

  final now = ref.watch(clockProvider)();
  return ref.watch(impactSummariesProvider(period)).whenData((summaries) {
    int gramsIn(DateRange range) => summariesIn(
      range,
      summaries,
    ).fold(0, (sum, s) => sum + s.totalCo2Grams);

    final current = gramsIn(TimePeriodRange.current(period, now: now));
    final previous = gramsIn(TimePeriodRange.previous(period, now: now));
    return Co2Stats(
      totalGrams: current,
      previousTotalGrams: previous,
      percentChange: previous > 0 ? (current - previous) / previous * 100 : 0,
      period: period,
    );
  });
}
