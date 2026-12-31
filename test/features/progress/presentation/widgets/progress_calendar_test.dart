import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/progress/domain/entities/calendar_day_data.dart';
import 'package:seed_app/features/progress/presentation/providers/progress_providers.dart';
import 'package:seed_app/features/progress/presentation/widgets/calendar_day_cell.dart';
import 'package:seed_app/features/progress/presentation/widgets/day_detail_bottom_sheet.dart';
import 'package:seed_app/features/progress/presentation/widgets/progress_calendar.dart';
import 'package:seed_app/shared/providers/app_language_provider.dart';
import 'package:seed_app/shared/widgets/widgets.dart';

/// Test implementation of SelectedMonth notifier for testing purposes.
class TestSelectedMonth extends SelectedMonth {
  TestSelectedMonth(this._initialMonth);
  final DateTime _initialMonth;

  @override
  DateTime build() => _initialMonth;
}

void main() {
  group('ProgressCalendar', () {
    // Helper to set mobile screen size for tests
    void setMobileScreenSize(WidgetTester tester) {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
    }

    void resetScreenSize(WidgetTester tester) {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    }

    Widget createTestWidget({
      DateTime? selectedMonth,
      List<CalendarDayData>? calendarData,
      Locale? locale,
    }) {
      final now = DateTime.now();
      final testMonth = selectedMonth ?? DateTime(now.year, now.month);

      // Generate test calendar data for the month
      final testData =
          calendarData ??
          List.generate(DateTime(testMonth.year, testMonth.month + 1, 0).day, (
            index,
          ) {
            final day = index + 1;
            final date = DateTime(testMonth.year, testMonth.month, day);
            final isToday =
                date.year == now.year &&
                date.month == now.month &&
                date.day == now.day;
            final isFuture = date.isAfter(now);

            return CalendarDayData(
              date: date,
              goalCount: isFuture ? 0 : (day % 3 == 0 ? 5 : day % 2),
              goalTarget: 5,
              completedSdgs: isFuture ? const [] : [1, 2],
              isToday: isToday,
              isFuture: isFuture,
            );
          });

      return ProviderScope(
        overrides: [
          // For Notifier providers in Riverpod 3.x, use overrideWith
          selectedMonthProvider.overrideWith(
            () => TestSelectedMonth(testMonth),
          ),
          monthCalendarDataProvider.overrideWithValue(AsyncData(testData)),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: appSupportedLocales,
          home: const Scaffold(body: ProgressCalendar()),
        ),
      );
    }

    testWidgets('displays month header', (tester) async {
      setMobileScreenSize(tester);
      addTearDown(() => resetScreenSize(tester));

      // ignore: avoid_redundant_argument_values
      final testMonth = DateTime(2024, 1);
      await tester.pumpWidget(createTestWidget(selectedMonth: testMonth));
      await tester.pumpAndSettle();

      // Should display the month name (January 2024)
      expect(find.textContaining('January'), findsOneWidget);
      expect(find.textContaining('2024'), findsOneWidget);
    });

    testWidgets('Spanish weekday initials do not repeat', (tester) async {
      setMobileScreenSize(tester);
      addTearDown(() => resetScreenSize(tester));

      await tester.pumpWidget(createTestWidget(locale: const Locale('es')));
      await tester.pumpAndSettle();

      // Tuesday is M and Wednesday is X in Spanish calendars.
      expect(find.text('M'), findsOneWidget);
      expect(find.text('X'), findsOneWidget);
    });

    for (final (locale, first, monday) in const [
      (britishEnglish, 'M', 'M'),
      (Locale('es'), 'L', 'L'),
      (Locale('ja'), '日', '月'),
    ]) {
      testWidgets('$locale week starts on $first', (tester) async {
        setMobileScreenSize(tester);
        addTearDown(() => resetScreenSize(tester));

        // ignore: avoid_redundant_argument_values
        final january = DateTime(2024, 1);
        await tester.pumpWidget(
          createTestWidget(selectedMonth: january, locale: locale),
        );
        await tester.pumpAndSettle();

        final labels = tester
            .widgetList<Text>(find.byType(Text))
            .map((t) => t.data)
            .toList();
        expect(labels[1], first);
        // 1 January 2024 is a Monday.
        expect(
          tester.getCenter(find.text('1')).dx,
          tester.getCenter(find.text(monday).first).dx,
        );
      });
    }

    testWidgets('month buttons carry labels', (tester) async {
      final semantics = tester.ensureSemantics();
      setMobileScreenSize(tester);
      addTearDown(() => resetScreenSize(tester));

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });

    testWidgets('displays weekday labels', (tester) async {
      setMobileScreenSize(tester);
      addTearDown(() => resetScreenSize(tester));

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Should display weekday abbreviations
      expect(find.text('S'), findsAtLeast(2)); // Sunday and Saturday
      expect(find.text('M'), findsOneWidget);
      expect(find.text('T'), findsAtLeast(2)); // Tuesday and Thursday
      expect(find.text('W'), findsOneWidget);
      expect(find.text('F'), findsOneWidget);
    });

    testWidgets('displays navigation arrows', (tester) async {
      setMobileScreenSize(tester);
      addTearDown(() => resetScreenSize(tester));

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.chevron_left), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    });

    testWidgets('shows the day numbers while the month loads', (tester) async {
      final semantics = tester.ensureSemantics();
      setMobileScreenSize(tester);
      addTearDown(() => resetScreenSize(tester));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            selectedMonthProvider.overrideWith(
              () => TestSelectedMonth(DateTime(2024)),
            ),
            monthCalendarDataProvider.overrideWithValue(const AsyncLoading()),
            effectiveDailyGoalTargetProvider.overrideWithValue(3),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: appSupportedLocales,
            home: Scaffold(body: ProgressCalendar()),
          ),
        ),
      );

      expect(find.byType(SkeletonGrid), findsNothing);
      expect(find.byType(CalendarDayCell), findsNWidgets(31));
      expect(find.text('31'), findsOneWidget);
      expect(find.bySemanticsLabel('Loading'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('actions logged')), findsNothing);
      await tester.tap(find.text('15'), warnIfMissed: false);
      await tester.pump();
      expect(find.byType(DayDetailBottomSheet), findsNothing);
      semantics.dispose();
    });

    testWidgets('displays calendar grid with days', (tester) async {
      setMobileScreenSize(tester);
      addTearDown(() => resetScreenSize(tester));

      // ignore: avoid_redundant_argument_values
      final testMonth = DateTime(2024, 1);
      await tester.pumpWidget(createTestWidget(selectedMonth: testMonth));
      await tester.pumpAndSettle();

      // January 2024 has 31 days
      // At least day 1 should be visible
      expect(find.text('1'), findsOneWidget);
    });

    testWidgets('renders correct number of rows for month', (tester) async {
      setMobileScreenSize(tester);
      addTearDown(() => resetScreenSize(tester));

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Should have Row widgets for the calendar grid
      expect(
        find.byType(Row),
        findsAtLeast(5), // Header + weekday + at least 4 weeks
      );
    });

    testWidgets('next month button is disabled for current month', (
      tester,
    ) async {
      setMobileScreenSize(tester);
      addTearDown(() => resetScreenSize(tester));

      final now = DateTime.now();
      await tester.pumpWidget(
        createTestWidget(selectedMonth: DateTime(now.year, now.month)),
      );
      await tester.pumpAndSettle();

      // Find the next button
      final nextButton = find.byIcon(Icons.chevron_right);
      expect(nextButton, findsOneWidget);

      // The IconButton should have null onPressed for current month
      final iconButton = tester.widget<IconButton>(
        find.ancestor(of: nextButton, matching: find.byType(IconButton)),
      );
      expect(iconButton.onPressed, isNull);
    });

    testWidgets('displays CalendarDayCell widgets', (tester) async {
      setMobileScreenSize(tester);
      addTearDown(() => resetScreenSize(tester));

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // The calendar should contain day cells
      // We're checking that at least some day numbers are displayed
      expect(find.text('15'), findsOneWidget);
    });
  });

  testWidgets('a past day reads as a button with its date and result', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    CalendarDayData day(int day, {bool isFuture = false}) => CalendarDayData(
      date: DateTime(2024, 1, day),
      goalCount: day,
      goalTarget: 5,
      completedSdgs: const [],
      isToday: false,
      isFuture: isFuture,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          selectedMonthProvider.overrideWith(
            () => TestSelectedMonth(DateTime(2024)),
          ),
          monthCalendarDataProvider.overrideWithValue(
            AsyncData([day(1), day(2), day(3, isFuture: true)]),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: appSupportedLocales,
          home: Scaffold(body: ProgressCalendar()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('January 2, 2024'))),
      isSemantics(
        label: 'Tuesday, January 2, 2024. 2 actions logged. Daily goal: 5.',
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(find.bySemanticsLabel(RegExp('1 action logged')), findsOneWidget);
    expect(
      tester.getSemantics(find.text('3')),
      isSemantics(label: '3', isButton: false),
    );
    semantics.dispose();
  });
}
