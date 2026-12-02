import 'package:cloud_firestore/cloud_firestore.dart' show SetOptions;
import 'package:cloud_functions/cloud_functions.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/features/actions/data/datasources/action_log_remote_datasource.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/data/repositories/action_log_repository.dart';
import 'package:seed_app/features/actions/presentation/providers/actions_providers.dart';
import 'package:seed_app/features/actions/presentation/providers/outbox_providers.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/challenge/domain/models/challenge_templates.dart';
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

/// A syncOfflineLogs stand-in: it answers from [responses] in turn and,
/// on success, raises the server action count as the function would.
class _FakeSync {
  _FakeSync(this.firestore);

  final FakeFirebaseFirestore firestore;
  final payloads = <Map<String, dynamic>>[];
  final responses = <FirebaseFunctionsException?>[];
  Future<void> Function()? during;

  List<String> ids(int call) => [
    for (final log in payloads[call]['logs'] as List)
      (log as Map)['id'] as String,
  ];

  Future<void> call(Map<String, dynamic> payload) async {
    payloads.add(payload);
    await during?.call();
    final response = responses.isEmpty ? null : responses.removeAt(0);
    if (response != null) throw response;
    final logs = payload['logs'] as List;
    await firestore.collection(AppConstants.collectionUsers).doc(_uid).set({
      AppConstants.fieldTotalActionsCount:
          (payload['baseCount'] as int) + logs.length,
    }, SetOptions(merge: true));
  }
}

void main() {
  late FakeFirebaseFirestore firestore;
  late MemoryOutboxStore store;
  late _FakeSync sync;
  late bool offline;
  late DateTime now;

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await firestore.collection(AppConstants.collectionUsers).doc(_uid).set({
      'email': 'e',
      AppConstants.fieldPoints: 100,
      AppConstants.fieldTotalActionsCount: 0,
    });
    store = MemoryOutboxStore();
    sync = _FakeSync(firestore);
    offline = false;
    now = DateTime.now();
  });

  Future<ProviderContainer> container() async {
    final c = ProviderContainer(
      overrides: [
        languageStoreOverride(),
        firestoreProvider.overrideWithValue(firestore),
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
    test('offline: queues, scores at once and projects the user', () async {
      offline = true;
      final c = await container();
      expect(await outbox(c).shouldQueue(), isTrue);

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

    test('online with an empty outbox: logs go live', () async {
      final c = await container();
      expect(await outbox(c).shouldQueue(), isFalse);
    });

    test('online with waiting entries: new logs still queue', () async {
      store.contents = OutboxContents(pending: [_entry('a')]);
      offline = true;
      final c = await container();
      offline = false;
      expect(await outbox(c).shouldQueue(), isTrue);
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

    test('moves entries older than 30 days to rejected', () async {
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
      await outbox(c).drain();

      expect(sync.ids(0), ['new']);
      final state = c.read(actionOutboxProvider);
      expect(state.contents.rejected.single.logId, 'old');
      expect(state.contents.rejected.single.reason, 'expired');
      expect(state.unseenRejected, 1);
      await outbox(c).acknowledgeRejected();
      expect(c.read(actionOutboxProvider).unseenRejected, 0);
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

    test('another error keeps the entries, lets new logs go live and '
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
      expect(await outbox(c).shouldQueue(), isFalse);

      await outbox(c).drain();
      expect(sync.payloads, hasLength(1));

      now = now.add(const Duration(seconds: 31));
      await outbox(c).drain();
      expect(sync.payloads, hasLength(2));
      expect(pendingIds(c), isEmpty);
      expect(c.read(actionOutboxProvider).failed, isFalse);
    });

    test('a rate limit is no failure and the next drain tries again', () async {
      offline = true;
      store.contents = OutboxContents(pending: [_entry('a')]);
      final c = await container();
      offline = false;
      sync.responses.add(_error('resource-exhausted', {}));
      await outbox(c).drain();

      expect(c.read(actionOutboxProvider).failed, isFalse);
      expect(await outbox(c).shouldQueue(), isTrue);
      await outbox(c).drain();
      expect(pendingIds(c), isEmpty);
    });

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
      final fold = repo.scorer.fold(
        userId: _uid,
        user: const {},
        summaries: const {},
        inputs: [for (final e in batch) e.toInput()],
      );

      final payload = buildSyncPayload(baseCount: 4, batch: batch, fold: fold);

      expect(payload['baseCount'], 4);
      final log = (payload['logs'] as List).single as Map<String, dynamic>;
      expect(log['id'], 'a');
      expect(log['day'], isA<String>());
      expect(log['loggedAt'], {'__ts': batch.single.loggedAtMs});
      expect(payload['customActions'], [custom.toJson()]);
      final user = payload['user'] as Map<String, dynamic>;
      expect(user, isNot(contains(AppConstants.fieldLastActionDate)));
      expect(user[AppConstants.fieldTotalActionsCount], isNotNull);
    });
  });
}
