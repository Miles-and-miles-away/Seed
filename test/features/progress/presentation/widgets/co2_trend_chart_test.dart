import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/progress/domain/entities/co2_chart_data.dart';
import 'package:seed_app/features/progress/presentation/widgets/co2_trend_chart.dart';

import '../../../../helpers/test_helpers.dart';

Co2TrendData _fixture({
  int days = 7,
  List<(int dayOffset, int grams)> points = const [],
}) {
  final start = DateTime(2026, 5);
  final end = start.add(Duration(days: days));
  final pts = points
      .map(
        (p) => Co2TrendPoint(
          date: start.add(Duration(days: p.$1)),
          grams: p.$2,
        ),
      )
      .toList();
  final avg = pts.isEmpty
      ? 0.0
      : pts.map((p) => p.grams).reduce((a, b) => a + b) / pts.length;
  return Co2TrendData(
    points: pts,
    averageGrams: avg,
    windowStart: start,
    windowEnd: end,
  );
}

void main() {
  group('Co2TrendChart', () {
    testWidgets('renders title and average legend label', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          child: Co2TrendChart(
            data: _fixture(points: const [(0, 500), (3, 1200), (6, 900)]),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Daily trend, last 7 days'), findsOneWidget);
      expect(find.text('average'), findsOneWidget);
      expect(find.text('trend'), findsOneWidget);
      expect(find.byType(LineChart), findsOneWidget);
    });

    testWidgets('gives screen readers a text summary', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          child: Co2TrendChart(
            data: _fixture(points: const [(0, 500), (3, 1200), (6, 900)]),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel(
          'CO2e saved per day over 7 days. '
          'Average 867\u00a0g a day, highest 1.2\u00a0kg.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('draws the best-fit line inside the plot area', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          // A steep drop: the fit extrapolates far above the axis at the
          // window start, so it has to be trimmed to the drawn range.
          child: Co2TrendChart(
            data: _fixture(days: 30, points: const [(25, 4000), (29, 100)]),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final chart = tester.widget<LineChart>(find.byType(LineChart)).data;
      final bars = chart.lineBarsData;
      expect(bars, hasLength(3));
      for (final spot in bars.last.spots) {
        expect(spot.y, inInclusiveRange(chart.minY, chart.maxY));
        expect(spot.x, inInclusiveRange(0, 29));
      }
    });

    testWidgets('renders without throwing for sparse 90-day data', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          child: Co2TrendChart(
            data: _fixture(
              days: 90,
              points: const [(0, 200), (45, 1500), (89, 700)],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('a large peak leaves small days readable on a log axis', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          child: Co2TrendChart(
            data: _fixture(points: const [(0, 400), (3, 330000), (6, 900)]),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final label in ['0.1', '1', '10', '100', '1,000']) {
        expect(find.text(label), findsOneWidget);
      }
      final chart = tester.widget<LineChart>(find.byType(LineChart)).data;
      final dots = chart.lineBarsData.first.spots;
      // 400 g and 330 kg sit almost three decades apart, not on one line.
      expect(dots[1].y - dots[0].y, closeTo(2.92, 0.01));
    });

    testWidgets('plots a zero-gram day on the axis floor', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          child: Co2TrendChart(
            data: _fixture(points: const [(0, 1000), (3, 1000), (6, 0)]),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final chart = tester.widget<LineChart>(find.byType(LineChart)).data;
      expect(chart.minY, -2);
      expect(chart.lineBarsData.first.spots.last.y, closeTo(-2, 0.001));
      for (final spot in chart.lineBarsData.last.spots) {
        expect(spot.y, closeTo(0, 0.001));
      }
    });

    testWidgets('places the lines and tooltip at their kg values', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          child: Co2TrendChart(
            data: _fixture(points: const [(0, 1000), (6, 100000)]),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final chart = tester.widget<LineChart>(find.byType(LineChart)).data;
      final [dots, average, trend] = chart.lineBarsData;
      // The mean of 1 kg and 100 kg is 50.5 kg, and log10 of that is 1.703.
      expect(average.spots.first.y, closeTo(1.703, 0.001));
      expect(trend.spots.first.y, closeTo(0, 0.001));
      expect(trend.spots.last.y, closeTo(2, 0.001));
      final tooltip = chart.lineTouchData.touchTooltipData.getTooltipItems([
        LineBarSpot(dots, 0, dots.spots.last),
      ]);
      expect(tooltip.single!.text, contains('100.0'));
    });

    testWidgets('keeps a falling trend visible below 1 kg', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          child: Co2TrendChart(
            data: _fixture(points: const [(0, 10000), (6, 100)]),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final chart = tester.widget<LineChart>(find.byType(LineChart)).data;
      final end = chart.lineBarsData.last.spots.last;
      expect(end.x, closeTo(6, 0.001));
      expect(end.y, closeTo(-1, 0.001));
    });

    testWidgets('labels 1, 2, 5 and 10 when the days share one decade', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          child: Co2TrendChart(
            data: _fixture(points: const [(0, 2000), (3, 5000), (6, 8000)]),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final label in ['1', '2', '5', '10']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('3'), findsNothing);
    });

    testWidgets('keeps a one-decade axis when every day is 1 kg', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          child: Co2TrendChart(
            data: _fixture(points: const [(0, 1000), (6, 1000)]),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final chart = tester.widget<LineChart>(find.byType(LineChart)).data;
      expect((chart.minY, chart.maxY), (0, 1));
    });

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('y-axis labels are not cut at text scale $scale', (
        tester,
      ) async {
        await tester.pumpWidget(
          createTestWidget(
            scaffold: true,
            child: MediaQuery.withClampedTextScaling(
              minScaleFactor: scale,
              maxScaleFactor: scale,
              child: Co2TrendChart(
                data: _fixture(points: const [(0, 400), (6, 1300000)]),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        for (final label in ['0.1', '1,000', '10,000']) {
          final box = tester.renderObject<RenderBox>(find.text(label));
          expect(
            box.size.width,
            greaterThanOrEqualTo(box.getMaxIntrinsicWidth(double.infinity)),
          );
        }
      });
    }

    testWidgets('a rebuild with equal data does not replay the tween', (
      tester,
    ) async {
      final rebuild = ValueNotifier(0);
      addTearDown(rebuild.dispose);
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          child: ValueListenableBuilder<int>(
            valueListenable: rebuild,
            builder: (_, _, _) => Co2TrendChart(
              data: _fixture(points: const [(0, 500), (3, 1200), (6, 900)]),
            ),
          ),
        ),
      );
      // fl_chart's first update always tweens: it adds its touch callback.
      rebuild.value++;
      await tester.pumpAndSettle();

      rebuild.value++;
      await tester.pump();

      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('the end label survives an autumn DST change', (tester) async {
      // Spans the London and New York autumn changes; fails at the old
      // code under TZ=Europe/London or TZ=America/New_York.
      final day = DateTime(2027, 11, 8);
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          child: Co2TrendChart(
            data: Co2TrendData(
              points: [
                Co2TrendPoint(date: DateTime(2027, 10, 27), grams: 500),
                Co2TrendPoint(date: day, grams: 800),
              ],
              averageGrams: 650,
              windowStart: DateTime(2027, 10, 26),
              windowEnd: DateTime(2027, 11, 9),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nov 8'), findsOneWidget);
    });
  });
}
