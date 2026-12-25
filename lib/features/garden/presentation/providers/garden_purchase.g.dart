// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'garden_purchase.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(offlineProbe)
final offlineProbeProvider = OfflineProbeProvider._();

final class OfflineProbeProvider
    extends
        $FunctionalProvider<
          Future<bool> Function(),
          Future<bool> Function(),
          Future<bool> Function()
        >
    with $Provider<Future<bool> Function()> {
  OfflineProbeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'offlineProbeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$offlineProbeHash();

  @$internal
  @override
  $ProviderElement<Future<bool> Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Future<bool> Function() create(Ref ref) {
    return offlineProbe(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Future<bool> Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Future<bool> Function()>(value),
    );
  }
}

String _$offlineProbeHash() => r'8fbc525b2c3b925e267b30722bd45bda078ec805';

/// The last purchase of the user. One is under way until the app shows
/// what was bought, so a double tap never buys twice or at an old price.

@ProviderFor(GardenPurchase)
final gardenPurchaseProvider = GardenPurchaseProvider._();

/// The last purchase of the user. One is under way until the app shows
/// what was bought, so a double tap never buys twice or at an old price.
final class GardenPurchaseProvider
    extends $NotifierProvider<GardenPurchase, GardenPurchaseStatus?> {
  /// The last purchase of the user. One is under way until the app shows
  /// what was bought, so a double tap never buys twice or at an old price.
  GardenPurchaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'gardenPurchaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$gardenPurchaseHash();

  @$internal
  @override
  GardenPurchase create() => GardenPurchase();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GardenPurchaseStatus? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GardenPurchaseStatus?>(value),
    );
  }
}

String _$gardenPurchaseHash() => r'c951ff1b5cbcf2e16c4386b4cd8efed5e941cbf7';

/// The last purchase of the user. One is under way until the app shows
/// what was bought, so a double tap never buys twice or at an old price.

abstract class _$GardenPurchase extends $Notifier<GardenPurchaseStatus?> {
  GardenPurchaseStatus? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<GardenPurchaseStatus?, GardenPurchaseStatus?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<GardenPurchaseStatus?, GardenPurchaseStatus?>,
              GardenPurchaseStatus?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
