// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mascot_sleep.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether it is bed time on the clock of the device.

@ProviderFor(isBedTime)
final isBedTimeProvider = IsBedTimeProvider._();

/// Whether it is bed time on the clock of the device.

final class IsBedTimeProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether it is bed time on the clock of the device.
  IsBedTimeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'isBedTimeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$isBedTimeHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return isBedTime(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$isBedTimeHash() => r'3edc49009f000d10a7025fbb27e14d073b98cdab';

/// Whether the hello to a new user or a birthday present keeps the mascot up,
/// or null while that is not known.

@ProviderFor(mascotKeptUp)
final mascotKeptUpProvider = MascotKeptUpProvider._();

/// Whether the hello to a new user or a birthday present keeps the mascot up,
/// or null while that is not known.

final class MascotKeptUpProvider
    extends $FunctionalProvider<bool?, bool?, bool?>
    with $Provider<bool?> {
  /// Whether the hello to a new user or a birthday present keeps the mascot up,
  /// or null while that is not known.
  MascotKeptUpProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'mascotKeptUpProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mascotKeptUpHash();

  @$internal
  @override
  $ProviderElement<bool?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool? create(Ref ref) {
    return mascotKeptUp(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool?>(value),
    );
  }
}

String _$mascotKeptUpHash() => r'ef6b7c7a63bbb94de0eda9e20690d5f9b980bfa2';

/// Whether the mascot is in its hammock, or null while that is not known.
///
/// At bed time it stays up only while the user is active. This lives in
/// memory, so a cold start at bed time finds the mascot in bed.

@ProviderFor(MascotAsleep)
final mascotAsleepProvider = MascotAsleepProvider._();

/// Whether the mascot is in its hammock, or null while that is not known.
///
/// At bed time it stays up only while the user is active. This lives in
/// memory, so a cold start at bed time finds the mascot in bed.
final class MascotAsleepProvider
    extends $NotifierProvider<MascotAsleep, bool?> {
  /// Whether the mascot is in its hammock, or null while that is not known.
  ///
  /// At bed time it stays up only while the user is active. This lives in
  /// memory, so a cold start at bed time finds the mascot in bed.
  MascotAsleepProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'mascotAsleepProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mascotAsleepHash();

  @$internal
  @override
  MascotAsleep create() => MascotAsleep();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool?>(value),
    );
  }
}

String _$mascotAsleepHash() => r'ebd5157642b637a769be44907e7c79bdfd4646b8';

/// Whether the mascot is in its hammock, or null while that is not known.
///
/// At bed time it stays up only while the user is active. This lives in
/// memory, so a cold start at bed time finds the mascot in bed.

abstract class _$MascotAsleep extends $Notifier<bool?> {
  bool? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool?, bool?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool?, bool?>,
              bool?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
