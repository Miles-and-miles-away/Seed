// ignore_for_file: subtype_of_sealed_class, avoid_implementing_value_types

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:seed_app/core/utils/date_helpers.dart';
import 'package:seed_app/features/actions/domain/enums/action_category.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/garden/data/garden_repository.dart';
import 'package:seed_app/features/garden/domain/garden_account.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/features/mascot/mascot.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';

import '../../helpers/test_helpers.dart';

class _MockFirestore extends Mock implements FirebaseFirestore {}

class _MockCollection extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

class _MockDoc extends Mock
    implements DocumentReference<Map<String, dynamic>> {}

class _MockSnapshot extends Mock
    implements DocumentSnapshot<Map<String, dynamic>> {}

class _MockMetadata extends Mock implements SnapshotMetadata {}

class _MockGardenRepository extends Mock implements GardenRepository {}

const _uid = 'alice';
const _today = '2026-01-31';
const GardenDay _day = (date: _today, lastAction: '');
const _yesterday = '2026-01-30';
const _bed = (x: 1, y: 3);
const _otherBed = (x: 5, y: 5);

GardenPlant _plant(int waterings, [String lastWatered = _yesterday]) =>
    (kind: PlantKind.sunflower, waterings: waterings, lastWatered: lastWatered);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeFirebaseFirestore firestore;
  late GardenRepository repository;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = GardenRepository(firestore);
  });

  DocumentReference<Map<String, dynamic>> userDoc() =>
      firestore.doc('users/$_uid');
  DocumentReference<Map<String, dynamic>> gardenDoc() =>
      firestore.doc('users/$_uid/garden/state');
  Future<void> have(Map<String, Object> user, [Map<String, Object>? garden]) =>
      Future.wait([
        userDoc().set({'level': 7, ...user}),
        if (garden != null) gardenDoc().set(garden),
      ]);
  Future<Map<String, dynamic>> user() async => (await userDoc().get()).data()!;
  Future<Map<String, dynamic>> stored() async =>
      (await gardenDoc().get()).data() ?? {};
  Future<Garden> garden() async => gardenOf(await stored());
  Future<GardenAccount> account() async =>
      gardenAccountOf(await user(), await stored());
  Map<String, Object> bedsOf(Garden garden) => {
    'beds': {
      for (final MapEntry(key: bed, value: plant) in garden.entries)
        bedId(bed): {
          'kind': plant.kind!.name,
          'waterings': plant.waterings,
          'lastWatered': plant.lastWatered,
        },
    },
  };
  Matcher refuses(ShopRefusal reason) => throwsA(
    isA<PurchaseRefused>().having((it) => it.reason, 'reason', reason),
  );

  test('plants from the bag, waters and moves', () async {
    await have({}, {
      'seeds': {'sunflower': 2, 'gourd': 1},
    });
    await repository.plant(_uid, _bed, PlantKind.sunflower);
    expect((await account()).seeds, {
      PlantKind.sunflower: 1,
      PlantKind.gourd: 1,
    });
    expect((await gardenDoc().get()).data(), {
      'seeds': {'sunflower': 1, 'gourd': 1},
      'planted': 'home_0_1',
      'beds': {
        'home_0_1': {'kind': 'sunflower', 'waterings': 0, 'lastWatered': ''},
      },
    });
    final watered = _plant(1, _today);
    await repository.water(_uid, {_bed: watered}, lastDay: '');
    expect(await garden(), {_bed: watered});
    expect(await stored(), containsPair('wateredOn', _today));
    await repository.move(_uid, _bed, _otherBed, watered);
    expect(await garden(), {_otherBed: watered});
    expect((await stored())['moved'], {
      'from': bedId(_bed),
      'to': bedId(_otherBed),
    });
  });

  group('a planting that the server refuses', () {
    late GardenRepository refused;

    setUp(() {
      registerFallbackValue(SetOptions(merge: true));
      final (mock, collection, doc) = (
        _MockFirestore(),
        _MockCollection(),
        _MockDoc(),
      );
      var writes = 0;
      when(() => mock.collection(any())).thenReturn(collection);
      when(() => collection.doc(any())).thenReturn(doc);
      when(() => doc.collection(any())).thenReturn(collection);
      when(doc.get).thenAnswer((_) => gardenDoc().get());
      when(() => doc.set(any(), any())).thenAnswer((call) async {
        if (writes++ == 0) {
          throw FirebaseException(plugin: 'x', code: 'permission-denied');
        }
        // The fake transaction drops the options.
        await gardenDoc().set(
          call.positionalArguments.first as Map<String, dynamic>,
          SetOptions(merge: true),
        );
      });
      when(() => mock.runTransaction<bool>(any())).thenAnswer(
        (call) => firestore.runTransaction(
          call.positionalArguments.single as TransactionHandler<bool>,
        ),
      );
      refused = GardenRepository(mock);
    });

    test('gives the earlier seed back and keeps the later plant', () async {
      await have({}, {
        ...bedsOf({_bed: _plant(4)}),
        'seeds': {'sunflower': 0, 'gourd': 1},
      });
      await refused.plant(_uid, _bed, PlantKind.gourd);
      expect(await garden(), {
        _bed: (kind: PlantKind.gourd, waterings: 0, lastWatered: ''),
      });
      expect(
        await stored(),
        containsPair('seeds', {'sunflower': 1, 'gourd': 0}),
      );
    });

    test('keeps the seed when the same kind grows there', () async {
      final before = {
        ...bedsOf({_bed: _plant(4)}),
        'seeds': {'sunflower': 1},
      };
      await have({}, before);
      await refused.plant(_uid, _bed, PlantKind.sunflower);
      expect(await stored(), before);
    });

    test('fails when the bed is free', () async {
      const before = {
        'seeds': {'gourd': 0},
      };
      await have({}, before);
      await expectLater(
        refused.plant(_uid, _bed, PlantKind.gourd),
        throwsA(isA<FirebaseException>()),
      );
      expect(await stored(), before);
    });
  });

  test('two devices that water other beds keep both waterings', () async {
    await have({}, bedsOf({_bed: _plant(1), _otherBed: _plant(4)}));
    // Both devices read the garden before either writes.
    final first = await garden();
    final second = await garden();
    await repository.water(_uid, {
      _bed: first[_bed]!.wateredOn(_day),
    }, lastDay: '');
    await repository.water(_uid, {
      _otherBed: second[_otherBed]!.wateredOn(_day),
    }, lastDay: '');
    expect(await garden(), {
      _bed: _plant(2, _today),
      _otherBed: _plant(5, _today),
    });
  });

  test('two devices that water the same plant add one watering', () async {
    await have({}, bedsOf({_bed: _plant(1)}));
    final watered = {_bed: (await garden())[_bed]!.wateredOn(_day)};
    await repository.water(_uid, watered, lastDay: '');
    await repository.water(_uid, watered, lastDay: '');
    expect(await garden(), {_bed: _plant(2, _today)});
  });

  test('a round of water over midnight stores the later day', () async {
    await have({}, bedsOf({_bed: _plant(1), _otherBed: _plant(1)}));
    await repository.water(_uid, {
      _bed: _plant(2, _today),
      _otherBed: _plant(2),
    }, lastDay: '');
    expect(await stored(), containsPair('wateredOn', _today));
  });

  test('after a flight west, water keeps the later stored day', () async {
    const tomorrow = '2026-02-01';
    await have({}, {
      ...bedsOf({_bed: _plant(1)}),
      'wateredOn': tomorrow,
    });
    await repository.water(_uid, {_bed: _plant(2, _today)}, lastDay: tomorrow);
    expect(await stored(), containsPair('wateredOn', tomorrow));
    expect(await garden(), {_bed: _plant(2, _today)});
  });

  test('water for a plant that another device moved adds no plant', () async {
    await have({}, bedsOf({_bed: _plant(1)}));
    await repository.move(_uid, _bed, _otherBed, _plant(1));
    await repository.water(_uid, {_bed: _plant(2, _today)}, lastDay: '');
    expect(await garden(), {_otherBed: _plant(1)});
  });

  test('waits for the server when the cache has no garden', () async {
    _MockSnapshot snapshot(Map<String, dynamic>? data, {required bool cached}) {
      final metadata = _MockMetadata();
      when(() => metadata.isFromCache).thenReturn(cached);
      final result = _MockSnapshot();
      when(() => result.metadata).thenReturn(metadata);
      when(() => result.exists).thenReturn(data != null);
      when(result.data).thenReturn(data);
      return result;
    }

    final (mock, collection, doc) = (
      _MockFirestore(),
      _MockCollection(),
      _MockDoc(),
    );
    final snapshots = [
      snapshot(null, cached: true),
      snapshot(null, cached: false),
      snapshot({'welcomed': true}, cached: true),
      // Only the metadata changes, so nobody hears of it.
      snapshot({'welcomed': true}, cached: false),
    ];
    when(() => mock.collection(any())).thenReturn(collection);
    when(() => collection.doc(any())).thenReturn(doc);
    when(() => doc.collection(any())).thenReturn(collection);
    when(
      () => doc.snapshots(includeMetadataChanges: true),
    ).thenAnswer((_) => Stream.fromIterable(snapshots));
    expect(await GardenRepository(mock).watch(_uid).toList(), [
      <String, dynamic>{},
      {'welcomed': true},
    ]);
  });

  test('a plant it cannot read keeps its bed', () {
    const good = {
      'kind': 'lavender',
      'waterings': 3,
      'lastWatered': _yesterday,
    };
    expect(gardenOf(const {'beds': 'none'}), isEmpty);
    expect(
      gardenOf({
        'beds': {
          'home_0_0': {...good, 'kind': 'triffid'},
          '9_9': good,
          'home_1_1': 7,
          // Late water for a plant that has moved leaves no kind.
          'home_2_1': {'waterings': 4, 'lastWatered': _yesterday},
          'right_1_1': good,
        },
      }),
      {
        bedTile(GardenPlace.home, 0, 0): mysteryPlant,
        bedTile(GardenPlace.right, 1, 1): (
          kind: PlantKind.lavender,
          waterings: 3,
          lastWatered: _yesterday,
        ),
      },
    );
  });

  group('a known plant stays itself', () {
    GardenPlant read(Object? waterings, Object? lastWatered) => gardenOf({
      'beds': {
        'home_1_1': {
          'kind': 'sunflower',
          'waterings': waterings,
          'lastWatered': lastWatered,
        },
      },
    }).values.single;

    for (final (stored, count) in const [
      (0x7fffffffffffffff, 6),
      (9999, 6),
      (5, 5),
      (-5, 1),
      (3.0, 3),
      (double.nan, 1),
      (double.infinity, 1),
      ('two', 1),
      (null, 1),
    ]) {
      test('with $stored waterings', () {
        final plant = read(stored, _yesterday);
        expect(plant, _plant(count));
        final watered = plant.wateredOn(_day);
        expect(watered, _plant(count == 6 ? 6 : count + 1, _today));
        expect(watered.healthOn(_day).wateringsToGrow, isNonNegative);
      });
    }

    for (final day in const [
      null,
      7,
      '',
      'soon',
      '2026-1-3',
      '20260130',
      '2026-01-30T10:00:00',
      '2026-02-30',
      '+012026-01-30',
    ]) {
      test('with the bad day $day, and is thirsty', () {
        final plant = read(2, day);
        expect(plant, _plant(2, ''));
        expect(plant.thirstyOn(_day), isTrue);
        expect(read(6, day).thirstyOn(_day), isTrue);
        expect(plant.wateredOn(_day), _plant(3, _today));
      });
    }
  });

  test('a day of the last water that is no text counts as none', () {
    for (final day in const [null, 7, true, <String>[]]) {
      expect(wateredOnOf({'wateredOn': day}), '');
    }
    expect(wateredOnOf(const {'wateredOn': _today}), _today);
  });

  test('reads an account, and an empty or odd one', () {
    expect(gardenAccountOf(const {}, const {}), const GardenAccount());
    expect(
      gardenAccountOf(
        const {
          'pointsSpent': 'x',
          'categoryActionCounts': [1],
        },
        const {'seeds': 'none', 'biomes': 3, 'welcomed': 1},
      ),
      const GardenAccount(),
    );
    expect(
      gardenAccountOf(
        const {
          'points': 90,
          'pointsSpent': 75,
          'categoryActionCounts': {'food': 12, 'magic': 3},
        },
        const {
          'welcomed': true,
          'birthdaySeeds': 2,
          'seeds': {'gourd': 3, 'cactus': 1, 'dewdrop': 0},
          'biomes': {
            'left': {'cols': 2, 'rows': 3},
            'right': {'cols': 2},
          },
        },
      ),
      const GardenAccount(
        points: 90,
        pointsSpent: 75,
        welcomed: true,
        birthdaySeeds: 2,
        seeds: {PlantKind.gourd: 3},
        biomes: {GardenPlace.left: (cols: 2, rows: 3)},
        actionCounts: {ActionCategory.food: 12},
      ),
    );
  });

  test('the home ground follows the first mascot in the user', () {
    Biome homeWith(Object? mascots) =>
        gardenAccountOf({'mascots': mascots}, const {}).home;
    expect(
      homeWith([
        {'speciesId': 'coral'},
        {'speciesId': 'fungi'},
      ]),
      Biome.coast,
    );
    expect(
      homeWith([
        {'speciesId': 'fungi'},
      ]),
      Biome.forest,
    );
    for (final broken in [
      null,
      'coral',
      <Object>[],
      [3],
      [
        {'speciesId': 3},
      ],
    ]) {
      expect(homeWith(broken), Biome.meadow);
    }
  });

  group('purchases', () {
    test('a seed raises the bag and the points spent alone', () async {
      await have({
        'points': 160,
        'pointsSpent': 10,
        'categoryActionCounts': {'food': 10},
      });
      await repository.buySeed(_uid, await account(), PlantKind.strawberry);
      await repository.buySeed(_uid, await account(), PlantKind.strawberry);
      final after = await account();
      expect(after.seeds, {PlantKind.strawberry: 2});
      expect(after.balance, 0);
      expect(await user(), containsPair('points', 160));
      expect(await user(), containsPair('level', 7));
      await expectLater(
        repository.buySeed(_uid, after, PlantKind.strawberry),
        refuses(ShopRefusal.balanceTooLow),
      );
      expect(await account(), after);
    });

    test('rain waters every thirsty plant, withered ones too', () async {
      final before = {
        _bed: _plant(1),
        _otherBed: _plant(2, _today),
        (x: 1, y: 1): _plant(9, '2026-01-20'),
      };
      await have({'points': rainPrice}, bedsOf(before));
      await repository.buyRain(_uid, await account(), before, _day);
      expect(await garden(), {
        _bed: _plant(2, _today),
        _otherBed: _plant(2, _today),
        (x: 1, y: 1): _plant(4, _today),
      });
      expect((await account()).balance, 0);
      expect(await stored(), containsPair('wateredOn', _today));
    });

    for (final days in const [7, 14, 21, 28, 60]) {
      test('rain after $days dry days, before or after an action', () async {
        final date = DateTime(2026, 1, 31 - days);
        final before = {
          for (var i = 1; i <= 6; i++)
            bedTile(GardenPlace.home, i % 3, i ~/ 3): _plant(
              i,
              formatDateKey(date),
            ),
        };
        final results = <Garden>[];
        for (final lastAction in const ['', _today]) {
          await have({'points': rainPrice}, bedsOf(before));
          await repository.buyRain(_uid, await account(), before, (
            date: _today,
            lastAction: lastAction,
          ));
          results.add(await garden());
          await have({'pointsSpent': 0});
        }
        for (final later in const [0, 1, 4, 7, 15]) {
          final day = (
            date: formatDateKey(DateTime(2026, 1, 31 + later)),
            lastAction: _today,
          );
          for (final after in results) {
            expect(
              {for (final bed in after.keys) bed: after[bed]!.healthOn(day)},
              {
                for (final bed in before.keys)
                  bed: _plant(
                    plantStageWaterings[before[bed]!.healthOn(_day).stage],
                    _today,
                  ).healthOn(day),
              },
            );
          }
        }
      });
    }

    test('a biome comes 2x2 and grows, as does the meadow', () async {
      await have({'points': 5000});
      await repository.buyBiome(_uid, await account(), GardenPlace.right);
      expect((await account()).sizes, {
        GardenPlace.home: homeStartSize,
        GardenPlace.right: newBiomeSize,
      });
      await repository.buyExpansion(
        _uid,
        await account(),
        GardenPlace.right,
        BedLine.column,
      );
      await repository.buyExpansion(
        _uid,
        await account(),
        GardenPlace.home,
        BedLine.row,
      );
      final after = await account();
      expect(after.biomes, {
        GardenPlace.home: (cols: 3, rows: 4),
        GardenPlace.right: (cols: 3, rows: 2),
      });
      expect(after.pointsSpent, biomePrice + 5 * bedPrice);
    });

    test('refused ones write nothing', () async {
      await have({'points': 10});
      final poor = await account();
      final rich = poor.copyWith(points: 9999);
      for (final (buy, reason) in [
        (repository.buySeed(_uid, rich, PlantKind.gourd), ShopRefusal.locked),
        (
          repository.buySeed(_uid, rich, PlantKind.lavender),
          ShopRefusal.notForSale,
        ),
        (
          repository.buyRain(_uid, poor, {_bed: _plant(1)}, _day),
          ShopRefusal.balanceTooLow,
        ),
        (
          repository.buyBiome(_uid, poor, GardenPlace.left),
          ShopRefusal.balanceTooLow,
        ),
        (
          repository.buyExpansion(_uid, rich, GardenPlace.left, BedLine.row),
          ShopRefusal.biomeMissing,
        ),
      ]) {
        await expectLater(buy, refuses(reason));
      }
      expect(await user(), {'level': 7, 'points': 10});
      expect((await gardenDoc().get()).exists, isFalse);
    });
  });

  test('gifts go to the bag for no points', () async {
    await have({'points': 10});
    await repository.claimWelcomeSeed(_uid);
    await repository.claimBirthdaySeeds(_uid, await account(), 2);
    await repository.claimBirthdaySeeds(_uid, await account(), 1);
    final after = await account();
    expect(after.welcomed, isTrue);
    expect(after.birthdaySeeds, 3);
    expect(after.seeds, {PlantKind.sunflower: 1, PlantKind.lavender: 3});
    expect(after.balance, 10);
  });

  test('providers derive the world, open seeds and gifts', () async {
    await have(
      {
        'points': 500,
        'categoryActionCounts': {'food': 10, 'water': 9},
      },
      {
        'birthdaySeeds': 1,
        'biomes': {
          'left': {'cols': 2, 'rows': 2},
        },
      },
    );
    final container = ProviderContainer(
      overrides: [
        gardenRepositoryProvider.overrideWithValue(repository),
        userIdProvider.overrideWithValue(_uid),
        currentUserDataProvider.overrideWith(
          (_) =>
              firestore.doc('users/$_uid').snapshots().map((doc) => doc.data()),
        ),
        userOverride(
          AppUserModel(
            uid: _uid,
            email: 'e',
            mascots: [
              MascotModel(
                id: 'm',
                speciesId: 'seed',
                name: 'Pip',
                createdAt: DateTime(2023, 1, 31),
              ),
            ],
          ),
        ),
        clockProvider.overrideWithValue(() => DateTime(2026, 1, 31)),
      ],
    );
    addTearDown(container.dispose);
    final world = container.listen(gardenWorldProvider, (_, _) {});
    final open = container.listen(unlockedSeedsProvider, (_, _) {});
    final gifts = container.listen(birthdaySeedsProvider, (_, _) {});
    expect(world.read().beds, hasLength(9));
    await pumpEventQueue();
    expect(world.read().beds, hasLength(13));
    expect(open.read(), {PlantKind.sunflower, PlantKind.strawberry});
    expect(gifts.read(), 2);

    // Another change of the user keeps the same ground.
    final before = world.read();
    await firestore.doc('users/$_uid').update({'points': 600});
    await pumpEventQueue();
    expect(world.read(), same(before));
  });

  group('collected water', () {
    late ProviderContainer container;
    late List<Garden> shown;
    late String? uid;
    final errors = <Object>[];

    // Lets the stream and the providers catch up.
    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 1));
      }
    }

    Future<void> open(WidgetTester tester, [GardenRepository? other]) async {
      errors.clear();
      uid = _uid;
      container = ProviderContainer(
        overrides: [
          gardenRepositoryProvider.overrideWithValue(other ?? repository),
          userIdProvider.overrideWith((_) => uid),
        ],
      );
      addTearDown(container.dispose);
      shown = [];
      container.listen(gardenProvider, (_, next) {
        if (next.value case final garden?) shown.add(garden);
      }, fireImmediately: true);
      await settle(tester);
    }

    void water(GardenTile bed) => container
        .read(wateringsProvider.notifier)
        .water(
          bed,
          container.read(gardenProvider).requireValue[bed]!.wateredOn(_day),
          onError: errors.add,
        );

    // One event for each write of the document, after the first state.
    ({List<int> garden, List<int> user}) countWrites() {
      final counts = (garden: [-1], user: [-1]);
      for (final (doc, count) in [
        (gardenDoc(), counts.garden),
        (userDoc(), counts.user),
      ]) {
        final events = doc.snapshots().listen((_) => count[0]++);
        addTearDown(events.cancel);
      }
      return counts;
    }

    testWidgets('counts the writes of a day in the garden', (tester) async {
      final beds = GardenWorld().beds.toList();
      await have({
        'points': 5000,
        'categoryActionCounts': {'food': 10},
      }, bedsOf({for (final bed in beds) bed: _plant(1)}));
      await open(tester);
      final writes = countWrites();
      await settle(tester);
      Future<void> expectWrites(int garden, int user) async {
        await settle(tester);
        expect((writes.garden.single, writes.user.single), (garden, user));
        writes.garden[0] = writes.user[0] = 0;
      }

      expect(beds, hasLength(9));
      for (final bed in beds) {
        water(bed);
        await tester.pump(const Duration(seconds: 1));
      }
      await expectWrites(0, 0);
      Garden saved() => container.read(savedGardenProvider).requireValue;
      expect(saved().values, everyElement(_plant(1)));
      await tester.pump(Waterings.saveDelay);
      await expectWrites(1, 0);
      expect((await garden()).values, everyElement(_plant(2, _today)));
      expect(saved().values, everyElement(_plant(2, _today)));

      await repository.buyRain(_uid, await account(), await garden(), (
        date: '2026-02-01',
        lastAction: '',
      ));
      await expectWrites(1, 1);
      await repository.buySeed(_uid, await account(), PlantKind.strawberry);
      await expectWrites(1, 1);
      await repository.buyExpansion(
        _uid,
        await account(),
        GardenPlace.home,
        BedLine.row,
      );
      await expectWrites(1, 1);
      await repository.plant(
        _uid,
        bedTile(GardenPlace.home, 0, 3),
        PlantKind.strawberry,
      );
      await expectWrites(1, 0);
      container.dispose();
    });

    testWidgets('water leaves a plant of a newer app alone', (tester) async {
      const newer = {'kind': 'moonflower', 'waterings': 4, 'petals': 7};
      await have({'points': 100}, bedsOf({_otherBed: _plant(1)}));
      Future<void> haveNewer(GardenTile bed) => gardenDoc().set({
        'beds': {bedId(bed): newer},
      }, SetOptions(merge: true));
      Future<Object?> bedOf(GardenTile bed) async =>
          ((await stored())['beds'] as Map)[bedId(bed)];

      await haveNewer(_bed);
      await open(tester);
      water(_otherBed);
      await tester.pump(Waterings.saveDelay);
      await settle(tester);
      expect((await garden())[_otherBed], _plant(2, _today));
      expect(await bedOf(_bed), newer);

      await repository.buyRain(_uid, await account(), await garden(), (
        date: '2026-02-01',
        lastAction: '',
      ));
      expect((await garden())[_otherBed], _plant(3, '2026-02-01'));
      expect(await bedOf(_bed), newer);
      container.dispose();
    });

    testWidgets('late water skips a bed that has changed', (tester) async {
      const newer = {'kind': 'moonflower', 'waterings': 4, 'petals': 7};
      await have({}, bedsOf({_bed: _plant(1)}));
      await open(tester);
      water(_bed);
      await settle(tester);
      await gardenDoc().set({
        'beds': {bedId(_bed): newer},
      });
      await settle(tester);
      await tester.pump(Waterings.saveDelay);
      await settle(tester);
      expect(((await stored())['beds'] as Map)[bedId(_bed)], newer);
      container.dispose();
    });

    testWidgets('never shows a dry plant again', (tester) async {
      await have({}, bedsOf({_bed: _plant(1), _otherBed: _plant(1)}));
      await open(tester);
      shown.clear();
      water(_bed);
      await settle(tester);
      expect(shown, isNotEmpty);

      // A change from elsewhere, then the save and its echo.
      await repository.claimWelcomeSeed(_uid);
      await settle(tester);
      await tester.pump(Waterings.saveDelay);
      await settle(tester);
      expect(await garden(), containsPair(_bed, _plant(2, _today)));
      expect(
        shown.map((garden) => garden[_bed]),
        everyElement(_plant(2, _today)),
      );
      expect(container.read(wateringsProvider), isEmpty);
      container.dispose();
    });

    testWidgets('stays with its plant', (tester) async {
      await have({}, bedsOf({_bed: _plant(1), _otherBed: _plant(3)}));
      await open(tester);
      water(_bed);
      await tester.pump(Waterings.saveDelay);
      await settle(tester);
      await repository.move(_uid, _bed, (x: 1, y: 1), _plant(2, _today));
      await repository.move(_uid, _otherBed, _bed, _plant(3));
      await settle(tester);
      expect(container.read(gardenProvider).requireValue, {
        (x: 1, y: 1): _plant(2, _today),
        _bed: _plant(3),
      });
      container.dispose();
    });

    testWidgets('keeps the growth that another device stored meanwhile', (
      tester,
    ) async {
      await have({}, bedsOf({_bed: _plant(6, '2026-01-10')}));
      await open(tester);
      water(_bed);
      expect(container.read(wateringsProvider)[_bed]!.waterings, 1);
      await tester.pump(const Duration(milliseconds: 100));
      await gardenDoc().set(bedsOf({_bed: _plant(6)}));
      await settle(tester);
      expect(
        container.read(gardenProvider).requireValue[_bed],
        _plant(6, _today),
      );
      await tester.pump(Waterings.saveDelay);
      await settle(tester);
      expect((await garden())[_bed], _plant(6, _today));
      container.dispose();
    });

    testWidgets('a refused save goes back to that growth too', (tester) async {
      final mock = _MockGardenRepository();
      final docs = StreamController<Map<String, dynamic>>();
      addTearDown(docs.close);
      when(() => mock.watch(_uid)).thenAnswer((_) => docs.stream);
      when(
        () => mock.water(_uid, {_bed: _plant(6, _today)}, lastDay: ''),
      ).thenAnswer((_) async => throw StateError('refused'));
      docs.add(bedsOf({_bed: _plant(6, '2026-01-10')}));
      await open(tester, mock);
      water(_bed);
      docs.add(bedsOf({_bed: _plant(6)}));
      await settle(tester);
      await tester.pump(Waterings.saveDelay);
      await settle(tester);
      expect(errors, hasLength(1));
      expect(container.read(gardenProvider).requireValue, {_bed: _plant(6)});
      container.dispose();
    });

    testWidgets('waits three seconds after the last tap', (tester) async {
      await have({}, bedsOf({_bed: _plant(1), _otherBed: _plant(1)}));
      await open(tester);
      water(_bed);
      await tester.pump(const Duration(milliseconds: 2900));
      water(_otherBed);
      await tester.pump(const Duration(milliseconds: 2900));
      expect((await garden())[_bed], _plant(1));
      await tester.pump(const Duration(milliseconds: 100));
      expect((await garden()).values, everyElement(_plant(2, _today)));
      container.dispose();
    });

    testWidgets('replaces only an older day of the same plant', (tester) async {
      const tomorrow = '2026-02-01';
      const wrongClock = '2027-01-31';
      const gourd = (
        kind: PlantKind.gourd,
        waterings: 2,
        lastWatered: _yesterday,
      );
      await have(
        {},
        bedsOf({
          _bed: _plant(4, tomorrow),
          _otherBed: gourd,
          (x: 1, y: 1): _plant(1, wrongClock),
        }),
      );
      await open(tester);
      for (final bed in const [_bed, _otherBed, (x: 1, y: 1)]) {
        container
            .read(wateringsProvider.notifier)
            .water(bed, _plant(2, _today), onError: errors.add);
      }
      expect(container.read(gardenProvider).requireValue, {
        _bed: _plant(4, tomorrow),
        _otherBed: gourd,
        (x: 1, y: 1): _plant(2, _today),
      });
      container.dispose();
    });

    for (final next in ['bob', null]) {
      testWidgets('never reaches $next, who signs in next', (tester) async {
        final before = bedsOf({_bed: _plant(1)});
        await have({}, before);
        final other = firestore.doc('users/bob/garden/state');
        await other.set(before);
        await open(tester);
        // Before and after the providers see the change.
        for (final settles in [false, true]) {
          uid = _uid;
          container.invalidate(userIdProvider);
          await settle(tester);
          water(_bed);
          final notifier = container.read(wateringsProvider.notifier);
          uid = next;
          container.invalidate(userIdProvider);
          if (settles) await settle(tester);
          notifier.save();
          await tester.pump(Waterings.saveDelay);
          await settle(tester);
          expect(container.read(wateringsProvider), isEmpty);
          expect((await other.get()).data(), before);
          expect(await stored(), before);
        }
        expect(errors, isEmpty);
        container.dispose();
      });
    }

    testWidgets('leaves out beds that the user does not own', (tester) async {
      final beds = {
        _bed: _plant(1),
        bedTile(GardenPlace.home, 3, 0): _plant(1),
        bedTile(GardenPlace.left, 1, 2): _plant(1),
      };
      await have(
        {'points': rainPrice},
        {
          ...bedsOf(beds),
          'biomes': {
            'left': {'cols': 2, 'rows': 2},
          },
        },
      );
      await open(tester);
      expect(container.read(gardenProvider).requireValue, {_bed: _plant(1)});
      await gardenDoc().update({'biomes.left.rows': 3});
      await settle(tester);
      expect(container.read(gardenProvider).requireValue, {
        _bed: _plant(1),
        bedTile(GardenPlace.left, 1, 2): _plant(1),
      });
      container.dispose();
    });

    testWidgets('a refused save keeps water that came later', (tester) async {
      final mock = _MockGardenRepository();
      final reply = Completer<void>();
      when(() => mock.watch(_uid)).thenAnswer(
        (_) => Stream.value(bedsOf({_bed: _plant(1), _otherBed: _plant(1)})),
      );
      when(
        () => mock.water(_uid, {_bed: _plant(2, _today)}, lastDay: ''),
      ).thenAnswer((_) => reply.future);
      await open(tester, mock);
      water(_bed);
      await tester.pump(Waterings.saveDelay);
      water(_otherBed);
      reply.completeError(StateError('refused'));
      await settle(tester);
      expect(container.read(gardenProvider).requireValue, {
        _bed: _plant(1),
        _otherBed: _plant(2, _today),
      });
      container.dispose();
    });

    testWidgets('goes back when the server refuses it', (tester) async {
      final mock = _MockGardenRepository();
      when(
        () => mock.watch(_uid),
      ).thenAnswer((_) => Stream.value(bedsOf({_bed: _plant(1)})));
      when(
        () => mock.water(_uid, {_bed: _plant(2, _today)}, lastDay: ''),
      ).thenAnswer((_) async => throw StateError('refused'));
      await open(tester, mock);
      water(_bed);
      await tester.pump(Waterings.saveDelay);
      await settle(tester);
      expect(errors, hasLength(1));
      expect(container.read(gardenProvider).requireValue, {_bed: _plant(1)});
      container.dispose();
    });
  });

  group('the magic drop of an eco action', () {
    const next = '2026-02-01';
    GardenPlant pinwheel(int waterings, [String lastWatered = _yesterday]) => (
      kind: PlantKind.pinwheel,
      waterings: waterings,
      lastWatered: lastWatered,
    );
    Future<bool> act(String day) =>
        repository.offerMagicDrop(_uid, ActionCategory.recycling, day: day);
    Future<void> claim(String day, Garden garden, {String lastDay = ''}) =>
        repository.claimMagicDrop(
          _uid,
          (day: day, bed: _bed, kind: PlantKind.pinwheel),
          garden,
          lastDay: lastDay,
          today: (date: day, lastAction: day),
        );
    Future<Map<Object?, Object?>> marker() async =>
        (await stored())['magicDrop'] as Map<Object?, Object?>;
    Map<String, String> waitsIn(GardenTile bed, String day) => {
      'day': day,
      'bed': bedId(bed),
      'kind': 'pinwheel',
    };

    test('comes once a day and changes no plant', () async {
      final plants = {_bed: pinwheel(2)};
      await have({}, bedsOf(plants));
      expect(await act(_today), isTrue);
      expect(await marker(), waitsIn(_bed, _today));
      expect(magicDropOf(await stored()), (
        day: _today,
        bed: _bed,
        kind: PlantKind.pinwheel,
      ));
      expect(await garden(), plants);

      await claim(_today, plants);
      expect(await act(_today), isFalse);
      expect(magicDropOf(await stored()), isNull);
      await act(next);
      expect(await marker(), waitsIn(_bed, next));
    });

    test('stays where it waits on the next day', () async {
      await have({}, bedsOf({_bed: pinwheel(2)}));
      await act(_today);
      await gardenDoc().set(
        bedsOf({_otherBed: pinwheel(5)}),
        SetOptions(merge: true),
      );
      await act(next);
      expect(await marker(), waitsIn(_bed, _today));
    });

    test('waters a thirsty plant and gives one more step, once', () async {
      await have({}, bedsOf({_bed: pinwheel(2)}));
      await act(_today);
      for (var tap = 0; tap < 2; tap++) {
        await claim(_today, {_bed: pinwheel(2)});
      }
      expect(await garden(), {_bed: pinwheel(4, _today)});
      expect((await garden())[_bed]!.thirstyOn(_day), isFalse);
      expect(await marker(), {...waitsIn(_bed, _today), 'bed': ''});
    });

    test(
      'a plant that lost growth gets its step from the stage it shows',
      () async {
        final dry = pinwheel(plantStageWaterings[3], '2026-01-01');
        final today = (date: '2026-01-09', lastAction: '');
        expect(dry.healthOn(today).stage, 2);
        await have({}, bedsOf({_bed: dry}));
        await repository.claimMagicDrop(
          _uid,
          (day: today.date, bed: _bed, kind: PlantKind.pinwheel),
          {_bed: dry},
          lastDay: dry.lastWatered,
          today: today,
        );
        expect(await garden(), {
          _bed: pinwheel(plantStageWaterings[2] + 1, today.date),
        });
        expect((await stored())['wateredOn'], today.date);
      },
    );

    // The rules compare both days with the stored ones.
    for (final (why, garden, lastDay, sent) in [
      ('its own water', {_bed: pinwheel(2, _today)}, _yesterday, _today),
      (
        'water of another bed that is not yet stored',
        {_bed: pinwheel(2), _otherBed: _plant(1, _today)},
        _yesterday,
        _today,
      ),
      ('stored water', {_bed: pinwheel(2)}, _today, _today),
    ]) {
      test('a claim carries the day of the drop and of $why', () async {
        await claim(_yesterday, garden, lastDay: lastDay);
        final doc = await stored();
        expect(doc['wateredOn'], sent);
        expect(doc['magicDrop'], {'day': _yesterday, 'bed': ''});
        expect(doc['beds'], {
          bedId(_bed): {'waterings': 3},
        });
      });
    }

    test('a lost drop gives way to a new one', () async {
      await have({}, bedsOf({_bed: pinwheel(2)}));
      await act(_today);
      await gardenDoc().set(bedsOf({_otherBed: pinwheel(5)}));
      await gardenDoc().set({
        'magicDrop': waitsIn(_bed, _today),
      }, SetOptions(merge: true));
      await act(next);
      expect(await marker(), waitsIn(_otherBed, next));
    });

    test('waits through rain', () async {
      final before = {_bed: pinwheel(2)};
      await have({'points': rainPrice}, bedsOf(before));
      await act(_today);
      await repository.buyRain(_uid, await account(), before, _day);
      expect(await garden(), {_bed: pinwheel(3, _today)});
      expect(await marker(), waitsIn(_bed, _today));
    });

    test('comes to a full plant that lost a stage, and waits', () async {
      final shrunk = pinwheel(6, '2026-01-23');
      await have({}, bedsOf({_bed: shrunk}));
      expect(await act(_today), isTrue);
      expect(await marker(), waitsIn(_bed, _today));
      expect(await act(next), isFalse);
      await claim(_today, {_bed: shrunk});
      expect(await garden(), {_bed: pinwheel(5, _today)});
    });

    test('comes to a plant that sleeps', () async {
      await have({}, bedsOf({_bed: pinwheel(3, '2025-01-01')}));
      expect((await garden())[_bed]!.healthOn(_day).dormant, isTrue);
      await act(_today);
      expect(await marker(), waitsIn(_bed, _today));
    });

    test('writes nothing without a plant to help', () async {
      await act(_today);
      expect((await gardenDoc().get()).exists, isFalse);
      await have({}, bedsOf({_bed: pinwheel(6), _otherBed: _plant(1)}));
      final before = await stored();
      await act(_today);
      expect(await stored(), before);
    });

    test('a broken marker means no drop', () {
      for (final broken in <Object>[
        'gold',
        {'bed': bedId(_bed), 'kind': 'pinwheel'},
        <String, Object>{},
        {'day': _today, 'bed': 3, 'kind': 'pinwheel'},
        {'day': _today, 'bed': bedId(_bed), 'kind': 'moonflower'},
      ]) {
        expect(magicDropOf({'magicDrop': broken}), isNull);
      }
    });
  });
}
