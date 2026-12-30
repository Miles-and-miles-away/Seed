// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'walkthrough_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The item Home shows next, or null. Nothing shows until the mascot exists
/// and its celebrations are done.

@ProviderFor(nextWalkthroughItem)
final nextWalkthroughItemProvider = NextWalkthroughItemProvider._();

/// The item Home shows next, or null. Nothing shows until the mascot exists
/// and its celebrations are done.

final class NextWalkthroughItemProvider
    extends
        $FunctionalProvider<
          WalkthroughItem?,
          WalkthroughItem?,
          WalkthroughItem?
        >
    with $Provider<WalkthroughItem?> {
  /// The item Home shows next, or null. Nothing shows until the mascot exists
  /// and its celebrations are done.
  NextWalkthroughItemProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nextWalkthroughItemProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nextWalkthroughItemHash();

  @$internal
  @override
  $ProviderElement<WalkthroughItem?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  WalkthroughItem? create(Ref ref) {
    return nextWalkthroughItem(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WalkthroughItem? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WalkthroughItem?>(value),
    );
  }
}

String _$nextWalkthroughItemHash() =>
    r'e992c738161714356106b2fb67409517c3c435fc';
