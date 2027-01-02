import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/presentation/providers/outbox_providers.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/mascot/data/models/egg_model.dart';
import 'package:seed_app/features/mascot/data/models/evolution_stage_model.dart';
import 'package:seed_app/features/mascot/data/models/mascot_model.dart';
import 'package:seed_app/features/mascot/data/models/mascot_species_model.dart';
import 'package:seed_app/features/mascot/data/repositories/mascot_repository.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/shared/providers/analytics_providers.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';
import 'package:seed_app/shared/services/analytics_service.dart';

import '../../../../helpers/test_helpers.dart';

class _FailingRepository extends Fake implements MascotRepository {
  @override
  Future<void> updateLastSeenStage(
    String userId,
    String mascotId,
    int stage,
  ) async => throw StateError('write failed');
}

class _RecordingAnalytics extends Fake implements AnalyticsService {
  final events = <String>[];

  @override
  Future<void> logMascotEvolved({
    required String species,
    required int newStage,
    required int userLevel,
  }) async => events.add('evolved $species $newStage');

  @override
  Future<void> logMascotUnlocked({required String species}) async =>
      events.add('unlocked $species');
}

/// An outbox whose hatching log for mascot m1 never syncs.
class _StuckOutbox extends ActionOutbox {
  @override
  OutboxState build() => OutboxState(
    contents: OutboxContents(
      pending: [
        OutboxEntry(
          logId: 'm1',
          action: const ActionModel(
            id: 'walk',
            nameEn: 'Walk',
            nameJa: '歩く',
            category: 'transport',
            points: 20,
            co2Grams: 500,
          ),
          languageCode: 'en',
          loggedAtMs: 0,
          utcOffsetMinutes: 0,
        ),
      ],
    ),
  );

  @override
  Future<void> flush() async {}
}

/// An outbox whose hatching log for m1 lands during the flush.
class _GapOutbox extends _StuckOutbox {
  @override
  Future<void> flush() async => state = OutboxState();
}

Future<ProviderContainer> _container({
  AppUserModel? user,
  List<MascotModel>? mascots,
  MascotModel? active,
  List<MascotSpeciesModel>? species,
}) async {
  final c = await pumpedContainer([
    userOverride(user),
    if (mascots != null)
      allMascotsProvider.overrideWith((_) => Stream.value(mascots)),
    if (active != null)
      activeMascotProvider.overrideWith((_) => Stream.value(active)),
    if (species != null)
      mascotSpeciesDataProvider.overrideWith((_) async => species),
  ]);
  // The overridden streams must emit before derived providers read them.
  c
    ..listen(allMascotsProvider, (_, _) {})
    ..listen(activeMascotProvider, (_, _) {})
    ..listen(mascotSpeciesDataProvider, (_, _) {});
  await Future<void>.delayed(Duration.zero);
  return c;
}

void main() {
  group('egg providers', () {
    test('currentEgg and hasEgg are null/false when user has no egg', () async {
      final c = await _container(
        user: const AppUserModel(uid: 'u', email: 'e'),
      );

      expect(c.read(currentEggProvider), isNull);
      expect(c.read(hasEggProvider), isFalse);
    });

    test('currentEgg returns the user egg model', () async {
      final egg = EggModel(
        receivedAt: DateTime.utc(2026),
        hatchingStreakDays: 5,
      );
      final c = await _container(
        user: AppUserModel(uid: 'u', email: 'e', egg: egg),
      );

      expect(c.read(currentEggProvider), egg);
      expect(c.read(hasEggProvider), isTrue);
    });

    test(
      'eggHatchingProgress is 0 when no egg, normalizes otherwise',
      () async {
        // No egg
        final noEgg = await _container(
          user: const AppUserModel(uid: 'u', email: 'e'),
        );
        expect(noEgg.read(eggHatchingProgressProvider), 0);

        // Half-way
        final halfEgg = await _container(
          user: AppUserModel(
            uid: 'u',
            email: 'e',
            egg: EggModel(
              receivedAt: DateTime.utc(2026),
              hatchingStreakDays: AppConstants.eggHatchingStreakRequired ~/ 2,
            ),
          ),
        );
        expect(
          halfEgg.read(eggHatchingProgressProvider),
          closeTo(3 / 7, 0.001),
        );

        // Over-full: the egg hatches on the next log, so one day is left.
        final past = await _container(
          user: AppUserModel(
            uid: 'u',
            email: 'e',
            egg: EggModel(
              receivedAt: DateTime.utc(2026),
              hatchingStreakDays: AppConstants.eggHatchingStreakRequired + 5,
            ),
          ),
        );
        expect(past.read(eggHatchingProgressProvider), closeTo(6 / 7, 0.001));
        expect(past.read(eggDaysLeftProvider), 1);
        expect(halfEgg.read(eggDaysLeftProvider), 4);
        expect(noEgg.read(eggDaysLeftProvider), isNull);
      },
    );

    test('a missed day ends the count before the next log', () async {
      Future<ProviderContainer> onDay(int day) => pumpedContainer([
        userOverride(
          AppUserModel(
            uid: 'u',
            email: 'e',
            egg: EggModel(
              receivedAt: DateTime(2026, 3),
              hatchingStreakDays: 3,
              lastHatchingActivityDate: DateTime(2026, 3, 9, 23),
            ),
          ),
        ),
        clockProvider.overrideWithValue(() => DateTime(2026, 3, day, 1)),
      ]);

      for (final day in [9, 10]) {
        final c = await onDay(day);
        expect(c.read(eggStreakDaysProvider), 3, reason: 'day $day');
        expect(c.read(eggHatchingProgressProvider), closeTo(3 / 7, 0.001));
      }
      final missed = await onDay(11);
      expect(missed.read(eggStreakDaysProvider), 0);
      expect(missed.read(eggHatchingProgressProvider), 0);
    });

    test('reads the egg date at the offset it was written in', () async {
      final c = await pumpedContainer([
        userOverride(
          AppUserModel(
            uid: 'u',
            email: 'e',
            lastActionUtcOffsetMinutes: 840,
            egg: EggModel(
              receivedAt: DateTime(2026, 3),
              hatchingStreakDays: 3,
              lastHatchingActivityDate: DateTime.utc(2026, 3, 8, 10),
            ),
          ),
        ),
        clockProvider.overrideWithValue(() => DateTime(2026, 3, 10, 1)),
      ]);
      expect(c.read(eggStreakDaysProvider), 3);
    });

    test('shouldShowEggDiscovery reads the flag from user', () async {
      final c = await _container(
        user: const AppUserModel(
          uid: 'u',
          email: 'e',
          eggPendingDiscovery: true,
        ),
      );

      expect(c.read(shouldShowEggDiscoveryProvider), isTrue);
    });

    test('shouldShowEggDiscovery waits for the next calendar day', () async {
      for (final (day, shows) in [(9, false), (10, true)]) {
        final c = await pumpedContainer([
          userOverride(
            AppUserModel(
              uid: 'u',
              email: 'e',
              eggPendingDiscovery: true,
              eggPendingDiscoverySince: DateTime(2026, 3, 9, 23),
            ),
          ),
          clockProvider.overrideWithValue(() => DateTime(2026, 3, day, 23, 30)),
        ]);
        expect(c.read(shouldShowEggDiscoveryProvider), shows, reason: '$day');
      }
    });
  });

  group('hasMascotProvider', () {
    test('false when mascot list is empty', () async {
      final c = await _container(mascots: const []);

      expect(c.read(hasMascotProvider), isFalse);
    });

    test('true when list has mascots', () async {
      final c = await _container(
        mascots: const [MascotModel(id: 'm1', speciesId: 'seed')],
      );

      expect(c.read(hasMascotProvider), isTrue);
    });
  });

  group('active* derived providers', () {
    const stages = [
      EvolutionStageModel(
        level: 1,
        assetPath: 'a/1.png',
        nameEn: 'Seed',
        nameJa: 'シード',
        nameEs: 'Semilla',
      ),
      EvolutionStageModel(
        level: 10,
        assetPath: 'a/2.png',
        nameEn: 'Sprout',
        nameJa: '芽',
      ),
      EvolutionStageModel(
        level: 25,
        assetPath: 'a/3.png',
        nameEn: 'Tree',
        nameJa: '木',
      ),
    ];
    const species = [
      MascotSpeciesModel(
        id: 'seed',
        nameEn: 'Seed',
        nameJa: 'シード',
        descriptionEn: '',
        descriptionJa: '',
        evolutionStages: stages,
      ),
    ];

    test('activeMascotStage picks the right 1-based index by level', () async {
      // Level 12 -> stage 2.
      final c = await _container(
        active: const MascotModel(id: 'm1', speciesId: 'seed', mascotLevel: 12),
        species: species,
      );

      expect(c.read(activeMascotStageProvider), 2);
    });

    test('activeMascotAssetPath returns the current stage asset', () async {
      final c = await _container(
        active: const MascotModel(id: 'm1', speciesId: 'seed', mascotLevel: 30),
        species: species,
      );

      expect(c.read(activeMascotAssetPathProvider), 'a/3.png');
    });

    test('activeMascotGrowth follows the level of the active mascot', () async {
      for (final (level, growth) in const [(1, 0.7), (10, 0.8)]) {
        final c = await _container(
          active: MascotModel(id: 'm1', speciesId: 'seed', mascotLevel: level),
          species: species,
        );
        expect(c.read(activeMascotGrowthProvider), growth);
      }
    });

    test('activeNextStageData returns the upcoming stage or null', () async {
      final midway = await _container(
        active: const MascotModel(id: 'm1', speciesId: 'seed', mascotLevel: 8),
        species: species,
      );
      expect(midway.read(activeNextStageDataProvider)!.level, 10);

      final atMax = await _container(
        active: const MascotModel(id: 'm1', speciesId: 'seed', mascotLevel: 50),
        species: species,
      );
      expect(atMax.read(activeNextStageDataProvider), isNull);
    });

    test('hasNewEvolution compares lastSeenStage to current stage', () async {
      final stale = await _container(
        active: const MascotModel(id: 'm1', speciesId: 'seed', mascotLevel: 12),
        species: species,
      );
      expect(stale.read(hasNewEvolutionProvider), isTrue);

      final current = await _container(
        active: const MascotModel(
          id: 'm1',
          speciesId: 'seed',
          mascotLevel: 12,
          lastSeenStage: 2,
        ),
        species: species,
      );
      expect(current.read(hasNewEvolutionProvider), isFalse);
    });

    test(
      'stageLocalizedName falls back to English for unknown locale',
      () async {
        final c = await _container(
          active: const MascotModel(id: 'm1', speciesId: 'seed'),
          species: species,
        );

        expect(c.read(stageLocalizedNameProvider('fr')), 'Seed');
        expect(c.read(stageLocalizedNameProvider('ja')), 'シード');
        expect(c.read(stageLocalizedNameProvider('es')), 'Semilla');
      },
    );
  });

  group('MascotNotifier', () {
    const stages = [
      EvolutionStageModel(level: 1, assetPath: 'a/1', nameEn: '1', nameJa: ''),
      EvolutionStageModel(level: 10, assetPath: 'a/2', nameEn: '2', nameJa: ''),
      EvolutionStageModel(level: 25, assetPath: 'a/3', nameEn: '3', nameJa: ''),
    ];
    const species = [
      MascotSpeciesModel(
        id: 'seed',
        nameEn: 'Seed',
        nameJa: '',
        descriptionEn: '',
        descriptionJa: '',
        evolutionStages: stages,
      ),
    ];
    const m1 = MascotModel(
      id: 'm1',
      speciesId: 'seed',
      name: 'One',
      mascotLevel: 12,
    );
    const m2 = MascotModel(id: 'm2', speciesId: 'seed', name: 'Two');
    const user = AppUserModel(
      uid: 'u',
      email: 'e',
      mascots: [m1, m2],
      activeMascotId: 'm2',
      eggPendingDiscovery: true,
    );

    late FakeFirebaseFirestore firestore;
    late _RecordingAnalytics analytics;

    setUp(() async {
      analytics = _RecordingAnalytics();
      firestore = FakeFirebaseFirestore();
      await firestore.collection(AppConstants.collectionUsers).doc('u').set({
        'uid': 'u',
        AppConstants.fieldMascots: [m1.toJson(), m2.toJson()],
        AppConstants.fieldActiveMascotId: 'm2',
        AppConstants.fieldEggPendingDiscovery: true,
      });
    });

    Future<ProviderContainer> notifierContainer({
      AppUserModel? signedIn = user,
      List<Override> overrides = const [],
    }) async {
      final c = await pumpedContainer([
        ...overrides,
        userOverride(signedIn),
        firestoreProvider.overrideWithValue(firestore),
        analyticsServiceProvider.overrideWithValue(analytics),
        mascotSpeciesDataProvider.overrideWith((_) async => species),
      ]);
      c
        ..listen(allMascotsProvider, (_, _) {})
        ..listen(activeMascotProvider, (_, _) {})
        ..listen(mascotSpeciesDataProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);
      return c;
    }

    Future<Map<String, dynamic>> userDoc() async =>
        (await firestore
                .collection(AppConstants.collectionUsers)
                .doc('u')
                .get())
            .data()!;

    Future<Map<String, dynamic>> storedMascot(String id) async =>
        ((await userDoc())[AppConstants.fieldMascots] as List<dynamic>)
            .cast<Map<String, dynamic>>()
            .singleWhere((m) => m[AppConstants.fieldId] == id);

    test('activeMascot resolves activeMascotId among several', () async {
      final c = await notifierContainer();

      expect(c.read(activeMascotProvider).value?.id, 'm2');
      expect(c.read(allMascotsProvider).value, hasLength(2));
    });

    test('renameMascot renames only the active mascot', () async {
      final c = await notifierContainer();

      await c.read(mascotProvider.notifier).renameMascot('Bud');

      expect((await storedMascot('m2'))[AppConstants.fieldName], 'Bud');
      expect((await storedMascot('m1'))[AppConstants.fieldName], 'One');
      expect(c.read(mascotProvider).hasValue, isTrue);
    });

    test('switchActiveMascot writes the new active id', () async {
      final c = await notifierContainer();

      await c.read(mascotProvider.notifier).switchActiveMascot('m1');

      expect((await userDoc())[AppConstants.fieldActiveMascotId], 'm1');
    });

    test('nameHatchedMascot names the mascot and makes it active', () async {
      final c = await notifierContainer();

      await c.read(mascotProvider.notifier).nameHatchedMascot('m1', 'Sprout');

      expect((await storedMascot('m1'))[AppConstants.fieldName], 'Sprout');
      expect((await userDoc())[AppConstants.fieldActiveMascotId], 'm1');
      expect(analytics.events, ['unlocked seed']);
    });

    test('nameHatchedMascot fails for a mascot the server lacks', () async {
      final c = await notifierContainer();

      await c.read(mascotProvider.notifier).nameHatchedMascot('gone', 'Bud');

      expect(c.read(mascotProvider).error, isA<StateError>());
      expect(analytics.events, isEmpty);
      expect(
        (await userDoc())[AppConstants.fieldActiveMascotId],
        isNot('gone'),
      );
    });

    test('nameHatchedMascot fails while the hatching log waits', () async {
      final c = await notifierContainer(
        overrides: [actionOutboxProvider.overrideWith(_StuckOutbox.new)],
      );

      await c.read(mascotProvider.notifier).nameHatchedMascot('m1', 'Sprout');

      expect(c.read(mascotProvider).error, isA<TimeoutException>());
      expect(
        (await storedMascot('m1'))[AppConstants.fieldName],
        isNot('Sprout'),
      );
    });

    test('nameHatchedMascot names once the waiting log lands', () async {
      final c = await notifierContainer(
        overrides: [actionOutboxProvider.overrideWith(_GapOutbox.new)],
      );

      await c.read(mascotProvider.notifier).nameHatchedMascot('m1', 'Sprout');

      expect(c.read(mascotProvider).error, isNull);
      expect((await storedMascot('m1'))[AppConstants.fieldName], 'Sprout');
    });

    test('markEvolutionSeen stores the current stage', () async {
      final c = await notifierContainer(
        signedIn: user.copyWith(activeMascotId: 'm1'),
      );
      expect(c.read(activeMascotStageProvider), 2);

      await c.read(mascotProvider.notifier).markEvolutionSeen();

      expect((await storedMascot('m1'))[AppConstants.fieldLastSeenStage], 2);
      expect(analytics.events, ['evolved seed 2']);
      expect((await storedMascot('m2'))[AppConstants.fieldLastSeenStage], 1);
    });

    test('markEvolutionSeen sends no event when the write fails', () async {
      final c = await notifierContainer(
        signedIn: user.copyWith(activeMascotId: 'm1'),
        overrides: [
          mascotRepositoryProvider.overrideWithValue(_FailingRepository()),
        ],
      );

      await c.read(mascotProvider.notifier).markEvolutionSeen();

      expect(c.read(mascotProvider).error, isA<StateError>());
      expect(analytics.events, isEmpty);
    });

    test('a seen stage stays seen when the write fails', () async {
      final c = await notifierContainer(
        signedIn: user.copyWith(activeMascotId: 'm1'),
        overrides: [
          mascotRepositoryProvider.overrideWithValue(_FailingRepository()),
        ],
      );
      expect(c.read(hasNewEvolutionProvider), isTrue);

      await c.read(mascotProvider.notifier).markEvolutionSeen();
      expect(c.read(hasNewEvolutionProvider), isFalse);

      c.read(seenStagesProvider.notifier).see('m2', 4);
      expect(c.read(hasNewEvolutionProvider), isFalse);
      expect(c.read(seenStagesProvider), {'m1': 2, 'm2': 4});
    });

    test(
      'acknowledgeEggDiscovery creates the egg and clears the flag',
      () async {
        final c = await notifierContainer();

        await c.read(mascotProvider.notifier).acknowledgeEggDiscovery();

        final doc = await userDoc();
        expect(doc[AppConstants.fieldEgg], isA<Map<String, dynamic>>());
        expect(doc[AppConstants.fieldEggPendingDiscovery], isFalse);
      },
    );

    test('a discovery another device acknowledged writes no egg', () async {
      final c = await notifierContainer(
        signedIn: user.copyWith(eggPendingDiscovery: false),
      );
      final before = await userDoc();

      await c.read(mascotProvider.notifier).acknowledgeEggDiscovery();

      expect(await userDoc(), before);
    });

    test('signed out: state errors and nothing is written', () async {
      final c = await notifierContainer(signedIn: null);

      await c.read(mascotProvider.notifier).switchActiveMascot('m1');

      expect(c.read(mascotProvider).hasError, isTrue);
      expect((await userDoc())[AppConstants.fieldActiveMascotId], 'm2');
    });
  });

  group('animation triggers', () {
    test('triggerSmile pulses true and resets after the instant', () async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final seen = <bool>[];
      c.listen(
        mascotSmileTriggerProvider,
        (_, next) => seen.add(next),
        fireImmediately: true,
      );

      c.read(mascotSmileTriggerProvider.notifier).triggerSmile();
      expect(seen, [false, true]);

      await Future<void>.delayed(durationInstant * 2);
      expect(seen, [false, true, false]);
    });

    testWidgets('a smile leaves no timer behind', (tester) async {
      final c = ProviderContainer()
        ..listen(mascotSmileTriggerProvider, (_, _) {});
      c.read(mascotSmileTriggerProvider.notifier).triggerSmile();
      c.dispose();
    });

    testWidgets('an earlier smile does not end a later one', (tester) async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      c.listen(mascotSmileTriggerProvider, (_, _) {});
      final smile = c.read(mascotSmileTriggerProvider.notifier)
        ..triggerSmile(hold: const Duration(seconds: 1));

      await tester.pump(const Duration(milliseconds: 500));
      smile.triggerSmile(hold: const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 800));
      expect(c.read(mascotSmileTriggerProvider), isTrue);
      await tester.pump(const Duration(milliseconds: 300));
      expect(c.read(mascotSmileTriggerProvider), isFalse);
    });
  });

  group('daily greeting', () {
    final now = DateTime(2026, 3, 10, 9);

    Future<ProviderContainer> container(DateTime? lastActionDate) =>
        pumpedContainer([
          userOverride(
            AppUserModel(uid: 'u', email: 'e', lastActionDate: lastActionDate),
          ),
          clockProvider.overrideWithValue(() => now),
        ]);

    test('is due for a user who has not logged today', () async {
      for (final last in [DateTime(2026, 3, 9, 23), DateTime(2026, 2)]) {
        final c = await container(last);
        expect(c.read(dailyGreetingDueProvider), isTrue, reason: '$last');
      }
    });

    test(
      'is not due after a log today, or for a user who never logged',
      () async {
        for (final last in [DateTime(2026, 3, 10, 0, 5), null]) {
          final c = await container(last);
          expect(c.read(dailyGreetingDueProvider), isFalse, reason: '$last');
        }
      },
    );

    test('reads the last log at the offset it was written in', () async {
      final c = await pumpedContainer([
        userOverride(
          AppUserModel(
            uid: 'u',
            email: 'e',
            lastActionDate: DateTime.utc(2026, 3, 9, 10),
            lastActionUtcOffsetMinutes: 840,
          ),
        ),
        clockProvider.overrideWithValue(() => now),
      ]);
      expect(c.read(dailyGreetingDueProvider), isFalse);
    });

    test('plays once a day', () async {
      var today = now;
      final c = await pumpedContainer([
        userOverride(
          AppUserModel(uid: 'u', email: 'e', lastActionDate: DateTime(2026, 3)),
        ),
        clockProvider.overrideWithValue(() => today),
      ]);
      expect(c.read(dailyGreetingDueProvider), isTrue);

      c.read(dailyGreetedProvider.notifier).markGreeted();
      expect(c.read(dailyGreetingDueProvider), isFalse);

      today = now.add(const Duration(days: 1));
      c.invalidate(dailyGreetingDueProvider);
      expect(c.read(dailyGreetingDueProvider), isTrue);
    });

    test('is not due on a day the settings record as greeted', () async {
      final c = await pumpedContainer([
        userOverride(
          AppUserModel(
            uid: 'u',
            email: 'e',
            lastActionDate: DateTime(2026, 3),
            greetedDate: '2026-03-10',
          ),
        ),
        clockProvider.overrideWithValue(() => now),
      ]);
      expect(c.read(dailyGreetingDueProvider), isFalse);
    });

    test('stores the greeted day in the settings', () async {
      final firestore = FakeFirebaseFirestore();
      final doc = firestore.collection(AppConstants.collectionUsers).doc('u');
      await doc.set({'uid': 'u', 'email': 'e'});
      final c = await pumpedContainer([
        userOverride(
          AppUserModel(uid: 'u', email: 'e', lastActionDate: DateTime(2026, 3)),
        ),
        clockProvider.overrideWithValue(() => now),
        firestoreProvider.overrideWithValue(firestore),
      ]);

      final greeted = c.read(dailyGreetedProvider.notifier)..markGreeted();
      await Future<void>.delayed(Duration.zero);
      expect((await doc.get()).data(), isNot(contains('settings')));

      greeted.store();
      await Future<void>.delayed(Duration.zero);
      final stored = AppUserModel.fromJson((await doc.get()).data()!);
      expect(stored.greetedDate, '2026-03-10');
    });

    test('an interrupted greeting is due again and stores nothing', () async {
      final firestore = FakeFirebaseFirestore();
      final doc = firestore.collection(AppConstants.collectionUsers).doc('u');
      await doc.set({'uid': 'u', 'email': 'e'});
      final c = await pumpedContainer([
        userOverride(
          AppUserModel(uid: 'u', email: 'e', lastActionDate: DateTime(2026, 3)),
        ),
        clockProvider.overrideWithValue(() => now),
        firestoreProvider.overrideWithValue(firestore),
      ]);

      c.read(dailyGreetedProvider.notifier)
        ..markGreeted()
        ..interrupt()
        ..store();
      await Future<void>.delayed(Duration.zero);
      expect(c.read(dailyGreetingDueProvider), isTrue);
      expect((await doc.get()).data(), isNot(contains('settings')));
    });

    test('forgets the greeting when the account changes', () async {
      final users = StreamController<AppUserModel?>();
      addTearDown(users.close);
      final c = await pumpedContainer([
        currentUserProvider.overrideWith((_) => users.stream),
        clockProvider.overrideWithValue(() => now),
      ], warm: dailyGreetedProvider);
      users.add(const AppUserModel(uid: 'u', email: 'e'));
      await Future<void>.delayed(Duration.zero);
      c.read(dailyGreetedProvider.notifier).markGreeted();
      expect(c.read(dailyGreetedProvider), isNotNull);

      users.add(const AppUserModel(uid: 'v', email: 'e'));
      await Future<void>.delayed(Duration.zero);
      expect(c.read(dailyGreetedProvider), isNull);
    });

    test('waits while an evolution or egg celebration is pending', () async {
      final c = await pumpedContainer([
        userOverride(
          AppUserModel(uid: 'u', email: 'e', lastActionDate: DateTime(2026, 3)),
        ),
        clockProvider.overrideWithValue(() => now),
        mascotCelebrationPendingProvider.overrideWithValue(true),
      ]);
      expect(c.read(dailyGreetingDueProvider), isFalse);
    });
  });

  group('mascotCelebrationPending', () {
    test('follows a pending egg discovery', () async {
      for (final pending in [false, true]) {
        final c = await _container(
          user: AppUserModel(
            uid: 'u',
            email: 'e',
            eggPendingDiscovery: pending,
          ),
        );
        expect(c.read(mascotCelebrationPendingProvider), pending);
      }
    });
  });

  group('fallbacks while loading or signed out', () {
    test('hasMascot is false while the mascot list is loading', () async {
      final c = await pumpedContainer([
        allMascotsProvider.overrideWith(
          (_) => StreamController<List<MascotModel>>().stream,
        ),
      ], warm: allMascotsProvider);

      expect(c.read(hasMascotProvider), isFalse);
    });

    test('the mascot list stays loading until the user doc arrives', () async {
      final c = await pumpedContainer([
        currentUserProvider.overrideWith(
          (_) => StreamController<AppUserModel?>().stream,
        ),
      ], warm: allMascotsProvider);

      expect(c.read(allMascotsProvider).hasValue, isFalse);
    });

    test('shouldShowEggDiscovery is false when signed out', () async {
      final c = await _container();

      expect(c.read(shouldShowEggDiscoveryProvider), isFalse);
    });

    test('hasNewEvolution is false without an active mascot', () async {
      final c = await _container(
        user: const AppUserModel(uid: 'u', email: 'e'),
      );

      expect(c.read(hasNewEvolutionProvider), isFalse);
    });

    test('activeMascotStage is 1 while species data is loading', () async {
      final c = await pumpedContainer([
        activeMascotProvider.overrideWith(
          (_) => Stream.value(
            const MascotModel(id: 'm1', speciesId: 'seed', mascotLevel: 30),
          ),
        ),
        mascotSpeciesDataProvider.overrideWith(
          (_) => Completer<List<MascotSpeciesModel>>().future,
        ),
      ], warm: activeMascotProvider);

      expect(c.read(activeMascotStageProvider), 1);
    });
  });
}
