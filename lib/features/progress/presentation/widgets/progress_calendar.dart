import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/progress/domain/entities/calendar_day_data.dart';
import 'package:seed_app/shared/widgets/widgets.dart';
import '../providers/progress_providers.dart';
import 'calendar_day_cell.dart';
import 'day_detail_bottom_sheet.dart';

int _startingWeekday(BuildContext context, DateTime month) {
  final firstDay = MaterialLocalizations.of(context).firstDayOfWeekIndex;
  return (DateTime(month.year, month.month).weekday - firstDay) % 7;
}

int _weekRows(int startingWeekday, int dayCount) =>
    ((startingWeekday + dayCount) / DateTime.daysPerWeek).ceil();

/// Monthly calendar view showing daily progress.
///
/// Displays a grid of days with balls sized by goal completion,
/// with navigation to previous months.
class ProgressCalendar extends ConsumerWidget {
  const ProgressCalendar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedMonth = ref.watch(selectedMonthProvider);
    final calendarDataAsync = ref.watch(monthCalendarDataProvider);
    final cellHeight = CalendarDayCell.heightFor(
      MediaQuery.textScalerOf(context),
    );
    final canGoNext = ref
        .watch(selectedMonthProvider.notifier)
        .canGoToNextMonth;

    return Column(
      children: [
        _buildHeader(context, ref, selectedMonth, canGoNext),
        const SizedBox(height: spacingSm),
        _buildWeekdayLabels(context),
        const SizedBox(height: spacingSm),
        calendarDataAsync.when(
          data: (data) =>
              _buildCalendarGrid(context, selectedMonth, data, cellHeight),
          loading: () => SkeletonGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: DateTime.daysPerWeek,
              mainAxisExtent: cellHeight - spacingXs,
              mainAxisSpacing: spacingXs,
              crossAxisSpacing: spacingXs,
            ),
            itemCount:
                DateTime.daysPerWeek *
                _weekRows(
                  _startingWeekday(context, selectedMonth),
                  DateUtils.getDaysInMonth(
                    selectedMonth.year,
                    selectedMonth.month,
                  ),
                ),
          ),
          error: (_, _) => SizedBox(
            height: 200,
            child: Center(
              child: ErrorDisplay(
                compact: true,
                onRetry: () => ref.invalidate(monthCalendarDataProvider),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(
    BuildContext context,
    WidgetRef ref,
    DateTime selectedMonth,
    bool canGoNext,
  ) {
    final theme = Theme.of(context);
    final monthFormat = DateFormat.yMMMM(
      Localizations.localeOf(context).toString(),
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          onPressed: () {
            ref.read(selectedMonthProvider.notifier).goToPreviousMonth();
          },
          icon: const Icon(Icons.chevron_left),
          tooltip: MaterialLocalizations.of(context).previousMonthTooltip,
        ),
        Text(
          monthFormat.format(selectedMonth),
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        IconButton(
          onPressed: canGoNext
              ? () {
                  ref.read(selectedMonthProvider.notifier).goToNextMonth();
                }
              : null,
          icon: const Icon(Icons.chevron_right),
          tooltip: MaterialLocalizations.of(context).nextMonthTooltip,
        ),
      ],
    );
  }

  Widget _buildWeekdayLabels(BuildContext context) {
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final firstDay = MaterialLocalizations.of(context).firstDayOfWeekIndex;
    // Narrow stand-alone weekdays: the first letter of the short form
    // collides in Spanish (martes and miércoles are both "M").
    final weekdays = List.generate(7, (i) {
      // Jan 5, 2025 is a Sunday
      final date = DateTime(2025, 1, 5 + firstDay + i);
      return DateFormat('ccccc', locale).format(date);
    });

    return Row(
      children: weekdays.map((day) {
        return Expanded(
          child: Center(
            child: Text(
              day,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCalendarGrid(
    BuildContext context,
    DateTime selectedMonth,
    List<CalendarDayData> calendarData,
    double cellHeight,
  ) {
    final l10n = AppLocalizations.of(context);
    final fullDate = MaterialLocalizations.of(context).formatFullDate;
    final startingWeekday = _startingWeekday(context, selectedMonth);

    void showDay(DateTime date) =>
        DayDetailBottomSheet.show(context, date: date);

    // Build rows
    final rows = <Widget>[];
    var currentDay = 0;

    final numRows = _weekRows(startingWeekday, calendarData.length);

    for (var row = 0; row < numRows; row++) {
      final cells = <Widget>[];

      for (var col = 0; col < 7; col++) {
        final cellIndex = row * 7 + col;

        if (cellIndex < startingWeekday || currentDay >= calendarData.length) {
          // Empty cell
          cells.add(Expanded(child: SizedBox(height: cellHeight)));
        } else {
          final dayData = calendarData[currentDay];
          cells.add(
            Expanded(
              child: SizedBox(
                height: cellHeight,
                child: dayData.isFuture
                    ? CalendarDayCell(data: dayData)
                    : Semantics(
                        button: true,
                        label: l10n.calendarDayLabel(
                          fullDate(dayData.date),
                          dayData.goalCount,
                          dayData.goalTarget,
                        ),
                        onTap: () => showDay(dayData.date),
                        excludeSemantics: true,
                        child: CalendarDayCell(
                          data: dayData,
                          onTap: () => showDay(dayData.date),
                        ),
                      ),
              ),
            ),
          );
          currentDay++;
        }
      }

      rows.add(Row(children: cells));
    }

    return Column(children: rows);
  }
}
