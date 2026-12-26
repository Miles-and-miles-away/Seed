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
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/data/services/action_outbox_store.dart';
import 'package:seed_app/features/actions/data/services/action_scorer.dart';
import 'package:seed_app/features/actions/presentation/providers/actions_providers.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/progress/data/repositories/progress_repository.dart'
    show SummaryOverlay;
import 'package:seed_app/shared/providers/analytics_providers.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';

export 'package:seed_app/features/actions/data/services/action_outbox_store.dart';

part 'outbox_providers.g.dart';

const _retryInterval = Duration(seconds: 30);
// The syncOfflineLogs function's MIN_SYNC_GAP_MS.
const _syncGap = Duration(seconds: 10);
const _syncGapMargin = Duration(seconds: 1);
const _flushLimit = Duration(seconds: 15);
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

// Function errors that can arrive after the server committed the batch.
const _unknownOutcomeCodes = {
  'deadline-exceeded',
  'unavailable',
  'internal',
  'unknown',
  'cancelled',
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
    this.landed = false,
    this.syncing = false,
    this.failed = false,
    this.loggedOnline = const {},
  });

  final OutboxContents contents;
  final bool landed;
  final bool syncing;

  /// The last sync failed for a reason a retry may not fix; the banner
  /// says so until a sync succeeds.
  final bool failed;

  /// Waiting entries logged with a connection that no sync problem has
  /// met yet; they do not show as waiting.
  final Set<String> loggedOnline;

  /// Whether the user should see that actions wait on this device.
  bool get showsWaiting =>
      failed || pending.any((e) => !loggedOnline.contains(e.logId));

  /// The batch the function is writing or whose outcome was lost, and
  /// the server action count that shows it has landed.
  Set<String> get inFlight => contents.sent;
  int get inFlightTarget => contents.sentTarget;

  List<OutboxEntry> get pending => contents.pending;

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
    bool? landed,
    bool? syncing,
    bool? failed,
    Set<String>? loggedOnline,
  }) => OutboxState(
    contents: contents ?? this.contents,
    landed: landed ?? this.landed,
    syncing: syncing ?? this.syncing,
    failed: failed ?? this.failed,
    loggedOnline: loggedOnline ?? this.loggedOnline,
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
  Timer? _gapTimer;
  Completer<void>? _gapRetry;
  DateTime? _lastSyncAt;
  int _serverCount = 0;
  Completer<void>? _landing;
  int _failures = 0;
  int _throttled = 0;
  DateTime? _settleSince;
  DateTime? _retryAfter;

  /// Entries this drain leaves waiting for the device clock.
  final _ahead = <String>{};
  bool _loadFailed = false;

  @override
  OutboxState build() {
    final userId = _userId = ref.watch(userIdProvider);
    _draining = null;
    _failures = 0;
    _throttled = 0;
    _settleSince = null;
    _retryAfter = null;
    _lastSyncAt = null;
    _loadFailed = false;
    ref.onDispose(() {
      _timer?.cancel();
      _timer = null;
      _gapTimer?.cancel();
      _gapTimer = null;
      _gapRetry = null;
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
    final OutboxContents contents;
    try {
      contents = await store.load();
    } on Object catch (e, stackTrace) {
      appLogger.error('Outbox: load failed', error: e, stackTrace: stackTrace);
      if (ref.mounted && _userId == userId) _loadFailed = true;
      return;
    }
    if (!ref.mounted || _userId != userId) return;
    _loadFailed = false;
    _set(state.copyWith(contents: contents));
    _onServerCount(_serverCount);
    unawaited(drain());
  }

  /// Waits for the outbox file and loads it again after a failed read;
  /// throws while it stays unreadable, so nothing saves over it.
  Future<void> _ready() async {
    final loading = _loaded;
    await loading;
    if (!_loadFailed) return;
    final userId = _userId;
    final store = _store;
    if (userId == null || store == null) return;
    if (identical(loading, _loaded)) _loaded = _load(userId, store);
    await _loaded;
    if (_loadFailed) throw StateError('Outbox file could not be read');
  }

  void _set(OutboxState next) {
    state =
        next.pending.isEmpty && (next.failed || next.loggedOnline.isNotEmpty)
        ? next.copyWith(failed: false, loggedOnline: const {})
        : next;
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
    // Settles a batch that landed after its wait timed out.
    unawaited(drain());
  }

  /// Appends [entry] and returns what the log does to the projected
  /// user, with [goalCountBefore] logs already on today's goal.
  /// An entry logged with a connection is not [offline] and stays out of
  /// sight until a sync problem meets it.
  Future<ActionLogResult> enqueue(
    OutboxEntry entry, {
    required FutureOr<int> goalCountBefore,
    bool offline = true,
  }) async {
    await _ready();
    final userId = _userId;
    final store = _store;
    if (userId == null || store == null) {
      throw StateError('Outbox used while signed out');
    }
    // Behind a failed sync the entry waits as if offline.
    final queued = offline || state.failed;
    final contents = state.contents.copyWith(
      pending: [...state.pending, entry],
    );
    _set(
      state.copyWith(
        contents: contents,
        loggedOnline: queued ? null : {...state.loggedOnline, entry.logId},
      ),
    );
    try {
      await store.save(contents);
    } on Object {
      if (!ref.mounted || _userId != userId) rethrow;
      bool waiting() => state.pending.any((e) => e.logId == entry.logId);
      // A later save may already hold the entry, so one more save decides.
      if (waiting()) {
        try {
          await store.save(state.contents);
        } on Object {
          if (!ref.mounted || _userId != userId) rethrow;
          if (state.contents.sent.contains(entry.logId)) {
            try {
              await _draining;
            } on Object {
              // The pending check below decides.
            }
            if (!ref.mounted || _userId != userId) rethrow;
          }
          // Gone from pending only after the server confirmed it.
          if (waiting()) {
            _set(
              state.copyWith(
                contents: state.contents.copyWith(
                  pending: [
                    for (final e in state.pending)
                      if (e.logId != entry.logId) e,
                  ],
                ),
              ),
            );
            rethrow;
          }
        }
      }
    }
    if (!ref.mounted || _userId != userId) {
      throw StateError('Outbox closed during a log');
    }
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
    unawaited(drain(retryNow: true));
    final goalCount = await goalCountBefore;
    return ActionLogResult(
      actionLog: result.actionLog,
      newStreakDays: result.newStreakDays,
      crossedMilestoneWeek: result.crossedMilestoneWeek,
      hatchedMascotId: result.hatchedMascotId,
      eggStreakReset: result.eggStreakReset,
      challengeCompleted: result.challengeCompleted,
      newTotalActionsCount: result.newTotalActionsCount,
      newGoalCount: goalCount + 1,
      queuedOffline: queued,
      newPoints: result.newPoints,
      newLevel: result.newLevel,
      newMascotLevel: result.newMascotLevel,
      isLongestStreak: result.isLongestStreak,
      brokenStreak: result.brokenStreak,
    );
  }

  /// Drops the rejected entries in [ids] once the user has been told about
  /// them.
  Future<void> acknowledgeRejected(Set<String> ids) => _save(
    state.contents.copyWith(
      rejected: [
        for (final e in state.contents.rejected)
          if (!ids.contains(e.logId)) e,
      ],
    ),
  );

  /// Sends the waiting entries now, or after the server's sync gap, for
  /// at most [_flushLimit]; [state] then shows what still waits.
  Future<void> flush() async {
    Future<void> run() async {
      await drain(retryNow: true);
      await _gapRetry?.future;
    }

    await run().timeout(_flushLimit, onTimeout: () {});
  }

  /// Sends the waiting entries, one batch at a time. One drain runs at
  /// a time; a second call joins it. [retryNow] skips the wait after a
  /// failed sync, for a drain the user started.
  Future<void> drain({bool retryNow = false}) {
    if (_draining case final running?) return running;
    late final Future<void> run;
    run = _drain(retryNow: retryNow).whenComplete(() {
      if (identical(_draining, run)) _draining = null;
    });
    return _draining = run;
  }

  Future<void> _drain({required bool retryNow}) async {
    try {
      await _ready();
    } on Object {
      return;
    }
    final userId = _userId;
    if (userId == null || state.pending.isEmpty) return;
    // A server throttle holds even for a drain the user started.
    if (_retryAfter case final at? when !retryNow || _throttled >= 2) {
      final wait = at.difference(ref.read(clockProvider)());
      // A wait past the longest delay means the device clock moved back.
      if (wait > Duration.zero && wait <= _maxRetryDelay) {
        _showWaiting();
        return;
      }
    }
    if (await ref.read(isOfflineProvider)()) {
      if (ref.mounted && _userId == userId) _showWaiting();
      return;
    }
    if (!ref.mounted || _userId != userId) return;

    _set(state.copyWith(syncing: true));
    try {
      if (!await _settleSent(userId)) return;
      _ahead.clear();
      var staleRetries = 0;
      while (ref.mounted && _userId == userId && _sendable.isNotEmpty) {
        if (_waitOutSyncGap()) return;
        final outcome = await _sendBatch(userId);
        if (outcome == _Outcome.stop) return;
        if (outcome == _Outcome.sent) _clearFailure();
        if (outcome == _Outcome.staleBase &&
            ++staleRetries > _maxStaleRetries) {
          _showWaiting();
          return;
        }
      }
      if (ref.mounted && _userId == userId && _ahead.isNotEmpty) {
        appLogger.warning('Outbox: log times are ahead of the server clock');
        _showWaiting();
        _backOff();
      }
    } finally {
      if (ref.mounted && _userId == userId) {
        _set(state.copyWith(syncing: false));
      }
    }
  }

  /// Finds out whether a batch whose answer was lost reached the server,
  /// and drops the logs the server has. False when the check failed.
  Future<bool> _settleSent(String userId) async {
    final sent = state.contents.sent;
    if (sent.isEmpty) return true;
    final logs = ref
        .read(firestoreProvider)
        .collection(AppConstants.collectionUsers)
        .doc(userId)
        .collection(AppConstants.collectionActionLog);
    try {
      final snapshots = await Future.wait([
        for (final e in state.pending)
          if (sent.contains(e.logId))
            logs.doc(e.logId).get(const GetOptions(source: Source.server)),
      ]);
      if (!ref.mounted || _userId != userId) return false;
      final found = {
        for (final s in snapshots)
          if (s.exists) s.id,
      };
      // The projection keeps them until the user snapshot counts them,
      // or one more landing wait passes, in case the snapshot stalls.
      if (found.isNotEmpty && _serverCount < state.inFlightTarget) {
        final now = ref.read(clockProvider)();
        final since = _settleSince ??= now;
        final waited = now.difference(since);
        if (!waited.isNegative && waited < _landingWait) return false;
      }
      _settleSince = null;
      await _remove(found);
      return true;
    } on Object catch (e, stackTrace) {
      if (!ref.mounted || _userId != userId) return false;
      _fail(e, stackTrace);
      return false;
    }
  }

  Future<void> _forgetSent() async {
    _set(state.copyWith(landed: false));
    try {
      await _save(state.contents.copyWith(sent: const {}, sentTarget: 0));
    } on Object catch (e) {
      appLogger.warning('Outbox: could not save the settled batch: $e');
    }
  }

  Iterable<OutboxEntry> get _sendable =>
      state.pending.where((e) => !_ahead.contains(e.logId));

  /// Rejects the entries in [reasons], except the ones that can still
  /// sync: a library action takes the server's current values once, and
  /// a time after this device's clock moves back to it. A time that only
  /// the server calls future waits, because the device clock is ahead.
  Future<_Outcome> _settleRejected(
    String userId,
    Map<String, String> reasons,
  ) async {
    var library = const <String, ActionModel>{};
    if (reasons.containsValue('mismatch')) {
      final actions = await ref
          .read(actionLibraryDataSourceProvider)
          .getServerActions();
      if (!ref.mounted || _userId != userId) return _Outcome.stop;
      library = {for (final a in actions) a.id: a};
      ref.invalidate(actionLibraryProvider);
    }
    final now = ref.read(clockProvider)();
    final fixed = <String, OutboxEntry>{};
    var ahead = false;
    for (final e in state.pending) {
      final reason = reasons[e.logId];
      if (reason == 'mismatch') {
        final current = library[e.action.id];
        if (current != null &&
            (current.points != e.action.points ||
                current.co2Grams != e.action.co2Grams)) {
          fixed[e.logId] = e.copyWith(action: current);
        }
      } else if (reason == 'future') {
        if (e.loggedAt.isAfter(now)) {
          fixed[e.logId] = e.copyWith(loggedAtMs: now.millisecondsSinceEpoch);
        } else {
          _ahead.add(e.logId);
          ahead = true;
        }
      }
    }
    reasons.removeWhere(
      (id, _) => fixed.containsKey(id) || _ahead.contains(id),
    );
    if (fixed.isNotEmpty) {
      await _save(
        state.contents.copyWith(
          pending: [for (final e in state.pending) fixed[e.logId] ?? e],
        ),
      );
    }
    if (reasons.isNotEmpty) await _reject(reasons);
    return ahead ? _Outcome.ahead : _Outcome.sent;
  }

  Future<void> _reject(Map<String, String> reasons) {
    final analytics = ref.read(analyticsServiceProvider);
    for (final reason in reasons.values.toSet()) {
      unawaited(
        analytics.logActionsRejected(
          reason: reason,
          count: reasons.values.where((r) => r == reason).length,
        ),
      );
    }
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
            if (reasons[e.logId] case final reason?) e.copyWith(reason: reason),
        ],
      ),
    );
  }

  /// Drops [ids] once the server has them; the sent batch is settled.
  Future<void> _remove(Set<String> ids) {
    final contents = state.contents;
    _set(state.copyWith(landed: false));
    return _save(
      contents.copyWith(
        pending: [
          for (final e in contents.pending)
            if (!ids.contains(e.logId)) e,
        ],
        sent: const {},
        sentTarget: 0,
      ),
    );
  }

  Future<_Outcome> _sendBatch(String userId) async {
    final batch = _sendable.take(AppConstants.maxOfflineLogsPerSync).toList();
    final ids = {for (final e in batch) e.logId};
    var called = false;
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
      _set(state.copyWith(landed: false));
      // Saved before the call, so a lost answer survives a restart.
      await _save(
        state.contents.copyWith(
          sent: ids,
          sentTarget: baseCount + batch.length,
        ),
      );
      if (!ref.mounted || _userId != userId) return _Outcome.stop;
      called = true;
      await ref.read(syncOfflineLogsCallProvider)(
        buildSyncPayload(
          baseCount: baseCount,
          user: user,
          batch: batch,
          fold: fold,
        ),
      );
      _lastSyncAt = ref.read(clockProvider)();
      var landed = true;
      if (_serverCount < baseCount + batch.length) {
        final landing = _landing = Completer<void>();
        await landing.future.timeout(
          _landingWait,
          onTimeout: () => landed = false,
        );
      }
      if (!ref.mounted || _userId != userId) return _Outcome.stop;
      if (!landed) {
        _clearFailure();
        return _Outcome.stop;
      }
      await _remove(ids);
      return _Outcome.sent;
    } on FirebaseFunctionsException catch (e, stackTrace) {
      if (!ref.mounted || _userId != userId) return _Outcome.stop;
      if (!called || !_unknownOutcomeCodes.contains(e.code)) {
        await _forgetSent();
      }
      final details = switch (e.details) {
        final Map<Object?, Object?> map => map,
        _ => const <Object?, Object?>{},
      };
      if (e.code == 'resource-exhausted') {
        final at = _lastSyncAt = ref.read(clockProvider)();
        // One quick retry; a second refusal in a row shows the log as
        // waiting and retries at most once per retry interval.
        if (++_throttled < 2) {
          _waitOutSyncGap();
          return _Outcome.stop;
        }
        _retryAfter = at.add(_retryInterval);
      }
      if (details case {
        'reason': 'existing',
        'ids': final List<Object?> existing,
      }) {
        _lastSyncAt = ref.read(clockProvider)();
        await _remove({...existing.cast<String>()});
        return _Outcome.sent;
      }
      if (details['reason'] == 'stale-base') return _Outcome.staleBase;
      if (details['rejected'] case final List<Object?> rejected
          when rejected.isNotEmpty) {
        final reasons = {
          for (final r in rejected.whereType<Map<Object?, Object?>>())
            r['id']! as String: r['reason']! as String,
        };
        try {
          return await _settleRejected(userId, reasons);
        } on Object catch (e, stackTrace) {
          if (!ref.mounted || _userId != userId) return _Outcome.stop;
          return _fail(e, stackTrace);
        }
      }
      return _fail(e, stackTrace);
    } on Object catch (e, stackTrace) {
      if (!ref.mounted || _userId != userId) return _Outcome.stop;
      if (!called) await _forgetSent();
      return _fail(e, stackTrace);
    }
  }

  /// Whether the last sync was too recent for the server, in which
  /// case one drain is set for the end of the gap.
  bool _waitOutSyncGap() {
    final last = _lastSyncAt;
    if (last == null) return false;
    final now = ref.read(clockProvider)();
    var wait = last.add(_syncGap).difference(now);
    if (wait <= Duration.zero) return false;
    // A wait past the gap means the device clock moved back.
    if (wait > _syncGap) {
      _lastSyncAt = now;
      wait = _syncGap;
    }
    if (_gapTimer == null) {
      final retry = _gapRetry = Completer<void>();
      _gapTimer = Timer(wait + _syncGapMargin, () {
        _gapTimer = null;
        _gapRetry = null;
        retry.complete(drain());
      });
    }
    return true;
  }

  _Outcome _fail(Object error, StackTrace stackTrace) {
    _showWaiting();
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
    _backOff();
    return _Outcome.stop;
  }

  void _backOff() {
    _throttled = 0;
    final delay = _retryInterval * (1 << _failures.clamp(0, 10));
    _failures++;
    _retryAfter = ref
        .read(clockProvider)()
        .add(delay < _maxRetryDelay ? delay : _maxRetryDelay);
    if (ref.mounted) _set(state.copyWith(failed: true));
  }

  void _showWaiting() {
    if (ref.mounted && state.loggedOnline.isNotEmpty) {
      _set(state.copyWith(loggedOnline: const {}));
    }
  }

  void _clearFailure() {
    _failures = 0;
    _throttled = 0;
    _retryAfter = null;
    if (ref.mounted && state.failed) _set(state.copyWith(failed: false));
  }
}

enum _Outcome { sent, staleBase, ahead, stop }

/// The syncOfflineLogs request for [batch], scored as [fold] over the
/// server [user] with [baseCount] actions; the function refuses it if
/// [user] changed since.
Map<String, dynamic> buildSyncPayload({
  required int baseCount,
  required Map<String, dynamic> user,
  required List<OutboxEntry> batch,
  required ScoredFold fold,
}) {
  final updates = Map<String, dynamic>.from(fold.userUpdates)
    ..remove(AppConstants.fieldLastActionDate);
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
    'user': _encodeTimestamps(updates),
    'base': _encodeTimestamps({for (final key in updates.keys) key: user[key]}),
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
