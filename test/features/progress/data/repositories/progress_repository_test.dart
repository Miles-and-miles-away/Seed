import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/features/progress/data/models/daily_summary_model.dart';
import 'package:seed_app/features/progress/data/repositories/progress_repository.dart';

final _now = DateTime(2026, 6, 17, 12);

void main() {
  late FakeFirebaseFirestore firestore;
  late ProgressRepository repository;

  const uid = 'user-1';

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = ProgressRepository(firestore, clock: () => _now);
  });

  CollectionReference<Map<String, dynamic>> summariesCollection(String u) =>
      firestore
          .collection(AppConstants.collectionUsers)
          .doc(u)
          .collection(AppConstants.collectionDailySummaries);

  Future<void> seedSummary(
    String dateId, {
    int goalCount = 1,
    List<int> completedSdgs = const [1],
    int totalPoints = 10,
    int totalCo2Grams = 100,
  }) async {
    await summariesCollection(uid).doc(dateId).set({
      'date': dateId,
      'goalCount': goalCount,
      'completedSdgs': completedSdgs,
      'totalPoints': totalPoints,
      'totalCo2Grams': totalCo2Grams,
    });
  }

  group('watchTodaySummary', () {
    test('emits null when no summary exists', () async {
      final stream = repository.watchTodaySummary(uid);

      await expectLater(stream, emits(isNull));
    });

    test('emits summary for today', () async {
      final now = _now;
      final todayId =
          '${now.year}'
          '-${now.month.toString().padLeft(2, '0')}'
          '-${now.day.toString().padLeft(2, '0')}';
      await seedSummary(todayId, goalCount: 3, totalPoints: 50);

      final stream = repository.watchTodaySummary(uid);

      await expectLater(
        stream,
        emits(
          predicate<DailySummaryModel?>(
            (s) => s != null && s.goalCount == 3 && s.totalPoints == 50,
          ),
        ),
      );
    });
  });

  group('watchMonthSummaries', () {
    test('includes first and last day of the month only', () async {
      await seedSummary('2026-01-31');
      await seedSummary('2026-02-01');
      await seedSummary('2026-02-28');
      await seedSummary('2026-03-01');

      final result = await repository
          .watchMonthSummaries(uid, DateTime(2026, 2))
          .first;

      expect(result.map((s) => s.date), ['2026-02-01', '2026-02-28']);
    });

    test('includes leap-year February 29', () async {
      await seedSummary('2024-02-29');
      await seedSummary('2024-03-01');

      final result = await repository
          .watchMonthSummaries(uid, DateTime(2024, 2))
          .first;

      expect(result.map((s) => s.date), ['2024-02-29']);
    });

    test('returns empty list for a month with no data', () async {
      final result = await repository
          .watchMonthSummaries(uid, DateTime(2026, 6))
          .first;

      expect(result, isEmpty);
    });

    test('emits again when a day changes', () async {
      final counts = repository
          .watchMonthSummaries(uid, DateTime(2026, 6))
          .map((days) => days.map((s) => s.goalCount).toList());
      final done = expectLater(
        counts,
        emitsInOrder([
          isEmpty,
          [2],
        ]),
      );
      await pumpEventQueue();
      await seedSummary('2026-06-17', goalCount: 2);
      await done;
    });
  });

  group('getSummariesForDateRange', () {
    test('is inclusive of start and exclusive of end', () async {
      await seedSummary('2024-06-13');
      await seedSummary('2024-06-14');
      await seedSummary('2024-06-15');
      await seedSummary('2024-06-16');

      final result = await repository.getSummariesForDateRange(
        uid,
        DateTime(2024, 6, 14),
        DateTime(2024, 6, 16),
      );

      expect(result.map((s) => s.date), ['2024-06-14', '2024-06-15']);
    });

    test('returns empty list for zero-width or inverted range', () async {
      await seedSummary('2024-06-14');

      final zeroWidth = await repository.getSummariesForDateRange(
        uid,
        DateTime(2024, 6, 14),
        DateTime(2024, 6, 14),
      );
      final inverted = await repository.getSummariesForDateRange(
        uid,
        DateTime(2024, 6, 15),
        DateTime(2024, 6, 14),
      );

      expect(zeroWidth, isEmpty);
      expect(inverted, isEmpty);
    });
  });

  group('saveDailyGoalTarget', () {
    test('updates the user document field', () async {
      await firestore.collection(AppConstants.collectionUsers).doc(uid).set({
        'uid': uid,
      });

      await repository.saveDailyGoalTarget(uid, 5);

      final doc = await firestore
          .collection(AppConstants.collectionUsers)
          .doc(uid)
          .get();
      expect(doc.data()![AppConstants.fieldDailyGoalTarget], 5);
    });
  });

  // Summary increments on action logging are covered by
  // action_log_repository_test (they happen inside the logAction
  // transaction).
}
