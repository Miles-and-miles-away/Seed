import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/features/actions/presentation/providers/outbox_providers.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/progress/domain/entities/co2_stats.dart';
import 'package:seed_app/features/progress/domain/entities/time_period.dart';
import 'package:seed_app/features/progress/presentation/providers/co2_stats_provider.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';

import '../../../../helpers/test_helpers.dart';

const _userId = 'test-user';

List<Override> _overrides(
  FakeFirebaseFirestore firestore, [
  AppUserModel? user,
]) => [
  _clock,
  userOverride(user),
  userIdProvider.overrideWithValue(user?.uid),
  firestoreProvider.overrideWithValue(firestore),
  summaryOverlayProvider.overrideWithValue((days, _, _) => days),
];

Future<Co2Stats> _stats(ProviderContainer c, TimePeriod period) async {
  c.listen(co2StatsProvider(period), (_, _) {});
  await pumpEventQueue();
  return c.read(co2StatsProvider(period)).requireValue;
}

CollectionReference<Map<String, dynamic>> _summariesCollection(
  FakeFirebaseFirestore firestore,
) => firestore
    .collection(AppConstants.collectionUsers)
    .doc(_userId)
    .collection(AppConstants.collectionDailySummaries);

String _dateId(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}'
    '-${date.day.toString().padLeft(2, '0')}';

Future<void> _seedSummary(
  FakeFirebaseFirestore firestore,
  DateTime date,
  int co2Grams,
) async {
  await _summariesCollection(firestore).doc(_dateId(date)).set({
    'date': _dateId(date),
    'goalCount': 1,
    'completedSdgs': <int>[],
    'totalPoints': 0,
    'totalCo2Grams': co2Grams,
  });
}

final _now = DateTime(2026, 6, 17, 12);
final _clock = clockProvider.overrideWithValue(() => _now);

void main() {
  group('co2StatsProvider', () {
    test('returns zeros when user is null', () async {
      final firestore = FakeFirebaseFirestore();
      final c = await pumpedContainer(_overrides(firestore));

      final stats = await _stats(c, TimePeriod.today);

      expect(stats.totalGrams, 0);
      expect(stats.previousTotalGrams, 0);
      expect(stats.percentChange, 0);
      expect(stats.period, TimePeriod.today);
      expect(stats.hasComparison, isFalse);
    });

    test("today sums today's daily summary", () async {
      final firestore = FakeFirebaseFirestore();
      await _seedSummary(firestore, _now, 1500);

      final c = await pumpedContainer(
        _overrides(firestore, const AppUserModel(uid: _userId, email: 'e')),
      );

      final stats = await _stats(c, TimePeriod.today);

      expect(stats.totalGrams, 1500);
    });

    test('the total follows a change on the server', () async {
      final firestore = FakeFirebaseFirestore();
      await _seedSummary(firestore, _now, 1500);
      final c = await pumpedContainer(
        _overrides(firestore, const AppUserModel(uid: _userId, email: 'e')),
      );
      expect((await _stats(c, TimePeriod.today)).totalGrams, 1500);

      await _seedSummary(firestore, _now, 2000);

      expect((await _stats(c, TimePeriod.today)).totalGrams, 2000);
    });

    test("today comparison reads yesterday's total", () async {
      final firestore = FakeFirebaseFirestore();
      final now = _now;
      final yesterday = now.subtract(const Duration(days: 1));
      await _seedSummary(firestore, now, 2300);
      await _seedSummary(firestore, yesterday, 2000);

      final c = await pumpedContainer(
        _overrides(firestore, const AppUserModel(uid: _userId, email: 'e')),
      );

      final stats = await _stats(c, TimePeriod.today);

      expect(stats.totalGrams, 2300);
      expect(stats.previousTotalGrams, 2000);
      // (2300 - 2000) / 2000 * 100 = 15
      expect(stats.percentChange, closeTo(15.0, 0.001));
      expect(stats.hasComparison, isTrue);
    });

    test('percentChange is 0 when previous total is 0', () async {
      final firestore = FakeFirebaseFirestore();
      await _seedSummary(firestore, _now, 500);

      final c = await pumpedContainer(
        _overrides(firestore, const AppUserModel(uid: _userId, email: 'e')),
      );

      final stats = await _stats(c, TimePeriod.today);

      expect(stats.totalGrams, 500);
      expect(stats.previousTotalGrams, 0);
      expect(stats.percentChange, 0);
      expect(stats.hasComparison, isFalse);
    });

    test('thisWeek sums only the Monday-to-Sunday week', () async {
      final firestore = FakeFirebaseFirestore();
      final now = _now;
      final weekStart = DateTime(
        now.year,
        now.month,
        now.day - (now.weekday - 1),
      );
      await _seedSummary(firestore, now, 100);
      // Last week's Sunday and next week's Monday sit just outside.
      await _seedSummary(
        firestore,
        DateTime(weekStart.year, weekStart.month, weekStart.day - 1),
        200,
      );
      await _seedSummary(
        firestore,
        DateTime(weekStart.year, weekStart.month, weekStart.day + 7),
        500,
      );

      final c = await pumpedContainer(
        _overrides(firestore, const AppUserModel(uid: _userId, email: 'e')),
      );

      final stats = await _stats(c, TimePeriod.thisWeek);

      expect(stats.totalGrams, 100);
      // Wednesday: last week counts only Monday to Wednesday.
      expect(stats.previousTotalGrams, 0);
    });

    test('a Wednesday compares with last Monday to Wednesday', () async {
      final firestore = FakeFirebaseFirestore();
      await _seedSummary(firestore, _now, 300);
      await _seedSummary(firestore, DateTime(2026, 6, 10), 200);
      await _seedSummary(firestore, DateTime(2026, 6, 11), 400);

      final c = await pumpedContainer(
        _overrides(firestore, const AppUserModel(uid: _userId, email: 'e')),
      );

      final stats = await _stats(c, TimePeriod.thisWeek);

      expect(stats.previousTotalGrams, 200);
      expect(stats.percentChange, closeTo(50.0, 0.001));
    });

    test('allTime reads user.totalCo2Grams and has zero previous', () async {
      final firestore = FakeFirebaseFirestore();
      // Seed some summaries that should NOT be summed for allTime --
      // user.totalCo2Grams is the source of truth.
      await _seedSummary(firestore, _now, 999);

      final c = await pumpedContainer(
        _overrides(
          firestore,
          const AppUserModel(uid: _userId, email: 'e', totalCo2Grams: 42000),
        ),
      );

      final stats = await _stats(c, TimePeriod.allTime);

      expect(stats.totalGrams, 42000);
      expect(stats.previousTotalGrams, 0);
      expect(stats.hasComparison, isFalse);
    });
  });

  test('the All Time total follows the user document', () async {
    final user = StreamController<AppUserModel?>();
    addTearDown(() => unawaited(user.close()));
    final c = await pumpedContainer([
      currentUserProvider.overrideWith((_) => user.stream),
    ]);
    for (final total in [1000, 1500]) {
      user.add(AppUserModel(uid: 'u', email: 'e', totalCo2Grams: total));
      expect((await _stats(c, TimePeriod.allTime)).totalGrams, total);
    }
  });

  test('a one-gram previous total still yields a percent change', () async {
    final firestore = FakeFirebaseFirestore();
    await _seedSummary(firestore, _now, 3);
    await _seedSummary(firestore, _now.subtract(const Duration(days: 1)), 1);
    final c = await pumpedContainer(
      _overrides(firestore, const AppUserModel(uid: _userId, email: 'e')),
    );

    final stats = await _stats(c, TimePeriod.today);

    expect(stats.previousTotalGrams, 1);
    expect(stats.percentChange, 200);
    expect(stats.hasComparison, isTrue);
  });
}
