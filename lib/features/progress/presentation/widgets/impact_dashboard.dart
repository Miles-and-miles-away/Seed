import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/text_styles.dart';
import 'package:seed_app/features/progress/domain/entities/co2_chart_data.dart';
import 'package:seed_app/features/progress/domain/entities/co2_stats.dart';
import 'package:seed_app/features/progress/domain/entities/time_period.dart';
import 'package:seed_app/features/progress/domain/services/time_period_range.dart';
import 'package:seed_app/features/progress/presentation/providers/co2_chart_data_provider.dart';
import 'package:seed_app/features/progress/presentation/providers/co2_stats_provider.dart';
import 'package:seed_app/features/progress/presentation/providers/progress_providers.dart';
import 'package:seed_app/features/progress/presentation/widgets/co2_category_chart.dart';
import 'package:seed_app/features/progress/presentation/widgets/co2_total_card.dart';
import 'package:seed_app/features/progress/presentation/widgets/co2_trend_chart.dart';
import 'package:seed_app/features/progress/presentation/widgets/equivalency_info_sheet.dart';
import 'package:seed_app/features/progress/presentation/widgets/equivalency_row.dart';
import 'package:seed_app/features/progress/presentation/widgets/slow_load.dart';
import 'package:seed_app/features/progress/presentation/widgets/time_period_selector.dart';
import 'package:seed_app/shared/widgets/widgets.dart';

/// The Impact segment body on the Progress screen. Owns the selected
/// [TimePeriod] state, renders the period selector + headline total
/// card, and reserves vertical space for the §6.3 (equivalencies) and
/// §6.4 (charts) sections that ship later.
class ImpactDashboard extends ConsumerStatefulWidget {
  const ImpactDashboard({super.key});

  @override
  ConsumerState<ImpactDashboard> createState() => _ImpactDashboardState();
}

class _ImpactDashboardState extends ConsumerState<ImpactDashboard> {
  TimePeriod _period = TimePeriod.today;
  Co2Stats? _lastStats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final fresh = ref.watch(co2StatsProvider(_period));
    // A period switch is a fresh load; the last totals hold the layout.
    final last = _lastStats;
    final waits = fresh.isLoading && last != null;
    final statsAsync = waits ? AsyncData(last) : fresh;
    if (fresh.hasValue) _lastStats = fresh.value;

    final totals = statsAsync.when(
      data: (stats) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Co2TotalCard(stats: stats),
          // Equivalencies make no sense at zero -- four "0"
          // cards read as failure. Hide the whole section
          // until the user has logged at least one action.
          if (stats.totalGrams > 0) ...[
            const SizedBox(height: spacingLg),
            TermWithInfo(
              term: Padding(
                padding: const EdgeInsets.only(left: spacingXs),
                child: Text(
                  l10n.equivalentToHeader.toUpperCase(),
                  style: theme.overline,
                ),
              ),
              tooltip: l10n.impactInfoTooltip,
              onPressed: () => EquivalencyInfoSheet.show(context),
            ),
            const SizedBox(height: spacingSm),
            EquivalencyRow(totalGrams: stats.totalGrams),
          ],
        ],
      ),
      loading: () => Co2TotalCard.loading(period: _period),
      error: (_, _) => SizedBox(
        height: 160,
        child: Center(
          child: ErrorDisplay(
            onRetry: () => ref.invalidate(serverMonthSummariesProvider),
          ),
        ),
      ),
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: spacingLg,
        vertical: spacingMd,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TimePeriodSelector(
            selected: _period,
            onChanged: (p) => setState(() => _period = p),
          ),
          const SizedBox(height: spacingLg),
          if (waits)
            SlowLoad(
              key: ValueKey(_period),
              builder: (_, {required slow}) =>
                  Opacity(opacity: slow ? opacityDisabled : 1, child: totals),
            )
          else
            totals,
          _ChartsSection(period: _period),
          const SizedBox(height: spacingXxl),
        ],
      ),
    );
  }
}

/// Trend scatter + category donut, stacked vertically beneath the
/// equivalencies row. Each chart hides itself when its data isn't
/// plottable (fewer than two days for the trend; no category-tagged
/// data in the window for the donut). When both hide there's no
/// "Charts" heading or visual chrome left -- the dashboard simply
/// ends at the equivalencies.
class _ChartsSection extends ConsumerStatefulWidget {
  const _ChartsSection({required this.period});

  final TimePeriod period;

  @override
  ConsumerState<_ChartsSection> createState() => _ChartsSectionState();
}

class _ChartsSectionState extends ConsumerState<_ChartsSection> {
  Co2TrendData? _trend;
  Co2CategoryData? _category;
  late int _categoryDays;

  @override
  Widget build(BuildContext context) {
    final trendAsync = ref.watch(co2TrendDataProvider(widget.period));
    final categoryAsync = ref.watch(co2CategoryDataProvider(widget.period));

    // The last charts stay up while a new period loads.
    final trendData = _trend = trendAsync.isLoading
        ? trendAsync.value ?? _trend
        : trendAsync.value;
    final categoryData = _category = categoryAsync.isLoading
        ? categoryAsync.value ?? _category
        : categoryAsync.value;
    if (!categoryAsync.isLoading || categoryAsync.hasValue) {
      _categoryDays = TimePeriodRange.trendWindowDays(widget.period);
    }
    final hasTrend = trendData?.isPlottable ?? false;
    final hasCategory = categoryData?.isPlottable ?? false;

    if (!hasTrend && !hasCategory) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: spacingLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasTrend) Co2TrendChart(data: trendData!),
          if (hasTrend && hasCategory) const SizedBox(height: spacingMd),
          if (hasCategory)
            Co2CategoryChart(data: categoryData!, windowDays: _categoryDays),
        ],
      ),
    );
  }
}
