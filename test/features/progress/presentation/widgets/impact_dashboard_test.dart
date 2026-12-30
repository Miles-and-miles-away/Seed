import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show StateProvider;
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/core/utils/helpers.dart';
import 'package:seed_app/features/actions/domain/enums/action_category.dart';
import 'package:seed_app/features/actions/presentation/providers/outbox_providers.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/progress/data/impact_equivalencies_data.dart';
import 'package:seed_app/features/progress/data/models/daily_summary_model.dart';
import 'package:seed_app/features/progress/domain/entities/co2_chart_data.dart';
import 'package:seed_app/features/progress/domain/entities/co2_stats.dart';
import 'package:seed_app/features/progress/domain/entities/impact_equivalency.dart';
import 'package:seed_app/features/progress/domain/entities/time_period.dart';
import 'package:seed_app/features/progress/presentation/providers/co2_chart_data_provider.dart';
import 'package:seed_app/features/progress/presentation/providers/co2_stats_provider.dart';
import 'package:seed_app/features/progress/presentation/providers/progress_providers.dart';
import 'package:seed_app/features/progress/presentation/widgets/co2_category_chart.dart';
import 'package:seed_app/features/progress/presentation/widgets/co2_total_card.dart';
import 'package:seed_app/features/progress/presentation/widgets/co2_trend_chart.dart';
import 'package:seed_app/features/progress/presentation/widgets/equivalency_info_sheet.dart';
import 'package:seed_app/features/progress/presentation/widgets/equivalency_row.dart';
import 'package:seed_app/features/progress/presentation/widgets/impact_dashboard.dart';
import 'package:seed_app/features/progress/presentation/widgets/slow_load.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';
import 'package:seed_app/shared/widgets/widgets.dart';

import '../../../../helpers/test_helpers.dart';

/// Empty chart data so the charts section stays hidden by default
/// in dashboard tests -- existing assertions don't care about chart
/// rendering, just stats + equivalencies.
Co2TrendData _emptyTrend(TimePeriod period) {
  final now = DateTime(2026, 5, 17);
  final daysBack = switch (period) {
    TimePeriod.today => 7,
    TimePeriod.thisWeek => 7,
    TimePeriod.thisMonth => 30,
    TimePeriod.allTime => 90,
  };
  return Co2TrendData(
    points: const [],
    averageGrams: 0,
    windowStart: now.subtract(Duration(days: daysBack - 1)),
    windowEnd: now.add(const Duration(days: 1)),
  );
}

const _emptyCategory = Co2CategoryData(slices: [], totalGrams: 0);

const _equivalencyFixture = <EquivalencyMetadata>[
  EquivalencyMetadata(
    type: EquivalencyType.trees,
    gramsPerUnit: 21000,
    sourceName: 'EPA',
    sourceUrl: 'https://example.org/epa',
  ),
  EquivalencyMetadata(
    type: EquivalencyType.carKm,
    gramsPerUnit: 200,
    sourceName: 'DEFRA',
    sourceUrl: 'https://example.org/defra',
  ),
  EquivalencyMetadata(
    type: EquivalencyType.phoneCharges,
    gramsPerUnit: 8,
    sourceName: 'EPA',
    sourceUrl: 'https://example.org/epa',
  ),
  EquivalencyMetadata(
    type: EquivalencyType.burgers,
    gramsPerUnit: 3000,
    sourceName: 'OWID',
    sourceUrl: 'https://example.org/owid',
  ),
];

/// Returns a [Co2Stats] keyed to a stable per-period total so test
/// assertions can identify which period was queried by the rendered
/// kg value.
Co2Stats _statsFor(TimePeriod period) {
  return switch (period) {
    TimePeriod.today => const Co2Stats(
      totalGrams: 1500,
      previousTotalGrams: 0,
      percentChange: 0,
      period: TimePeriod.today,
    ),
    TimePeriod.thisWeek => const Co2Stats(
      totalGrams: 7200,
      previousTotalGrams: 0,
      percentChange: 0,
      period: TimePeriod.thisWeek,
    ),
    TimePeriod.thisMonth => const Co2Stats(
      totalGrams: 30500,
      previousTotalGrams: 0,
      percentChange: 0,
      period: TimePeriod.thisMonth,
    ),
    TimePeriod.allTime => const Co2Stats(
      totalGrams: 184000,
      previousTotalGrams: 0,
      percentChange: 0,
      period: TimePeriod.allTime,
    ),
  };
}

/// Holds the stats of This Week back, like a month that still loads.
final _weekLoading = StateProvider<bool>((_) => false);

Future<void> _pumpDashboard(WidgetTester tester) async {
  await tester.pumpWidget(
    createTestWidget(
      scaffold: true,
      overrides: [
        co2StatsProvider.overrideWith(
          (ref, period) =>
              period == TimePeriod.thisWeek && ref.watch(_weekLoading)
              ? const AsyncLoading()
              : AsyncData(_statsFor(period)),
        ),
        impactEquivalenciesDataProvider.overrideWith(
          (_) async => _equivalencyFixture,
        ),
        co2TrendDataProvider.overrideWith(
          (ref, period) => AsyncData(_emptyTrend(period)),
        ),
        co2CategoryDataProvider.overrideWith(
          (ref, period) => const AsyncData(_emptyCategory),
        ),
      ],
      child: const ImpactDashboard(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('ImpactDashboard', () {
    testWidgets('defaults to Today and shows today total', (tester) async {
      await _pumpDashboard(tester);

      // 1500g -> 1.5 kg
      expect(find.text('1.5${unitSpace}kg'), findsOneWidget);
      expect(find.text('CO2e saved today'), findsOneWidget);
    });

    testWidgets('the card waits at its final place, then all shows at once', (
      tester,
    ) async {
      sizeViewport(tester, size: const Size(412, 2000));
      final semantics = tester.ensureSemantics();
      final june = StreamController<List<DailySummaryModel>>();
      addTearDown(() => unawaited(june.close()));
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          overrides: [
            clockProvider.overrideWithValue(() => DateTime(2026, 6, 17, 12)),
            userIdProvider.overrideWithValue('u'),
            summaryOverlayProvider.overrideWithValue((days, _, _) => days),
            serverMonthSummariesProvider.overrideWith((_, _) => june.stream),
            impactEquivalenciesDataProvider.overrideWith(
              (_) async => _equivalencyFixture,
            ),
          ],
          child: const ImpactDashboard(),
        ),
      );
      await tester.pump();
      final waiting = tester.getRect(find.byType(Co2TotalCard));
      expect(find.bySemanticsLabel(RegExp('Loading')), findsOne);
      expect(find.text('CO2e saved today'), findsOne);
      expect(find.bySemanticsLabel(RegExp('0${unitSpace}g')), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await tester.pump(SlowLoad.delay);
      expect(find.byType(CircularProgressIndicator), findsOne);
      expect(tester.getRect(find.byType(Co2TotalCard)), waiting);

      june.add([
        for (final day in ['15', '17'])
          DailySummaryModel(
            date: '2026-06-$day',
            totalCo2Grams: 1500,
            categoryCo2Grams: const {'food': 1500},
          ),
      ]);
      await tester.pump();
      await tester.pump();

      expect(find.bySemanticsLabel(RegExp('Loading')), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('1.5${unitSpace}kg'), findsOne);
      expect(tester.getRect(find.byType(Co2TotalCard)), waiting);
      final charts = [Co2TrendChart, Co2CategoryChart];
      final places = [
        for (final chart in charts) tester.getTopLeft(find.byType(chart)),
      ];
      await tester.pumpAndSettle();
      expect([
        for (final chart in charts) tester.getTopLeft(find.byType(chart)),
      ], places);
      semantics.dispose();
    });

    testWidgets('a retry reads the months again', (tester) async {
      var reads = 0;
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          overrides: [
            clockProvider.overrideWithValue(() => DateTime(2026, 6, 17, 12)),
            userIdProvider.overrideWithValue('u'),
            summaryOverlayProvider.overrideWithValue((days, _, _) => days),
            serverMonthSummariesProvider.overrideWith(
              (_, _) => ++reads == 1
                  ? Stream.error(StateError('no access'))
                  : Stream.value(const []),
            ),
          ],
          child: const ImpactDashboard(),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.byType(ErrorDisplay), findsOne);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.byType(ErrorDisplay), findsNothing);
      expect(find.text('0${unitSpace}g'), findsOne);
      expect(reads, 2);
    });

    testWidgets('switching to This Week updates the displayed total', (
      tester,
    ) async {
      await _pumpDashboard(tester);

      final loading = ProviderScope.containerOf(
        tester.element(find.byType(ImpactDashboard)),
      ).read(_weekLoading.notifier)..state = true;
      await tester.tap(find.text('This Week'));
      await tester.pump();
      // The last total holds the layout while the new period loads.
      final total = find.text('1.5${unitSpace}kg');
      final dim = find.ancestor(
        of: total,
        matching: find.byWidgetPredicate((w) => w is Opacity && w.opacity < 1),
      );
      expect(total, findsOneWidget);
      expect(dim, findsNothing);
      await tester.pump(SlowLoad.delay);
      expect(total, findsOneWidget);
      expect(dim, findsOneWidget);
      loading.state = false;
      await tester.pumpAndSettle();

      // 7200g -> 7.2 kg
      expect(find.text('7.2${unitSpace}kg'), findsOneWidget);
      expect(find.text('CO2e saved this week'), findsOneWidget);
      // Previous selection no longer rendered.
      expect(find.text('1.5${unitSpace}kg'), findsNothing);
    });

    testWidgets('switching to This Month updates the displayed total', (
      tester,
    ) async {
      await _pumpDashboard(tester);

      await tester.tap(find.text('This Month'));
      await tester.pumpAndSettle();

      // 30500g -> 30.5 kg
      expect(find.text('30.5${unitSpace}kg'), findsOneWidget);
      expect(find.text('CO2e saved this month'), findsOneWidget);
    });

    testWidgets('switching to All Time updates the displayed total', (
      tester,
    ) async {
      await _pumpDashboard(tester);

      await tester.tap(find.text('All Time'));
      await tester.pumpAndSettle();

      // 184000g -> 184.0 kg
      expect(find.text('184.0${unitSpace}kg'), findsOneWidget);
      expect(find.text('CO2e saved all time'), findsOneWidget);
    });

    testWidgets('hides equivalencies section when total is zero', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          overrides: [
            co2StatsProvider.overrideWith(
              (ref, period) => const AsyncData(
                Co2Stats(
                  totalGrams: 0,
                  previousTotalGrams: 0,
                  percentChange: 0,
                  period: TimePeriod.today,
                ),
              ),
            ),
            impactEquivalenciesDataProvider.overrideWith(
              (_) async => _equivalencyFixture,
            ),
            co2TrendDataProvider.overrideWith(
              (ref, period) => AsyncData(_emptyTrend(period)),
            ),
            co2CategoryDataProvider.overrideWith(
              (ref, period) => const AsyncData(_emptyCategory),
            ),
          ],
          child: const ImpactDashboard(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('0${unitSpace}g'), findsOneWidget);
      expect(find.text('EQUIVALENT TO'), findsNothing);
      expect(find.byType(EquivalencyRow), findsNothing);
    });

    testWidgets('the category title keeps its days while a period loads', (
      tester,
    ) async {
      const category = Co2CategoryData(
        slices: [
          Co2CategorySlice(
            category: ActionCategory.food,
            grams: 1000,
            percentage: 100,
          ),
        ],
        totalGrams: 1000,
      );
      final month = StateProvider<AsyncValue<Co2CategoryData>>(
        (_) => const AsyncLoading(),
      );
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          overrides: [
            co2StatsProvider.overrideWith(
              (ref, period) => AsyncData(_statsFor(period)),
            ),
            impactEquivalenciesDataProvider.overrideWith(
              (_) async => _equivalencyFixture,
            ),
            co2TrendDataProvider.overrideWith(
              (ref, period) => AsyncData(_emptyTrend(period)),
            ),
            co2CategoryDataProvider.overrideWith(
              (ref, period) => period == TimePeriod.thisMonth
                  ? ref.watch(month)
                  : const AsyncData(category),
            ),
          ],
          child: const ImpactDashboard(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('By category, last 7 days'), findsOneWidget);

      await tester.tap(find.text('This Month'));
      await tester.pumpAndSettle();
      expect(find.text('By category, last 7 days'), findsOneWidget);

      ProviderScope.containerOf(
        tester.element(find.byType(ImpactDashboard)),
      ).read(month.notifier).state = const AsyncData(
        category,
      );
      await tester.pumpAndSettle();
      expect(find.text('By category, last 30 days'), findsOneWidget);
    });

    for (final (part, target) in [
      ('term', find.text('EQUIVALENT TO')),
      ('glyph', find.byType(InfoGlyph)),
    ]) {
      testWidgets('the header $part opens the equivalency explainer', (
        tester,
      ) async {
        await _pumpDashboard(tester);

        await tester.tap(target);
        await tester.pumpAndSettle();
        expect(find.byType(EquivalencyInfoSheet), findsOneWidget);
      });
    }
  });
}
