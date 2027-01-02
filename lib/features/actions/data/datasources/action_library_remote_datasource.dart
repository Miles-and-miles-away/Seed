import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';

/// Action library data operations, backed by Firestore.
class ActionLibraryRemoteDataSource {
  ActionLibraryRemoteDataSource({required this.firestore});

  final FirebaseFirestore firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      firestore.collection(AppConstants.collectionActionLibrary);

  Query<Map<String, dynamic>> get _active => _collection
      .where(AppConstants.fieldIsActive, isEqualTo: true)
      .orderBy(AppConstants.fieldSortOrder);

  Future<List<ActionModel>> getActions() async {
    final cached = await _active.get(const GetOptions(source: Source.cache));
    if (cached.docs.isEmpty) return getServerActions();
    // Refreshes the cache, so a reseed shows on the next start.
    unawaited(getServerActions().then((_) {}, onError: (_) {}));
    return cached.docs.map(ActionModel.fromFirestore).toList();
  }

  /// Reads the server, which also refreshes the cache.
  Future<List<ActionModel>> getServerActions() async {
    final snapshot = await _active.get(const GetOptions(source: Source.server));
    return snapshot.docs.map(ActionModel.fromFirestore).toList();
  }
}
