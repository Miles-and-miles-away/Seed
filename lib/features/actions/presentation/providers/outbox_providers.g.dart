// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'outbox_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Actions logged without a connection, kept on this device and sent to
/// the server in one function call per batch.

@ProviderFor(ActionOutbox)
final actionOutboxProvider = ActionOutboxProvider._();

/// Actions logged without a connection, kept on this device and sent to
/// the server in one function call per batch.
final class ActionOutboxProvider
    extends $NotifierProvider<ActionOutbox, OutboxState> {
  /// Actions logged without a connection, kept on this device and sent to
  /// the server in one function call per batch.
  ActionOutboxProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'actionOutboxProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$actionOutboxHash();

  @$internal
  @override
  ActionOutbox create() => ActionOutbox();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OutboxState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OutboxState>(value),
    );
  }
}

String _$actionOutboxHash() => r'c1f84c306fabb622e3cc083abb65c714b7089a4d';

/// Actions logged without a connection, kept on this device and sent to
/// the server in one function call per batch.

abstract class _$ActionOutbox extends $Notifier<OutboxState> {
  OutboxState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<OutboxState, OutboxState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<OutboxState, OutboxState>,
              OutboxState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Adds the waiting logs to the server summaries of days [from] to [to].

@ProviderFor(summaryOverlay)
final summaryOverlayProvider = SummaryOverlayProvider._();

/// Adds the waiting logs to the server summaries of days [from] to [to].

final class SummaryOverlayProvider
    extends $FunctionalProvider<SummaryOverlay, SummaryOverlay, SummaryOverlay>
    with $Provider<SummaryOverlay> {
  /// Adds the waiting logs to the server summaries of days [from] to [to].
  SummaryOverlayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'summaryOverlayProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$summaryOverlayHash();

  @$internal
  @override
  $ProviderElement<SummaryOverlay> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SummaryOverlay create(Ref ref) {
    return summaryOverlay(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SummaryOverlay value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SummaryOverlay>(value),
    );
  }
}

String _$summaryOverlayHash() => r'582c42b388abf9a60933022512af94b61ea4ebfe';

/// The waiting logs, newest first.

@ProviderFor(waitingLogs)
final waitingLogsProvider = WaitingLogsProvider._();

/// The waiting logs, newest first.

final class WaitingLogsProvider
    extends
        $FunctionalProvider<
          List<ActionLogModel>,
          List<ActionLogModel>,
          List<ActionLogModel>
        >
    with $Provider<List<ActionLogModel>> {
  /// The waiting logs, newest first.
  WaitingLogsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'waitingLogsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$waitingLogsHash();

  @$internal
  @override
  $ProviderElement<List<ActionLogModel>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<ActionLogModel> create(Ref ref) {
    return waitingLogs(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<ActionLogModel> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<ActionLogModel>>(value),
    );
  }
}

String _$waitingLogsHash() => r'73472211b5d98c74a1f3b8871b86b6b1a1a2d33d';
