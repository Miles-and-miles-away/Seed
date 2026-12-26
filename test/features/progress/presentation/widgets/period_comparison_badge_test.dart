import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/progress/domain/entities/co2_stats.dart';
import 'package:seed_app/features/progress/domain/entities/time_period.dart';
import 'package:seed_app/features/progress/presentation/widgets/period_comparison_badge.dart';

import '../../../../helpers/test_helpers.dart';

void main() {
  group('PeriodComparisonBadge', () {
    testWidgets('renders empty when previous total is 0', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          child: const PeriodComparisonBadge(
            stats: Co2Stats(
              totalGrams: 1000,
              previousTotalGrams: 0,
              percentChange: 0,
              period: TimePeriod.today,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.arrow_upward), findsNothing);
      expect(find.byIcon(Icons.arrow_downward), findsNothing);
    });

    testWidgets('renders empty for all-time period', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          child: const PeriodComparisonBadge(
            stats: Co2Stats(
              totalGrams: 5000,
              previousTotalGrams: 4000,
              percentChange: 25,
              period: TimePeriod.allTime,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.arrow_upward), findsNothing);
      expect(find.textContaining('vs.'), findsNothing);
    });

    testWidgets('shows up arrow + percent + reference for positive change', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          child: const PeriodComparisonBadge(
            stats: Co2Stats(
              totalGrams: 1150,
              previousTotalGrams: 1000,
              percentChange: 15,
              period: TimePeriod.today,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.arrow_upward), findsOneWidget);
      expect(find.text('15% vs. yesterday'), findsOneWidget);
    });

    testWidgets('shows down arrow for negative change', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          child: const PeriodComparisonBadge(
            stats: Co2Stats(
              totalGrams: 700,
              previousTotalGrams: 1000,
              percentChange: -30,
              period: TimePeriod.thisWeek,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.arrow_downward), findsOneWidget);
      expect(find.text('30% vs. last week'), findsOneWidget);
      final scheme = Theme.of(
        tester.element(find.byType(PeriodComparisonBadge)),
      ).colorScheme;
      expect(
        tester.widget<Icon>(find.byIcon(Icons.arrow_downward)).color,
        scheme.onSurfaceVariant,
      );
    });

    testWidgets('uses period-specific reference label for thisMonth', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          child: const PeriodComparisonBadge(
            stats: Co2Stats(
              totalGrams: 30000,
              previousTotalGrams: 20000,
              percentChange: 50,
              period: TimePeriod.thisMonth,
            ),
          ),
        ),
      );

      expect(find.text('50% vs. last month'), findsOneWidget);
    });
  });

  testWidgets('says nothing while today is behind yesterday', (tester) async {
    await tester.pumpWidget(
      createTestWidget(
        scaffold: true,
        child: const PeriodComparisonBadge(
          stats: Co2Stats(
            totalGrams: 0,
            previousTotalGrams: 1000,
            percentChange: -100,
            period: TimePeriod.today,
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.arrow_downward), findsNothing);
    expect(find.textContaining('yesterday'), findsNothing);
  });

  testWidgets('a zero change still shows the up arrow', (tester) async {
    await tester.pumpWidget(
      createTestWidget(
        scaffold: true,
        child: const PeriodComparisonBadge(
          stats: Co2Stats(
            totalGrams: 1000,
            previousTotalGrams: 1000,
            percentChange: 0,
            period: TimePeriod.today,
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.arrow_upward), findsOneWidget);
    expect(find.text('0% vs. yesterday'), findsOneWidget);
  });

  testWidgets('puts the reference first in Japanese', (tester) async {
    await tester.pumpWidget(
      createTestWidget(
        scaffold: true,
        locale: const Locale('ja'),
        child: const PeriodComparisonBadge(
          stats: Co2Stats(
            totalGrams: 1150,
            previousTotalGrams: 1000,
            percentChange: 15,
            period: TimePeriod.today,
          ),
        ),
      ),
    );

    expect(find.text('昨日比 15%'), findsOneWidget);
  });
}
