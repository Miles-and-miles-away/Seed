import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/core/utils/helpers.dart';
import 'package:seed_app/features/progress/domain/entities/co2_stats.dart';
import 'package:seed_app/features/progress/domain/entities/time_period.dart';
import 'package:seed_app/features/progress/presentation/widgets/co2_total_card.dart';

import '../../../../helpers/test_helpers.dart';

void main() {
  group('Co2TotalCard', () {
    testWidgets('renders zero state as "0.0${unitSpace}kg"', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          child: const Co2TotalCard(
            stats: Co2Stats(
              totalGrams: 0,
              previousTotalGrams: 0,
              percentChange: 0,
              period: TimePeriod.today,
            ),
          ),
        ),
      );

      expect(find.text('0${unitSpace}g'), findsOneWidget);
      expect(find.text('CO2e saved today'), findsOneWidget);
    });

    testWidgets('renders a total below 1 kg in grams', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          child: const Co2TotalCard(
            stats: Co2Stats(
              totalGrams: 412,
              previousTotalGrams: 0,
              percentChange: 0,
              period: TimePeriod.today,
            ),
          ),
        ),
      );

      expect(find.text('412${unitSpace}g'), findsOneWidget);
    });

    testWidgets('renders large total formatted with one decimal', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          child: const Co2TotalCard(
            stats: Co2Stats(
              totalGrams: 42008,
              previousTotalGrams: 0,
              percentChange: 0,
              period: TimePeriod.allTime,
            ),
          ),
        ),
      );

      expect(find.text('42.0${unitSpace}kg'), findsOneWidget);
      expect(find.text('CO2e saved all time'), findsOneWidget);
    });

    testWidgets('shows period-specific header for each period', (tester) async {
      const periods = [
        (TimePeriod.today, 'CO2e saved today'),
        (TimePeriod.thisWeek, 'CO2e saved this week'),
        (TimePeriod.thisMonth, 'CO2e saved this month'),
        (TimePeriod.allTime, 'CO2e saved all time'),
      ];

      for (final (period, expectedHeader) in periods) {
        await tester.pumpWidget(
          createTestWidget(
            scaffold: true,
            child: Co2TotalCard(
              stats: Co2Stats(
                totalGrams: 1000,
                previousTotalGrams: 0,
                percentChange: 0,
                period: period,
              ),
            ),
          ),
        );

        expect(
          find.text(expectedHeader),
          findsOneWidget,
          reason: 'header for $period',
        );
      }
    });
  });
}
