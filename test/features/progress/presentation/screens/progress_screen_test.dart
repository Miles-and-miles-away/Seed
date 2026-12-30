import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:seed_app/app/router.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/mascot/mascot.dart';
import 'package:seed_app/features/progress/data/models/daily_summary_model.dart';
import 'package:seed_app/features/progress/domain/entities/calendar_day_data.dart';
import 'package:seed_app/features/progress/presentation/providers/progress_providers.dart';
import 'package:seed_app/features/progress/presentation/screens/progress_screen.dart';
import 'package:seed_app/features/progress/presentation/widgets/daily_target_picker.dart';
import 'package:seed_app/features/progress/presentation/widgets/progress_calendar.dart';
import 'package:seed_app/features/progress/presentation/widgets/rainbow_sun_widget.dart';
import 'package:seed_app/features/progress/presentation/widgets/slow_load.dart';
import 'package:seed_app/features/sdg/data/sdg_goals_loader.dart';
import 'package:seed_app/features/sdg/presentation/providers/sdg_providers.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';
import 'package:seed_app/shared/widgets/widgets.dart';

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
      GoRouter? router,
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
        router: router,
        overrides: [
          userOverride(testUser),
          needsSetupOverride ??
              needsDailyTargetSetupProvider.overrideWithValue(needsSetup),
          dailyGoalTargetProvider.overrideWithValue(testUser.dailyGoalTarget),
          todaySummaryProvider.overrideWithValue(AsyncData(todaySummary)),
          selectedMonthProvider.overrideWith(
            () => TestSelectedMonth(testMonth),
          ),
          monthCalendarDataProvider.overrideWithValue(AsyncData(calendarData)),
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
      expect(find.text('Set Your Daily Goal').hitTestable(), findsNothing);
      expect(find.bySemanticsLabel('Set Your Daily Goal'), findsNothing);
    });

    testWidgets('offers a log until the first one of the day', (tester) async {
      sizeViewport(tester, size: const Size(400, 1400));
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const ProgressScreen()),
          GoRoute(
            path: appRoutes.actionLog,
            builder: (_, _) => const Text('action page'),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        buildTestWidget(needsSetup: true, router: router),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Log an Action'));
      await tester.pumpAndSettle();
      expect(find.text('action page'), findsOneWidget);
    });

    testWidgets('offers no log button once a target is set', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Log an Action'), findsNothing);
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
      expect(find.text('Log an Action').hitTestable(), findsNothing);
      expect(find.bySemanticsLabel('Log an Action'), findsNothing);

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
      expect(find.byIcon(Icons.celebration).hitTestable(), findsOneWidget);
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

      // The badge keeps its place but does not show.
      expect(find.byIcon(Icons.celebration).hitTestable(), findsNothing);
    });

    testWidgets('displays ProgressCalendar', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.byType(ProgressCalendar), findsOneWidget);
    });

    group('while the month loads', () {
      final now = DateTime(2026, 6, 17, 12);

      Widget loadingScreen(
        Stream<List<DailySummaryModel>> server, {
        int? dailyGoalTarget,
        Locale? locale,
        double textScale = 1,
        Stream<List<DailySummaryModel>> Function()? read,
      }) => createTestWidget(
        firebaseAuth: mockFirebaseAuth,
        firestore: fakeFirestore,
        locale: locale,
        overrides: [
          clockProvider.overrideWithValue(() => now),
          userIdProvider.overrideWithValue('test-uid'),
          userOverride(
            AppUserModel(
              uid: 'test-uid',
              email: 'test@example.com',
              dailyGoalTarget: dailyGoalTarget,
            ),
          ),
          serverMonthSummariesProvider.overrideWith(
            (_, _) => read?.call() ?? server,
          ),
          sdgGoalsDataProvider.overrideWith((_) async => sdgData),
        ],
        child: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: const ProgressScreen(),
          ),
        ),
      );

      List<DailySummaryModel> today(int goalCount) => [
        if (goalCount > 0)
          DailySummaryModel(
            date: '2026-06-17',
            goalCount: goalCount,
            completedSdgs: const [1, 2],
          ),
      ];

      for (final locale in ['en', 'es', 'ja']) {
        for (final textScale in [1.0, 2.0]) {
          for (final target in [null, 5]) {
            testWidgets('nothing moves in $locale at ${textScale}x, '
                'target $target', (tester) async {
              await loadTestFonts();
              sizeViewport(tester, size: const Size(320, 1600));
              final server = StreamController<List<DailySummaryModel>>();
              addTearDown(() => unawaited(server.close()));
              await tester.pumpWidget(
                loadingScreen(
                  server.stream,
                  dailyGoalTarget: target,
                  locale: Locale(locale),
                  textScale: textScale,
                ),
              );
              await tester.pump();
              await tester.pump();
              final calendar = find.byType(ProgressCalendar);
              final place = tester.getRect(calendar);
              final cell = tester.getRect(find.text('17'));
              expect(find.byType(CircularProgressIndicator), findsNothing);
              expect(find.byType(EmptyRainbowSun), findsNothing);

              for (final goalCount in [0, 2, 5, 12]) {
                server.add(today(goalCount));
                await tester.pump();
                await tester.pump(const Duration(seconds: 1));

                expect(tester.takeException(), isNull);
                expect(tester.getRect(calendar), place, reason: '$goalCount');
                expect(tester.getRect(find.text('17')), cell);
                expect(
                  find.byType(RainbowSunWidget),
                  goalCount == 0 ? findsNothing : findsOneWidget,
                );
              }
            });
          }
        }
      }

      final goalLine = find.textContaining('goals today', findRichText: true);

      testWidgets('a slow load gets a spinner and dim days', (tester) async {
        sizeViewport(tester, size: const Size(400, 1400));
        final server = StreamController<List<DailySummaryModel>>.broadcast();
        addTearDown(() => unawaited(server.close()));
        await tester.pumpWidget(loadingScreen(server.stream));
        await tester.pump();
        final spinner = find.byType(CircularProgressIndicator);
        double dayOpacity() => tester
            .widget<Opacity>(
              find
                  .ancestor(of: find.text('17'), matching: find.byType(Opacity))
                  .first,
            )
            .opacity;

        await tester.pump(SlowLoad.delay - const Duration(milliseconds: 1));
        expect(spinner, findsNothing);
        expect(dayOpacity(), 1);
        expect(goalLine.hitTestable(), findsNothing);

        await tester.pump(const Duration(milliseconds: 1));
        expect(spinner, findsOneWidget);
        expect(dayOpacity(), lessThan(1));
        expect(goalLine.hitTestable(), findsNothing);

        await tester.tap(find.byIcon(Icons.chevron_left));
        await tester.pump();
        expect(dayOpacity(), 1);
        await tester.tap(find.byIcon(Icons.chevron_right));
        await tester.pump();

        server.add(today(2));
        await tester.pump();
        await tester.pump();
        expect(spinner, findsNothing);
        expect(goalLine.hitTestable(), findsOneWidget);
      });

      for (final (area, retry) in [
        ('sun', find.widgetWithText(FilledButton, 'Retry')),
        ('calendar', find.widgetWithText(TextButton, 'Retry')),
      ]) {
        testWidgets('Retry in the $area reads the month again', (tester) async {
          sizeViewport(tester, size: const Size(400, 1400));
          final reads = [
            Stream<List<DailySummaryModel>>.error(StateError('no month')),
            Stream.value(today(2)),
          ];
          await tester.pumpWidget(
            loadingScreen(
              const Stream.empty(),
              dailyGoalTarget: 3,
              read: () => reads.removeAt(0),
            ),
          );
          final place = tester.getRect(find.byType(ProgressCalendar));
          await tester.pump();
          await tester.pump();
          expect(find.byType(ErrorDisplay), findsNWidgets(2));
          expect(tester.getRect(find.byType(ProgressCalendar)), place);
          expect(find.bySemanticsLabel(RegExp('actions logged')), findsNothing);

          await tester.tap(retry);
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));

          expect(find.byType(ErrorDisplay), findsNothing);
          expect(find.byType(RainbowSunWidget), findsOneWidget);
          expect(goalLine.hitTestable(), findsOneWidget);
          expect(tester.getRect(find.byType(ProgressCalendar)), place);
          expect(reads, isEmpty);
        });
      }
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
