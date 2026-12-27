import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:collection/collection.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/utils/date_helpers.dart';
import 'package:seed_app/core/utils/helpers.dart';
import 'package:seed_app/features/actions/data/models/action_log_model.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/data/repositories/action_log_repository.dart';
import 'package:seed_app/features/actions/domain/constants/lifetime_savings.dart';
import 'package:seed_app/features/challenge/domain/models/challenge_templates.dart';
import 'package:seed_app/features/challenge/domain/services/challenge_selection_service.dart';
import 'package:seed_app/features/mascot/data/models/egg_model.dart';
import 'package:seed_app/features/mascot/data/models/mascot_model.dart';
import 'package:seed_app/features/mascot/data/models/mascot_species_model.dart';
import 'package:seed_app/features/mascot/data/services/egg_hatching_service.dart';
import 'package:seed_app/features/progress/data/models/daily_summary_model.dart';
import 'package:seed_app/shared/services/streak_service.dart';

/// One log scored against a user document and that day's summary.
///
/// All values are plain: [userUpdates] holds full arrays, the log
/// instant as `lastActionDate`, and `egg: null` for a removed egg.
class ScoredAction {
  const ScoredAction({
    required this.userUpdates,
    required this.summaryDay,
    required this.summaryData,
    required this.logData,
    required this.result,
  });

  final Map<String, dynamic> userUpdates;
  final String summaryDay;
  final Map<String, dynamic> summaryData;

  /// The log document without its id, nulls removed.
  final Map<String, dynamic> logData;
  final ActionLogResult result;
}

/// The input of one log, as the outbox stores it.
class ScoringInput {
  const ScoringInput({
    required this.action,
    required this.logId,
    required this.instant,
    required this.utcOffsetMinutes,
    required this.languageCode,
    this.note,
    this.countsAsUnique = true,
    this.uniqueKey,
    this.mascotId,
  });

  final ActionModel action;
  final String logId;
  final DateTime instant;
  final int utcOffsetMinutes;
  final String languageCode;
  final String? note;
  final bool countsAsUnique;
  final String? uniqueKey;

  /// The mascot that earns the points; the user's active one when null
  /// or gone.
  final String? mascotId;

  ActionLogModel get log => ActionLogModel(
    id: logId,
    actionId: action.id,
    actionName: action.name(languageCode),
    category: action.category,
    points: action.points,
    co2Grams: action.co2Grams,
    loggedAt: instant,
    note: note,
    relatedSdgs: action.relatedSdgs,
  );
}

/// Several logs folded in order over a base user map and base summaries.
class ScoredFold {
  const ScoredFold({
    required this.user,
    required this.userUpdates,
    required this.summaries,
    required this.logs,
    required this.results,
  });

  /// The base user map with every update applied.
  final Map<String, dynamic> user;

  /// The merged plain updates of every log.
  final Map<String, dynamic> userUpdates;

  /// Every touched summary, by day key.
  final Map<String, Map<String, dynamic>> summaries;

  /// Every log, oldest first.
  final List<ActionLogModel> logs;
  final List<ActionLogResult> results;
}

/// Pure scoring of a log: points, streak, mascot, egg, challenges and
/// the daily summary. The live transaction and the offline projection
/// both use it, so they cannot disagree.
class ActionScorer {
  const ActionScorer({
    required this.dailyChallengeTemplates,
    required this.multiDayChallengeTemplates,
    required this.mascotSpecies,
    this.eggHatchingService = const EggHatchingService(),
  });

  final List<DailyChallengeTemplate> dailyChallengeTemplates;
  final List<MultiDayChallengeTemplate> multiDayChallengeTemplates;
  final List<MascotSpeciesModel> mascotSpecies;
  final EggHatchingService eggHatchingService;

  /// Folds [inputs] in order over [user] and [summaries] (by day key).
  ScoredFold fold({
    required String userId,
    required Map<String, dynamic> user,
    required Map<String, Map<String, dynamic>> summaries,
    required List<ScoringInput> inputs,
  }) {
    var current = user;
    final updates = <String, dynamic>{};
    final touched = <String, Map<String, dynamic>>{};
    final logs = <ActionLogModel>[];
    final results = <ActionLogResult>[];
    for (final input in inputs) {
      final day = formatDateKey(
        localDateAt(input.instant, input.utcOffsetMinutes),
      );
      final scored = score(
        userId: userId,
        user: current,
        summary: touched[day] ?? summaries[day],
        input: input,
      );
      current = {...current, ...scored.userUpdates};
      updates.addAll(scored.userUpdates);
      touched[day] = scored.summaryData;
      logs.add(scored.result.actionLog);
      results.add(scored.result);
    }
    return ScoredFold(
      user: current,
      userUpdates: updates,
      summaries: touched,
      logs: logs,
      results: results,
    );
  }

  /// Scores one log. [user] is the raw user document and [summary] the
  /// raw summary of the log's local day, or null when there is none.
  ScoredAction score({
    required String userId,
    required Map<String, dynamic> user,
    required Map<String, dynamic>? summary,
    required ScoringInput input,
  }) {
    final action = input.action;
    final instant = input.instant;
    final offset = input.utcOffsetMinutes;
    // The log's wall clock picks every day key; stored times use instant.
    final local = localDateAt(instant, offset);
    final dayKey = formatDateKey(local);
    final yesterdayKey = formatDateKey(previousCalendarDay(local));

    final actionLog = input.log;

    String? hatchedMascotId;
    var challengeCompleted = false;
    var eggStreakReset = false;

    // 1. Global points/level. Points represent real CO2 savings only.
    final oldPoints = (user[AppConstants.fieldPoints] as int?) ?? 0;
    final newPoints = oldPoints + action.points;
    final newLevel = calculateLevel(newPoints);

    // 2. Streak, from the stored log day so a replay keeps its own day.
    final lastActionDate = _parseDate(user[AppConstants.fieldLastActionDate]);
    final lastOffset =
        user[AppConstants.fieldLastActionUtcOffsetMinutes] as int?;
    final previousDay = lastLogDay(
      lastActionDay: user[AppConstants.fieldLastActionDay] as String? ?? '',
      lastActionDate: lastActionDate,
      lastActionUtcOffsetMinutes: lastOffset,
    );
    final previousDayKey = previousDay == null
        ? ''
        : formatDateKey(previousDay);
    // A backdated log never moves the stored day (or its offset) back.
    final backdated = dayKey.compareTo(previousDayKey) < 0;
    final streakResult = calculateStreakUpdate(
      lastActionDate: null,
      lastActionDay: previousDayKey,
      currentStreak: (user[AppConstants.fieldCurrentStreak] as int?) ?? 0,
      longestStreak: (user[AppConstants.fieldLongestStreak] as int?) ?? 0,
      now: local,
    );

    // 2b. Denormalized aggregate counters.
    final newActionCount =
        ((user[AppConstants.fieldTotalActionsCount] as int?) ?? 0) + 1;
    final catCounts = Map<String, dynamic>.from(
      (user[AppConstants.fieldCategoryActionCounts] as Map?) ?? {},
    );
    catCounts[action.category] =
        ((catCounts[action.category] as int?) ?? 0) + 1;
    final sdgStats = Map<String, dynamic>.from(
      (user[AppConstants.fieldSdgStats] as Map?) ?? {},
    );
    for (final sdg in action.relatedSdgs) {
      final existing = (sdgStats[sdg] as Map?) ?? {};
      sdgStats[sdg] = {
        AppConstants.fieldCount:
            ((existing[AppConstants.fieldCount] as int?) ?? 0) + 1,
        AppConstants.fieldCo2:
            ((existing[AppConstants.fieldCo2] as int?) ?? 0) + action.co2Grams,
      };
    }
    final uniqueIds = _strings(user[AppConstants.fieldUniqueActionIds]);
    final uniqueKey = input.uniqueKey ?? action.id;

    final updates = <String, dynamic>{
      AppConstants.fieldPoints: newPoints,
      AppConstants.fieldLevel: newLevel,
      AppConstants.fieldCurrentStreak: streakResult.currentStreak,
      AppConstants.fieldLongestStreak: streakResult.longestStreak,
      AppConstants.fieldLastActionDate: Timestamp.fromDate(instant),
      AppConstants.fieldLastActionDay: backdated ? previousDayKey : dayKey,
      if (!backdated) AppConstants.fieldLastActionUtcOffsetMinutes: offset,
      AppConstants.fieldTotalCo2Grams:
          ((user[AppConstants.fieldTotalCo2Grams] as int?) ?? 0) +
          action.co2Grams,
      AppConstants.fieldTotalActionsCount: newActionCount,
      AppConstants.fieldSdgStats: sdgStats,
      AppConstants.fieldCategoryActionCounts: catCounts,
      // At the rules cap a new id would reject the whole log.
      if (input.countsAsUnique &&
          uniqueIds.length < AppConstants.maxUniqueActionIds)
        AppConstants.fieldUniqueActionIds: _union(uniqueIds, uniqueKey),
    };

    // 3. Per-mascot leveling.
    final activeMascotId = user[AppConstants.fieldActiveMascotId] as String?;
    final mascots = ((user[AppConstants.fieldMascots] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    int? risenMascotLevel;
    if (activeMascotId != null && mascots.isNotEmpty) {
      int indexOf(String? id) =>
          mascots.indexWhere((m) => m[AppConstants.fieldId] == id);
      var idx = indexOf(input.mascotId);
      if (idx == -1) idx = indexOf(activeMascotId);
      if (idx != -1) {
        // CO2 collected together accrues for the active mascot's whole
        // life, even after it is fully evolved.
        final mascot = mascots[idx];
        mascot[AppConstants.fieldMascotCo2Grams] =
            ((mascot[AppConstants.fieldMascotCo2Grams] as int?) ?? 0) +
            action.co2Grams;
        updates[AppConstants.fieldMascots] = mascots;

        if (!((mascot[AppConstants.fieldIsFullyEvolved] as bool?) ?? false)) {
          final newMascotPts =
              ((mascot[AppConstants.fieldMascotPoints] as int?) ?? 0) +
              action.points;
          final newMascotLevel = calculateLevel(newMascotPts);
          if (newMascotLevel >
              ((mascot[AppConstants.fieldMascotLevel] as int?) ?? 1)) {
            risenMascotLevel = newMascotLevel;
          }
          mascot[AppConstants.fieldMascotPoints] = newMascotPts;
          mascot[AppConstants.fieldMascotLevel] = newMascotLevel;
          mascot[AppConstants.fieldIsFullyEvolved] =
              newMascotLevel >= AppConstants.maxEvolutionLevel;
        }
      }

      // 4. Egg pending discovery: reaching the unlock stage earns the
      // egg that carries the species the user did not start with.
      if (user[AppConstants.fieldEgg] == null &&
          !(user[AppConstants.fieldEggPendingDiscovery] as bool? ?? false) &&
          eggHatchingService.hasUnlockedNextSpecies(
            mascots.map(MascotModel.fromJson).toList(),
            mascotSpecies,
          )) {
        updates[AppConstants.fieldEggPendingDiscovery] = true;
        updates[AppConstants.fieldEggPendingDiscoverySince] =
            Timestamp.fromDate(instant);
      }
    }

    // 5. Egg hatching streak.
    if (user[AppConstants.fieldEgg] != null) {
      final eggMap = Map<String, dynamic>.from(
        user[AppConstants.fieldEgg] as Map,
      );
      final egg = EggModel.fromJson(eggMap);
      final lastActivity = egg.lastHatchingActivityDate;
      final lastEggDay = lastActivity == null
          ? null
          : localDateAt(lastActivity, lastOffset);
      // A log made before the egg arrived does not count toward it.
      if (!instant.isBefore(egg.receivedAt) &&
          (lastEggDay == null || calendarDaysBetween(lastEggDay, local) >= 0)) {
        final eggResult = eggHatchingService.calculateEggStreakUpdate(
          egg.copyWith(lastHatchingActivityDate: lastEggDay),
          local,
        );
        eggStreakReset = eggResult.streakBroken;

        if (!eggResult.shouldHatch) {
          updates[AppConstants.fieldEgg] = {
            ...eggMap,
            AppConstants.fieldHatchingStreakDays: eggResult.newStreakDays,
            AppConstants.fieldLastHatchingActivityDate: Timestamp.fromDate(
              instant,
            ),
          };
        } else if (mascots.length >= AppConstants.maxMascotsPerUser) {
          // At the mascot cap the rules would reject every attempt;
          // dispose the egg instead of hatching so logging keeps working.
          updates[AppConstants.fieldEgg] = null;
        } else {
          // Seeded by the log id, so a replay hatches the same species.
          final species = eggHatchingService.selectHatchingSpecies(
            mascots.map(MascotModel.fromJson).toList(),
            mascotSpecies,
            random: Random(fnv1a(input.logId)),
          );
          hatchedMascotId = input.logId;
          updates[AppConstants.fieldMascots] = [
            ...mascots,
            MascotModel(
              id: input.logId,
              speciesId: species.id,
              createdAt: instant,
            ).toJson(),
          ];
          updates[AppConstants.fieldEgg] = null;
        }
      }
    }

    // 6. Daily challenge completion.
    final challengeCompletedDate =
        user[AppConstants.fieldChallengeCompletedDate] as String? ?? '';
    if (dayKey.compareTo(challengeCompletedDate) > 0) {
      final recentIds = _strings(user[AppConstants.fieldRecentChallengeIds]);
      final challenge = selectDailyChallenge(
        userId,
        local,
        recentIds,
        dailyChallengeTemplates,
      );

      if (challenge.category == action.category) {
        challengeCompleted = true;
        final oldStreak =
            (user[AppConstants.fieldChallengeStreak] as int?) ?? 0;
        updates[AppConstants.fieldChallengeCompletedDate] = dayKey;
        updates[AppConstants.fieldChallengeStreak] =
            challengeCompletedDate == yesterdayKey ? oldStreak + 1 : 1;
        updates[AppConstants.fieldChallengesCompleted] =
            ((user[AppConstants.fieldChallengesCompleted] as int?) ?? 0) + 1;
        updates[AppConstants.fieldRecentChallengeIds] = [
          challenge.id,
          ...recentIds.take(AppConstants.recentChallengeIdsLimit - 1),
        ];
        updates[AppConstants.fieldUnlockedFactDates] = _union(
          _strings(user[AppConstants.fieldUnlockedFactDates]),
          dayKey,
        );
      }
    }

    // 7. Multi-day challenge progress.
    final multiDay = (user[AppConstants.fieldActiveMultiDayChallenge] as Map?)
        ?.cast<String, dynamic>();
    if (multiDay != null && multiDay.isNotEmpty) {
      final mdTemplateId = multiDay[AppConstants.fieldTemplateId] as String?;
      final template = multiDayChallengeTemplates.firstWhereOrNull(
        (t) => t.id == mdTemplateId,
      );
      final lastDate =
          multiDay[AppConstants.fieldLastCompletionDate] as String? ?? '';
      final startDate = _parseDate(multiDay[AppConstants.fieldStartDate]);

      if (template == null) {
        // Template removed in an app update, or no id stored: clear the
        // stale challenge instead of throwing, which would fail every log.
        updates[AppConstants.fieldActiveMultiDayChallenge] =
            <String, dynamic>{};
      } else if (dayKey.compareTo(lastDate) > 0 &&
          (startDate == null || !instant.isBefore(startDate)) &&
          template.counts(action.id, action.category)) {
        final currentDay =
            (multiDay[AppConstants.fieldCurrentDay] as int?) ?? 0;
        if (lastDate == '' || lastDate == yesterdayKey) {
          final newDay = currentDay + 1;
          final target = (multiDay[AppConstants.fieldTargetDays] as int?) ?? 0;
          if (newDay >= target) {
            updates[AppConstants.fieldActiveMultiDayChallenge] =
                <String, dynamic>{};
            updates[AppConstants.fieldCompletedMultiDayChallenges] = _union(
              _strings(user[AppConstants.fieldCompletedMultiDayChallenges]),
              mdTemplateId!,
            );
          } else {
            updates[AppConstants.fieldActiveMultiDayChallenge] = {
              ...multiDay,
              AppConstants.fieldCurrentDay: newDay,
              AppConstants.fieldLastCompletionDate: dayKey,
            };
          }
        } else {
          // Streak broken: reset to day 1.
          updates[AppConstants.fieldActiveMultiDayChallenge] = {
            ...multiDay,
            AppConstants.fieldCurrentDay: 1,
            AppConstants.fieldLastCompletionDate: dayKey,
          };
        }
      }
    }

    // Daily summary for the Progress tab, on the log's local day.
    final summaryModel = addLogToSummary(
      summary == null ? null : DailySummaryModel.fromJson(summary),
      action,
      dayKey,
      instant,
    );
    final newGoalCount = summaryModel.goalCount;
    final summaryData = summaryModel.toJson();

    // Null fields are stripped: the rules validate types on present
    // keys, and a literal null would fail the string check.
    final logData = actionLog.toJson()
      ..remove('id')
      ..removeWhere((key, value) => value == null);

    return ScoredAction(
      userUpdates: updates,
      summaryDay: dayKey,
      summaryData: summaryData,
      logData: logData,
      result: ActionLogResult(
        actionLog: actionLog,
        crossedMilestoneWeek: streakResult.crossedMilestoneWeek,
        newStreakDays: streakResult.currentStreak,
        hatchedMascotId: hatchedMascotId,
        eggStreakReset: eggStreakReset,
        challengeCompleted: challengeCompleted,
        newTotalActionsCount: newActionCount,
        newGoalCount: newGoalCount,
        newPoints: newPoints,
        newLevel: newLevel > calculateLevel(oldPoints) ? newLevel : null,
        newMascotLevel: risenMascotLevel,
        isLongestStreak:
            streakResult.currentStreak >
            ((user[AppConstants.fieldLongestStreak] as int?) ?? 0),
        brokenStreak: streakResult.streakWasBroken
            ? streakResult.previousStreak
            : null,
      ),
    );
  }
}

/// [existing] (the summary of [dayKey]) with one log of [action] added.
/// A lifetime saving adds no CO2 to the day.
DailySummaryModel addLogToSummary(
  DailySummaryModel? existing,
  ActionModel action,
  String dayKey,
  DateTime instant,
) {
  final sdgNumbers = action.relatedSdgs
      .map(int.tryParse)
      .whereType<int>()
      .toSet();
  final co2Grams = dailyCo2Grams(action.id, action.co2Grams);
  final categoryCo2 = {...?existing?.categoryCo2Grams};
  categoryCo2[action.category] = (categoryCo2[action.category] ?? 0) + co2Grams;
  return DailySummaryModel(
    date: dayKey,
    goalCount: (existing?.goalCount ?? 0) + 1,
    completedSdgs: {...?existing?.completedSdgs, ...sdgNumbers}.toList(),
    totalPoints: (existing?.totalPoints ?? 0) + action.points,
    totalCo2Grams: (existing?.totalCo2Grams ?? 0) + co2Grams,
    categoryCo2Grams: categoryCo2,
    createdAt: existing?.createdAt ?? instant,
    updatedAt: instant,
  );
}

List<String> _strings(Object? value) =>
    (value as List?)?.cast<String>() ?? const [];

List<String> _union(List<String> list, String value) =>
    list.contains(value) ? list : [...list, value];

DateTime? _parseDate(Object? value) => switch (value) {
  Timestamp() => value.toDate(),
  DateTime() => value,
  _ => null,
};
