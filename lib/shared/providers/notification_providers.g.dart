// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provider for the NotificationService singleton.

@ProviderFor(notificationService)
final notificationServiceProvider = NotificationServiceProvider._();

/// Provider for the NotificationService singleton.

final class NotificationServiceProvider
    extends
        $FunctionalProvider<
          NotificationService,
          NotificationService,
          NotificationService
        >
    with $Provider<NotificationService> {
  /// Provider for the NotificationService singleton.
  NotificationServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationServiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationServiceHash();

  @$internal
  @override
  $ProviderElement<NotificationService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NotificationService create(Ref ref) {
    return notificationService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationService>(value),
    );
  }
}

String _$notificationServiceHash() =>
    r'97ab8da2c4bf2b9340df306858ee0a49b5799c6d';

/// Provider for the FCMService singleton.

@ProviderFor(fcmService)
final fcmServiceProvider = FcmServiceProvider._();

/// Provider for the FCMService singleton.

final class FcmServiceProvider
    extends $FunctionalProvider<FCMService, FCMService, FCMService>
    with $Provider<FCMService> {
  /// Provider for the FCMService singleton.
  FcmServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'fcmServiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$fcmServiceHash();

  @$internal
  @override
  $ProviderElement<FCMService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FCMService create(Ref ref) {
    return fcmService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FCMService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FCMService>(value),
    );
  }
}

String _$fcmServiceHash() => r'ee96047a03c23756073a596e4080dd0c835cda88';

/// Whether Home has had time to settle after the app started.

@ProviderFor(StartupSettled)
final startupSettledProvider = StartupSettledProvider._();

/// Whether Home has had time to settle after the app started.
final class StartupSettledProvider
    extends $NotifierProvider<StartupSettled, bool> {
  /// Whether Home has had time to settle after the app started.
  StartupSettledProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'startupSettledProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$startupSettledHash();

  @$internal
  @override
  StartupSettled create() => StartupSettled();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$startupSettledHash() => r'5e2a4802dcd9d1067797c3059c4a06e263d14111';

/// Whether Home has had time to settle after the app started.

abstract class _$StartupSettled extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Keeps the pending reminders in step with the settings, today's
/// challenge and logs, and the app language. Kept alive from SeedApp,
/// and rebuilt on resume in case the time zone changed.
///
/// The daily challenge reminders come first; action reminders fill what
/// is left of the OS limit, soonest first, so many of them reach fewer
/// days ahead.

@ProviderFor(reminderScheduler)
final reminderSchedulerProvider = ReminderSchedulerProvider._();

/// Keeps the pending reminders in step with the settings, today's
/// challenge and logs, and the app language. Kept alive from SeedApp,
/// and rebuilt on resume in case the time zone changed.
///
/// The daily challenge reminders come first; action reminders fill what
/// is left of the OS limit, soonest first, so many of them reach fewer
/// days ahead.

final class ReminderSchedulerProvider
    extends $FunctionalProvider<AsyncValue<void>, void, FutureOr<void>>
    with $FutureModifier<void>, $FutureProvider<void> {
  /// Keeps the pending reminders in step with the settings, today's
  /// challenge and logs, and the app language. Kept alive from SeedApp,
  /// and rebuilt on resume in case the time zone changed.
  ///
  /// The daily challenge reminders come first; action reminders fill what
  /// is left of the OS limit, soonest first, so many of them reach fewer
  /// days ahead.
  ReminderSchedulerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reminderSchedulerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reminderSchedulerHash();

  @$internal
  @override
  $FutureProviderElement<void> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<void> create(Ref ref) {
    return reminderScheduler(ref);
  }
}

String _$reminderSchedulerHash() => r'2e63691e583291faa12bb1e44b90afcfbb5cc603';

/// Whether the OS lets this app post notifications, or null until it
/// has asked the user. Rechecked on resume since the user changes it in
/// the OS settings.

@ProviderFor(notificationPermissionStatus)
final notificationPermissionStatusProvider =
    NotificationPermissionStatusProvider._();

/// Whether the OS lets this app post notifications, or null until it
/// has asked the user. Rechecked on resume since the user changes it in
/// the OS settings.

final class NotificationPermissionStatusProvider
    extends $FunctionalProvider<AsyncValue<bool?>, bool?, FutureOr<bool?>>
    with $FutureModifier<bool?>, $FutureProvider<bool?> {
  /// Whether the OS lets this app post notifications, or null until it
  /// has asked the user. Rechecked on resume since the user changes it in
  /// the OS settings.
  NotificationPermissionStatusProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationPermissionStatusProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationPermissionStatusHash();

  @$internal
  @override
  $FutureProviderElement<bool?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool?> create(Ref ref) {
    return notificationPermissionStatus(ref);
  }
}

String _$notificationPermissionStatusHash() =>
    r'97297fb9be9f8883deab6daddf197302593fb8b9';
