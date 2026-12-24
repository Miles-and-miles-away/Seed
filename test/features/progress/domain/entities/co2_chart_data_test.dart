import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/features/actions/domain/enums/action_category.dart';
import 'package:seed_app/features/progress/domain/entities/co2_chart_data.dart';

Co2TrendPoint _point(int day, int grams) =>
    Co2TrendPoint(date: DateTime(2026, 6, day), grams: grams);

Co2TrendData _trend(List<Co2TrendPoint> points) => Co2TrendData(
  points: points,
  averageGrams: 0,
  windowStart: DateTime(2026, 6),
  windowEnd: DateTime(2026, 6, 8),
);

void main() {
  group('Co2TrendData.isPlottable', () {
    test('needs at least two days of activity', () {
      expect(_trend([]).isPlottable, isFalse);
      expect(_trend([_point(1, 10)]).isPlottable, isFalse);
      expect(_trend([_point(1, 10), _point(2, 20)]).isPlottable, isTrue);
    });
  });

  group('Co2TrendData.trendFit', () {
    test('fits the slope and intercept of a rising line', () {
      // Days 1, 3, 5 (x = 0, 2, 4) at 10^2, 10^3, 10^4 g.
      final fit = _trend([
        _point(1, 100),
        _point(3, 1000),
        _point(5, 10000),
      ]).trendFit!;

      expect(fit.slope, closeTo(0.5, 0.001));
      expect(fit.intercept, closeTo(2, 0.001));
    });

    test('a zero-gram day does not change the fit', () {
      final fit = _trend([
        _point(1, 100),
        _point(3, 1000),
        _point(5, 0),
      ]).trendFit!;

      expect(fit.slope, closeTo(0.5, 0.001));
      expect(fit.intercept, closeTo(2, 0.001));
    });

    test('is null when fewer than two days saved CO2', () {
      expect(_trend([_point(1, 0), _point(3, 100)]).trendFit, isNull);
    });

    test('fits a falling line through scattered days', () {
      final fit = _trend([
        _point(1, 400),
        _point(2, 200),
        _point(6, 100),
      ]).trendFit!;

      expect(fit.slope, lessThan(0));
    });

    test('has no fit without two distinct days', () {
      expect(_trend([_point(1, 100)]).trendFit, isNull);
      expect(_trend([_point(1, 100), _point(1, 300)]).trendFit, isNull);
      expect(_trend([]).trendFit, isNull);
    });

    test('a spring DST change keeps each day one step apart', () {
      // Spans the New York and London spring changes; fails at the old
      // code under TZ=America/New_York or TZ=Europe/London.
      Co2TrendPoint point(int day, int grams) =>
          Co2TrendPoint(date: DateTime(2027, 3, day), grams: grams);
      final fit = Co2TrendData(
        points: [
          point(14, 10),
          point(16, 100),
          point(28, 100000000),
          point(30, 1000000000),
        ],
        averageGrams: 0,
        windowStart: DateTime(2027, 3, 8),
        windowEnd: DateTime(2027, 4, 7),
      ).trendFit!;

      expect(fit.slope, closeTo(0.5, 0.001));
      expect(fit.intercept, closeTo(-2, 0.001));
    });
  });

  group('Co2CategoryData.isPlottable', () {
    const slice = Co2CategorySlice(
      category: ActionCategory.food,
      grams: 10,
      percentage: 100,
    );

    test('hides an empty donut', () {
      expect(
        const Co2CategoryData(slices: [], totalGrams: 0).isPlottable,
        isFalse,
      );
      expect(
        const Co2CategoryData(slices: [], totalGrams: 10).isPlottable,
        isFalse,
      );
      expect(
        const Co2CategoryData(slices: [slice], totalGrams: 0).isPlottable,
        isFalse,
      );
    });

    test('shows a donut with data, even a single gram', () {
      expect(
        const Co2CategoryData(slices: [slice], totalGrams: 10).isPlottable,
        isTrue,
      );
      expect(
        const Co2CategoryData(slices: [slice], totalGrams: 1).isPlottable,
        isTrue,
      );
    });
  });

  test('Co2CategorySlice.isOther marks only the null category', () {
    const other = Co2CategorySlice(category: null, grams: 1, percentage: 1);
    const food = Co2CategorySlice(
      category: ActionCategory.food,
      grams: 1,
      percentage: 1,
    );

    expect(other.isOther, isTrue);
    expect(food.isOther, isFalse);
  });
}
