import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/progress/domain/entities/calendar_day_data.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';
import 'package:seed_app/shared/widgets/widgets.dart';
import '../providers/progress_providers.dart';
import 'calendar_day_cell.dart';
import 'day_detail_bottom_sheet.dart';
import 'slow_load.dart';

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
    Widget emptyGrid() => _buildCalendarGrid(
      context,
      selectedMonth,
      calendarDays(
        const [],
        month: selectedMonth,
        today: ref.watch(clockProvider)(),
        goalTarget: ref.watch(effectiveDailyGoalTargetProvider),
      ),
      cellHeight,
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
          loading: () {
            final grid = emptyGrid();
            return Semantics(
              label: AppLocalizations.of(context).loadingLabel,
              excludeSemantics: true,
              child: IgnorePointer(
                child: SlowLoad(
                  key: ValueKey(selectedMonth),
                  builder: (_, {required slow}) =>
                      Opacity(opacity: slow ? opacityDisabled : 1, child: grid),
                ),
              ),
            );
          },
          error: (_, _) => Stack(
            alignment: Alignment.center,
            children: [
              // Holds the height of the month.
              Visibility(
                visible: false,
                maintainState: true,
                maintainAnimation: true,
                maintainSize: true,
                child: emptyGrid(),
              ),
              ErrorDisplay(
                compact: true,
                onRetry: () => ref.invalidate(serverMonthSummariesProvider),
              ),
            ],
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
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              monthFormat.format(selectedMonth),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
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
    final firstDay = MaterialLocalizations.of(context).firstDayOfWeekIndex;
    final startingWeekday =
        (DateTime(selectedMonth.year, selectedMonth.month).weekday - firstDay) %
        DateTime.daysPerWeek;

    void showDay(DateTime date) =>
        DayDetailBottomSheet.show(context, date: date);

    // Build rows
    final rows = <Widget>[];
    var currentDay = 0;

    final numRows =
        ((startingWeekday + calendarData.length) / DateTime.daysPerWeek).ceil();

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
