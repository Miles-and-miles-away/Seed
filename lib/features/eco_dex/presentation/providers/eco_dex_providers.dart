import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/utils/app_logger.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/presentation/providers/actions_providers.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/eco_dex/data/eco_dex_entries_data.dart';
import 'package:seed_app/features/eco_dex/domain/models/eco_dex_entry_state.dart';
import 'package:seed_app/features/eco_dex/domain/services/condition_evaluator.dart';

part 'eco_dex_providers.g.dart';

const String ecoDexAssetPrefix = 'assets/eco_dex/';
const String ecoDexAssetExt = '.svg';

/// Debug-only. Extra entry IDs force-marked as discovered so art can be
/// previewed without satisfying unlock conditions. Set to `const []`
/// before committing -- guarded by `kDebugMode` so it can never ship.
const List<String> _kDebugForceDiscoveredIds = [];

/// Loads and caches all Eco-Dex data from the JSON asset.
///
/// keepAlive: static bundled data; autoDispose would re-parse the
/// 160 KB asset on every revisit (and after every logged action via
/// the discovery check).
@Riverpod(keepAlive: true)
Future<EcoDexData> ecoDexData(Ref ref) => loadEcoDexData();

/// Set of entry icon names whose SVG ships in the asset bundle.
/// Missing entries fall back to a blank white placeholder.
@riverpod
Future<Set<String>> ecoDexAvailableIcons(Ref ref) async {
  final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
  return manifest
      .listAssets()
      .where(
        (a) => a.startsWith(ecoDexAssetPrefix) && a.endsWith(ecoDexAssetExt),
      )
      .map(
        (a) => a.substring(
          ecoDexAssetPrefix.length,
          a.length - ecoDexAssetExt.length,
        ),
      )
      .toSet();
}

/// User's set of discovered Eco-Dex entry IDs.
@riverpod
List<String> ecoDexDiscovered(Ref ref) {
  final user = ref.watch(currentUserProvider).value;
  final actual = user?.ecodexDiscovered ?? const <String>[];
  if (kDebugMode && _kDebugForceDiscoveredIds.isNotEmpty) {
    return {...actual, ..._kDebugForceDiscoveredIds}.toList();
  }
  return actual;
}

/// Total discovered count for progress display, ignoring retired ids.
@riverpod
int ecoDexDiscoveredCount(Ref ref) {
  final entries = ref.watch(ecoDexDataProvider).value?.entries ?? const [];
  final discovered = ref.watch(ecoDexDiscoveredProvider).toSet();
  return entries.where((entry) => discovered.contains(entry.id)).length;
}

/// All entries with their discovered state.
@riverpod
Future<List<EcoDexEntryState>> ecoDexEntries(Ref ref) async {
  final data = await ref.watch(ecoDexDataProvider.future);
  final discovered = ref.watch(ecoDexDiscoveredProvider).toSet();
  return data.entries.map((entry) {
    return EcoDexEntryState(
      entry: entry,
      isDiscovered: discovered.contains(entry.id),
    );
  }).toList();
}

/// Entries filtered by category.
@riverpod
Future<List<EcoDexEntryState>> ecoDexEntriesByCategory(
  Ref ref,
  String category,
) async {
  final entries = await ref.watch(ecoDexEntriesProvider.future);
  return entries.where((e) => e.entry.category == category).toList();
}

/// Per-category progress (discovered / total).
@riverpod
Future<Map<String, (int, int)>> ecoDexCategoryProgress(Ref ref) async {
  final data = await ref.watch(ecoDexDataProvider.future);
  final entries = await ref.watch(ecoDexEntriesProvider.future);
  final result = <String, (int, int)>{};
  for (final cat in data.categories) {
    final catEntries = entries.where((e) => e.entry.category == cat.id);
    final discovered = catEntries.where((e) => e.isDiscovered).length;
    result[cat.id] = (discovered, catEntries.length);
  }
  return result;
}

/// Ids of the library's zero-CO2 actions, empty until the library loads.
@riverpod
Set<String> zeroCo2ActionIds(Ref ref) => {
  for (final a in ref.watch(actionLibraryProvider).value ?? <ActionModel>[])
    if (a.co2Grams == 0) a.id,
};

/// Evaluates which entries a user can unlock but hasn't yet.
/// Returns IDs of newly unlockable entries.
@riverpod
Future<List<String>> ecoDexNewUnlocks(Ref ref) async {
  final user = ref.watch(currentUserProvider).value;
  if (user == null) return [];
  final zeroCo2Ids = ref.watch(zeroCo2ActionIdsProvider);

  final data = await ref.watch(ecoDexDataProvider.future);
  final known = {for (final entry in data.entries) entry.id};
  final discovered = user.ecodexDiscovered.where(known.contains).toSet();
  final newUnlocks = <String>[];

  // Repeat so ecodexCount entries see the unlocks found in this call.
  for (var found = true; found;) {
    found = false;
    final current = user.copyWith(ecodexDiscovered: discovered.toList());
    for (final entry in data.entries) {
      if (discovered.contains(entry.id)) continue;
      if (isConditionMet(entry.condition, current, zeroCo2Ids: zeroCo2Ids)) {
        newUnlocks.add(entry.id);
        discovered.add(entry.id);
        found = true;
      }
    }
  }

  return newUnlocks;
}

/// Notifier for discovering new Eco-Dex entries.
///
/// Kept alive: nothing watches it, so as autoDispose it was disposed
/// during the [_waitForUserCount] gap, silently dropping the unlock the
/// user had just earned.
@Riverpod(keepAlive: true)
class EcoDexDiscoveryNotifier extends _$EcoDexDiscoveryNotifier {
  // uid:entryId already handed out, so two callers never celebrate one entry.
  final _claimed = <String>{};

  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  /// Discovers entries whose conditions are met and saves them.
  /// Returns every unlocked, unsaved entry ID and, as `claimed`, the ones
  /// no earlier call has returned as claimed.
  ///
  /// [minActionsCount] is the expected post-log total: the user-doc
  /// stream emission races the log transaction, so without waiting an
  /// unlock earned by that very action would be missed until the next
  /// one.
  Future<({List<String> unlocked, List<String> claimed})> discoverNewEntries({
    int? minActionsCount,
  }) async {
    const none = (unlocked: <String>[], claimed: <String>[]);
    if (minActionsCount != null) {
      await _waitForUserCount(minActionsCount);
    }
    final newUnlocks = await ref.read(ecoDexNewUnlocksProvider.future);
    if (newUnlocks.isEmpty) return none;
    final user = ref.read(currentUserProvider).value;
    if (user == null) return none;
    final claimed = [
      for (final id in newUnlocks)
        if (_claimed.add('${user.uid}:$id')) id,
    ];

    // Not awaited: offline the write only completes on server ack, and
    // the celebrations must not wait for it.
    unawaited(
      saveDiscovered(user.uid, newUnlocks).catchError(
        (Object e) => appLogger.warning('Eco-Dex discovery not saved: $e'),
      ),
    );
    return (unlocked: newUnlocks, claimed: claimed);
  }

  @protected
  Future<void> saveDiscovered(String uid, List<String> ids) => ref
      .read(firestoreProvider)
      .collection(AppConstants.collectionUsers)
      .doc(uid)
      .update({AppConstants.fieldEcodexDiscovered: FieldValue.arrayUnion(ids)});

  /// Waits (bounded) for the user stream to reflect at least
  /// [minActionsCount] logged actions.
  Future<void> _waitForUserCount(int minActionsCount) async {
    for (var attempt = 0; attempt < 10; attempt++) {
      final user = ref.read(currentUserProvider).value;
      if (user != null && user.totalActionsCount >= minActionsCount) {
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
      if (!ref.mounted) return;
    }
  }
}
