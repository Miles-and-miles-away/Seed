import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/utils/date_helpers.dart';
import 'package:seed_app/features/progress/data/models/daily_summary_model.dart';

/// The date keys of the first and the last day of [month].
({String from, String to}) monthDateKeys(DateTime month) => (
  from: formatDateKey(DateTime(month.year, month.month)),
  to: formatDateKey(DateTime(month.year, month.month + 1, 0)),
);

/// Repository for progress-related operations, backed by the per-user
/// dailySummaries subcollection in Firestore.
///
/// Summary increments on action logging happen inside
/// ActionLogRepository.logAction's transaction so they can never
/// diverge from the action log; this repository only reads summaries.
/// Adds data the server does not have yet to the summaries of the
/// days `from` to `to` (date keys, inclusive).
typedef SummaryOverlay =
    List<DailySummaryModel> Function(
      List<DailySummaryModel> server,
      String from,
      String to,
    );

List<DailySummaryModel> _noOverlay(
  List<DailySummaryModel> server,
  String from,
  String to,
) => server;

class ProgressRepository {
  ProgressRepository(
    this._firestore, {
    this.clock = DateTime.now,
    this.overlay = _noOverlay,
  });

  final FirebaseFirestore _firestore;
  final DateTime Function() clock;
  final SummaryOverlay overlay;

  CollectionReference<Map<String, dynamic>> _summariesCollection(
    String userId,
  ) => _firestore
      .collection(AppConstants.collectionUsers)
      .doc(userId)
      .collection(AppConstants.collectionDailySummaries);

  /// Stream today's summary.
  Stream<DailySummaryModel?> watchTodaySummary(String userId) {
    final todayId = formatDateKey(clock());
    return _summariesCollection(userId).doc(todayId).snapshots().map((doc) {
      final data = doc.data();
      final server = data == null ? null : DailySummaryModel.fromJson(data);
      return overlay([?server], todayId, todayId).firstOrNull;
    });
  }

  Query<Map<String, dynamic>> _rangeQuery(
    String userId,
    String from,
    String to,
  ) => _summariesCollection(userId)
      .where(AppConstants.fieldDate, isGreaterThanOrEqualTo: from)
      .where(AppConstants.fieldDate, isLessThanOrEqualTo: to);

  static List<DailySummaryModel> _fromSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) => [
    for (final doc in snapshot.docs) DailySummaryModel.fromJson(doc.data()),
  ];

  /// Stream the server's summaries of [month], the copy saved on this
  /// device first. The [overlay] is not applied.
  Stream<List<DailySummaryModel>> watchMonthSummaries(
    String userId,
    DateTime month,
  ) {
    final (:from, :to) = monthDateKeys(month);
    return _rangeQuery(userId, from, to).snapshots().map(_fromSnapshot);
  }

  /// Get summaries for a half-open date range `[start, end)`.
  ///
  /// The underlying query is inclusive on both ends, so we translate
  /// `end` -> `end - 1 day` before querying. Returns an empty list
  /// when the range is zero-width or inverted.
  Future<List<DailySummaryModel>> getSummariesForDateRange(
    String userId,
    DateTime start,
    DateTime end,
  ) async {
    if (!end.isAfter(start)) return const [];
    final from = formatDateKey(start);
    final to = formatDateKey(previousCalendarDay(end));
    final snapshot = await _rangeQuery(userId, from, to).get();
    return overlay(_fromSnapshot(snapshot), from, to);
  }

  /// Save user's daily goal target to their profile.
  Future<void> saveDailyGoalTarget(String userId, int target) async {
    await _firestore
        .collection(AppConstants.collectionUsers)
        .doc(userId)
        .update({AppConstants.fieldDailyGoalTarget: target});
  }
}
