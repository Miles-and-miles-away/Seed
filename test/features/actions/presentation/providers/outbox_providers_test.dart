import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart'
    show DocumentReference, SetOptions, Timestamp;
import 'package:cloud_functions/cloud_functions.dart';
import 'package:fake_async/fake_async.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/utils/date_helpers.dart';
import 'package:seed_app/core/utils/helpers.dart';
import 'package:seed_app/features/actions/data/datasources/action_library_remote_datasource.dart';
import 'package:seed_app/features/actions/data/datasources/action_log_remote_datasource.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/data/repositories/action_log_repository.dart';
import 'package:seed_app/features/actions/domain/enums/action_category.dart';
import 'package:seed_app/features/actions/presentation/providers/actions_providers.dart';
import 'package:seed_app/features/actions/presentation/providers/outbox_providers.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/challenge/domain/models/challenge_templates.dart';
import 'package:seed_app/features/garden/data/garden_repository.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/shared/models/custom_action_model.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';

import '../../../../helpers/test_helpers.dart';

const _uid = 'u1';

const _walk = ActionModel(
  id: 'walk',
  nameEn: 'Walk',
  nameJa: '歩く',
  category: 'transport',
  points: 20,
  co2Grams: 500,
);

OutboxEntry _entry(String id, {DateTime? at, CustomAction? custom}) {
  final time = at ?? DateTime.now();
  return OutboxEntry(
    logId: id,
    action: _walk,
    languageCode: 'en',
    loggedAtMs: time.millisecondsSinceEpoch,
    utcOffsetMinutes: time.timeZoneOffset.inMinutes,
    customAction: custom,
  );
}

FirebaseFunctionsException _error(String code, Map<String, Object?> details) =>
    FirebaseFunctionsException(message: code, code: code, details: details);

FirebaseFunctionsException _rejected(Map<String, String> reasons) =>
    _error('invalid-argument', {
      'rejected': [
        for (final MapEntry(:key, :value) in reasons.entries)
          {'id': key, 'reason': value},
      ],
    });

/// A syncOfflineLogs stand-in: it answers from [responses] in turn and,
/// on success, raises the server action count as the function would.
class _FakeSync {
  _FakeSync(this.firestore);

  final FakeFirebaseFirestore firestore;
  final payloads = <Map<String, dynamic>>[];
  final responses = <FirebaseFunctionsException?>[];
  Future<void> Function()? during;
  bool raiseCount = true;

  List<String> ids(int call) => [
    for (final log in payloads[call]['logs'] as List)
      (log as Map)['id'] as String,
  ];

  Future<void> call(Map<String, dynamic> payload) async {
    payloads.add(payload);
    await during?.call();
    final response = responses.isEmpty ? null : responses.removeAt(0);
    if (response != null) throw response;
    if (!raiseCount) return;
    final logs = payload['logs'] as List;
    await firestore.collection(AppConstants.collectionUsers).doc(_uid).set({
      AppConstants.fieldTotalActionsCount:
          (payload['baseCount'] as int) + logs.length,
    }, SetOptions(merge: true));
  }
}

class _FakeLibrary extends ActionLibraryRemoteDataSource {
  _FakeLibrary({required super.firestore});

  List<ActionModel>? server;

  @override
  Future<List<ActionModel>> getServerActions() async =>
      server ?? (throw const SocketException('offline'));
}

class _BrokenGarden extends Fake implements GardenRepository {
  @override
  Future<bool> offerGoldenDrop(
    String uid,
    ActionCategory? category, {
    required String day,
  }) async => throw const FileSystemException('refused');
}

class _SlowGarden extends Fake implements GardenRepository {
  int offers = 0;

  @override
  Future<bool> offerGoldenDrop(
    String uid,
    ActionCategory? category, {
    required String day,
  }) {
    offers++;
    return Completer<bool>().future;
  }
}

/// A store whose next loads or every save can fail like a busy disk.
class _FlakyStore extends MemoryOutboxStore {
  _FlakyStore([super.contents]);

  int failedLoads = 0;
  bool failSaves = false;
  Completer<void>? gate;
  final gates = <Completer<void>>[];

  @override
  Future<OutboxContents> load() async {
    if (failedLoads > 0) {
      failedLoads--;
      throw const FileSystemException('busy');
    }
    return super.load();
  }

  @override
  Future<void> save(OutboxContents next) async {
    if (gates.isNotEmpty) {
      await gates.removeAt(0).future;
      throw const FileSystemException('full');
    }
    if (gate case final g?) {
      gate = null;
      await g.future;
      throw const FileSystemException('full');
    }
    if (failSaves) throw const FileSystemException('full');
    return super.save(next);
  }
}

void main() {
  late FakeFirebaseFirestore firestore;
  late MemoryOutboxStore store;
  late _FakeSync sync;
  late _FakeLibrary library;
  late bool offline;
  late DateTime now;
  var libraryReads = 0;

  setUp(() async {
    libraryReads = 0;
    firestore = FakeFirebaseFirestore();
    await firestore.collection(AppConstants.collectionUsers).doc(_uid).set({
      'email': 'e',
      AppConstants.fieldPoints: 100,
      AppConstants.fieldTotalActionsCount: 0,
    });
    store = MemoryOutboxStore();
    sync = _FakeSync(firestore);
    library = _FakeLibrary(firestore: firestore)..server = const [_walk];
    offline = false;
    now = DateTime.now();
  });

  Future<ProviderContainer> container({GardenRepository? garden}) async {
    final c = ProviderContainer(
      overrides: [
        actionLibraryProvider.overrideWith((_) async {
          libraryReads++;
          return const [_walk];
        }),
        actionLibraryDataSourceProvider.overrideWithValue(library),
        languageStoreOverride(),
        firestoreProvider.overrideWithValue(firestore),
        if (garden != null) gardenRepositoryProvider.overrideWithValue(garden),
        userIdProvider.overrideWithValue(_uid),
        userDocRecoveryProvider.overrideWith((_) async {}),
        currentUserDataProvider.overrideWith(
          (_) => firestore
              .collection(AppConstants.collectionUsers)
              .doc(_uid)
              .snapshots()
              .map((doc) => doc.data()),
        ),
        actionLogRepositoryProvider.overrideWith(
          (_) async => ActionLogRepository(
            dataSource: ActionLogRemoteDataSource(firestore: firestore),
            firestore: firestore,
            dailyChallengeTemplates: const [
              DailyChallengeTemplate(actionId: 'cycle', category: 'transport'),
            ],
            multiDayChallengeTemplates: const [],
            mascotSpecies: const [],
          ),
        ),
        outboxStoreProvider.overrideWithValue((_) => store),
        isOfflineProvider.overrideWithValue(() async => offline),
        syncOfflineLogsCallProvider.overrideWithValue(sync.call),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(c.dispose);
    c
      ..listen(actionOutboxProvider, (_, _) {})
      ..listen(currentUserProvider, (_, _) {});
    await c.read(currentUserProvider.future);
    await c.read(actionLogRepositoryProvider.future);
    return c;
  }

  ActionOutbox outbox(ProviderContainer c) =>
      c.read(actionOutboxProvider.notifier);

  List<String> pendingIds(ProviderContainer c) => [
    for (final e in c.read(actionOutboxProvider).pending) e.logId,
  ];

  group('enqueue', () {
    test('reports the level rise and the broken streak once', () async {
      offline = true;
      await firestore
          .collection(AppConstants.collectionUsers)
          .doc(_uid)
          .update({
            AppConstants.fieldPoints: calculatePointsForLevel(2) - _walk.points,
            AppConstants.fieldLastActionDay: '2020-01-01',
            AppConstants.fieldCurrentStreak: 4,
          });
      final c = await container();

      final first = await outbox(c).enqueue(_entry('a'), goalCountBefore: 0);
      final second = await outbox(c).enqueue(_entry('b'), goalCountBefore: 1);

      expect(first.newPoints, calculatePointsForLevel(2));
      expect(first.newLevel, 2);
      expect(first.brokenStreak, 4);
      expect(second.newLevel, isNull);
      expect(second.brokenStreak, isNull);
    });

    test('reports the level rise of the active mascot', () async {
      offline = true;
      await firestore.collection(AppConstants.collectionUsers).doc(_uid).update(
        {
          AppConstants.fieldActiveMascotId: 'm',
          AppConstants.fieldMascots: [
            {
              AppConstants.fieldId: 'm',
              AppConstants.fieldSpeciesId: 'seed',
              AppConstants.fieldMascotPoints:
                  calculatePointsForLevel(2) - _walk.points,
              AppConstants.fieldMascotLevel: 1,
            },
          ],
        },
      );
      final c = await container();

      final result = await outbox(c).enqueue(_entry('a'), goalCountBefore: 0);

      expect(result.newMascotLevel, 2);
    });

    test('offline: queues, scores at once and projects the user', () async {
      offline = true;
      final c = await container();

      final first = await outbox(c).enqueue(_entry('a'), goalCountBefore: 0);
      final second = await outbox(c).enqueue(_entry('b'), goalCountBefore: 1);
      await pumpEventQueue();

      expect(first.queuedOffline, isTrue);
      expect(first.newTotalActionsCount, 1);
      expect(second.newTotalActionsCount, 2);
      expect(second.newGoalCount, 2);
      expect(pendingIds(c), ['a', 'b']);
      expect([for (final e in store.contents.pending) e.logId], ['a', 'b']);
      expect(sync.payloads, isEmpty);
      final user = c.read(currentUserProvider).value!;
      expect(user.points, 100 + 2 * _walk.points);
      expect(user.totalActionsCount, 2);
      expect(user.currentStreak, 1);
    });

    test('a failed save leaves no entry behind', () async {
      final flaky = store = _FlakyStore();
      offline = true;
      final c = await container();
      flaky.failSaves = true;

      await expectLater(
        outbox(c).enqueue(_entry('a'), goalCountBefore: 0),
        throwsA(isA<FileSystemException>()),
      );
      await pumpEventQueue();

      expect(pendingIds(c), isEmpty);
      expect(c.read(currentUserProvider).value!.totalActionsCount, 0);
    });

    test('a failed save keeps an entry a drain already sent', () async {
      final flaky = store = _FlakyStore();
      final c = await container();
      final gate = flaky.gate = Completer<void>();

      final logged = outbox(c).enqueue(_entry('a'), goalCountBefore: 0);
      await pumpEventQueue();
      await outbox(c).drain();
      gate.complete();

      expect((await logged).queuedOffline, isTrue);
      expect(sync.ids(0), ['a']);
      expect(pendingIds(c), isEmpty);
    });

    test(
      'a log is not reported when its save and the marker save fail',
      () async {
        final flaky = store = _FlakyStore();
        final c = await container();
        final first = Completer<void>();
        final marker = Completer<void>();
        flaky.gates.addAll([first, marker]);

        final logged = outbox(c).enqueue(_entry('a'), goalCountBefore: 0);
        await pumpEventQueue();
        final drained = outbox(c).drain();
        await pumpEventQueue();
        expect(c.read(actionOutboxProvider).contents.sent, {'a'});
        flaky.failSaves = true;
        first.complete();
        await pumpEventQueue();
        marker.complete();

        await expectLater(logged, throwsA(isA<FileSystemException>()));
        await drained;
        expect(pendingIds(c), isEmpty);
        expect(sync.payloads, isEmpty);
      },
    );

    test('a failed save that saves again keeps the entry', () async {
      final flaky = store = _FlakyStore();
      offline = true;
      final c = await container();
      final gate = flaky.gate = Completer<void>();

      final logged = outbox(c).enqueue(_entry('a'), goalCountBefore: 0);
      await pumpEventQueue();
      gate.complete();

      expect((await logged).queuedOffline, isTrue);
      expect(pendingIds(c), ['a']);
      expect([for (final e in flaky.contents.pending) e.logId], ['a']);
    });

    test('a dropped entry never reaches a later save', () async {
      final flaky = store = _FlakyStore();
      offline = true;
      final c = await container();
      flaky.failSaves = true;
      await expectLater(
        outbox(c).enqueue(_entry('a'), goalCountBefore: 0),
        throwsA(isA<FileSystemException>()),
      );
      flaky.failSaves = false;
      await outbox(c).enqueue(_entry('b'), goalCountBefore: 0);

      expect([for (final e in flaky.contents.pending) e.logId], ['b']);
    });

    test('an unreadable file is never saved over and is read again', () async {
      final flaky = store = _FlakyStore(OutboxContents(pending: [_entry('a')]))
        ..failedLoads = 1;
      offline = true;
      final c = await container();

      await outbox(c).drain();

      expect(pendingIds(c), ['a']);
      expect(flaky.saved, isEmpty);
    });

    test('an outbox that never loads still lets online logs go live', () async {
      store = _FlakyStore()..failedLoads = 1000;
      final c = await container();

      await expectLater(
        outbox(c).enqueue(_entry('a'), goalCountBefore: 0),
        throwsStateError,
      );
    });
  });

  group('projection', () {
    test('an empty outbox gives the server user unchanged', () async {
      final c = await container();
      final user = c.read(currentUserProvider).value!;
      expect(user.points, 100);
      expect(user.totalActionsCount, 0);
    });

    test('the projected user equals the scorer fold', () async {
      offline = true;
      store.contents = OutboxContents(pending: [_entry('a'), _entry('b')]);
      final c = await container();
      await pumpEventQueue();

      final repo = c.read(actionLogRepositoryProvider).requireValue;
      final raw = c.read(currentUserDataProvider).requireValue!;
      final fold = repo.scorer.fold(
        userId: _uid,
        user: raw,
        summaries: const {},
        inputs: [for (final e in store.contents.pending) e.toInput()],
      );
      final user = c.read(currentUserProvider).value!;
      expect(user.points, fold.user[AppConstants.fieldPoints]);
      expect(user.totalActionsCount, 2);
      expect(c.read(waitingLogsProvider).map((l) => l.id), ['b', 'a']);
    });
  });

  group('drain', () {
    test('sends every entry in order in one call and empties', () async {
      final c = await container();
      offline = true;
      await outbox(c).enqueue(_entry('a'), goalCountBefore: 0);
      await outbox(c).enqueue(_entry('b'), goalCountBefore: 1);
      await outbox(c).drain();
      offline = false;

      final watch = Stopwatch()..start();
      await outbox(c).drain();

      expect(sync.payloads, hasLength(1));
      expect(sync.ids(0), ['a', 'b']);
      expect(sync.payloads.single['baseCount'], 0);
      expect(pendingIds(c), isEmpty);
      expect(store.contents.pending, isEmpty);
      // The server echo hands the batch over before the landing timeout.
      expect(watch.elapsed, lessThan(const Duration(seconds: 4)));
      final user = c.read(currentUserProvider).value!;
      expect(user.totalActionsCount, 2);
    });

    test('does nothing offline', () async {
      offline = true;
      store.contents = OutboxContents(pending: [_entry('a')]);
      final c = await container();
      await outbox(c).drain();
      expect(sync.payloads, isEmpty);
      expect(pendingIds(c), ['a']);
    });

    test('only the server calls a log expired', () async {
      offline = true;
      final old = DateTime.now().subtract(
        const Duration(days: AppConstants.maxOfflineLogAgeDays + 1),
      );
      store.contents = OutboxContents(
        pending: [
          _entry('old', at: old),
          _entry('new'),
        ],
      );
      final c = await container();
      offline = false;
      sync.responses.add(_rejected({'old': 'expired'}));
      await outbox(c).drain();

      expect(sync.ids(0), ['old', 'new']);
      expect(sync.ids(1), ['new']);
      final state = c.read(actionOutboxProvider);
      expect(state.contents.rejected.single.logId, 'old');
      expect(state.contents.rejected.single.reason, 'expired');
      await outbox(c).acknowledgeRejected({'old'});
      expect(c.read(actionOutboxProvider).contents.rejected, isEmpty);
      expect(store.contents.rejected, isEmpty);
    });

    test('existing ids are dropped and the rest are sent again', () async {
      offline = true;
      store.contents = OutboxContents(pending: [_entry('a'), _entry('b')]);
      final c = await container();
      offline = false;
      sync.responses.add(
        _error('already-exists', {
          'reason': 'existing',
          'ids': ['a'],
        }),
      );
      await outbox(c).drain();
      expect(pendingIds(c), ['b']);

      // The rest waits out the sync gap of the call that wrote 'a'.
      now = now.add(const Duration(seconds: 11));
      await outbox(c).drain();
      expect(sync.payloads, hasLength(2));
      expect(sync.ids(1), ['b']);
      expect(pendingIds(c), isEmpty);
    });

    test('rejected entries move to the rejected list', () async {
      offline = true;
      store.contents = OutboxContents(pending: [_entry('a'), _entry('b')]);
      final c = await container();
      offline = false;
      sync.responses.add(
        _error('invalid-argument', {
          'rejected': [
            {'id': 'a', 'reason': 'unknown-action'},
          ],
        }),
      );
      await outbox(c).drain();

      expect(sync.ids(1), ['b']);
      final rejected = c.read(actionOutboxProvider).contents.rejected;
      expect(rejected.single.logId, 'a');
      expect(rejected.single.reason, 'unknown-action');
    });

    test('a stale base retries at most three times, then waits', () async {
      offline = true;
      store.contents = OutboxContents(pending: [_entry('a')]);
      final c = await container();
      offline = false;
      final stale = _error('aborted', {'reason': 'stale-base'});
      sync.responses.addAll([stale, stale, stale, stale]);
      await outbox(c).drain();

      expect(sync.payloads, hasLength(4));
      expect(pendingIds(c), ['a']);
      expect(c.read(actionOutboxProvider).syncing, isFalse);
    });

    test('another error keeps the entries, still queues new logs and '
        'waits before the next try', () async {
      offline = true;
      store.contents = OutboxContents(pending: [_entry('a')]);
      final c = await container();
      offline = false;
      sync.responses.add(_error('internal', {}));
      await outbox(c).drain();

      expect(sync.payloads, hasLength(1));
      expect(pendingIds(c), ['a']);
      expect(c.read(actionOutboxProvider).failed, isTrue);

      await outbox(c).drain();
      expect(sync.payloads, hasLength(1));

      now = now.add(const Duration(seconds: 31));
      await outbox(c).drain();
      expect(sync.payloads, hasLength(2));
      expect(pendingIds(c), isEmpty);
      expect(c.read(actionOutboxProvider).failed, isFalse);
    });

    test('a failure clears once no entry waits', () async {
      offline = true;
      store.contents = OutboxContents(pending: [_entry('a')]);
      final c = await container();
      offline = false;
      sync.responses.add(_error('permission-denied', {}));
      await outbox(c).drain();
      expect(c.read(actionOutboxProvider).failed, isTrue);

      await outbox(c).drain(retryNow: true);

      expect(pendingIds(c), isEmpty);
      expect(sync.payloads, hasLength(2));
      expect(c.read(actionOutboxProvider).failed, isFalse);
    });

    test('a new log after a failure queues and retries at once', () async {
      offline = true;
      store.contents = OutboxContents(pending: [_entry('a')]);
      final c = await container();
      offline = false;
      sync.responses.add(_error('failed-precondition', {}));
      await outbox(c).drain();
      expect(c.read(actionOutboxProvider).failed, isTrue);

      await outbox(c).enqueue(_entry('b'), goalCountBefore: 1);
      await outbox(c).drain();

      expect(sync.ids(1), ['a', 'b']);
      expect(pendingIds(c), isEmpty);
      expect(c.read(actionOutboxProvider).failed, isFalse);
    });

    test('a refusal that names no log keeps every entry', () async {
      offline = true;
      store.contents = OutboxContents(
        pending: [_entry('a'), _entry('b'), _entry('c')],
      );
      final c = await container();
      offline = false;
      sync.responses.add(_error('invalid-argument', {}));
      await outbox(c).drain();

      expect(sync.payloads, hasLength(1));
      expect(pendingIds(c), ['a', 'b', 'c']);
      expect(c.read(actionOutboxProvider).contents.rejected, isEmpty);
      expect(c.read(actionOutboxProvider).failed, isTrue);
    });

    test('a batch whose answer was lost is not counted twice', () async {
      offline = true;
      store.contents = OutboxContents(pending: [_entry('a')]);
      final c = await container();
      offline = false;
      final user = firestore.collection(AppConstants.collectionUsers).doc(_uid);
      sync
        ..during = () async {
          await user.set({
            AppConstants.fieldTotalActionsCount: 1,
          }, SetOptions(merge: true));
          await user.collection(AppConstants.collectionActionLog).doc('a').set({
            'actionId': 'walk',
          });
        }
        ..responses.add(_error('deadline-exceeded', {}));
      await outbox(c).drain();
      await pumpEventQueue();

      expect(pendingIds(c), ['a']);
      expect(store.contents.sent, {'a'});
      expect(c.read(currentUserProvider).value!.totalActionsCount, 1);
      expect(c.read(waitingLogsProvider), isEmpty);

      sync.during = null;
      await outbox(c).drain();
      expect(sync.payloads, hasLength(1));
      expect(pendingIds(c), isEmpty);
      expect(store.contents.sent, isEmpty);
      expect(c.read(currentUserProvider).value!.totalActionsCount, 1);
    });

    test('a rate limit is no failure and the next drain tries again', () async {
      offline = true;
      store.contents = OutboxContents(pending: [_entry('a')]);
      final c = await container();
      offline = false;
      sync.responses.add(_error('resource-exhausted', {}));
      await outbox(c).drain();

      expect(c.read(actionOutboxProvider).failed, isFalse);
      expect(pendingIds(c), ['a']);
      now = now.add(const Duration(seconds: 11));
      await outbox(c).drain();
      expect(pendingIds(c), isEmpty);
    });

    test('a log made online stays out of sight while it waits', () async {
      final c = await container();
      sync.during = () async {
        sync.during = null;
        expect(c.read(actionOutboxProvider).showsWaiting, isFalse);
      };

      final logged = await outbox(
        c,
      ).enqueue(_entry('a'), goalCountBefore: 0, offline: false);
      await pumpEventQueue();

      expect(logged.queuedOffline, isFalse);
      expect(sync.payloads, hasLength(1));
    });

    test('a mismatch reads the action library again', () async {
      offline = true;
      store.contents = OutboxContents(pending: [_entry('a')]);
      final c = await container();
      await c.read(actionLibraryProvider.future);
      offline = false;
      sync.responses.add(
        _error('invalid-argument', {
          'rejected': [
            {'id': 'a', 'reason': 'mismatch'},
          ],
        }),
      );
      await outbox(c).drain();
      await c.read(actionLibraryProvider.future);

      expect(libraryReads, 2);
      final rejected = c.read(actionOutboxProvider).contents.rejected;
      expect(rejected.single.reason, 'mismatch');
      expect(sync.payloads, hasLength(1));
    });

    test('a mismatch is sent once more with the server values', () async {
      offline = true;
      store.contents = OutboxContents(pending: [_entry('a'), _entry('b')]);
      final c = await container();
      offline = false;
      library.server = [_walk.copyWith(points: 25, co2Grams: 600)];
      sync.responses.add(_rejected({'a': 'mismatch', 'b': 'mismatch'}));
      await outbox(c).drain();

      final logs = (sync.payloads[1]['logs'] as List)
          .cast<Map<String, dynamic>>();
      expect([for (final l in logs) l['points']], [25, 25]);
      expect([for (final l in logs) l['co2Grams']], [600, 600]);
      expect(pendingIds(c), isEmpty);
      expect(c.read(actionOutboxProvider).contents.rejected, isEmpty);
    });

    test('a second mismatch with the same values is rejected', () async {
      offline = true;
      store.contents = OutboxContents(pending: [_entry('a')]);
      final c = await container();
      offline = false;
      library.server = [_walk.copyWith(points: 25)];
      sync.responses
        ..add(_rejected({'a': 'mismatch'}))
        ..add(_rejected({'a': 'mismatch'}));
      await outbox(c).drain();

      expect(sync.payloads, hasLength(2));
      expect(pendingIds(c), isEmpty);
      expect(store.contents.rejected.single.logId, 'a');
    });

    test('a mismatch stays pending while the library is unreachable', () async {
      offline = true;
      store.contents = OutboxContents(pending: [_entry('a')]);
      final c = await container();
      offline = false;
      library.server = null;
      sync.responses.add(_rejected({'a': 'mismatch'}));
      await outbox(c).drain();

      expect(pendingIds(c), ['a']);
      expect(c.read(actionOutboxProvider).contents.rejected, isEmpty);
    });

    test('a time ahead of a corrected clock moves back to it', () async {
      offline = true;
      store.contents = OutboxContents(
        pending: [_entry('a', at: now.add(const Duration(days: 3)))],
      );
      final c = await container();
      offline = false;
      sync.responses.add(_rejected({'a': 'future'}));
      await outbox(c).drain();

      final log = (sync.payloads[1]['logs'] as List).single as Map;
      expect(log['day'], formatDateKey(now));
      expect(pendingIds(c), isEmpty);
    });

    test('a time ahead of the server waits and lets others sync', () async {
      offline = true;
      store.contents = OutboxContents(
        pending: [
          _entry('a', at: now.subtract(const Duration(minutes: 1))),
          _entry('b'),
        ],
      );
      final c = await container();
      offline = false;
      sync.responses.add(_rejected({'a': 'future'}));
      final lines = <String>[];
      final print = debugPrint;
      debugPrint = (message, {wrapWidth}) => lines.add(message ?? '');
      addTearDown(() => debugPrint = print);
      await outbox(c).drain();

      expect(lines, contains(contains('ahead of the server clock')));
      expect(lines.where((l) => l.startsWith('[ERROR]')), isEmpty);
      expect(sync.ids(1), ['b']);
      expect(pendingIds(c), ['a']);
      expect(c.read(actionOutboxProvider).failed, isTrue);
      expect(c.read(actionOutboxProvider).contents.rejected, isEmpty);

      now = now.add(const Duration(minutes: 1));
      await outbox(c).drain(retryNow: true);
      expect(pendingIds(c), isEmpty);
    });

    test('a stale base that stays shows an online log as waiting', () async {
      final c = await container();
      final stale = _error('aborted', {'reason': 'stale-base'});
      sync.responses.addAll([stale, stale, stale, stale]);
      await outbox(c).enqueue(_entry('a'), goalCountBefore: 0, offline: false);
      await outbox(c).drain();

      expect(pendingIds(c), ['a']);
      expect(c.read(actionOutboxProvider).showsWaiting, isTrue);
    });

    test('a device clock moved back holds the next sync for one gap only', () {
      fakeAsync((async) {
        final start = DateTime.now();
        now = start;
        late final ProviderContainer c;
        unawaited(container().then((value) => c = value));
        async.flushMicrotasks();
        unawaited(
          outbox(c).enqueue(_entry('a'), goalCountBefore: 0, offline: false),
        );
        async.elapse(const Duration(seconds: 2));
        expect(sync.payloads, hasLength(1));

        now = start.subtract(const Duration(days: 1));
        unawaited(
          outbox(c).enqueue(_entry('b'), goalCountBefore: 1, offline: false),
        );
        async.elapse(const Duration(seconds: 2));
        expect(sync.payloads, hasLength(1));

        now = now.add(const Duration(seconds: 12));
        async.elapse(const Duration(seconds: 12));

        expect(sync.payloads, hasLength(2));
        expect(pendingIds(c), isEmpty);
        c.dispose();
      });
    });

    test('a failure after a throttle lets a new log retry at once', () async {
      final c = await container();
      sync.responses
        ..add(_error('resource-exhausted', {}))
        ..add(_error('resource-exhausted', {}))
        ..add(_error('internal', {}));
      await outbox(c).enqueue(_entry('a'), goalCountBefore: 0, offline: false);
      await pumpEventQueue();
      now = now.add(const Duration(seconds: 11));
      await outbox(c).drain();
      now = now.add(const Duration(seconds: 31));
      await outbox(c).drain();
      expect(sync.payloads, hasLength(3));
      expect(c.read(actionOutboxProvider).failed, isTrue);

      now = now.add(const Duration(seconds: 11));
      await outbox(c).enqueue(_entry('b'), goalCountBefore: 1);
      await pumpEventQueue();
      expect(sync.payloads, hasLength(4));
      expect(pendingIds(c), isEmpty);
    });

    test('a new log does not break a server throttle', () async {
      final c = await container();
      sync.responses
        ..add(_error('resource-exhausted', {}))
        ..add(_error('resource-exhausted', {}));
      await outbox(c).enqueue(_entry('a'), goalCountBefore: 0, offline: false);
      await pumpEventQueue();
      now = now.add(const Duration(seconds: 11));
      await outbox(c).drain();
      expect(sync.payloads, hasLength(2));

      now = now.add(const Duration(seconds: 11));
      await outbox(c).enqueue(_entry('b'), goalCountBefore: 1, offline: false);
      await pumpEventQueue();
      expect(sync.payloads, hasLength(2));
      expect(c.read(actionOutboxProvider).showsWaiting, isTrue);

      now = now.add(const Duration(seconds: 31));
      await outbox(c).drain();
      expect(sync.payloads, hasLength(3));
      expect(pendingIds(c), isEmpty);
    });

    test('two quick logs: the second waits out the sync gap', () {
      fakeAsync((async) {
        final start = DateTime.now();
        now = start;
        late final ProviderContainer c;
        unawaited(container().then((value) => c = value));
        async.flushMicrotasks();
        // The clock follows the fake timers.
        Future<void> log(String id, int before) async {
          now = start.add(async.elapsed);
          await outbox(
            c,
          ).enqueue(_entry(id), goalCountBefore: before, offline: false);
        }

        unawaited(log('a', 0));
        async.elapse(const Duration(seconds: 1));
        unawaited(log('b', 1));
        async.elapse(const Duration(seconds: 1));

        expect(sync.payloads, hasLength(1));
        expect(pendingIds(c), ['b']);
        expect(c.read(actionOutboxProvider).showsWaiting, isFalse);

        now = start.add(const Duration(seconds: 12));
        async.elapse(const Duration(seconds: 10));

        expect(
          [sync.ids(0), sync.ids(1)],
          [
            ['a'],
            ['b'],
          ],
        );
        expect(sync.payloads, hasLength(2));
        expect(pendingIds(c), isEmpty);
        expect(c.read(currentUserProvider).value!.totalActionsCount, 2);
        c.dispose();
      });
    });

    test('a late user snapshot keeps the log projected until it counts', () {
      fakeAsync((async) {
        late final ProviderContainer c;
        unawaited(container().then((value) => c = value));
        async.flushMicrotasks();
        sync.raiseCount = false;
        unawaited(
          outbox(c).enqueue(_entry('a'), goalCountBefore: 0, offline: false),
        );
        async.elapse(const Duration(seconds: 6));

        expect(pendingIds(c), ['a']);
        expect(c.read(currentUserProvider).value!.totalActionsCount, 1);

        final user = firestore
            .collection(AppConstants.collectionUsers)
            .doc(_uid);
        unawaited(
          user.collection(AppConstants.collectionActionLog).doc('a').set({}),
        );
        unawaited(user.update({AppConstants.fieldTotalActionsCount: 1}));
        async.elapse(Duration.zero);

        expect(pendingIds(c), isEmpty);
        expect(sync.payloads, hasLength(1));
        expect(c.read(currentUserProvider).value!.totalActionsCount, 1);
        c.dispose();
      });
    });

    test('a stalled user snapshot settles on the log docs alone', () {
      fakeAsync((async) {
        final start = DateTime.now();
        late final ProviderContainer c;
        unawaited(container().then((value) => c = value));
        async.flushMicrotasks();
        void elapse(int seconds) {
          for (var s = 0; s < seconds; s++) {
            now = start.add(async.elapsed + const Duration(seconds: 1));
            async.elapse(const Duration(seconds: 1));
          }
        }

        now = start;
        sync.raiseCount = false;
        unawaited(
          outbox(c).enqueue(_entry('a'), goalCountBefore: 0, offline: false),
        );
        unawaited(
          firestore
              .collection(AppConstants.collectionUsers)
              .doc(_uid)
              .collection(AppConstants.collectionActionLog)
              .doc('a')
              .set({}),
        );
        elapse(31);
        expect(pendingIds(c), ['a']);
        expect(c.read(currentUserProvider).value!.totalActionsCount, 1);

        elapse(30);
        expect(pendingIds(c), isEmpty);
        expect(sync.payloads, hasLength(1));
        c.dispose();
      });
    });

    test('a throttled outbox retries no faster than every 30 s', () {
      fakeAsync((async) {
        final start = DateTime.now();
        now = start;
        late final ProviderContainer c;
        unawaited(container().then((value) => c = value));
        async.flushMicrotasks();
        for (var i = 0; i < 100; i++) {
          sync.responses.add(_error('resource-exhausted', {}));
        }
        unawaited(
          outbox(c).enqueue(_entry('a'), goalCountBefore: 0, offline: false),
        );
        for (var s = 1; s <= 120; s++) {
          now = start.add(Duration(seconds: s));
          async.elapse(const Duration(seconds: 1));
        }
        expect(pendingIds(c), ['a']);
        expect(c.read(actionOutboxProvider).showsWaiting, isTrue);
        expect(sync.payloads.length, lessThanOrEqualTo(5));
        c.dispose();
      });
    });

    test('flush waits out the sync gap', () {
      fakeAsync((async) {
        final start = DateTime.now();
        now = start;
        late final ProviderContainer c;
        unawaited(container().then((value) => c = value));
        async.flushMicrotasks();
        unawaited(outbox(c).enqueue(_entry('a'), goalCountBefore: 0));
        async.elapse(const Duration(seconds: 1));
        unawaited(outbox(c).enqueue(_entry('b'), goalCountBefore: 1));
        async.elapse(const Duration(seconds: 1));
        expect(pendingIds(c), ['b']);

        var flushed = false;
        unawaited(outbox(c).flush().then((_) => flushed = true));
        now = start.add(const Duration(seconds: 12));
        async.elapse(const Duration(seconds: 10));

        expect(flushed, isTrue);
        expect(pendingIds(c), isEmpty);
        c.dispose();
      });
    });

    test('an online log shows after a second throttle in a row', () async {
      final c = await container();
      sync.responses
        ..add(_error('resource-exhausted', {}))
        ..add(_error('resource-exhausted', {}));
      await outbox(c).enqueue(_entry('a'), goalCountBefore: 0, offline: false);
      await pumpEventQueue();

      expect(sync.payloads, hasLength(1));
      expect(c.read(actionOutboxProvider).showsWaiting, isFalse);
      await outbox(c).drain();
      expect(sync.payloads, hasLength(1));

      now = now.add(const Duration(seconds: 11));
      await outbox(c).drain();
      expect(sync.payloads, hasLength(2));
      expect(pendingIds(c), ['a']);
      expect(c.read(actionOutboxProvider).failed, isFalse);
      expect(c.read(actionOutboxProvider).showsWaiting, isTrue);
    });

    test('an online log behind a failed sync says it waits', () async {
      final c = await container();
      sync.responses.add(_error('internal', {}));
      await outbox(c).enqueue(_entry('a'), goalCountBefore: 0, offline: false);
      await pumpEventQueue();
      expect(c.read(actionOutboxProvider).failed, isTrue);

      sync.responses.add(_error('internal', {}));
      final logged = await outbox(
        c,
      ).enqueue(_entry('b'), goalCountBefore: 1, offline: false);
      await pumpEventQueue();

      expect(logged.queuedOffline, isTrue);
      expect(sync.ids(1), ['a', 'b']);
      expect(pendingIds(c), ['a', 'b']);
      expect(c.read(currentUserProvider).value!.totalActionsCount, 2);
    });

    test('a log made online shows once the device is offline', () async {
      final c = await container();
      offline = true;
      await outbox(c).enqueue(_entry('a'), goalCountBefore: 0, offline: false);
      await pumpEventQueue();

      expect(pendingIds(c), ['a']);
      expect(c.read(actionOutboxProvider).showsWaiting, isTrue);
    });

    for (final code in ['unavailable', 'internal']) {
      test('a log made online shows after a $code error', () async {
        final c = await container();
        sync.responses.add(_error(code, {}));
        await outbox(
          c,
        ).enqueue(_entry('a'), goalCountBefore: 0, offline: false);
        await pumpEventQueue();

        expect(pendingIds(c), ['a']);
        expect(c.read(actionOutboxProvider).showsWaiting, isTrue);
      });
    }

    test('an entry added during a call goes in the next call', () async {
      offline = true;
      store.contents = OutboxContents(pending: [_entry('a')]);
      final c = await container();
      offline = false;
      sync.during = () async {
        sync.during = null;
        await outbox(c).enqueue(_entry('b'), goalCountBefore: 1);
      };
      await outbox(c).drain();
      expect(sync.payloads, hasLength(1));
      now = now.add(const Duration(seconds: 11));
      await outbox(c).drain();

      expect(sync.ids(0), ['a']);
      expect(sync.ids(1), ['b']);
      expect(pendingIds(c), isEmpty);
      expect(c.read(currentUserProvider).value!.totalActionsCount, 2);
    });
  });

  group('buildSyncPayload', () {
    test('carries the logs, the template and encoded times', () async {
      final c = await container();
      const custom = CustomAction(
        id: 'banked',
        name: 'Banked',
        co2Grams: 300,
        points: 6,
        category: 'transport',
        relatedSdgs: ['13'],
      );
      final batch = [_entry('a', custom: custom)];
      final repo = c.read(actionLogRepositoryProvider).requireValue;
      final created = Timestamp.fromMillisecondsSinceEpoch(1000);
      final user = {
        AppConstants.fieldPoints: 7,
        AppConstants.fieldTotalActionsCount: 4,
        AppConstants.fieldActiveMascotId: 'm1',
        AppConstants.fieldMascots: [
          {AppConstants.fieldId: 'm1', 'speciesId': 's', 'createdAt': created},
        ],
      };
      final fold = repo.scorer.fold(
        userId: _uid,
        user: user,
        summaries: const {},
        inputs: [for (final e in batch) e.toInput()],
      );

      final payload = buildSyncPayload(
        baseCount: 4,
        user: user,
        batch: batch,
        fold: fold,
      );

      expect(payload['baseCount'], 4);
      final log = (payload['logs'] as List).single as Map<String, dynamic>;
      expect(log['id'], 'a');
      expect(log['day'], isA<String>());
      expect(log['loggedAt'], {'__ts': batch.single.loggedAtMs});
      expect(payload['customActions'], [custom.toJson()]);
      final sent = payload['user'] as Map<String, dynamic>;
      expect(sent, isNot(contains(AppConstants.fieldLastActionDate)));
      expect(sent[AppConstants.fieldTotalActionsCount], 5);
      final base = payload['base'] as Map<String, dynamic>;
      expect(base.keys, unorderedEquals(sent.keys));
      expect(base[AppConstants.fieldPoints], 7);
      expect(base[AppConstants.fieldTotalActionsCount], 4);
      expect(base[AppConstants.fieldMascots], [
        {
          AppConstants.fieldId: 'm1',
          'speciesId': 's',
          'createdAt': {'__ts': 1000},
        },
      ]);
    });
  });

  group('the garden', () {
    const recycle = ActionModel(
      id: 'recycle',
      nameEn: 'Recycle',
      nameJa: 'リサイクル',
      category: 'recycling',
      points: 20,
    );
    const calculated = CustomAction(
      id: 'tpl-1',
      name: 'Train over plane',
      co2Grams: 500,
      points: 12,
      category: 'transport',
      relatedSdgs: [],
    );

    DocumentReference<Map<String, dynamic>> garden() => firestore
        .collection(AppConstants.collectionUsers)
        .doc(_uid)
        .collection('garden')
        .doc('state');
    Future<void> plant() => garden().set({
      'beds': {
        for (final (bed, kind) in [
          ('meadow_0_0', 'sunflower'),
          ('meadow_1_1', 'pinwheel'),
          (
            'meadow_2_2',
            PlantKind.values
                .firstWhere((it) => it.category == ActionCategory.transport)
                .name,
          ),
        ])
          bed: {'kind': kind, 'waterings': 1, 'lastWatered': '2026-01-01'},
      },
    });
    Future<Map<Object?, Object?>?> drop() async =>
        (await garden().get()).data()!['goldenDrop'] as Map<Object?, Object?>?;
    String today() => formatDateKey(now);

    Future<bool> log(
      ProviderContainer c,
      ActionModel action, [
      CustomAction? custom,
    ]) async {
      final logged = await c
          .read(actionLogProvider.notifier)
          .logAction(action, customAction: custom);
      expect(logged, isNotNull);
      await pumpEventQueue();
      return logged!.goldenDrop;
    }

    test('gets one golden drop a day, retries or not', () async {
      offline = true;
      await plant();
      final c = await container();
      expect(await log(c, recycle), isTrue);
      final first = {'day': today(), 'bed': 'meadow_1_1', 'kind': 'pinwheel'};
      expect(await drop(), first);
      expect(await log(c, calculated.toActionModel(), calculated), isFalse);
      expect(await drop(), first);

      final taken = {...first, 'bed': ''};
      await garden().update({'goldenDrop': taken});
      offline = false;
      sync.responses.add(_error('internal', {}));
      await outbox(c).drain();
      now = now.add(const Duration(seconds: 31));
      await outbox(c).drain();
      await pumpEventQueue();
      expect(sync.payloads, hasLength(2));
      expect(pendingIds(c), isEmpty);
      expect(await drop(), taken);
    });

    test('keeps a drop that waits on the next day', () async {
      offline = true;
      await plant();
      final c = await container();
      await log(c, recycle);
      final first = await drop();
      now = now.add(const Duration(days: 1));
      await log(c, calculated.toActionModel(), calculated);
      expect(await drop(), first);
    });

    test('gets a drop from a calculator', () async {
      offline = true;
      await plant();
      final c = await container();
      await log(c, calculated.toActionModel(), calculated);
      expect((await drop())!['bed'], 'meadow_2_2');
    });

    test('gets no drop from an action without a plant', () async {
      offline = true;
      await plant();
      final c = await container();
      expect(await log(c, _walk.copyWith(category: 'water')), isFalse);
      expect(await drop(), isNull);
    });

    test('gets no drop once the first action went by', () async {
      offline = true;
      await plant();
      final c = await container();
      await log(c, _walk.copyWith(category: 'water'));
      await log(c, recycle);
      expect(await drop(), isNull);
    });

    test('gets no drop from a log that failed', () async {
      final flaky = store = _FlakyStore();
      offline = true;
      await plant();
      final c = await container();
      flaky.failSaves = true;
      expect(await c.read(actionLogProvider.notifier).logAction(recycle), null);
      await pumpEventQueue();
      expect(await drop(), isNull);

      flaky.failSaves = false;
      await log(c, recycle);
      expect((await drop())!['bed'], 'meadow_1_1');
    });

    test('that never answers does not hold the log', () async {
      offline = true;
      final slow = _SlowGarden();
      final c = await container(garden: slow);
      await log(c, recycle).timeout(const Duration(seconds: 5));
      expect(slow.offers, 1);
      expect(pendingIds(c), hasLength(1));
    });

    test('that refuses the drop leaves the log alone', () async {
      offline = true;
      final c = await container(garden: _BrokenGarden());
      await log(c, recycle);
      expect(pendingIds(c), hasLength(1));
    });
  });
}
