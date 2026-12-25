import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';

const _fieldKind = 'kind';
const _fieldWaterings = 'waterings';
const _fieldLastWatered = 'lastWatered';

/// One document per planted bed under `users/{uid}/gardenBeds`, with the
/// bed's grid position as its id, so a bed can never hold two plants.
///
/// The writes complete on the server's reply. Offline they apply to the
/// local cache at once and [watch] shows them, so do not wait for them, but
/// do handle their errors: the rules refuse a second watering for one day
/// and a plant for a bed that another device has filled. Pass plants as
/// [watch] last gave them, or a watering gets lost.
class GardenRepository {
  const GardenRepository(this._firestore);

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _bed(String uid, GardenTile bed) =>
      _beds(uid).doc('${bed.x}_${bed.y}');

  CollectionReference<Map<String, dynamic>> _beds(String uid) => _firestore
      .collection(AppConstants.collectionUsers)
      .doc(uid)
      .collection(AppConstants.collectionGardenBeds);

  Stream<Garden> watch(String uid) => _beds(uid).snapshots().map(
    (snapshot) => {
      for (final doc in snapshot.docs)
        if ((_tileOf(doc.id), _plantOf(doc.data())) case (
          final tile?,
          final plant?,
        ))
          tile: plant,
    },
  );

  Future<void> plant(String uid, GardenTile bed, PlantKind kind) => _bed(
    uid,
    bed,
  ).set(_dataOf((kind: kind, waterings: 0, lastWatered: null)));

  /// Fails if the plant has left [bed], so a late write cannot copy it.
  Future<void> water(
    String uid,
    GardenTile bed,
    GardenPlant plant,
    String today,
  ) => _bed(uid, bed).update(
    _dataOf((
      kind: plant.kind,
      waterings: plant.waterings + 1,
      lastWatered: today,
    )),
  );

  Future<void> move(
    String uid,
    GardenTile from,
    GardenTile to,
    GardenPlant plant,
  ) =>
      (_firestore.batch()
            ..delete(_bed(uid, from))
            ..set(_bed(uid, to), _dataOf(plant)))
          .commit();
}

Map<String, Object> _dataOf(GardenPlant plant) => {
  _fieldKind: plant.kind.name,
  _fieldWaterings: plant.waterings,
  _fieldLastWatered: ?plant.lastWatered,
};

GardenTile? _tileOf(String id) =>
    gardenBeds.where((bed) => '${bed.x}_${bed.y}' == id).firstOrNull;

// Null for a plant that only a newer version of the app knows.
GardenPlant? _plantOf(Map<String, dynamic> data) {
  final kind = PlantKind.values.asNameMap()[data[_fieldKind]];
  final waterings = data[_fieldWaterings];
  final lastWatered = data[_fieldLastWatered];
  if (kind == null || waterings is! int || waterings < 0) return null;
  return (
    kind: kind,
    waterings: waterings,
    lastWatered: lastWatered is String ? lastWatered : null,
  );
}
