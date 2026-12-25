import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:seed_app/core/constants/app_constants.dart';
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

const _fieldSeeds = 'seeds';
const _fieldBiomes = 'biomes';
const _fieldCols = 'cols';
const _fieldRows = 'rows';
const _fieldBirthdaySeeds = 'birthdaySeeds';
const _fieldWelcomed = 'welcomed';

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
      .map((doc) => doc.data() ?? const {});

  Future<void> _change(String uid, Map<String, Object> fields) =>
      _garden(uid).set(fields, SetOptions(merge: true));

  /// Takes a seed of [kind] from the bag and fills [bed] with it.
  Future<void> plant(
    String uid,
    GardenTile bed,
    PlantKind kind,
    String today,
  ) => _change(uid, {
    ..._seedChange(kind, -1),
    _fieldBeds: {
      bedId(bed): _dataOf((kind: kind, waterings: 0, lastWatered: today)),
    },
  });

  /// Saves plants that just had water, as [GardenPlant.wateredOn] gives them.
  Future<void> water(String uid, Garden watered) =>
      _change(uid, _waterChange(watered));

  Future<void> move(
    String uid,
    GardenTile from,
    GardenTile to,
    GardenPlant plant,
  ) => _change(uid, {
    _fieldBeds: {bedId(from): FieldValue.delete(), bedId(to): _dataOf(plant)},
  });

  Future<void> buySeed(String uid, GardenAccount account, PlantKind kind) =>
      _buy(uid, account, SeedItem(kind), () => _seedChange(kind, 1));

  /// Waters every thirsty plant of [garden].
  Future<void> buyRain(
    String uid,
    GardenAccount account,
    Garden garden,
    String today,
  ) => _buy(
    uid,
    account,
    const RainItem(),
    () => _waterChange({
      for (final MapEntry(key: bed, value: plant) in garden.entries)
        if (plant.thirstyOn(today)) bed: plant.wateredOn(today),
    }),
    garden: garden,
    today: today,
  );

  Future<void> buyExpansion(
    String uid,
    GardenAccount account,
    Biome biome,
    BedLine line,
  ) => _buy(
    uid,
    account,
    ExpansionItem(biome, line),
    () =>
        _sizeChange(account, biome, expandedSize(account.sizes[biome]!, line)!),
  );

  Future<void> buyBiome(String uid, GardenAccount account, Biome biome) => _buy(
    uid,
    account,
    BiomeItem(biome),
    () => _sizeChange(account, biome, newBiomeSize),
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
    String today = '',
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
  Biome biome,
  BiomeSize next,
) {
  final stored = account.biomes[biome] ?? (cols: 0, rows: 0);
  return {
    _fieldBiomes: {
      biome.name: {
        _fieldCols: FieldValue.increment(next.cols - stored.cols),
        _fieldRows: FieldValue.increment(next.rows - stored.rows),
      },
    },
  };
}

// The day lets the rules refuse water older than what another device gave.
Map<String, Object> _waterChange(Garden watered) => {
  _fieldWateredOn: watered.values
      .map((plant) => plant.lastWatered)
      .reduce((a, b) => a.compareTo(b) > 0 ? a : b),
  _fieldBeds: {
    // Without the kind, late water leaves no copy of a plant that has moved.
    for (final MapEntry(key: bed, value: plant) in watered.entries)
      bedId(bed): _dataOf(plant)..remove(_fieldKind),
  },
};

/// The planted beds in the raw garden document.
Garden gardenOf(Map<String, dynamic> doc) => {
  for (final MapEntry(:key, :value) in _mapOf(doc[_fieldBeds]).entries)
    if ((bedOfId('$key'), _plantOf(_mapOf(value))) case (
      final tile?,
      final plant?,
    ))
      tile: plant,
};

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
      for (final biome in Biome.values)
        if (biomes[biome.name] case {
          _fieldCols: final int cols,
          _fieldRows: final int rows,
        })
          biome: (cols: cols, rows: rows),
    },
    birthdaySeeds: _countOf(garden[_fieldBirthdaySeeds]),
    welcomed: garden[_fieldWelcomed] == true,
    actionCounts: _countsOf(
      user[AppConstants.fieldCategoryActionCounts],
      ActionCategory.values,
    ),
  );
}

Map<Object?, Object?> _mapOf(Object? value) => value is Map ? value : const {};

int _countOf(Object? value) => value is num ? value.toInt() : 0;

Map<T, int> _countsOf<T extends Enum>(Object? value, List<T> keys) {
  final counts = _mapOf(value);
  return {
    for (final key in keys)
      if (_countOf(counts[key.name]) case final count when count > 0)
        key: count,
  };
}

Map<String, Object> _dataOf(GardenPlant plant) => {
  _fieldKind: plant.kind.name,
  _fieldWaterings: plant.waterings,
  _fieldLastWatered: plant.lastWatered,
};

// Null for a plant that only a newer version of the app knows.
GardenPlant? _plantOf(Map<Object?, Object?> data) {
  final kind = PlantKind.values.asNameMap()[data[_fieldKind]];
  final waterings = data[_fieldWaterings];
  final lastWatered = data[_fieldLastWatered];
  if (kind == null || waterings is! int || waterings < 0) return null;
  if (lastWatered is! String || DateTime.tryParse(lastWatered) == null) {
    return null;
  }
  return (kind: kind, waterings: waterings, lastWatered: lastWatered);
}
