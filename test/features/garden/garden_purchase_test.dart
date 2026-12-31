import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/garden/data/garden_repository.dart';
import 'package:seed_app/features/garden/domain/garden_account.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_purchase.dart';
import 'package:seed_app/shared/providers/analytics_providers.dart';

import 'garden_test_support.dart';

const _seed = SeedItem(PlantKind.sunflower);

class _Uid extends Notifier<String?> {
  @override
  String? build() => 'a';

  String signIn(String uid) => state = uid;
}

class _Repository extends GardenRepository {
  _Repository(super.firestore);

  final Completer<void> answer = Completer<void>();
  int sent = 0;

  @override
  Future<void> buySeed(String uid, GardenAccount account, PlantKind kind) {
    sent++;
    return answer.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final uid = NotifierProvider<_Uid, String?>(_Uid.new);
  late _Repository repository;
  late ProviderContainer container;
  late List<PurchaseOutcome> outcomes;
  late RecordingAnalytics analytics;

  setUp(() async {
    final firestore = GardenHarness().firestore;
    for (final id in ['a', 'b']) {
      await firestore.doc('users/$id').set({'points': 500});
      await firestore.doc('users/$id/garden/state').set({'welcomed': true});
    }
    repository = _Repository(firestore);
    outcomes = [];
    analytics = RecordingAnalytics();
    container =
        ProviderContainer(
            overrides: [
              firestoreProvider.overrideWithValue(firestore),
              userIdProvider.overrideWith((ref) => ref.watch(uid)),
              currentUserDataProvider.overrideWith(
                (ref) => firestore
                    .doc('users/${ref.watch(uid)}')
                    .snapshots()
                    .map((doc) => doc.data()),
              ),
              gardenRepositoryProvider.overrideWithValue(repository),
              offlineProbeProvider.overrideWithValue(() async => false),
              analyticsServiceProvider.overrideWithValue(analytics),
            ],
          )
          ..listen(gardenAccountProvider, (_, _) {})
          ..listen(gardenProvider, (_, _) {});
    addTearDown(container.dispose);
    await pumpEventQueue();
  });

  Future<void> buy() async {
    unawaited(
      container
          .read(gardenPurchaseProvider.notifier)
          .buy(_seed, price: seedPrice, onOutcome: outcomes.add),
    );
    await pumpEventQueue();
  }

  test('only a purchase that succeeds counts as an event', () async {
    await buy();
    expect(analytics.events, isEmpty);
    final firestore = container.read(firestoreProvider);
    await firestore.doc('users/a').update({'pointsSpent': seedPrice});
    await firestore.doc('users/a/garden/state').update({
      'seeds': {'sunflower': 1},
    });
    repository.answer.complete();
    await pumpEventQueue();
    expect(outcomes, [PurchaseOutcome.bought]);
    expect(analytics.events, ['bought seed sunflower for $seedPrice']);
  });

  test('a purchase that fails is no event', () async {
    await buy();
    repository.answer.completeError(Exception('refused'));
    await pumpEventQueue();
    expect(outcomes, [PurchaseOutcome.failed]);
    expect(analytics.events, isEmpty);
  });

  test('no purchase starts while another is under way', () async {
    await buy();
    await buy();
    expect(repository.sent, 1);
    expect(outcomes, isEmpty);
  });

  test('no purchase starts while the one before is late', () {
    fakeAsync((async) {
      void buyLate() {
        unawaited(buy());
        async.elapse(const Duration(seconds: 11));
      }

      buyLate();
      expect(outcomes, [PurchaseOutcome.late]);
      buyLate();
      expect(repository.sent, 1);
      expect(outcomes, [PurchaseOutcome.late]);
    });
  });

  test('another user is not held by the purchase before', () async {
    await buy();
    container.read(uid.notifier).signIn('b');
    await pumpEventQueue();
    expect(container.read(gardenPurchaseProvider), isNull);
    await buy();
    expect(repository.sent, 2);

    repository.answer.completeError(Exception('refused'));
    await pumpEventQueue();
    expect(outcomes, [PurchaseOutcome.failed]);
    expect(container.read(gardenPurchaseProvider)?.item, _seed);
  });

  test('a user who returns does not hear of the purchase before', () async {
    await buy();
    for (final id in ['b', 'a']) {
      container.read(uid.notifier).signIn(id);
      await pumpEventQueue();
      container.read(gardenPurchaseProvider);
    }
    repository.answer.completeError(Exception('refused'));
    await pumpEventQueue();
    expect(outcomes, isEmpty);
    expect(container.read(gardenPurchaseProvider), isNull);
  });
}
