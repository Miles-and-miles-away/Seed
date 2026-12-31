import 'package:flutter/material.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/helpers.dart';
import 'package:seed_app/features/progress/domain/entities/co2_stats.dart';
import 'package:seed_app/features/progress/domain/entities/time_period.dart';
import 'package:seed_app/features/progress/presentation/widgets/period_comparison_badge.dart';
import 'package:seed_app/features/progress/presentation/widgets/slow_load.dart';

/// Headline card on the Impact dashboard: the total CO2 saved for the
/// selected period, the period header,
/// and a comparison badge against the previous equivalent period.
class Co2TotalCard extends StatelessWidget {
  const Co2TotalCard({required this.stats, super.key}) : isLoading = false;

  /// The card without its number, at its final place and size.
  Co2TotalCard.loading({required TimePeriod period, super.key})
    : stats = Co2Stats(
        totalGrams: 0,
        previousTotalGrams: 0,
        percentChange: 0,
        period: period,
      ),
      isLoading = true;

  /// Smaller than the number, so the card keeps its height.
  static const _spinnerSize = 24.0;

  final Co2Stats stats;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    final headerText = switch (stats.period) {
      TimePeriod.today => l10n.co2SavedToday,
      TimePeriod.thisWeek => l10n.co2SavedThisWeek,
      TimePeriod.thisMonth => l10n.co2SavedThisMonth,
      TimePeriod.allTime => l10n.co2SavedAllTime,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(spacingXl),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(
          alpha: opacityMedium,
        ),
        borderRadius: borderRadiusLg,
      ),
      child: Column(
        children: [
          Semantics(
            label: isLoading ? l10n.loadingLabel : null,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Visibility(
                  visible: !isLoading,
                  maintainState: true,
                  maintainAnimation: true,
                  maintainSize: true,
                  child: Text(
                    formatCO2Compact(stats.totalGrams, l10n.localeName),
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (isLoading)
                  SlowLoad(
                    builder: (_, {required slow}) => SizedBox.square(
                      dimension: _spinnerSize,
                      child: slow ? const CircularProgressIndicator() : null,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: spacingXs),
          Text(
            headerText,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: spacingMd),
          PeriodComparisonBadge(stats: stats),
        ],
      ),
    );
  }
}
