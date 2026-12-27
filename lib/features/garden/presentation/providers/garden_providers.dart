import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:seed_app/core/utils/app_logger.dart';
import 'package:seed_app/core/utils/date_helpers.dart';
import 'package:seed_app/features/actions/domain/enums/action_category.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/garden/data/garden_repository.dart';
import 'package:seed_app/features/garden/domain/birthday_seeds.dart';
import 'package:seed_app/features/garden/domain/garden_account.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';
import 'package:seed_app/features/mascot/mascot.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';
import 'package:seed_app/shared/providers/day_change_provider.dart';
import 'package:seed_app/shared/services/streak_service.dart';

part 'garden_providers.g.dart';

@riverpod
GardenRepository gardenRepository(Ref ref) =>
    GardenRepository(ref.watch(firestoreProvider));

/// The signed-in user's raw garden document.
@riverpod
Stream<Map<String, dynamic>> gardenDoc(Ref ref) {
  final uid = ref.watch(userIdProvider);
  if (uid == null) return Stream.value(const {});
  return ref.watch(gardenRepositoryProvider).watch(uid);
}

/// Plants that just had water, until [gardenDoc] shows them. A round of taps
/// becomes one write.
@riverpod
class Waterings extends _$Waterings {
  static const Duration saveDelay = Duration(seconds: 3);

  String? _uid;
  Timer? _timer;
  Garden _unsaved = {};
  void Function(Object error)? _onError;

  @override
  Garden build() {
    _uid = ref.watch(userIdProvider);
    _unsaved = {};
    ref.listen(gardenDocProvider, (_, doc) => _dropShown(doc.value));
    final listener = AppLifecycleListener(onHide: save);
    ref.onDispose(() {
      _timer?.cancel();
      listener.dispose();
    });
    return const {};
  }

  void water(
    GardenTile bed,
    GardenPlant watered, {
    required void Function(Object error) onError,
  }) {
    _onError = onError;
    _unsaved[bed] = watered;
    state = {...state, bed: watered};
    _timer?.cancel();
    _timer = Timer(saveDelay, save);
  }

  void save() {
    _timer?.cancel();
    if (_unsaved.isEmpty) return;
    final doc = ref.read(gardenDocProvider).value ?? const {};
    final garden = gardenOf(doc);
    final saved = {
      for (final MapEntry(key: bed, value: plant) in _unsaved.entries)
        if (plant.isNewerThan(garden[bed])) bed: plant,
    };
    _unsaved = {};
    if (saved.isEmpty) return;
    final uid = ref.read(userIdProvider);
    // The rules refuse water for a user who has just signed out.
    if (uid == null || uid != _uid) return;
    unawaited(
      ref
          .read(gardenRepositoryProvider)
          .water(uid, saved, lastDay: wateredOnOf(doc))
          .catchError((Object error) {
            if (ref.mounted) _keep((bed, plant) => saved[bed] != plant);
            _onError?.call(error);
          }),
    );
  }

  void _dropShown(Map<String, dynamic>? doc) {
    if (doc == null || state.isEmpty) return;
    final garden = gardenOf(doc);
    _keep((bed, plant) => plant.isNewerThan(garden[bed]));
  }

  void _keep(bool Function(GardenTile bed, GardenPlant plant) test) {
    state = {
      for (final MapEntry(key: bed, value: plant) in state.entries)
        if (test(bed, plant)) bed: plant,
    };
  }
}

extension on GardenPlant {
  /// Whether this is [stored] after more water.
  bool isNewerThan(GardenPlant? stored) =>
      stored != null && stored.kind == kind && !stored.hadWaterOn(lastWatered);
}

/// How long the news of an action waits to hear of a golden drop.
const Duration goldenDropPatience = Duration(seconds: 1);

/// Lets the first eco action of [day] bring a golden drop, and tells whether
/// it does. Never fails, since the action itself is safe already.
Future<bool> offerGoldenDrop(
  Ref ref,
  String uid,
  ActionCategory? category, {
  required String day,
}) async {
  try {
    return await ref
        .read(gardenRepositoryProvider)
        .offerGoldenDrop(uid, category, day: day)
        .timeout(goldenDropPatience, onTimeout: () => false);
  } on Object catch (e) {
    appLogger.warning('Golden drop not offered: $e');
    return false;
  }
}

/// The day of the last action, or empty before the first.
String lastActionOf(AppUserModel? user) {
  final day = user == null
      ? null
      : lastLogDay(
          lastActionDay: user.lastActionDay,
          lastActionDate: user.lastActionDate,
          lastActionUtcOffsetMinutes: user.lastActionUtcOffsetMinutes,
        );
  return day == null ? '' : formatDateKey(day);
}

/// The last action may still wait on this device for a connection.
@riverpod
GardenDay gardenDay(Ref ref) {
  final lastAction = ref.watch(
    currentUserProvider.select((user) => lastActionOf(user.value)),
  );
  return (date: ref.watch(dayChangeProvider), lastAction: lastAction);
}

/// The planted beds of the user's [gardenWorld], with the water of the last
/// moments.
@riverpod
AsyncValue<Garden> garden(Ref ref) {
  final waterings = ref.watch(wateringsProvider);
  final world = ref.watch(gardenWorldProvider);
  return ref.watch(gardenDocProvider).whenData((doc) {
    final garden = gardenOf(doc)..removeWhere((bed, _) => !world.isBed(bed));
    for (final MapEntry(key: bed, value: watered) in waterings.entries) {
      if (watered.isNewerThan(garden[bed])) garden[bed] = watered;
    }
    return garden;
  });
}

/// The bed where a golden drop waits, or null.
@riverpod
GardenTile? goldenBed(Ref ref) => goldenBedOf(
  goldenDropOf(ref.watch(gardenDocProvider).value ?? const {}),
  ref.watch(gardenProvider).value ?? const {},
);

/// The user's balance, seed bag and biomes. Null without a user document.
/// Counts only points that the server has.
@riverpod
AsyncValue<GardenAccount?> gardenAccount(Ref ref) {
  final user = ref.watch(currentUserDataProvider);
  final garden = ref.watch(gardenDocProvider);
  return switch (garden.value) {
    null => garden.whenData((_) => null),
    final doc => user.whenData(
      (user) => user == null ? null : gardenAccountOf(user, doc),
    ),
  };
}

/// Asks again for what a failed load of the garden needs.
void reloadGarden(WidgetRef ref) => ref
  ..invalidate(gardenDocProvider)
  ..invalidate(currentUserDataProvider);

/// The ground of the garden. A new one only when a biome changes size.
@riverpod
GardenWorld gardenWorld(Ref ref) {
  // A record, because the map of a new account never equals the last one.
  final (home, left, right) = ref.watch(
    gardenDocProvider.select((doc) {
      final biomes = gardenAccountOf(const {}, doc.value ?? const {}).biomes;
      return (
        biomes[GardenPlace.home],
        biomes[GardenPlace.left],
        biomes[GardenPlace.right],
      );
    }),
  );
  final ground = ref.watch(
    currentUserDataProvider.select((user) => homeOf(user.value ?? const {})),
  );
  return GardenWorld({
    GardenPlace.home: ?home,
    GardenPlace.left: ?left,
    GardenPlace.right: ?right,
  }, ground);
}

/// The seeds that the user's logged actions have opened in the shop.
@riverpod
Set<PlantKind> unlockedSeeds(Ref ref) {
  final account = ref.watch(gardenAccountProvider).value;
  return {
    if (account != null)
      for (final item in shopItems(account).whereType<SeedItem>())
        if (isSeedUnlocked(item.kind, account)) item.kind,
  };
}

/// How many flowerbeds have no plant.
@riverpod
int freeBedCount(Ref ref) {
  final garden = ref.watch(gardenProvider).value ?? const {};
  return ref
      .watch(gardenWorldProvider)
      .beds
      .where((bed) => !garden.containsKey(bed))
      .length;
}

/// The golden lavender seeds that wait for the user.
@riverpod
int birthdaySeeds(Ref ref) {
  final account = ref.watch(gardenAccountProvider).value;
  final births = ref.watch(_mascotBirthsProvider);
  if (account == null) return 0;
  return birthdaySeedsDue(
    births,
    DateTime.parse(ref.watch(dayChangeProvider)),
    claimed: account.birthdaySeeds,
  );
}

const int _nightStartHour = 21;
const int _nightEndHour = 6;

/// Whether it is night on the clock of the device.
@riverpod
bool gardenNight(Ref ref) {
  final now = ref.watch(clockProvider)();
  final isLate = now.hour >= _nightStartHour;
  final night = isLate || now.hour < _nightEndHour;
  final edge = DateTime(
    now.year,
    now.month,
    isLate ? now.day + 1 : now.day,
    night ? _nightEndHour : _nightStartHour,
  );
  final timer = Timer(
    // A timer that fires a moment early would read the old hour.
    edge.difference(now) + const Duration(seconds: 1),
    ref.invalidateSelf,
  );
  final listener = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(() {
    timer.cancel();
    listener.dispose();
  });
  return night;
}

/// Whether the walkthrough of the garden needs nothing more.
bool hasPassedGardenTour(Set<String>? found) =>
    found != null &&
    (found.contains(WalkthroughItem.garden.name) ||
        found.contains(walkthroughSkipped));

/// Whether the mascot is asleep, or null while the garden loads. The
/// walkthrough and a birthday present keep it awake.
@riverpod
bool? mascotAsleep(Ref ref) {
  final found = ref.watch(walkthroughFoundProvider);
  final loaded = ref.watch(gardenAccountProvider.select((it) => it.hasValue));
  if (found == null || !loaded) return null;
  return ref.watch(gardenNightProvider) &&
      hasPassedGardenTour(found) &&
      ref.watch(birthdaySeedsProvider) == 0;
}

/// Who brings the golden lavender seeds, or null when that is not clear.
@riverpod
String? birthdayMascotName(Ref ref) {
  final mascots = ref.watch(
    currentUserProvider.select((user) => user.value?.mascots),
  );
  return birthdayName([
    for (final mascot in mascots ?? const <MascotModel>[])
      (name: mascot.name, born: mascot.createdAt),
  ], DateTime.parse(ref.watch(dayChangeProvider)));
}

/// The day of the next golden lavender seed, or null without a mascot.
@riverpod
DateTime? nextBirthdaySeed(Ref ref) => nextBirthday(
  ref.watch(_mascotBirthsProvider),
  DateTime.parse(ref.watch(dayChangeProvider)),
);

@riverpod
List<DateTime?> _mascotBirths(Ref ref) {
  final mascots = ref.watch(
    currentUserProvider.select((user) => user.value?.mascots),
  );
  return [...?mascots?.map((mascot) => mascot.createdAt)];
}
