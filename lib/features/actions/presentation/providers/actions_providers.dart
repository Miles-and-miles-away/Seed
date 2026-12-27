import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart' show Provider;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:seed_app/core/utils/app_logger.dart';
import 'package:seed_app/core/utils/date_helpers.dart';
import 'package:seed_app/core/utils/helpers.dart';
import 'package:seed_app/core/utils/log_error_message.dart';
import 'package:seed_app/features/actions/data/datasources/action_library_remote_datasource.dart';
import 'package:seed_app/features/actions/data/datasources/action_log_remote_datasource.dart';
import 'package:seed_app/features/actions/data/models/action_log_model.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/data/repositories/action_log_repository.dart';
import 'package:seed_app/features/actions/domain/enums/action_category.dart';
import 'package:seed_app/features/actions/domain/enums/action_sort_option.dart';
import 'package:seed_app/features/actions/presentation/providers/outbox_providers.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/challenge/challenge.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/progress/presentation/providers/co2_chart_data_provider.dart';
import 'package:seed_app/features/progress/presentation/providers/co2_stats_provider.dart';
import 'package:seed_app/features/progress/presentation/providers/progress_providers.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/shared/models/custom_action_model.dart';
import 'package:seed_app/shared/providers/analytics_providers.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';
import 'package:seed_app/shared/providers/custom_action_providers.dart';

export 'package:seed_app/features/actions/data/repositories/action_log_repository.dart'
    show ActionLogResult;
export 'package:seed_app/features/actions/domain/enums/action_sort_option.dart'
    show ActionSortOption;

part 'actions_providers.g.dart';

// =============================================================================
// Data Source Providers
// =============================================================================

@riverpod
ActionLibraryRemoteDataSource actionLibraryDataSource(Ref ref) {
  return ActionLibraryRemoteDataSource(firestore: ref.watch(firestoreProvider));
}

@riverpod
ActionLogRemoteDataSource actionLogDataSource(Ref ref) {
  return ActionLogRemoteDataSource(firestore: ref.watch(firestoreProvider));
}

// =============================================================================
// Repository Providers
// =============================================================================

/// Kept alive: every caller only `read`s it, so as autoDispose it was
/// disposed mid-build and the `ref.watch` after its awaits threw.
@Riverpod(keepAlive: true)
Future<ActionLogRepository> actionLogRepository(Ref ref) async {
  final challengeData = await ref.watch(challengeTemplateDataProvider.future);
  final speciesData = await ref.watch(mascotSpeciesDataProvider.future);
  return ActionLogRepository(
    dataSource: ref.watch(actionLogDataSourceProvider),
    firestore: ref.watch(firestoreProvider),
    dailyChallengeTemplates: challengeData.daily,
    multiDayChallengeTemplates: challengeData.multiDay,
    mascotSpecies: speciesData,
    clock: ref.watch(clockProvider),
  );
}

// =============================================================================
// Stream Providers
// =============================================================================

/// Page size for the action history; each "load more" extends the
/// live query by this many entries.
const actionHistoryPageSize = 50;

/// Loads the active actions from the action library.
///
/// keepAlive + one-shot get: the library is read-only reference data,
/// so a persistent snapshots() listener adds overhead for no benefit.
/// Cache first: a reseed shows on the start after the one that fetches it.
@Riverpod(keepAlive: true)
Future<List<ActionModel>> actionLibrary(Ref ref) {
  return ref.watch(actionLibraryDataSourceProvider).getActions();
}

/// How many pages of history the user has requested.
@riverpod
class ActionHistoryPages extends _$ActionHistoryPages {
  @override
  int build() => 1;

  void loadMore() => state++;
}

/// Watches action logs for the current user, bounded to the requested
/// number of history pages (the log grows forever; streaming it whole
/// scales cost and memory with user loyalty).
@riverpod
Stream<List<ActionLogModel>> userActionLogs(Ref ref) async* {
  final userId = ref.watch(userIdProvider);
  if (userId == null) {
    yield [];
    return;
  }
  final pages = ref.watch(actionHistoryPagesProvider);
  final waiting = ref.watch(waitingLogsProvider);
  final repo = await ref.watch(actionLogRepositoryProvider.future);
  yield* repo
      .watchUserActionLogs(userId, limit: pages * actionHistoryPageSize)
      .map((logs) => mergeWaitingLogs(logs, waiting));
}

const _recentLogsRead = 30;
const _maxRecentActions = 4;

/// The library actions behind the latest logs, newest first. Read once per
/// visit, so a log does not move the tiles under the user's finger.
@riverpod
Future<List<ActionModel>> recentActions(Ref ref) async {
  final userId = ref.watch(userIdProvider);
  if (userId == null) return const [];
  final waiting = ref.read(waitingLogsProvider);
  final (library, repo) = await (
    ref.watch(actionLibraryProvider.future),
    ref.watch(actionLogRepositoryProvider.future),
  ).wait;
  final logs = await repo
      .watchUserActionLogs(userId, limit: _recentLogsRead)
      .first;
  final byId = {for (final action in library) action.id: action};
  return {
    for (final log in mergeWaitingLogs(logs, waiting)) ?byId[log.actionId],
  }.take(_maxRecentActions).toList();
}

// =============================================================================
// State Providers
// =============================================================================

/// Currently selected action category for filtering.
/// Null means "All" categories.
@riverpod
class SelectedCategory extends _$SelectedCategory {
  @override
  ActionCategory? build() => null;

  // ignore: use_setters_to_change_properties
  void select(ActionCategory? category) {
    state = category;
  }
}

/// Search query for filtering actions.
@riverpod
class ActionSearchQuery extends _$ActionSearchQuery {
  @override
  String build() => '';

  // ignore: use_setters_to_change_properties
  void setQuery(String query) {
    state = query;
  }

  void clear() {
    state = '';
  }
}

const _shuffleSeedRange = 1 << 32;
const _templateTimeout = Duration(seconds: 5);
const _goalCountTimeout = Duration(seconds: 2);

/// One shuffle per Log Action visit, redrawn when Shuffle is picked.
@riverpod
int actionShuffleSeed(Ref ref) => Random().nextInt(_shuffleSeedRange);

/// Ranks the whole library so relative order holds as filters change.
@riverpod
Map<String, int> actionShuffleRank(Ref ref) {
  final library = ref.watch(actionLibraryProvider).value ?? const [];
  final ids = [for (final a in library) a.id]
    ..shuffle(Random(ref.watch(actionShuffleSeedProvider)));
  return {for (final (i, id) in ids.indexed) id: i};
}

/// The Log Action sort for this app session, reset per signed-in user.
@Riverpod(keepAlive: true)
class SelectedSortOption extends _$SelectedSortOption {
  @override
  ActionSortOption build() {
    ref.watch(userIdProvider);
    return ActionSortOption.alphabeticalAsc;
  }

  void select(ActionSortOption option) {
    if (option == ActionSortOption.random) {
      ref.invalidate(actionShuffleSeedProvider);
    }
    state = option;
  }
}

/// The daily challenge's action, shown first for this Log Action visit.
@riverpod
class PinnedActionId extends _$PinnedActionId {
  @override
  String? build() => null;

  // ignore: use_setters_to_change_properties
  void pin(String id) => state = id;

  void clear() => state = null;
}

/// Selected SDG for filtering actions.
/// Null means "All" SDGs.
@riverpod
class SelectedSdgFilter extends _$SelectedSdgFilter {
  @override
  int? build() => null;

  // ignore: use_setters_to_change_properties
  void select(int? sdgNumber) {
    state = sdgNumber;
  }

  void clear() {
    state = null;
  }
}

/// Midnight starting [day] and midnight starting the day after.
(DateTime, DateTime) _dayBounds(DateTime day) => (
  DateTime(day.year, day.month, day.day),
  DateTime(day.year, day.month, day.day + 1),
);

/// One-shot fetch of the logs for a single calendar day (used by the
/// calendar's day-detail sheet; a range query instead of streaming
/// the whole history).
@riverpod
Future<List<ActionLogModel>> actionsForDay(Ref ref, DateTime day) async {
  final userId = ref.watch(userIdProvider);
  if (userId == null) return const [];

  final (start, end) = _dayBounds(day);
  final waiting = ref.watch(waitingLogsProvider);
  final repo = await ref.watch(actionLogRepositoryProvider.future);
  final logs = await repo.getActionLogsForRange(userId, start, end);
  return mergeWaitingLogs(logs, waiting, start: start, end: end);
}

/// Streams today's action logs for the current user via a day-range
/// query (bounded reads; stays live as new actions land).
///
/// Invalidated at midnight by dayChangeProvider so the captured day
/// rolls over.
@riverpod
Stream<List<ActionLogModel>> todayActions(Ref ref) async* {
  final userId = ref.watch(userIdProvider);
  if (userId == null) {
    yield [];
    return;
  }

  final (start, end) = _dayBounds(ref.watch(clockProvider)());
  final waiting = ref.watch(waitingLogsProvider);

  final repo = await ref.watch(actionLogRepositoryProvider.future);
  yield* repo
      .watchActionLogsForRange(userId, start, end)
      .map((logs) => mergeWaitingLogs(logs, waiting, start: start, end: end));
}

/// The app language, for action names and the A-Z sort.
final userLanguageCodeProvider = Provider<String>(
  (ref) => ref.watch(currentLanguageProvider),
);

/// Filtered actions (category, SDG, search) -- no sort.
/// Separated so that changing sort doesn't re-filter.
@riverpod
AsyncValue<List<ActionModel>> baseFilteredActions(Ref ref) {
  final actionsAsync = ref.watch(actionLibraryProvider);
  final selectedCategory = ref.watch(selectedCategoryProvider);
  final searchQuery = foldForSearch(
    ref.watch(actionSearchQueryProvider).trim(),
  );
  final selectedSdg = ref.watch(selectedSdgFilterProvider);

  return actionsAsync.whenData((actions) {
    var filtered = actions;

    if (selectedCategory != null) {
      filtered = filtered
          .where((a) => a.category == selectedCategory.name)
          .toList();
    }

    if (selectedSdg != null) {
      filtered = filtered
          .where((a) => a.relatedSdgs.contains(selectedSdg.toString()))
          .toList();
    }

    if (searchQuery.isNotEmpty) {
      filtered = filtered.where((a) {
        return [
          a.nameEn,
          a.nameJa,
          a.nameEs,
          a.descriptionEn,
          a.descriptionJa,
          a.descriptionEs,
        ].any((field) => foldForSearch(field).contains(searchQuery));
      }).toList();
    }

    return filtered;
  });
}

/// Sorts baseFilteredActions, kept separate so a sort change does not re-filter.
@riverpod
AsyncValue<List<ActionModel>> filteredActions(Ref ref) {
  final baseAsync = ref.watch(baseFilteredActionsProvider);
  final sortOption = ref.watch(selectedSortOptionProvider);
  final lang = ref.watch(userLanguageCodeProvider);
  // Watched unconditionally so the seed lives for the whole visit.
  final rank = ref.watch(actionShuffleRankProvider);
  final pinned = ref.watch(pinnedActionIdProvider);

  return baseAsync.whenData((actions) {
    final sorted = _sortActions(actions, sortOption, lang, rank);
    final index = sorted.indexWhere((a) => a.id == pinned);
    if (index > 0) sorted.insert(0, sorted.removeAt(index));
    return sorted;
  });
}

/// Sorts actions by the selected option, using locale-aware
/// names for alphabetical sorting.
List<ActionModel> _sortActions(
  List<ActionModel> actions,
  ActionSortOption sortOption,
  String languageCode,
  Map<String, int> shuffleRank,
) {
  final sorted = List<ActionModel>.from(actions);
  int byName(ActionModel a, ActionModel b) => foldForSearch(
    a.name(languageCode),
  ).compareTo(foldForSearch(b.name(languageCode)));

  switch (sortOption) {
    case ActionSortOption.random:
      sorted.sort(
        (a, b) => (shuffleRank[a.id] ?? 0).compareTo(shuffleRank[b.id] ?? 0),
      );
    case ActionSortOption.alphabeticalAsc:
      sorted.sort(byName);
    case ActionSortOption.alphabeticalDesc:
      sorted.sort((a, b) => byName(b, a));
    case ActionSortOption.co2HighToLow:
      sorted.sort((a, b) => b.co2Grams.compareTo(a.co2Grams));
    case ActionSortOption.co2LowToHigh:
      sorted.sort((a, b) => a.co2Grams.compareTo(b.co2Grams));
    case ActionSortOption.pointsHighToLow:
      sorted.sort((a, b) => b.points.compareTo(a.points));
    case ActionSortOption.pointsLowToHigh:
      sorted.sort((a, b) => a.points.compareTo(b.points));
  }

  return sorted;
}

// =============================================================================
// Action Log Notifier
// =============================================================================

/// Notifier that handles logging actions.
///
/// Kept alive: nothing watches it, so as autoDispose it was disposed
/// mid-log, silently skipping the stats invalidation and the error state.
@Riverpod(keepAlive: true)
class ActionLogNotifier extends _$ActionLogNotifier {
  @override
  AsyncValue<ActionLogResult?> build() => const AsyncValue.data(null);

  /// Logs an action for the current user.
  ///
  /// Returns an [ActionLogResult] containing the logged action and
  /// any streak milestone information.
  Future<ActionLogResult?> logAction(
    ActionModel action, {
    String? note,
    String languageCode = 'en',
    bool countsAsUnique = true,
    String? uniqueKey,
    CustomAction? customAction,
  }) async {
    // A repeat of an action still waiting or in flight would double-log.
    if (!_pending.add(action.id)) return null;
    try {
      return await _logQueued(
        action,
        note: note,
        languageCode: languageCode,
        countsAsUnique: countsAsUnique,
        uniqueKey: uniqueKey,
        customAction: customAction,
      );
    } finally {
      _pending.remove(action.id);
    }
  }

  final _pending = <String>{};
  Future<void> _lastWrite = Future.value();

  /// Whether a log is waiting or in flight.
  bool get isBusy => _pending.isNotEmpty;

  /// Whether a log of [actionId] is waiting or in flight.
  bool isPending(String actionId) => _pending.contains(actionId);

  Future<ActionLogResult?> _logQueued(
    ActionModel action, {
    required String? note,
    required String languageCode,
    required bool countsAsUnique,
    required String? uniqueKey,
    required CustomAction? customAction,
  }) async {
    appLogger.debug('ActionLog: logAction called for ${action.nameEn}');

    final userAsync = ref.read(currentUserProvider);
    final user = userAsync.asData?.value;
    if (user == null) {
      if (!ref.mounted) return null;
      state = AsyncValue.error(
        Exception('User not authenticated'),
        StackTrace.current,
      );
      return null;
    }

    state = const AsyncValue.loading();
    // Started now so the DNS probe runs during the waits below.
    final offlineProbe = ref.read(isOfflineProvider)();

    // One write at a time, so each can wait out the gap after the last.
    final previous = _lastWrite;
    final written = Completer<void>();
    _lastWrite = written.future;
    await previous;

    String? firstOf;

    // The repository future loads bundled JSON and can reject, so it
    // stays inside the guard or state strands in loading forever.
    // The daily summary is written inside the logAction transaction,
    // so only analytics remain as follow-up work here.
    var result = await AsyncValue.guard(() async {
      final actionLogRepo = await ref.read(actionLogRepositoryProvider.future);
      final outbox = ref.read(actionOutboxProvider.notifier);
      final now = ref.read(clockProvider)();
      final day = formatDateKey(now);
      final lastDay = lastActionOf(ref.read(currentUserProvider).value);
      if (lastDay.compareTo(day) < 0) firstOf = day;
      final entry = OutboxEntry(
        logId: actionLogRepo.newLogId(user.uid),
        action: action,
        languageCode: languageCode,
        loggedAtMs: now.millisecondsSinceEpoch,
        utcOffsetMinutes: now.timeZoneOffset.inMinutes,
        note: note,
        countsAsUnique: countsAsUnique,
        uniqueKey: uniqueKey,
        customAction: customAction,
        mascotId: user.activeMascotId,
      );
      final goalCountBefore = _goalCountToday(user.uid);
      Future<ActionLogResult> queue({required bool offline}) => outbox.enqueue(
        entry,
        goalCountBefore: goalCountBefore,
        offline: offline,
      );
      final offline = await offlineProbe;
      try {
        return await queue(offline: offline);
      } on Object catch (e) {
        // Only an empty outbox may go live, so no log passes older ones.
        if (offline || ref.read(actionOutboxProvider).pending.isNotEmpty) {
          rethrow;
        }
        appLogger.warning('ActionLog: outbox failed, logging live: $e');
      }
      // A write inside the rules' gap is rejected, so wait it out instead.
      final cooldown = actionLogCooldown();
      if (cooldown > Duration.zero) await Future<void>.delayed(cooldown);
      try {
        // The rules check a live custom log against its stored template.
        if (customAction != null) {
          await ref
              .read(customActionRepositoryProvider)
              .create(user.uid, customAction)
              .timeout(_templateTimeout);
        }
        return await actionLogRepo.logAction(
          userId: user.uid,
          action: action,
          languageCode: languageCode,
          note: note,
          countsAsUnique: countsAsUnique,
          uniqueKey: uniqueKey,
          logId: entry.logId,
        );
      } on Object catch (e) {
        if (!isOfflineError(e)) rethrow;
        appLogger.warning('ActionLog: offline, saved on this device');
        return queue(offline: true);
      }
    });
    written.complete();

    if (result.hasError) {
      if (isOfflineError(result.error)) {
        appLogger.warning('ActionLog: logAction skipped offline');
      } else {
        appLogger.error(
          'ActionLog: logAction failed',
          error: result.error,
          stackTrace: result.stackTrace,
        );
      }
    }

    if ((firstOf, result.asData?.value) case (
      final day?,
      final logged?,
    ) when ref.mounted) {
      final category = ActionCategory.fromString(action.category);
      if (await offerGoldenDrop(ref, user.uid, category, day: day)) {
        result = AsyncData(logged.withGoldenDrop());
      }
    }

    if (result.hasValue && result.asData?.value != null) {
      // The chart/stats providers are keyed on the user id (not the
      // whole user doc) to avoid re-querying on every doc change, so
      // refresh them explicitly at the one moment their data moves.
      if (ref.mounted) {
        ref
          ..invalidate(co2StatsProvider)
          ..invalidate(trendWindowSummariesProvider)
          ..invalidate(co2TrendDataProvider)
          ..invalidate(co2CategoryDataProvider)
          ..invalidate(calendarMonthProvider)
          ..invalidate(monthCalendarDataProvider);
        if (result.value?.eggStreakReset ?? false) {
          ref.read(eggStreakResetSignalProvider.notifier).fire();
        }
      }

      // Telemetry must never gate the points animation, which fires as
      // soon as this method returns.
      unawaited(_logAnalytics(action, result.asData?.value));
    }

    if (!ref.mounted) return result.asData?.value;
    // A failure always lands: its caller reads the error from the state.
    if (result.hasError || _pending.length == 1) state = result;
    return result.asData?.value;
  }

  /// Reads the summary itself: [todaySummaryProvider] pauses while no
  /// visible screen shows it.
  Future<int> _goalCountToday(String userId) async {
    final shown = ref.read(todaySummaryProvider).value?.goalCount ?? 0;
    try {
      final summary = await ref
          .read(progressRepositoryProvider)
          .watchTodaySummary(userId)
          .first
          .timeout(_goalCountTimeout);
      return summary?.goalCount ?? 0;
    } on Object catch (e) {
      appLogger.warning('ActionLog: goal count not read: $e');
      return shown;
    }
  }

  Future<void> _logAnalytics(
    ActionModel action,
    ActionLogResult? result,
  ) async {
    if (!ref.mounted) return;
    final analytics = ref.read(analyticsServiceProvider);
    try {
      await analytics.logActionLogged(
        actionId: action.id,
        category: action.category,
        points: action.points,
        co2Grams: action.co2Grams,
        sdgs: action.relatedSdgs,
      );
      if (result?.shouldShowMilestone ?? false) {
        await analytics.logStreakMilestone(days: result!.newStreakDays);
      }
      final (newLevel, brokenStreak) = (result?.newLevel, result?.brokenStreak);
      if (newLevel != null) {
        await analytics.logLevelUp(
          newLevel: newLevel,
          totalPoints: result!.newPoints,
        );
      }
      if (brokenStreak != null) {
        await analytics.logStreakBroken(previousStreak: brokenStreak);
      }
    } on Exception catch (e) {
      appLogger.error('ActionLog: analytics failed', error: e);
    }
  }
}
