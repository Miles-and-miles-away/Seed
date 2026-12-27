// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'garden_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(gardenRepository)
final gardenRepositoryProvider = GardenRepositoryProvider._();

final class GardenRepositoryProvider
    extends
        $FunctionalProvider<
          GardenRepository,
          GardenRepository,
          GardenRepository
        >
    with $Provider<GardenRepository> {
  GardenRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'gardenRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$gardenRepositoryHash();

  @$internal
  @override
  $ProviderElement<GardenRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GardenRepository create(Ref ref) {
    return gardenRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GardenRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GardenRepository>(value),
    );
  }
}

String _$gardenRepositoryHash() => r'47d9005859fe645e8f2dfb7b8ad149c465eeb34b';

/// The signed-in user's raw garden document.

@ProviderFor(gardenDoc)
final gardenDocProvider = GardenDocProvider._();

/// The signed-in user's raw garden document.

final class GardenDocProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<String, dynamic>>,
          Map<String, dynamic>,
          Stream<Map<String, dynamic>>
        >
    with
        $FutureModifier<Map<String, dynamic>>,
        $StreamProvider<Map<String, dynamic>> {
  /// The signed-in user's raw garden document.
  GardenDocProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'gardenDocProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$gardenDocHash();

  @$internal
  @override
  $StreamProviderElement<Map<String, dynamic>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<Map<String, dynamic>> create(Ref ref) {
    return gardenDoc(ref);
  }
}

String _$gardenDocHash() => r'4452e619d953952d71216848d0ce6dd914ec70ce';

/// Plants that just had water, until [gardenDoc] shows them. A round of taps
/// becomes one write.

@ProviderFor(Waterings)
final wateringsProvider = WateringsProvider._();

/// Plants that just had water, until [gardenDoc] shows them. A round of taps
/// becomes one write.
final class WateringsProvider extends $NotifierProvider<Waterings, Garden> {
  /// Plants that just had water, until [gardenDoc] shows them. A round of taps
  /// becomes one write.
  WateringsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'wateringsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$wateringsHash();

  @$internal
  @override
  Waterings create() => Waterings();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Garden value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Garden>(value),
    );
  }
}

String _$wateringsHash() => r'ae12dfe2eadb90720fc06aa4e6c5a85b64b42eaf';

/// Plants that just had water, until [gardenDoc] shows them. A round of taps
/// becomes one write.

abstract class _$Waterings extends $Notifier<Garden> {
  Garden build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Garden, Garden>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Garden, Garden>,
              Garden,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The last action may still wait on this device for a connection.

@ProviderFor(gardenDay)
final gardenDayProvider = GardenDayProvider._();

/// The last action may still wait on this device for a connection.

final class GardenDayProvider
    extends $FunctionalProvider<GardenDay, GardenDay, GardenDay>
    with $Provider<GardenDay> {
  /// The last action may still wait on this device for a connection.
  GardenDayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'gardenDayProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$gardenDayHash();

  @$internal
  @override
  $ProviderElement<GardenDay> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GardenDay create(Ref ref) {
    return gardenDay(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GardenDay value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GardenDay>(value),
    );
  }
}

String _$gardenDayHash() => r'a11423b8cb2c24b275210191dd37f5eee0dd3700';

/// The planted beds of the user's [gardenWorld], with the water of the last
/// moments.

@ProviderFor(garden)
final gardenProvider = GardenProvider._();

/// The planted beds of the user's [gardenWorld], with the water of the last
/// moments.

final class GardenProvider
    extends
        $FunctionalProvider<
          AsyncValue<Garden>,
          AsyncValue<Garden>,
          AsyncValue<Garden>
        >
    with $Provider<AsyncValue<Garden>> {
  /// The planted beds of the user's [gardenWorld], with the water of the last
  /// moments.
  GardenProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'gardenProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$gardenHash();

  @$internal
  @override
  $ProviderElement<AsyncValue<Garden>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<Garden> create(Ref ref) {
    return garden(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<Garden> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<Garden>>(value),
    );
  }
}

String _$gardenHash() => r'684dfbc15fd5b44d884b9878812811ec2984a9a2';

/// The bed where a golden drop waits, or null.

@ProviderFor(goldenBed)
final goldenBedProvider = GoldenBedProvider._();

/// The bed where a golden drop waits, or null.

final class GoldenBedProvider
    extends $FunctionalProvider<GardenTile?, GardenTile?, GardenTile?>
    with $Provider<GardenTile?> {
  /// The bed where a golden drop waits, or null.
  GoldenBedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'goldenBedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$goldenBedHash();

  @$internal
  @override
  $ProviderElement<GardenTile?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GardenTile? create(Ref ref) {
    return goldenBed(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GardenTile? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GardenTile?>(value),
    );
  }
}

String _$goldenBedHash() => r'bf650c341a8fa3b75f6fb01efa27eb8393f4304f';

/// The user's balance, seed bag and biomes. Null without a user document.
/// Counts only points that the server has.

@ProviderFor(gardenAccount)
final gardenAccountProvider = GardenAccountProvider._();

/// The user's balance, seed bag and biomes. Null without a user document.
/// Counts only points that the server has.

final class GardenAccountProvider
    extends
        $FunctionalProvider<
          AsyncValue<GardenAccount?>,
          AsyncValue<GardenAccount?>,
          AsyncValue<GardenAccount?>
        >
    with $Provider<AsyncValue<GardenAccount?>> {
  /// The user's balance, seed bag and biomes. Null without a user document.
  /// Counts only points that the server has.
  GardenAccountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'gardenAccountProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$gardenAccountHash();

  @$internal
  @override
  $ProviderElement<AsyncValue<GardenAccount?>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<GardenAccount?> create(Ref ref) {
    return gardenAccount(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<GardenAccount?> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<GardenAccount?>>(value),
    );
  }
}

String _$gardenAccountHash() => r'1138cb76aaf153ab82b99e155c16304eba0f5594';

/// The ground of the garden. A new one only when a biome changes size.

@ProviderFor(gardenWorld)
final gardenWorldProvider = GardenWorldProvider._();

/// The ground of the garden. A new one only when a biome changes size.

final class GardenWorldProvider
    extends $FunctionalProvider<GardenWorld, GardenWorld, GardenWorld>
    with $Provider<GardenWorld> {
  /// The ground of the garden. A new one only when a biome changes size.
  GardenWorldProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'gardenWorldProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$gardenWorldHash();

  @$internal
  @override
  $ProviderElement<GardenWorld> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GardenWorld create(Ref ref) {
    return gardenWorld(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GardenWorld value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GardenWorld>(value),
    );
  }
}

String _$gardenWorldHash() => r'5a25e35a39134bd370e27eedffd8779488691d68';

/// The seeds that the user's logged actions have opened in the shop.

@ProviderFor(unlockedSeeds)
final unlockedSeedsProvider = UnlockedSeedsProvider._();

/// The seeds that the user's logged actions have opened in the shop.

final class UnlockedSeedsProvider
    extends $FunctionalProvider<Set<PlantKind>, Set<PlantKind>, Set<PlantKind>>
    with $Provider<Set<PlantKind>> {
  /// The seeds that the user's logged actions have opened in the shop.
  UnlockedSeedsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'unlockedSeedsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$unlockedSeedsHash();

  @$internal
  @override
  $ProviderElement<Set<PlantKind>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Set<PlantKind> create(Ref ref) {
    return unlockedSeeds(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<PlantKind> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<PlantKind>>(value),
    );
  }
}

String _$unlockedSeedsHash() => r'867653e0e3c0891c80d2b1d7ad12f88e43ef29ce';

/// How many flowerbeds have no plant.

@ProviderFor(freeBedCount)
final freeBedCountProvider = FreeBedCountProvider._();

/// How many flowerbeds have no plant.

final class FreeBedCountProvider extends $FunctionalProvider<int, int, int>
    with $Provider<int> {
  /// How many flowerbeds have no plant.
  FreeBedCountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'freeBedCountProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$freeBedCountHash();

  @$internal
  @override
  $ProviderElement<int> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int create(Ref ref) {
    return freeBedCount(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$freeBedCountHash() => r'28bb3913081db1bcf7c36799fb9075e1d0693db4';

/// The golden lavender seeds that wait for the user.

@ProviderFor(birthdaySeeds)
final birthdaySeedsProvider = BirthdaySeedsProvider._();

/// The golden lavender seeds that wait for the user.

final class BirthdaySeedsProvider extends $FunctionalProvider<int, int, int>
    with $Provider<int> {
  /// The golden lavender seeds that wait for the user.
  BirthdaySeedsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'birthdaySeedsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$birthdaySeedsHash();

  @$internal
  @override
  $ProviderElement<int> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int create(Ref ref) {
    return birthdaySeeds(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$birthdaySeedsHash() => r'17fc715e58a62cce1162d5ec55ddde461521ee8e';

/// Whether it is night on the clock of the device.

@ProviderFor(gardenNight)
final gardenNightProvider = GardenNightProvider._();

/// Whether it is night on the clock of the device.

final class GardenNightProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether it is night on the clock of the device.
  GardenNightProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'gardenNightProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$gardenNightHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return gardenNight(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$gardenNightHash() => r'cda48fdb249c81f955fb870d1efc18b5b81a62ec';

/// Whether the mascot is asleep, or null while the garden loads. The
/// walkthrough and a birthday present keep it awake.

@ProviderFor(mascotAsleep)
final mascotAsleepProvider = MascotAsleepProvider._();

/// Whether the mascot is asleep, or null while the garden loads. The
/// walkthrough and a birthday present keep it awake.

final class MascotAsleepProvider
    extends $FunctionalProvider<bool?, bool?, bool?>
    with $Provider<bool?> {
  /// Whether the mascot is asleep, or null while the garden loads. The
  /// walkthrough and a birthday present keep it awake.
  MascotAsleepProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'mascotAsleepProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mascotAsleepHash();

  @$internal
  @override
  $ProviderElement<bool?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool? create(Ref ref) {
    return mascotAsleep(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool?>(value),
    );
  }
}

String _$mascotAsleepHash() => r'ea67208dfc59d181f2400c64e040dbc7fcd86d83';

/// Who brings the golden lavender seeds, or null when that is not clear.

@ProviderFor(birthdayMascotName)
final birthdayMascotNameProvider = BirthdayMascotNameProvider._();

/// Who brings the golden lavender seeds, or null when that is not clear.

final class BirthdayMascotNameProvider
    extends $FunctionalProvider<String?, String?, String?>
    with $Provider<String?> {
  /// Who brings the golden lavender seeds, or null when that is not clear.
  BirthdayMascotNameProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'birthdayMascotNameProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$birthdayMascotNameHash();

  @$internal
  @override
  $ProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String? create(Ref ref) {
    return birthdayMascotName(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$birthdayMascotNameHash() =>
    r'2d1c981daedfcfc7c63fdec095ca91985594f99f';

/// The day of the next golden lavender seed, or null without a mascot.

@ProviderFor(nextBirthdaySeed)
final nextBirthdaySeedProvider = NextBirthdaySeedProvider._();

/// The day of the next golden lavender seed, or null without a mascot.

final class NextBirthdaySeedProvider
    extends $FunctionalProvider<DateTime?, DateTime?, DateTime?>
    with $Provider<DateTime?> {
  /// The day of the next golden lavender seed, or null without a mascot.
  NextBirthdaySeedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nextBirthdaySeedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nextBirthdaySeedHash();

  @$internal
  @override
  $ProviderElement<DateTime?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DateTime? create(Ref ref) {
    return nextBirthdaySeed(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime?>(value),
    );
  }
}

String _$nextBirthdaySeedHash() => r'409478183d052514f4d443bd2109f70a6306846a';

@ProviderFor(_mascotBirths)
final _mascotBirthsProvider = _MascotBirthsProvider._();

final class _MascotBirthsProvider
    extends
        $FunctionalProvider<List<DateTime?>, List<DateTime?>, List<DateTime?>>
    with $Provider<List<DateTime?>> {
  _MascotBirthsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'_mascotBirthsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$_mascotBirthsHash();

  @$internal
  @override
  $ProviderElement<List<DateTime?>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<DateTime?> create(Ref ref) {
    return _mascotBirths(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<DateTime?> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<DateTime?>>(value),
    );
  }
}

String _$_mascotBirthsHash() => r'8a90a315c06103000538e0e8f5bfa7e64d866e9f';
