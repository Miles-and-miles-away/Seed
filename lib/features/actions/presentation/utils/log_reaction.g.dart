// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'log_reaction.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The mascot's last reaction to a log, which holds back the next one.

@ProviderFor(LastLogReaction)
final lastLogReactionProvider = LastLogReactionProvider._();

/// The mascot's last reaction to a log, which holds back the next one.
final class LastLogReactionProvider
    extends
        $NotifierProvider<
          LastLogReaction,
          ({DateTime at, MascotGesture? gesture})?
        > {
  /// The mascot's last reaction to a log, which holds back the next one.
  LastLogReactionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lastLogReactionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lastLogReactionHash();

  @$internal
  @override
  LastLogReaction create() => LastLogReaction();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(({DateTime at, MascotGesture? gesture})? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<({DateTime at, MascotGesture? gesture})?>(value),
    );
  }
}

String _$lastLogReactionHash() => r'cbab92cc54c04895d2382f7282c67b71f6e78e09';

/// The mascot's last reaction to a log, which holds back the next one.

abstract class _$LastLogReaction
    extends $Notifier<({DateTime at, MascotGesture? gesture})?> {
  ({DateTime at, MascotGesture? gesture})? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              ({DateTime at, MascotGesture? gesture})?,
              ({DateTime at, MascotGesture? gesture})?
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                ({DateTime at, MascotGesture? gesture})?,
                ({DateTime at, MascotGesture? gesture})?
              >,
              ({DateTime at, MascotGesture? gesture})?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
