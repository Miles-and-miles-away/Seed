import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/utils/date_helpers.dart';
import 'package:seed_app/core/utils/log_error_message.dart';
import 'package:seed_app/features/actions/data/datasources/action_log_remote_datasource.dart';
import 'package:seed_app/features/actions/data/models/action_log_model.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/data/services/action_scorer.dart';
import 'package:seed_app/features/challenge/domain/models/challenge_templates.dart';
import 'package:seed_app/features/mascot/data/models/mascot_species_model.dart';
import 'package:seed_app/features/mascot/data/services/egg_hatching_service.dart';

// Transactions need the server, so offline they only time out; the plugin
// default of 30s is too long to leave a user on a spinner.
const _transactionTimeout = Duration(seconds: 10);

/// Repository for logging actions and managing user statistics.
class ActionLogRepository {
  ActionLogRepository({
    required this.dataSource,
    required this.firestore,
    required this.dailyChallengeTemplates,
    required this.multiDayChallengeTemplates,
    required this.mascotSpecies,
    this.eggHatchingService = const EggHatchingService(),
    this.clock = DateTime.now,
  });

  final ActionLogRemoteDataSource dataSource;
  final FirebaseFirestore firestore;
  final List<DailyChallengeTemplate> dailyChallengeTemplates;
  final List<MultiDayChallengeTemplate> multiDayChallengeTemplates;
  final List<MascotSpeciesModel> mascotSpecies;
  final EggHatchingService eggHatchingService;
  final DateTime Function() clock;

  /// Watches the most recent [limit] action logs for the user.
  Stream<List<ActionLogModel>> watchUserActionLogs(
    String userId, {
    required int limit,
  }) => dataSource.watchUserActionLogs(userId, limit: limit);

  /// Watches action logs whose loggedAt falls in [start, end).
  Stream<List<ActionLogModel>> watchActionLogsForRange(
    String userId,
    DateTime start,
    DateTime end,
  ) => dataSource.watchActionLogsForRange(userId, start, end);

  /// Gets action logs whose loggedAt falls in [start, end).
  Future<List<ActionLogModel>> getActionLogsForRange(
    String userId,
    DateTime start,
    DateTime end,
  ) => dataSource.getActionLogsForRange(userId, start, end);

  /// Scores logs for both the live transaction and the offline projection.
  late final ActionScorer scorer = ActionScorer(
    dailyChallengeTemplates: dailyChallengeTemplates,
    multiDayChallengeTemplates: multiDayChallengeTemplates,
    mascotSpecies: mascotSpecies,
    eggHatchingService: eggHatchingService,
  );

  /// A new action log id, minted on the device with no network call.
  String newLogId(String userId) =>
      dataSource.getActionLogCollection(userId).doc().id;

  /// Logs an action and updates user statistics atomically.
  ///
  /// Handles: global points/level, per-mascot leveling,
  /// egg discovery flag, and egg hatching streak. [logId] lets an
  /// offline fallback keep the id of the attempt.
  Future<ActionLogResult> logAction({
    required String userId,
    required ActionModel action,
    required String languageCode,
    String? note,
    bool countsAsUnique = true,
    String? uniqueKey,
    String? logId,
  }) async {
    final now = clock();
    final input = ScoringInput(
      action: action,
      logId: logId ?? newLogId(userId),
      instant: now,
      utcOffsetMinutes: now.timeZoneOffset.inMinutes,
      languageCode: languageCode,
      note: note,
      countsAsUnique: countsAsUnique,
      uniqueKey: uniqueKey,
    );
    final userRef = firestore
        .collection(AppConstants.collectionUsers)
        .doc(userId);
    final actionLogRef = dataSource
        .getActionLogCollection(userId)
        .doc(input.logId);
    final summaryRef = userRef
        .collection(AppConstants.collectionDailySummaries)
        .doc(formatDateKey(localDateAt(now, input.utcOffsetMinutes)));

    late ScoredAction scored;
    await firestore.runTransaction(timeout: _transactionTimeout, (
      transaction,
    ) async {
      final userDoc = await transaction.get(userRef);
      final summaryDoc = await transaction.get(summaryRef);
      scored = scorer.score(
        userId: userId,
        user: userDoc.data() ?? {},
        summary: summaryDoc.data(),
        input: input,
      );
      // lastActionDate must be the server timestamp: the rules
      // rate-limit compares it against request.time, so a skewed device
      // clock must not lock the user out (or bypass the limit).
      final updates = {
        ...scored.userUpdates,
        AppConstants.fieldLastActionDate: FieldValue.serverTimestamp(),
      };
      if (updates.containsKey(AppConstants.fieldEgg) &&
          updates[AppConstants.fieldEgg] == null) {
        updates[AppConstants.fieldEgg] = FieldValue.delete();
      }
      transaction
        ..set(actionLogRef, scored.logData)
        ..set(summaryRef, scored.summaryData)
        ..update(userRef, updates);
    });
    markActionLogged();
    return scored.result;
  }
}

/// Result of logging an action.
class ActionLogResult {
  const ActionLogResult({
    required this.actionLog,
    required this.newStreakDays,
    this.crossedMilestoneWeek,
    this.hatchedMascotId,
    this.eggStreakReset = false,
    this.challengeCompleted = false,
    this.newTotalActionsCount = 1,
    this.newGoalCount = 1,
    this.queuedOffline = false,
    this.newPoints = 0,
    this.newLevel,
    this.newMascotLevel,
    this.isLongestStreak = false,
    this.brokenStreak,
    this.goldenDrop = false,
  });

  final ActionLogModel actionLog;

  /// Weekly milestone crossed (if any).
  final int? crossedMilestoneWeek;

  /// The new streak in days after logging.
  final int newStreakDays;

  /// ID of newly hatched mascot (if egg hatched).
  final String? hatchedMascotId;

  /// Whether a missed day sent the egg's count back to day 1.
  final bool eggStreakReset;

  /// Whether today's daily challenge was completed.
  final bool challengeCompleted;

  /// The user's total action count after this log; lets callers wait
  /// for the user stream to catch up before evaluating unlocks.
  final int newTotalActionsCount;

  /// Today's daily-goal count after this log.
  final int newGoalCount;

  /// Whether the log waits on this device for the server.
  final bool queuedOffline;

  /// The user's total points after this log.
  final int newPoints;

  /// The level this log reached, or null when the level did not rise.
  final int? newLevel;

  /// The level the active mascot reached, or null when it did not rise.
  final int? newMascotLevel;

  /// Whether this log took the streak past the user's old record.
  final bool isLongestStreak;

  /// The streak a missed day ended with this log, or null.
  final int? brokenStreak;

  /// Whether this log brought the garden a golden drop.
  final bool goldenDrop;

  ActionLogResult withGoldenDrop() => ActionLogResult(
    actionLog: actionLog,
    newStreakDays: newStreakDays,
    crossedMilestoneWeek: crossedMilestoneWeek,
    hatchedMascotId: hatchedMascotId,
    eggStreakReset: eggStreakReset,
    challengeCompleted: challengeCompleted,
    newTotalActionsCount: newTotalActionsCount,
    newGoalCount: newGoalCount,
    queuedOffline: queuedOffline,
    newPoints: newPoints,
    newLevel: newLevel,
    newMascotLevel: newMascotLevel,
    isLongestStreak: isLongestStreak,
    brokenStreak: brokenStreak,
    goldenDrop: true,
  );

  bool get shouldShowMilestone => crossedMilestoneWeek != null;

  /// The new streak when this log is the day's first, else null.
  int? get firstLogStreakDays => newGoalCount == 1 ? newStreakDays : null;

  ActionLogResult copyWith({int? newGoalCount, bool? queuedOffline}) =>
      ActionLogResult(
        actionLog: actionLog,
        newStreakDays: newStreakDays,
        crossedMilestoneWeek: crossedMilestoneWeek,
        hatchedMascotId: hatchedMascotId,
        eggStreakReset: eggStreakReset,
        challengeCompleted: challengeCompleted,
        newTotalActionsCount: newTotalActionsCount,
        newGoalCount: newGoalCount ?? this.newGoalCount,
        queuedOffline: queuedOffline ?? this.queuedOffline,
        newPoints: newPoints,
        newLevel: newLevel,
        newMascotLevel: newMascotLevel,
        isLongestStreak: isLongestStreak,
        brokenStreak: brokenStreak,
        goldenDrop: goldenDrop,
      );
}
