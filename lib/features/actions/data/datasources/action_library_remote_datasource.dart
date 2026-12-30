import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path_provider/path_provider.dart';

import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/utils/app_logger.dart';
import 'package:seed_app/core/utils/date_helpers.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';

const _dayFileName = 'action_library_day.txt';

/// Action library data operations, backed by Firestore.
class ActionLibraryRemoteDataSource {
  ActionLibraryRemoteDataSource({
    required this.firestore,
    this.clock = DateTime.now,
    this.directory = getApplicationSupportDirectory,
  });

  final FirebaseFirestore firestore;
  final DateTime Function() clock;
  final Future<Directory> Function() directory;
  String? _day;
  Future<List<ActionModel>>? _serverRead;

  CollectionReference<Map<String, dynamic>> get _collection =>
      firestore.collection(AppConstants.collectionActionLibrary);

  Query<Map<String, dynamic>> get _active => _collection
      .where(AppConstants.fieldIsActive, isEqualTo: true)
      .orderBy(AppConstants.fieldSortOrder);

  /// Reads the cache, and refreshes it from the server once a day.
  Future<List<ActionModel>> getActions() async {
    final cached = await _active.get(const GetOptions(source: Source.cache));
    if (cached.docs.isEmpty) return getServerActions();
    // Refreshes the cache, so a reseed shows on the next start.
    unawaited(_refreshOncePerDay());
    return cached.docs.map(ActionModel.fromFirestore).toList();
  }

  /// Reads the server, which also refreshes the cache. Calls that overlap
  /// share one read.
  Future<List<ActionModel>> getServerActions() =>
      _serverRead ??= _readServer().whenComplete(() => _serverRead = null);

  Future<List<ActionModel>> _readServer() async {
    final today = formatDateKey(clock());
    final snapshot = await _active.get(const GetOptions(source: Source.server));
    _day = today;
    unawaited(_saveDay(today));
    return snapshot.docs.map(ActionModel.fromFirestore).toList();
  }

  Future<void> _refreshOncePerDay() async {
    final saved = await _savedDay();
    if ((_day ?? saved) == formatDateKey(clock())) return;
    try {
      await getServerActions();
    } on Object catch (e) {
      appLogger.debug('Action library refresh failed: $e');
    }
  }

  Future<File> _dayFile() async =>
      File('${(await directory()).path}/$_dayFileName');

  /// The day of the last server read, or null when it is unknown.
  Future<String?> _savedDay() async {
    try {
      return await (await _dayFile()).readAsString();
    } on Object {
      return null;
    }
  }

  Future<void> _saveDay(String day) async {
    try {
      final file = await _dayFile();
      await file.parent.create(recursive: true);
      await file.writeAsString(day);
    } on Object catch (e) {
      appLogger.debug('Action library day not saved: $e');
    }
  }
}
