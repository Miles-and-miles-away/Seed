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

/// The signed-in user's planted beds.

@ProviderFor(garden)
final gardenProvider = GardenProvider._();

/// The signed-in user's planted beds.

final class GardenProvider
    extends $FunctionalProvider<AsyncValue<Garden>, Garden, Stream<Garden>>
    with $FutureModifier<Garden>, $StreamProvider<Garden> {
  /// The signed-in user's planted beds.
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
  $StreamProviderElement<Garden> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<Garden> create(Ref ref) {
    return garden(ref);
  }
}

String _$gardenHash() => r'aad163673681903775436ea33aaf0bc162671db7';
