import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/core/utils/app_logger.dart';
import 'package:seed_app/core/utils/date_helpers.dart';
import 'package:seed_app/features/actions/presentation/providers/outbox_providers.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/mascot/data/mascot_species_loader.dart';
import 'package:seed_app/features/mascot/data/models/egg_model.dart';
import 'package:seed_app/features/mascot/data/models/evolution_stage_model.dart';
import 'package:seed_app/features/mascot/data/models/mascot_model.dart';
import 'package:seed_app/features/mascot/data/models/mascot_species_model.dart';
import 'package:seed_app/features/mascot/data/repositories/mascot_repository.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/shared/providers/analytics_providers.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';
import 'package:seed_app/shared/services/analytics_service.dart';
import 'package:seed_app/shared/services/streak_service.dart';

part 'mascot_providers.g.dart';

// =============================================================
// Data & Repository Providers
// =============================================================

/// Loads and caches mascot species data from JSON.
@riverpod
Future<List<MascotSpeciesModel>> mascotSpeciesData(Ref ref) =>
    loadMascotSpecies();

@riverpod
MascotRepository mascotRepository(Ref ref) =>
    MascotRepository(firestore: ref.watch(firestoreProvider));

// =============================================================
// Multi-Mascot Providers
// =============================================================

/// All mascots for the current user.
///
/// Derived from the user document already streamed by
/// [currentUserProvider]; opening a second Firestore listener on the
/// same document would only duplicate decode work. Stays loading until
/// the user document arrives, so callers can tell loading from none.
@riverpod
Stream<List<MascotModel>> allMascots(Ref ref) async* {
  final user = ref.watch(currentUserProvider).value;
  if (user != null) yield user.mascots;
}

/// The active mascot for the current user (derived, see [allMascots]).
@riverpod
Stream<MascotModel?> activeMascot(Ref ref) async* {
  final user = ref.watch(currentUserProvider).value;
  yield user?.mascots.firstWhereOrNull((m) => m.id == user.activeMascotId);
}

/// Whether the current user has at least one mascot.
@riverpod
bool hasMascot(Ref ref) =>
    ref.watch(allMascotsProvider).value?.isNotEmpty ?? false;

/// Species data for the active mascot.
@riverpod
MascotSpeciesModel? activeSpecies(Ref ref) {
  final mascot = ref.watch(activeMascotProvider).value;
  if (mascot == null) return null;
  final speciesList = ref.watch(mascotSpeciesDataProvider).value;
  if (speciesList == null) return null;
  return getSpeciesById(mascot.speciesId, speciesList);
}

/// Theme seed color for the active mascot's species (green fallback
/// when signed out or before data loads).
@riverpod
Color activeSpeciesThemeSeed(Ref ref) {
  final species = ref.watch(activeSpeciesProvider);
  return AppColors.speciesThemeSeeds[species?.id] ?? AppColors.primary;
}

/// Evolution stage index (1-4) for the active mascot.
/// Computes species inline to avoid double-watching
/// activeMascotProvider through activeSpeciesProvider.
@riverpod
int activeMascotStage(Ref ref) {
  final mascot = ref.watch(activeMascotProvider).value;
  if (mascot == null) return 1;
  final speciesList = ref.watch(mascotSpeciesDataProvider).value;
  if (speciesList == null) return 1;
  final species = getSpeciesById(mascot.speciesId, speciesList);
  if (species == null) return 1;
  return species.getStageIndexForLevel(mascot.mascotLevel);
}

/// Evolution stage data for the active mascot.
@riverpod
EvolutionStageModel? activeStageData(Ref ref) {
  final species = ref.watch(activeSpeciesProvider);
  final mascot = ref.watch(activeMascotProvider).value;
  if (species == null || mascot == null) return null;
  return species.getStageForLevel(mascot.mascotLevel);
}

/// Asset path for the active mascot's current stage.
@riverpod
String? activeMascotAssetPath(Ref ref) =>
    ref.watch(activeStageDataProvider)?.assetPath;

/// Drawn size of the active mascot, as a share of its full size.
@riverpod
double activeMascotGrowth(Ref ref) {
  final species = ref.watch(activeSpeciesProvider);
  final mascot = ref.watch(activeMascotProvider).value;
  if (species == null || mascot == null) return 1;
  return species.getGrowthForLevel(mascot.mascotLevel);
}

/// Next evolution stage for the active mascot, or null.
@riverpod
EvolutionStageModel? activeNextStageData(Ref ref) {
  final species = ref.watch(activeSpeciesProvider);
  final mascot = ref.watch(activeMascotProvider).value;
  if (species == null || mascot == null) return null;
  return species.getNextStage(mascot.mascotLevel);
}

/// The stage of each mascot whose evolution was seen in this session. It
/// counts before the stored stage arrives, which offline it never does.
@Riverpod(keepAlive: true)
class SeenStages extends _$SeenStages {
  @override
  Map<String, int> build() => const {};

  void see(String mascotId, int stage) => state = {...state, mascotId: stage};
}

/// Whether the active mascot has a new unseen evolution.
@riverpod
bool hasNewEvolution(Ref ref) {
  final mascot = ref.watch(activeMascotProvider).value;
  final currentStage = ref.watch(activeMascotStageProvider);
  if (mascot == null) return false;
  final seen = ref.watch(seenStagesProvider)[mascot.id] ?? 0;
  return currentStage > math.max(mascot.lastSeenStage, seen);
}

// =============================================================
// Egg Providers
// =============================================================

/// The user's current egg (derived from user data).
@riverpod
EggModel? currentEgg(Ref ref) => ref.watch(currentUserProvider).value?.egg;

/// Whether the user has an egg.
@riverpod
bool hasEgg(Ref ref) => ref.watch(currentEggProvider) != null;

/// The egg's count as it stands today: a missed day has already ended it,
/// before the next log writes the restart. Only a log hatches the egg, so
/// the count stops one day short of [AppConstants.eggHatchingStreakRequired].
@riverpod
int eggStreakDays(Ref ref) {
  final egg = ref.watch(currentEggProvider);
  if (egg == null) return 0;
  final days = math.min(
    egg.hatchingStreakDays,
    AppConstants.eggHatchingStreakRequired - 1,
  );
  final last = egg.lastHatchingActivityDate;
  if (last == null) return days;
  // The log that wrote the egg date wrote this offset with it.
  final offsetMinutes = ref.watch(
    currentUserProvider.select((u) => u.value?.lastActionUtcOffsetMinutes),
  );
  final missedDay =
      calendarDaysBetween(
        localDateAt(last, offsetMinutes),
        ref.watch(clockProvider)(),
      ) >
      1;
  return missedDay ? 0 : days;
}

/// Days of logging left until the egg hatches, or null without an egg.
@riverpod
int? eggDaysLeft(Ref ref) => ref.watch(hasEggProvider)
    ? AppConstants.eggHatchingStreakRequired - ref.watch(eggStreakDaysProvider)
    : null;

/// Egg hatching progress (0.0 to 1.0).
@riverpod
double eggHatchingProgress(Ref ref) =>
    (ref.watch(eggStreakDaysProvider) / AppConstants.eggHatchingStreakRequired)
        .clamp(0.0, 1.0);

/// Counts the logs that started the egg's count again after a missed day.
@riverpod
class EggStreakResetSignal extends _$EggStreakResetSignal {
  @override
  int build() => 0;

  void fire() => state++;
}

/// Whether to show the egg discovery celebration: from the day after the
/// egg was earned, because the egg appears overnight.
@riverpod
bool shouldShowEggDiscovery(Ref ref) {
  final (pending, since) = ref.watch(
    currentUserProvider.select(
      (u) => (
        u.value?.eggPendingDiscovery ?? false,
        u.value?.eggPendingDiscoverySince,
      ),
    ),
  );
  if (!pending) return false;
  return since == null ||
      calendarDaysBetween(since.toLocal(), ref.watch(clockProvider)()) > 0;
}

// =============================================================
// Localized Name Providers
// =============================================================

/// Localized name for the active mascot's stage.
@riverpod
String? stageLocalizedName(Ref ref, String locale) =>
    ref.watch(activeStageDataProvider)?.name(locale);

// =============================================================
// MascotNotifier -- mutations
// =============================================================

@Riverpod(keepAlive: true)
class MascotNotifier extends _$MascotNotifier {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  /// Runs [body] for the signed-in user, tracking loading and error
  /// state; a no-op when signed out.
  Future<void> _run(
    Future<void> Function(MascotRepository repo, AppUserModel user) body,
  ) async {
    final user = ref.read(currentUserProvider).value;
    if (user == null) {
      state = AsyncValue.error(Exception('Not logged in'), StackTrace.current);
      return;
    }

    state = const AsyncValue.loading();
    final result = await AsyncValue.guard(
      () => body(ref.read(mascotRepositoryProvider), user),
    );
    if (!ref.mounted) return;
    state = result;
  }

  /// Sends an analytics event; a failure never fails the mutation.
  void _track(Future<void> Function(AnalyticsService analytics) send) {
    unawaited(
      send(ref.read(analyticsServiceProvider)).catchError(
        (Object e) => appLogger.warning('Mascot analytics failed: $e'),
      ),
    );
  }

  /// Selects a mascot for a new user.
  Future<void> selectMascot({
    required String speciesId,
    required String name,
  }) => _run(
    (repo, user) =>
        repo.selectMascot(userId: user.uid, speciesId: speciesId, name: name),
  );

  /// Renames the active mascot.
  Future<void> renameMascot(String name) async {
    final mascot = ref.read(activeMascotProvider).value;
    if (mascot == null) return;
    await _run(
      (repo, user) => repo.updateMascotName(user.uid, mascot.id, name),
    );
  }

  /// Marks the current evolution stage as seen.
  Future<void> markEvolutionSeen() async {
    final mascot = ref.read(activeMascotProvider).value;
    final stage = ref.read(activeMascotStageProvider);
    if (mascot == null) return;
    ref.read(seenStagesProvider.notifier).see(mascot.id, stage);
    await _run((repo, user) async {
      await repo.updateLastSeenStage(user.uid, mascot.id, stage);
      _track(
        (analytics) => analytics.logMascotEvolved(
          species: mascot.speciesId,
          newStage: stage,
          userLevel: user.level,
        ),
      );
    });
  }

  /// Switches the active mascot.
  Future<void> switchActiveMascot(String mascotId) =>
      _run((repo, user) => repo.setActiveMascot(user.uid, mascotId));

  /// Acknowledges egg discovery -- creates the egg, unless another device
  /// acknowledged it first.
  Future<void> acknowledgeEggDiscovery() => _run((repo, user) async {
    if (!user.eggPendingDiscovery) return;
    await repo.createEgg(user.uid, EggModel(receivedAt: DateTime.now()));
  });

  /// Names a newly hatched mascot and makes it active.
  Future<void> nameHatchedMascot(String mascotId, String name) =>
      _run((repo, user) async {
        // A mascot hatched by a waiting log reaches the server with its sync.
        await ref.read(actionOutboxProvider.notifier).flush();
        final pending = ref.read(actionOutboxProvider).pending;
        if (pending.any((e) => e.logId == mascotId)) {
          throw TimeoutException('The hatching log has not synced yet');
        }
        await repo.updateMascotName(user.uid, mascotId, name);
        final species = user.mascots
            .firstWhereOrNull((m) => m.id == mascotId)
            ?.speciesId;
        if (species != null) {
          _track((analytics) => analytics.logMascotUnlocked(species: species));
        }
        // A plain update only completes on server ack, so offline it hangs.
        unawaited(
          repo
              .setActiveMascot(user.uid, mascotId)
              .catchError(
                (Object e) =>
                    appLogger.warning('Hatched mascot not made active: $e'),
              ),
        );
      });
}

// =============================================================
// Animation Providers
// =============================================================

/// Whether an evolution or egg celebration is waiting to play; other
/// mascot reactions stand aside for it.
@riverpod
bool mascotCelebrationPending(Ref ref) =>
    ref.watch(hasNewEvolutionProvider) ||
    ref.watch(shouldShowEggDiscoveryProvider);

/// The local day whose greeting Home's mascot has played in this session,
/// for the signed-in account. [store] writes it to the settings once the
/// greeting has played out, so a cold start later that day does not greet
/// again.
@Riverpod(keepAlive: true)
class DailyGreeted extends _$DailyGreeted {
  @override
  String? build() {
    ref.watch(_uid);
    return null;
  }

  static final _uid = currentUserProvider.select((user) => user.value?.uid);

  void markGreeted() => state = formatDateKey(ref.read(clockProvider)());

  /// Forgets a greeting that a celebration covered, so it plays again.
  void interrupt() => state = null;

  void store() {
    final (day, uid) = (state, ref.read(_uid));
    if (day == null || uid == null) return;
    // Not awaited: offline the write completes only on server ack.
    unawaited(
      ref
          .read(settingsRepositoryProvider)
          .markGreeted(uid, day)
          .catchError(
            (Object e) => appLogger.warning('Greeted day not stored: $e'),
          ),
    );
  }
}

const int _breakDays = 3;

/// The last local day the user logged an action, or null.
@riverpod
DateTime? lastLoggedDay(Ref ref) => ref.watch(
  currentUserProvider.select((async) {
    final user = async.value;
    return user == null
        ? null
        : lastLogDay(
            lastActionDay: user.lastActionDay,
            lastActionDate: user.lastActionDate,
            lastActionUtcOffsetMinutes: user.lastActionUtcOffsetMinutes,
          );
  }),
);

/// Whether the user comes back after some days without a log.
@riverpod
bool returningAfterBreak(Ref ref) {
  final last = ref.watch(lastLoggedDayProvider);
  return last != null &&
      calendarDaysBetween(last, ref.watch(clockProvider)()) >= _breakDays;
}

/// Whether Home's mascot should greet the user now: once a day, for a
/// user who has logged before but not yet today.
@riverpod
bool dailyGreetingDue(Ref ref) {
  if (ref.watch(mascotCelebrationPendingProvider)) return false;
  final last = ref.watch(lastLoggedDayProvider);
  final greetedDate = ref.watch(
    currentUserProvider.select((async) => async.value?.greetedDate),
  );
  if (last == null) return false;
  final now = ref.watch(clockProvider)();
  final today = formatDateKey(now);
  if (greetedDate == today || ref.watch(dailyGreetedProvider) == today) {
    return false;
  }
  return calendarDaysBetween(last, now) > 0;
}

/// Fires the mascot smile animation, e.g. before opening the action log.
///
/// Code-drawn mascots hold a smile; static SVG mascots
/// ignore it.
@riverpod
class MascotSmileTrigger extends _$MascotSmileTrigger {
  Timer? _end;

  @override
  bool build() {
    ref.onDispose(() => _end?.cancel());
    return false;
  }

  void triggerSmile({Duration hold = durationInstant}) {
    _end?.cancel();
    state = true;
    _end = Timer(hold, () => state = false);
  }
}

// All widgets now watch the active* providers directly.
