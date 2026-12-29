import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/helpers.dart';
import 'package:seed_app/features/progress/domain/entities/co2_chart_data.dart';

/// Scatter-plot trend chart for daily CO2 across the dashboard's
/// rolling window. Each day with logged activity contributes one dot
/// at its actual calendar offset (so gaps in activity show as
/// horizontal gaps, not collapsed adjacent dots). A dashed horizontal
/// line marks the mean across days with data. The y-axis is
/// logarithmic, so one very large day does not flatten the others.
///
/// The widget takes [Co2TrendData] directly rather than reading the
/// provider itself so the dashboard can decide whether to render
/// (`data.isPlottable`) and so widget tests don't need provider
/// overrides for charts.
class Co2TrendChart extends StatefulWidget {
  const Co2TrendChart({required this.data, super.key});

  static const double height = 220;

  /// The axis floor: smaller days are drawn on it.
  static const int minPlotGrams = 10;

  final Co2TrendData data;

  @override
  State<Co2TrendChart> createState() => _Co2TrendChartState();
}

class _Co2TrendChartState extends State<Co2TrendChart> {
  // Fresh closures never compare equal, so fl_chart would replay its tween.
  (Co2TrendData, ThemeData, String, double)? _chartInputs;
  late LineChartData _chartData;

  LineChartData _cachedChart(
    (Co2TrendData, ThemeData, String, double) inputs,
    LineChartData Function() build,
  ) {
    if (inputs != _chartInputs) {
      _chartInputs = inputs;
      _chartData = build();
    }
    return _chartData;
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dateFormat = DateFormat.MMMd(locale);

    // x-axis is in days since windowStart so calendar gaps render
    // as visual gaps.
    final daysInWindow = data.dayIndex(data.windowEnd).toDouble();
    final maxX = math.max<double>(daysInWindow - 1, 1);

    final dotSpots = data.points
        .map((p) => FlSpot(data.dayIndex(p.date).toDouble(), _logKg(p.grams)))
        .toList(growable: false);

    // Whole decades around the data, and at least one of them.
    final ys = dotSpots.map((s) => s.y);
    final minY = ys.reduce(math.min).floorToDouble();
    final maxY = math.max(ys.reduce(math.max).ceilToDouble(), minY + 1);
    final avgY = _logKg(data.averageGrams);
    final yInterval = maxY - minY == 1 ? 0.1 : 1.0;

    String yLabel(double kg) => formatDecimal(
      kg,
      l10n.localeName,
      maxDigits: math.max(0, -minY.toInt()),
    );
    final yLabelStyle = theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    // The top and bottom labels are the longest ones.
    final yLabelWidth =
        spacingSm +
        [minY, maxY]
            .map((y) => _textWidth(context, yLabel(_tickKg(y)!), yLabelStyle))
            .reduce(math.max);

    final dotsSeries = LineChartBarData(
      spots: dotSpots,
      color: Colors.transparent,
      barWidth: 0,
      dotData: FlDotData(
        getDotPainter: (spot, percent, bar, index) =>
            FlDotCirclePainter(radius: 4, color: theme.colorScheme.primary),
      ),
    );

    final avgColor = theme.colorScheme.onSurfaceVariant.withValues(
      alpha: opacityModerate,
    );
    final avgSeries = LineChartBarData(
      spots: [FlSpot(0, avgY), FlSpot(maxX, avgY)],
      color: avgColor,
      barWidth: 1.5,
      dashArray: const [4, 4],
      dotData: const FlDotData(show: false),
    );

    final trendColor = theme.colorScheme.tertiary;
    final fit = data.trendFit;
    final trendSpots = fit == null
        ? null
        : _clipToPlot(
            y0: fit.intercept - _log10GramsPerKg,
            y1: fit.intercept + fit.slope * maxX - _log10GramsPerKg,
            maxX: maxX,
            minY: minY,
            maxY: maxY,
          );
    final trendSeries = trendSpots == null
        ? null
        : LineChartBarData(
            spots: trendSpots,
            color: trendColor,
            dotData: const FlDotData(show: false),
          );

    return Container(
      padding: const EdgeInsets.fromLTRB(
        spacingMd,
        spacingLg,
        spacingLg,
        spacingSm,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: borderRadiusMd,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: spacingSm),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.trendChartTitle(daysInWindow.toInt()),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                // Inline legend so users know what each line means.
                Flexible(
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: spacingSm,
                    children: [
                      _LegendItem(
                        color: avgColor,
                        label: l10n.trendChartAverageLabel,
                      ),
                      if (trendSeries != null)
                        _LegendItem(
                          color: trendColor,
                          label: l10n.trendChartTrendLabel,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: spacingSm),
            child: Text(
              l10n.trendChartAxisNote,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: spacingSm),
          Semantics(
            label: l10n.trendChartSemantics(
              daysInWindow.toInt(),
              formatCO2Compact(data.averageGrams.round(), locale),
              formatCO2Compact(
                data.points.fold(0, (a, p) => math.max(a, p.grams)),
                locale,
              ),
            ),
            child: ExcludeSemantics(
              child: SizedBox(
                height: Co2TrendChart.height,
                child: LineChart(
                  _cachedChart(
                    (data, theme, locale, yLabelWidth),
                    () => LineChartData(
                      minX: 0,
                      maxX: maxX,
                      minY: minY,
                      maxY: maxY,
                      lineBarsData: [dotsSeries, avgSeries, ?trendSeries],
                      gridData: FlGridData(
                        drawVerticalLine: false,
                        horizontalInterval: yInterval,
                        checkToShowHorizontalLine: (y) => _tickKg(y) != null,
                        getDrawingHorizontalLine: (_) => FlLine(
                          color: theme.dividerColor.withValues(
                            alpha: opacityMedium,
                          ),
                          strokeWidth: 0.5,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(),
                        rightTitles: const AxisTitles(),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: yLabelWidth,
                            interval: yInterval,
                            getTitlesWidget: (value, meta) {
                              final kg = _tickKg(value);
                              if (kg == null) return const SizedBox.shrink();
                              return Text(
                                yLabel(kg),
                                softWrap: false,
                                style: yLabelStyle,
                              );
                            },
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 24,
                            interval: maxX,
                            getTitlesWidget: (value, meta) {
                              // Show only first, middle, last to keep
                              // labels readable across 7/30/90-day windows.
                              final mid = maxX / 2;
                              final epsilon = maxX * 0.02;
                              final atStart = value <= epsilon;
                              final atEnd = value >= maxX - epsilon;
                              final atMid = (value - mid).abs() <= epsilon;
                              if (!atStart && !atEnd && !atMid) {
                                return const SizedBox.shrink();
                              }
                              final date = data.dayAt(value.round());
                              return Padding(
                                padding: const EdgeInsets.only(top: spacingXs),
                                child: Text(
                                  dateFormat.format(date),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipItems: (touched) => touched.map((spot) {
                            // Avg line is barIndex 1; skip its tooltip so
                            // users don't tap the dashed line and get a
                            // confusing "average" duplicate at every x.
                            if (spot.barIndex != 0) return null;
                            final date = data.dayAt(spot.x.round());
                            final grams = data.points[spot.spotIndex].grams;
                            return LineTooltipItem(
                              '${dateFormat.format(date)}\n'
                              '${formatCO2Compact(grams, l10n.localeName)}',
                              theme.textTheme.bodySmall ?? const TextStyle(),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The visible part of the fitted line, as the two endpoints of its
  /// segment inside the plot area. Null when the fit never enters the
  /// drawn y-range, so a steep fit is trimmed rather than drawn
  /// outside the axes.
  List<FlSpot>? _clipToPlot({
    required double y0,
    required double y1,
    required double maxX,
    required double minY,
    required double maxY,
  }) {
    final dy = y1 - y0;
    if (dy == 0) {
      if (y0 < minY || y0 > maxY) return null;
      return [FlSpot(0, y0), FlSpot(maxX, y0)];
    }

    final tAtMin = (minY - y0) / dy;
    final tAtMax = (maxY - y0) / dy;
    final lo = math.max(math.min(tAtMin, tAtMax), 0);
    final hi = math.min(math.max(tAtMin, tAtMax), 1);
    if (hi <= lo) return null;

    return [FlSpot(lo * maxX, y0 + dy * lo), FlSpot(hi * maxX, y0 + dy * hi)];
  }

  static const _log10GramsPerKg = 3;

  /// The kg value of a 1, 2 or 5 tick at log10 height [y], or null for
  /// a height between ticks. log10 of 2 and 5 are 0.3 and 0.7.
  double? _tickKg(double y) {
    final tenths = (y * 10).round();
    final mantissa = const {0: 1, 3: 2, 7: 5}[tenths % 10];
    if (mantissa == null) return null;
    return mantissa * math.pow(10, (tenths / 10).floor()).toDouble();
  }

  double _textWidth(BuildContext context, String text, TextStyle? style) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
    )..layout();
    final width = painter.width.ceilToDouble();
    painter.dispose();
    return width;
  }

  double _logKg(num grams) =>
      math.log(math.max(grams, Co2TrendChart.minPlotGrams) / 1000) / math.ln10;
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 16, height: 1.5, color: color),
        const SizedBox(width: spacingXs),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
