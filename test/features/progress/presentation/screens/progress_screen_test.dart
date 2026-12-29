import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/mascot/mascot.dart';
import 'package:seed_app/features/progress/data/models/daily_summary_model.dart';
import 'package:seed_app/features/progress/domain/entities/calendar_day_data.dart';
import 'package:seed_app/features/progress/presentation/providers/progress_providers.dart';
import 'package:seed_app/features/progress/presentation/screens/progress_screen.dart';
import 'package:seed_app/features/progress/presentation/widgets/daily_target_picker.dart';
import 'package:seed_app/features/progress/presentation/widgets/progress_calendar.dart';
import 'package:seed_app/features/progress/presentation/widgets/rainbow_sun_widget.dart';
import 'package:seed_app/features/sdg/data/sdg_goals_loader.dart';
import 'package:seed_app/features/sdg/presentation/providers/sdg_providers.dart';

import '../../../../helpers/test_helpers.dart';

/// Test implementation of SelectedMonth notifier for testing purposes.
class TestSelectedMonth extends SelectedMonth {
  TestSelectedMonth(this._initialMonth);
  final DateTime _initialMonth;

  @override
  DateTime build() => _initialMonth;
}

void main() {
  late MockFirebaseAuth mockFirebaseAuth;
  late FakeFirebaseFirestore fakeFirestore;
  late SdgGoalsData sdgData;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    sdgData = await loadSdgGoals();
  });

  setUp(() {
    mockFirebaseAuth = createMockFirebaseAuth();
    fakeFirestore = FakeFirebaseFirestore();
  });

  group('ProgressScreen', () {
    Widget buildTestWidget({
      AppUserModel? user,
      DailySummaryModel? todaySummary,
      bool needsSetup = false,
      Override? needsSetupOverride,
      int? dailyGoalTarget,
      Locale? locale,
    }) {
      final testUser =
          user ??
          AppUserModel(
            uid: 'test-uid',
            email: 'test@example.com',
            dailyGoalTarget: needsSetup ? null : (dailyGoalTarget ?? 5),
          );

      final now = DateTime.now();
      final testMonth = DateTime(now.year, now.month);
      final daysInMonth = DateTime(now.year, now.month + 1, 0).day;

      final calendarData = List.generate(daysInMonth, (index) {
        final day = index + 1;
        final date = DateTime(now.year, now.month, day);
        return CalendarDayData(
          date: date,
          goalCount: day % 3,
          goalTarget: 5,
          completedSdgs: const [1, 2],
          isToday: date.day == now.day,
          isFuture: date.isAfter(now),
        );
      });

      return createTestWidget(
        firebaseAuth: mockFirebaseAuth,
        firestore: fakeFirestore,
        locale: locale,
        overrides: [
          userOverride(testUser),
          needsSetupOverride ??
              needsDailyTargetSetupProvider.overrideWithValue(needsSetup),
          dailyGoalTargetProvider.overrideWithValue(testUser.dailyGoalTarget),
          todaySummaryProvider.overrideWith(
            (ref) => Stream.value(todaySummary),
          ),
          selectedMonthProvider.overrideWith(
            () => TestSelectedMonth(testMonth),
          ),
          monthCalendarDataProvider.overrideWith((ref) async => calendarData),
          sdgGoalsDataProvider.overrideWith((ref) async => sdgData),
        ],
        child: const ProgressScreen(),
      );
    }

    testWidgets('debug builds link to the action history', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.byTooltip('Action History'), findsOneWidget);
    });

    for (final width in testPhoneWidths) {
      testWidgets('the Japanese segments stay on one line at ${width}pt', (
        tester,
      ) async {
        sizeViewport(tester, size: Size(width, 900));
        await tester.pumpWidget(buildTestWidget(locale: const Locale('ja')));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        for (final label in ['カレンダー', 'インパクト', 'エコ図鑑']) {
          final paragraph = tester.renderObject<RenderParagraph>(
            find.text(label),
          );
          expect(
            paragraph.size.width,
            greaterThanOrEqualTo(
              paragraph.getMaxIntrinsicWidth(double.infinity),
            ),
            reason: label,
          );
        }
        expect(find.text('目標を達成して太陽を育てよう！'), findsOneWidget);
      });
    }

    testWidgets('opens on the calendar before a target or a log', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestWidget(needsSetup: true));
      await tester.pumpAndSettle();

      expect(find.byType(DailyTargetPicker), findsNothing);
      expect(find.byType(ProgressCalendar), findsOneWidget);
      expect(find.text('Set Your Daily Goal'), findsNothing);
    });

    testWidgets('offers the target after a log, and closes once it is set', (
      tester,
    ) async {
      sizeViewport(tester, size: const Size(400, 1400));
      final needsSetup = StreamController<bool>();
      addTearDown(needsSetup.close);
      final setup = StreamProvider<bool>((_) => needsSetup.stream);
      await tester.pumpWidget(
        buildTestWidget(
          needsSetup: true,
          needsSetupOverride: needsDailyTargetSetupProvider.overrideWith(
            (ref) => ref.watch(setup).value ?? true,
          ),
          todaySummary: const DailySummaryModel(
            date: '2024-01-15',
            goalCount: 1,
            completedSdgs: [1],
            totalPoints: 10,
            totalCo2Grams: 100,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Set Your Daily Goal'));
      await tester.pumpAndSettle();
      expect(find.byType(DailyTargetPicker), findsOneWidget);

      needsSetup.add(false);
      await tester.pumpAndSettle();
      expect(find.byType(DailyTargetPicker), findsNothing);
      expect(find.byType(ProgressCalendar), findsOneWidget);
      expect(find.text('Set Your Daily Goal'), findsNothing);
    });

    testWidgets('shows main content for users with daily target set', (
      tester,
    ) async {
      // ignore: avoid_redundant_argument_values
      await tester.pumpWidget(buildTestWidget(needsSetup: false));
      await tester.pumpAndSettle();

      // Should show the AppBar with title
      expect(find.byType(AppBar), findsOneWidget);
      // Should NOT show DailyTargetPicker
      expect(find.byType(DailyTargetPicker), findsNothing);
    });

    testWidgets('displays AppBar with Progress title', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text('Progress'), findsOneWidget);
    });

    testWidgets('displays EmptyRainbowSun when no goals completed', (
      tester,
    ) async {
      // ignore: avoid_redundant_argument_values
      await tester.pumpWidget(buildTestWidget(todaySummary: null));
      await tester.pumpAndSettle();

      expect(find.byType(EmptyRainbowSun), findsOneWidget);
      expect(find.byType(MascotPeek), findsOneWidget);
    });

    testWidgets('displays RainbowSunWidget when goals are completed', (
      tester,
    ) async {
      final summary = DailySummaryModel(
        date: '2024-01-15',
        goalCount: 3,
        completedSdgs: const [1, 2, 3],
        totalPoints: 30,
        totalCo2Grams: 500,
      );

      await tester.pumpWidget(buildTestWidget(todaySummary: summary));
      await tester.pumpAndSettle();

      expect(find.byType(RainbowSunWidget), findsOneWidget);
    });

    testWidgets('displays goal count stats', (tester) async {
      final summary = DailySummaryModel(
        date: '2024-01-15',
        goalCount: 3,
        completedSdgs: const [1, 2, 3],
        totalPoints: 30,
        totalCo2Grams: 500,
      );

      await tester.pumpWidget(
        buildTestWidget(todaySummary: summary, dailyGoalTarget: 5),
      );
      await tester.pumpAndSettle();

      // Should show "3 / 5 goals today" format
      expect(find.textContaining('3'), findsAtLeast(1));
      expect(find.textContaining('5'), findsAtLeast(1));
    });

    testWidgets('displays celebration when goal is met', (tester) async {
      final summary = DailySummaryModel(
        date: '2024-01-15',
        goalCount: 5,
        completedSdgs: const [1, 2, 3, 4, 5],
        totalPoints: 50,
        totalCo2Grams: 1000,
      );

      await tester.pumpWidget(
        buildTestWidget(todaySummary: summary, dailyGoalTarget: 5),
      );
      await tester.pumpAndSettle();

      // Should show celebration icon when goal is met
      expect(find.byIcon(Icons.celebration), findsOneWidget);
    });

    testWidgets('does not display celebration when goal is not met', (
      tester,
    ) async {
      final summary = DailySummaryModel(
        date: '2024-01-15',
        goalCount: 3,
        completedSdgs: const [1, 2, 3],
        totalPoints: 30,
        totalCo2Grams: 500,
      );

      await tester.pumpWidget(
        buildTestWidget(todaySummary: summary, dailyGoalTarget: 5),
      );
      await tester.pumpAndSettle();

      // Should NOT show celebration icon when goal is not met
      expect(find.byIcon(Icons.celebration), findsNothing);
    });

    testWidgets('displays ProgressCalendar', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.byType(ProgressCalendar), findsOneWidget);
    });

    testWidgets('shows loading indicator while fetching today summary', (
      tester,
    ) async {
      final now = DateTime.now();
      // Use a StreamController to simulate a loading state without timers
      final summaryController = StreamController<DailySummaryModel?>();

      final widget = createTestWidget(
        firebaseAuth: mockFirebaseAuth,
        firestore: fakeFirestore,
        overrides: [
          userOverride(
            const AppUserModel(
              uid: 'test-uid',
              email: 'test@example.com',
              dailyGoalTarget: 5,
            ),
          ),
          // ignore: avoid_redundant_argument_values
          needsDailyTargetSetupProvider.overrideWithValue(false),
          dailyGoalTargetProvider.overrideWithValue(5),
          // Use stream that hasn't emitted yet (loading state)
          todaySummaryProvider.overrideWith((ref) => summaryController.stream),
          selectedMonthProvider.overrideWith(
            () => TestSelectedMonth(DateTime(now.year, now.month)),
          ),
          monthCalendarDataProvider.overrideWith(
            (ref) async => <CalendarDayData>[],
          ),
        ],
        child: const ProgressScreen(),
      );

      await tester.pumpWidget(widget);
      await tester.pump();

      // Should show loading indicator in the sun section
      expect(find.byType(CircularProgressIndicator), findsAtLeast(1));

      // Clean up the controller
      await summaryController.close();
    });

    testWidgets('sun section has correct height constraint', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Find SizedBox with height 280
      final sizedBoxes = tester.widgetList<SizedBox>(find.byType(SizedBox));
      final sunSizedBox = sizedBoxes.where((box) => box.height == 280);
      expect(sunSizedBox.isNotEmpty, isTrue);
    });
  });
}
