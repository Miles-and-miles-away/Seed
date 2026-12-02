import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show Provider, ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/utils/app_logger.dart';
import 'package:seed_app/core/utils/date_helpers.dart';
import 'package:seed_app/core/utils/is_offline.dart';
import 'package:seed_app/core/utils/log_error_message.dart';
import 'package:seed_app/features/actions/data/models/action_log_model.dart';
import 'package:seed_app/features/actions/data/services/action_outbox_store.dart';
import 'package:seed_app/features/actions/data/services/action_scorer.dart';
import 'package:seed_app/features/actions/presentation/providers/actions_providers.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/progress/data/repositories/progress_repository.dart'
    show SummaryOverlay;
import 'package:seed_app/shared/providers/clock_provider.dart';

export 'package:seed_app/features/actions/data/services/action_outbox_store.dart';

part 'outbox_providers.g.dart';

const _retryInterval = Duration(seconds: 30);
const _landingWait = Duration(seconds: 5);
const _maxStaleRetries = 3;
const _maxRetryDelay = Duration(hours: 1);

// Function errors that pass with no change on this device.
const _transientCodes = {
  'resource-exhausted',
  'unavailable',
  'deadline-exceeded',
  'aborted',
};

/// Opens the outbox file of one user.
final outboxStoreProvider = Provider<OutboxStore Function(String userId)>(
  (_) => FileOutboxStore.new,
);

final isOfflineProvider = Provider<Future<bool> Function()>((_) => isOffline);

/// Sends one batch to the syncOfflineLogs function.
final syncOfflineLogsCallProvider =
    Provider<Future<void> Function(Map<String, dynamic> payload)>(
      (_) =>
          (payload) => FirebaseFunctions.instanceFor(
            region: AppConstants.functionsRegion,
          ).httpsCallable('syncOfflineLogs').call<Object?>(payload),
    );

/// The outbox as the app sees it.
class OutboxState {
  OutboxState({
    this.contents = const OutboxContents(),
    this.inFlight = const {},
    this.inFlightTarget = 0,
    this.landed = false,
    this.syncing = false,
    this.failed = false,
  });

  final OutboxContents contents;

  /// The batch the function is writing, and the server action count
  /// that shows it has landed.
  final Set<String> inFlight;
  final int inFlightTarget;
  final bool landed;
  final bool syncing;

  /// The last sync failed for a reason a retry may not fix; new logs go
  /// live until a sync succeeds.
  final bool failed;

  List<OutboxEntry> get pending => contents.pending;

  /// The rejected entries the user has not dismissed yet.
  int get unseenRejected => contents.rejected.length - contents.rejectedSeen;

  /// The waiting entries that a server user with [serverCount] actions
  /// does not include yet.
  List<OutboxEntry> visibleFor(int serverCount) =>
      inFlight.isEmpty || serverCount < inFlightTarget
      ? pending
      : [
          for (final e in pending)
            if (!inFlight.contains(e.logId)) e,
        ];

  /// The waiting entries the server summaries and logs do not show yet.
  late final List<OutboxEntry> unlanded = landed
      ? visibleFor(inFlightTarget)
      : pending;

  OutboxState copyWith({
    OutboxContents? contents,
    Set<String>? inFlight,
    int? inFlightTarget,
    bool? landed,
    bool? syncing,
    bool? failed,
  }) => OutboxState(
    contents: contents ?? this.contents,
    inFlight: inFlight ?? this.inFlight,
    inFlightTarget: inFlightTarget ?? this.inFlightTarget,
    landed: landed ?? this.landed,
    syncing: syncing ?? this.syncing,
    failed: failed ?? this.failed,
  );
}

/// Actions logged without a connection, kept on this device and sent to
/// the server in one function call per batch.
@Riverpod(keepAlive: true)
class ActionOutbox extends _$ActionOutbox {
  String? _userId;
  OutboxStore? _store;
  Future<void> _loaded = Future.value();
  Future<void>? _draining;
  Timer? _timer;
  int _serverCount = 0;
  Completer<void>? _landing;
  int _failures = 0;
  DateTime? _retryAfter;

  @override
  OutboxState build() {
    final userId = _userId = ref.watch(userIdProvider);
    _draining = null;
    _failures = 0;
    _retryAfter = null;
    ref.onDispose(() {
      _timer?.cancel();
      _timer = null;
    });
    if (userId == null) {
      _store = null;
      return OutboxState();
    }
    final store = _store = ref.read(outboxStoreProvider)(userId);
    ref.listen(
      currentUserDataProvider.select(
        (data) => data.value?[AppConstants.fieldTotalActionsCount] as int?,
      ),
      (_, total) => _onServerCount(total ?? 0),
    );
    _loaded = _load(userId, store);
    return OutboxState();
  }

  Future<void> _load(String userId, OutboxStore store) async {
    OutboxContents contents;
    try {
      contents = await store.load();
    } on Object catch (e) {
      appLogger.warning('Outbox: load failed: $e');
      contents = const OutboxContents();
    }
    if (!ref.mounted || _userId != userId) return;
    _set(state.copyWith(contents: contents));
    unawaited(drain());
  }

  void _set(OutboxState next) {
    state = next;
    if (next.pending.isEmpty) {
      _timer?.cancel();
      _timer = null;
    } else {
      _timer ??= Timer.periodic(_retryInterval, (_) => unawaited(drain()));
    }
  }

  Future<void> _save(OutboxContents contents) async {
    _set(state.copyWith(contents: contents));
    await _store?.save(contents);
  }

  void _onServerCount(int count) {
    _serverCount = count;
    if (state.inFlight.isEmpty || count < state.inFlightTarget) return;
    if (!state.landed) _set(state.copyWith(landed: true));
    _landing?.complete();
    _landing = null;
  }

  /// Whether a new log must wait here: earlier logs still wait and can
  /// sync, or there is no connection.
  Future<bool> shouldQueue() async {
    await _loaded;
    return (state.pending.isNotEmpty && !state.failed) ||
        await ref.read(isOfflineProvider)();
  }

  /// Appends [entry] and returns what the log does to the projected
  /// user, with [goalCountBefore] logs already on today's goal.
  Future<ActionLogResult> enqueue(
    OutboxEntry entry, {
    required int goalCountBefore,
  }) async {
    await _loaded;
    final userId = _userId;
    final store = _store;
    if (userId == null || store == null) {
      throw StateError('Outbox used while signed out');
    }
    final contents = state.contents.copyWith(
      pending: [...state.pending, entry],
    );
    _set(state.copyWith(contents: contents));
    await store.save(contents);
    markActionLogged();

    final repo = await ref.read(actionLogRepositoryProvider.future);
    final raw = ref.read(currentUserDataProvider).value ?? const {};
    final fold = repo.scorer.fold(
      userId: userId,
      user: raw,
      summaries: const {},
      inputs: [
        for (final e in state.visibleFor(_serverCount))
          if (e.logId != entry.logId) e.toInput(),
        entry.toInput(),
      ],
    );
    final result = fold.results.last;
    unawaited(drain());
    return ActionLogResult(
      actionLog: result.actionLog,
      newStreakDays: result.newStreakDays,
      crossedMilestoneWeek: result.crossedMilestoneWeek,
      hatchedMascotId: result.hatchedMascotId,
      eggStreakReset: result.eggStreakReset,
      challengeCompleted: result.challengeCompleted,
      newTotalActionsCount: result.newTotalActionsCount,
      newGoalCount: goalCountBefore + 1,
      queuedOffline: true,
    );
  }

  /// Marks every rejected entry as seen by the user.
  Future<void> acknowledgeRejected() => _save(
    state.contents.copyWith(rejectedSeen: state.contents.rejected.length),
  );

  /// Sends the waiting entries, one batch at a time. One drain runs at
  /// a time; a second call joins it.
  Future<void> drain() {
    if (_draining case final running?) return running;
    late final Future<void> run;
    run = _drain().whenComplete(() {
      if (identical(_draining, run)) _draining = null;
    });
    return _draining = run;
  }

  Future<void> _drain() async {
    await _loaded;
    final userId = _userId;
    if (userId == null || state.pending.isEmpty) return;
    if (_retryAfter case final at?
        when ref.read(clockProvider)().isBefore(at)) {
      return;
    }
    if (await ref.read(isOfflineProvider)()) return;
    if (!ref.mounted || _userId != userId) return;
    await _expire();

    _set(state.copyWith(syncing: true));
    try {
      var staleRetries = 0;
      while (ref.mounted && _userId == userId && state.pending.isNotEmpty) {
        final outcome = await _sendBatch(userId);
        if (outcome == _Outcome.stop) return;
        if (outcome == _Outcome.sent) _clearFailure();
        if (outcome == _Outcome.staleBase &&
            ++staleRetries > _maxStaleRetries) {
          return;
        }
      }
    } finally {
      if (ref.mounted && _userId == userId) {
        _set(
          state.copyWith(
            syncing: false,
            inFlight: const {},
            inFlightTarget: 0,
            landed: false,
          ),
        );
      }
    }
  }

  Future<void> _expire() async {
    final cutoff = ref
        .read(clockProvider)()
        .subtract(const Duration(days: AppConstants.maxOfflineLogAgeDays));
    final expired = [
      for (final e in state.pending)
        if (!e.loggedAt.isAfter(cutoff)) e,
    ];
    if (expired.isEmpty) return;
    await _reject({for (final e in expired) e.logId: 'expired'});
  }

  Future<void> _reject(Map<String, String> reasons) {
    final contents = state.contents;
    return _save(
      contents.copyWith(
        pending: [
          for (final e in contents.pending)
            if (!reasons.containsKey(e.logId)) e,
        ],
        rejected: [
          ...contents.rejected,
          for (final e in contents.pending)
            if (reasons[e.logId] case final reason?) e.rejectedFor(reason),
        ],
      ),
    );
  }

  Future<void> _remove(Set<String> ids) {
    final contents = state.contents;
    return _save(
      contents.copyWith(
        pending: [
          for (final e in contents.pending)
            if (!ids.contains(e.logId)) e,
        ],
      ),
    );
  }

  Future<_Outcome> _sendBatch(String userId) async {
    final batch = state.pending
        .take(AppConstants.maxOfflineLogsPerSync)
        .toList();
    final ids = {for (final e in batch) e.logId};
    try {
      final repo = await ref.read(actionLogRepositoryProvider.future);
      final snapshot = await ref
          .read(firestoreProvider)
          .collection(AppConstants.collectionUsers)
          .doc(userId)
          .get(const GetOptions(source: Source.server));
      final user = snapshot.data() ?? const <String, dynamic>{};
      final baseCount = user[AppConstants.fieldTotalActionsCount] as int? ?? 0;
      final fold = repo.scorer.fold(
        userId: userId,
        user: user,
        summaries: const {},
        inputs: [for (final e in batch) e.toInput()],
      );
      if (!ref.mounted || _userId != userId) return _Outcome.stop;
      _set(
        state.copyWith(
          inFlight: ids,
          inFlightTarget: baseCount + batch.length,
          landed: false,
        ),
      );
      await ref.read(syncOfflineLogsCallProvider)(
        buildSyncPayload(baseCount: baseCount, batch: batch, fold: fold),
      );
      if (_serverCount < baseCount + batch.length) {
        final landing = _landing = Completer<void>();
        await landing.future.timeout(_landingWait, onTimeout: () {});
      }
      if (!ref.mounted || _userId != userId) return _Outcome.stop;
      await _remove(ids);
      return _Outcome.sent;
    } on FirebaseFunctionsException catch (e, stackTrace) {
      final details = switch (e.details) {
        final Map<Object?, Object?> map => map,
        _ => const <Object?, Object?>{},
      };
      if (details case {
        'reason': 'existing',
        'ids': final List<Object?> existing,
      }) {
        await _remove({...existing.cast<String>()});
        return _Outcome.sent;
      }
      if (details['reason'] == 'stale-base') return _Outcome.staleBase;
      if (details['rejected'] case final List<Object?> rejected
          when rejected.isNotEmpty) {
        await _reject({
          for (final r in rejected.whereType<Map<Object?, Object?>>())
            r['id']! as String: r['reason']! as String,
        });
        return _Outcome.sent;
      }
      return _fail(e, stackTrace);
    } on Object catch (e, stackTrace) {
      return _fail(e, stackTrace);
    } finally {
      if (ref.mounted && _userId == userId) {
        _set(
          state.copyWith(inFlight: const {}, inFlightTarget: 0, landed: false),
        );
      }
    }
  }

  _Outcome _fail(Object error, StackTrace stackTrace) {
    if (isOfflineError(error) ||
        (error is FirebaseFunctionsException &&
            _transientCodes.contains(error.code))) {
      appLogger.warning('Outbox: sync stopped: $error');
      return _Outcome.stop;
    }
    appLogger.error(
      'Outbox: sync failed',
      error: error,
      stackTrace: stackTrace,
    );
    final delay = _retryInterval * (1 << _failures.clamp(0, 10));
    _failures++;
    _retryAfter = ref
        .read(clockProvider)()
        .add(delay < _maxRetryDelay ? delay : _maxRetryDelay);
    if (ref.mounted) _set(state.copyWith(failed: true));
    return _Outcome.stop;
  }

  void _clearFailure() {
    _failures = 0;
    _retryAfter = null;
    if (ref.mounted && state.failed) _set(state.copyWith(failed: false));
  }
}

enum _Outcome { sent, staleBase, stop }

/// The syncOfflineLogs request for [batch], scored as [fold] over the
/// server user with [baseCount] actions.
Map<String, dynamic> buildSyncPayload({
  required int baseCount,
  required List<OutboxEntry> batch,
  required ScoredFold fold,
}) {
  final customActions = {
    for (final e in batch)
      if (e.customAction case final custom?) custom.id: custom.toJson(),
  };
  return {
    'baseCount': baseCount,
    'logs': [
      for (final (i, log) in fold.logs.indexed)
        {
          ...?_encodeTimestamps(log.toJson()) as Map<String, dynamic>?,
          'id': log.id,
          'day': batch[i].dayKey,
        }..removeWhere((_, value) => value == null),
    ],
    if (customActions.isNotEmpty)
      'customActions': customActions.values.toList(),
    'user': _encodeTimestamps(
      Map<String, dynamic>.from(fold.userUpdates)
        ..remove(AppConstants.fieldLastActionDate),
    ),
  };
}

/// The function's wire format: every time becomes `{"__ts": ms}`.
Object? _encodeTimestamps(Object? value) => switch (value) {
  Timestamp() => {'__ts': value.millisecondsSinceEpoch},
  DateTime() => {'__ts': value.millisecondsSinceEpoch},
  Map<dynamic, dynamic>() => <String, dynamic>{
    for (final MapEntry(:key, value: v) in value.entries)
      '$key': _encodeTimestamps(v),
  },
  List<dynamic>() => [for (final v in value) _encodeTimestamps(v)],
  _ => value,
};

extension on OutboxEntry {
  String get dayKey => formatDateKey(localDateAt(loggedAt, utcOffsetMinutes));
}

/// The user document [data] with the waiting logs applied, so points,
/// streak and mascot move at once while the logs wait on this device.
AppUserModel? projectUser(Ref ref, String userId, Map<String, dynamic>? data) {
  if (data == null) return null;
  final entries = ref
      .read(actionOutboxProvider)
      .visibleFor(data[AppConstants.fieldTotalActionsCount] as int? ?? 0);
  final scorer = ref.read(actionLogRepositoryProvider).value?.scorer;
  if (entries.isEmpty || scorer == null) {
    return AppUserModel.fromJson({...data, 'uid': userId});
  }
  final fold = scorer.fold(
    userId: userId,
    user: data,
    summaries: const {},
    inputs: [for (final e in entries) e.toInput()],
  );
  return AppUserModel.fromJson({...fold.user, 'uid': userId});
}

/// Whether [projectUser] still waits for the scorer to load.
bool projectionNeedsScorer(Ref ref) =>
    ref.read(actionOutboxProvider).pending.isNotEmpty &&
    !ref.read(actionLogRepositoryProvider).hasValue;

/// Adds the waiting logs to the server summaries of days [from] to [to].
@riverpod
SummaryOverlay summaryOverlay(Ref ref) {
  final entries = ref.watch(actionOutboxProvider.select((s) => s.unlanded));
  if (entries.isEmpty) return (server, _, _) => server;
  return (server, from, to) {
    final byDay = {for (final s in server) s.date: s};
    for (final e in entries) {
      final day = e.dayKey;
      if (day.compareTo(from) < 0 || day.compareTo(to) > 0) continue;
      byDay[day] = addLogToSummary(byDay[day], e.action, day, e.loggedAt);
    }
    return byDay.values.toList();
  };
}

/// The waiting logs, newest first.
@riverpod
List<ActionLogModel> waitingLogs(Ref ref) {
  final entries = ref.watch(actionOutboxProvider.select((s) => s.unlanded));
  return [for (final e in entries.reversed) e.toInput().log];
}

/// [server] logs (newest first) with the [waiting] ones logged in
/// `[start, end)` merged in.
List<ActionLogModel> mergeWaitingLogs(
  List<ActionLogModel> server,
  List<ActionLogModel> waiting, {
  DateTime? start,
  DateTime? end,
}) {
  if (waiting.isEmpty) return server;
  final ids = {for (final log in server) log.id};
  final extra = [
    for (final log in waiting)
      if (!ids.contains(log.id) &&
          (start == null || !log.loggedAt.isBefore(start)) &&
          (end == null || log.loggedAt.isBefore(end)))
        log,
  ];
  if (extra.isEmpty) return server;
  return [...extra, ...server]
    ..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
}
