import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:collection/collection.dart';

import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/utils/app_logger.dart';
import 'package:seed_app/core/utils/date_helpers.dart';
import 'package:seed_app/features/actions/domain/enums/action_category.dart';
import 'package:seed_app/features/garden/domain/garden_account.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';

/// The one document in the user's garden collection.
const _gardenDoc = 'state';

const _fieldBeds = 'beds';
const _fieldKind = 'kind';
const _fieldWaterings = 'waterings';
const _fieldLastWatered = 'lastWatered';
const _fieldWateredOn = 'wateredOn';

const _fieldMagicDrop = 'magicDrop';
const _fieldDay = 'day';
const _fieldBed = 'bed';

const _fieldSeeds = 'seeds';
const _fieldBiomes = 'biomes';
const _fieldCols = 'cols';
const _fieldRows = 'rows';
const _fieldBirthdaySeeds = 'birthdaySeeds';
const _fieldWelcomed = 'welcomed';
const _fieldPlanted = 'planted';
const _fieldMoved = 'moved';
const _fieldFrom = 'from';
const _fieldTo = 'to';

/// A purchase that the shop refuses before any write.
class PurchaseRefused implements Exception {
  const PurchaseRefused(this.reason);

  final ShopRefusal reason;

  @override
  String toString() => 'PurchaseRefused: ${reason.name}';
}

/// The garden in Firestore: one document for each user. A write completes
/// on the server's reply, so do not wait for it, but handle its error.
class GardenRepository {
  const GardenRepository(this._firestore);

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      _firestore.collection(AppConstants.collectionUsers).doc(uid);

  DocumentReference<Map<String, dynamic>> _garden(String uid) =>
      _user(uid).collection(AppConstants.collectionGarden).doc(_gardenDoc);

  /// The raw document, empty before the first write. Silent while only the
  /// server knows it: a false empty garden loses plants to the next seed.
  Stream<Map<String, dynamic>> watch(String uid) => _garden(uid)
      .snapshots(includeMetadataChanges: true)
      .where((doc) => doc.exists || !doc.metadata.isFromCache)
      .map((doc) => doc.data() ?? const {})
      .distinct(const DeepCollectionEquality().equals);

  Future<void> _change(String uid, Map<String, Object> fields) =>
      _garden(uid).set(fields, SetOptions(merge: true));

  /// Takes a seed of [kind] from the bag and fills [bed] with it. The rules
  /// refuse a bed that another device has filled, and then the seeds change
  /// places.
  Future<void> plant(String uid, GardenTile bed, PlantKind kind) async {
    try {
      await _change(uid, _planting(bed, kind));
    } on FirebaseException catch (error) {
      if (error.code != 'permission-denied') rethrow;
      if (!await _replace(uid, bed, kind)) rethrow;
    }
  }

  /// Plants [kind] in the filled [bed] and gives the seed there back. False
  /// when the bed is free.
  Future<bool> _replace(String uid, GardenTile bed, PlantKind kind) =>
      _firestore.runTransaction((transaction) async {
        final doc = (await transaction.get(_garden(uid))).data() ?? const {};
        final held = _mapOf(_mapOf(doc[_fieldBeds])[bedId(bed)])[_fieldKind];
        if (held is! String) return false;
        if (held == kind.name) return true;
        transaction.set(_garden(uid), {
          ..._planting(bed, kind),
          _fieldSeeds: {
            kind.name: FieldValue.increment(-1),
            held: FieldValue.increment(1),
          },
        }, SetOptions(merge: true));
        return true;
      });

  static Map<String, Object> _planting(GardenTile bed, PlantKind kind) => {
    ..._seedChange(kind, -1),
    // Tells the rules which bed to check.
    _fieldPlanted: bedId(bed),
    _fieldBeds: {
      bedId(bed): _dataOf((kind: kind, waterings: 0, lastWatered: '')),
    },
  };

  /// Saves plants that just had water, as [GardenPlant.wateredOn] gives them.
  /// [lastDay] is the stored day of the last water.
  Future<void> water(String uid, Garden watered, {required String lastDay}) =>
      _change(uid, _waterChange(watered, lastDay));

  /// Puts a magic drop on the plant that an action of [category] helps, once
  /// for each [day], and only while no other drop waits. True once a drop is
  /// on its way.
  Future<bool> offerMagicDrop(
    String uid,
    ActionCategory? category, {
    required String day,
  }) async {
    final doc = (await _garden(uid).get()).data() ?? const {};
    final garden = gardenOf(doc);
    final today = (date: day, lastAction: '');
    if (magicBedOf(magicDropOf(doc), garden, today: today) != null) {
      return false;
    }
    final bed = bedHelpedBy(
      category,
      garden,
      day: day,
      lastDay: '${_mapOf(doc[_fieldMagicDrop])[_fieldDay] ?? ''}',
    );
    if (bed == null) return false;
    unawaited(
      _change(uid, {
        _fieldMagicDrop: {
          _fieldDay: day,
          _fieldBed: bedId(bed),
          _fieldKind: garden[bed]!.kind!.name,
        },
      }).catchError(
        (Object error) => appLogger.warning('Magic drop not saved: $error'),
      ),
    );
    return true;
  }

  /// Gives the extra step of [drop] to its plant in [garden]. The rules refuse
  /// a claim that comes after a newer drop or water. [lastDay] is as in [water].
  Future<void> claimMagicDrop(
    String uid,
    MagicDrop drop,
    Garden garden, {
    required String lastDay,
    required GardenDay today,
  }) {
    final old = garden[drop.bed]!;
    final plant = old.goldenOn(today);
    return _change(uid, {
      _fieldWateredOn: _latestWater({...garden, drop.bed: plant}, lastDay),
      _fieldBeds: {
        // The total, so that the claim of a second device adds nothing.
        bedId(drop.bed): {
          _fieldWaterings: plant.waterings,
          if (plant.lastWatered != old.lastWatered)
            _fieldLastWatered: plant.lastWatered,
        },
      },
      ..._emptied(drop),
    });
  }

  /// Forgets [drop], whose plant has gone.
  Future<void> dropMagicDrop(String uid, MagicDrop drop) =>
      _change(uid, _emptied(drop));

  // The day stays, because it allows one drop a day.
  static Map<String, Object> _emptied(MagicDrop drop) => {
    _fieldMagicDrop: {_fieldDay: drop.day, _fieldBed: ''},
  };

  /// The rules refuse a move of a plant that has gone, or into a bed that
  /// another device has filled.
  Future<void> move(
    String uid,
    GardenTile from,
    GardenTile to,
    GardenPlant plant,
  ) => _change(uid, {
    // Tells the rules which beds to check.
    _fieldMoved: {_fieldFrom: bedId(from), _fieldTo: bedId(to)},
    _fieldBeds: {bedId(from): FieldValue.delete(), bedId(to): _dataOf(plant)},
  });

  Future<void> buySeed(String uid, GardenAccount account, PlantKind kind) =>
      _buy(uid, account, SeedItem(kind), () => _seedChange(kind, 1));

  /// Waters every thirsty plant of [garden].
  Future<void> buyRain(
    String uid,
    GardenAccount account,
    Garden garden,
    GardenDay today,
  ) => _buy(
    uid,
    account,
    const RainItem(),
    () => _waterChange({
      for (final MapEntry(key: bed, value: plant) in garden.entries)
        if (plant.thirstyOn(today)) bed: plant.wateredOn(today),
    }, account.wateredOn),
    garden: garden,
    today: today,
  );

  Future<void> buyExpansion(
    String uid,
    GardenAccount account,
    GardenPlace place,
    BedLine line,
  ) => _buy(
    uid,
    account,
    ExpansionItem(place, line),
    () =>
        _sizeChange(account, place, expandedSize(account.sizes[place]!, line)!),
  );

  Future<void> buyBiome(String uid, GardenAccount account, GardenPlace place) =>
      _buy(
        uid,
        account,
        BiomeItem(place),
        () => _sizeChange(account, place, newBiomeSize),
      );

  /// Puts [due] golden lavender seeds in the bag and counts them as given.
  Future<void> claimBirthdaySeeds(String uid, GardenAccount account, int due) =>
      _change(uid, {
        // The total, so that the rules refuse the seeds of a repeat.
        _fieldBirthdaySeeds: account.birthdaySeeds + due,
        ..._seedChange(PlantKind.lavender, due),
      });

  /// Puts the first sunflower seed in the bag. Only for an account that is
  /// not welcomed yet.
  Future<void> claimWelcomeSeed(String uid) => _change(uid, {
    _fieldWelcomed: true,
    ..._seedChange(PlantKind.sunflower, 1),
  });

  /// One batch of two writes: [change] in the garden, and its price.
  Future<void> _buy(
    String uid,
    GardenAccount account,
    ShopItem item,
    Map<String, Object> Function() change, {
    Garden garden = const {},
    GardenDay today = (date: '', lastAction: ''),
  }) async {
    final refusal = refusalOf(item, account, garden: garden, today: today);
    if (refusal != null) throw PurchaseRefused(refusal);
    final price = FieldValue.increment(priceOf(item, account));
    final batch = _firestore.batch()
      ..set(_garden(uid), change(), SetOptions(merge: true))
      ..update(_user(uid), {AppConstants.fieldPointsSpent: price});
    await batch.commit();
  }
}

Map<String, Object> _seedChange(PlantKind kind, int count) => {
  _fieldSeeds: {kind.name: FieldValue.increment(count)},
};

// Increments, so that the rules refuse a biome that two devices buy.
Map<String, Object> _sizeChange(
  GardenAccount account,
  GardenPlace place,
  BiomeSize next,
) {
  final stored = account.biomes[place] ?? (cols: 0, rows: 0);
  return {
    _fieldBiomes: {
      place.name: {
        _fieldCols: FieldValue.increment(next.cols - stored.cols),
        _fieldRows: FieldValue.increment(next.rows - stored.rows),
      },
    },
  };
}

// The latest day, since the rules refuse water older than the stored one.
Map<String, Object> _waterChange(Garden watered, String lastDay) => {
  _fieldWateredOn: _latestWater(watered, lastDay),
  _fieldBeds: {
    // Without the kind, late water leaves no copy of a plant that has moved.
    for (final MapEntry(key: bed, value: plant) in watered.entries)
      bedId(bed): _dataOf(plant)..remove(_fieldKind),
  },
};

String _latestWater(Garden garden, String lastDay) => garden.values
    .map((plant) => plant.lastWatered)
    .fold(lastDay, (a, b) => a.compareTo(b) > 0 ? a : b);

/// The planted beds in the raw garden document.
Garden gardenOf(Map<String, dynamic> doc) => {
  for (final MapEntry(:key, :value) in _mapOf(doc[_fieldBeds]).entries)
    if ((bedOfId('$key'), _plantOf(_mapOf(value))) case (
      final tile?,
      final plant?,
    ))
      tile: plant,
};

/// The day of the last water in the raw garden document.
String wateredOnOf(Map<String, dynamic> doc) => switch (doc[_fieldWateredOn]) {
  final String day => day,
  _ => '',
};

/// The home ground in the raw user document.
Biome homeOf(Map<String, dynamic> user) =>
    homeBiomeOf(switch (user[AppConstants.fieldMascots]) {
      [{AppConstants.fieldSpeciesId: final String species}, ...] => species,
      _ => null,
    });

/// Reads the raw user and garden documents. Skips what only a newer version
/// of the app knows.
GardenAccount gardenAccountOf(
  Map<String, dynamic> user,
  Map<String, dynamic> garden,
) {
  final biomes = _mapOf(garden[_fieldBiomes]);
  return GardenAccount(
    points: _countOf(user[AppConstants.fieldPoints]),
    pointsSpent: _countOf(user[AppConstants.fieldPointsSpent]),
    seeds: _countsOf(garden[_fieldSeeds], PlantKind.values),
    biomes: {
      for (final place in GardenPlace.values)
        if (biomes[place.name] case {
          _fieldCols: final int cols,
          _fieldRows: final int rows,
        })
          place: (cols: cols, rows: rows),
    },
    home: homeOf(user),
    birthdaySeeds: _countOf(garden[_fieldBirthdaySeeds]),
    welcomed: garden[_fieldWelcomed] == true,
    wateredOn: wateredOnOf(garden),
    actionCounts: _countsOf(
      user[AppConstants.fieldCategoryActionCounts],
      ActionCategory.values,
    ),
  );
}

/// The magic drop in the raw garden document, or null once it is taken.
MagicDrop? magicDropOf(Map<String, dynamic> doc) {
  final drop = _mapOf(doc[_fieldMagicDrop]);
  final day = _dayOf(drop[_fieldDay]);
  final bed = bedOfId('${drop[_fieldBed]}');
  final kind = PlantKind.values.asNameMap()[drop[_fieldKind]];
  return day.isEmpty || bed == null || kind == null
      ? null
      : (day: day, bed: bed, kind: kind);
}

Map<Object?, Object?> _mapOf(Object? value) => value is Map ? value : const {};

int _countOf(Object? value) =>
    value is num && value.isFinite ? value.toInt() : 0;

String _dayOf(Object? value) => switch (value) {
  final String day
      when formatDateKey(DateTime.tryParse(day) ?? DateTime(0)) == day =>
    day,
  _ => '',
};

Map<T, int> _countsOf<T extends Enum>(Object? value, List<T> keys) {
  final counts = _mapOf(value);
  return {
    for (final key in keys)
      if (_countOf(counts[key.name]) case final count when count > 0)
        key: count,
  };
}

Map<String, Object> _dataOf(GardenPlant plant) => {
  _fieldKind: plant.kind!.name,
  _fieldWaterings: plant.waterings,
  _fieldLastWatered: plant.lastWatered,
};

// Null for a bed without a kind, which late water leaves after a move.
GardenPlant? _plantOf(Map<Object?, Object?> data) {
  if (data[_fieldKind] == null) return null;
  final kind = PlantKind.values.asNameMap()[data[_fieldKind]];
  if (kind == null) return mysteryPlant;
  final lastWatered = _dayOf(data[_fieldLastWatered]);
  // A plant that has had water is no seed.
  final fewest = lastWatered.isEmpty ? 0 : 1;
  return (
    kind: kind,
    waterings: _countOf(
      data[_fieldWaterings],
    ).clamp(fewest, plantStageWaterings.last),
    lastWatered: lastWatered,
  );
}
