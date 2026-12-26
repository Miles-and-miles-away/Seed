// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'challenge_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Loads and caches challenge template data from JSON.

@ProviderFor(challengeTemplateData)
final challengeTemplateDataProvider = ChallengeTemplateDataProvider._();

/// Loads and caches challenge template data from JSON.

final class ChallengeTemplateDataProvider
    extends
        $FunctionalProvider<
          AsyncValue<ChallengeTemplateData>,
          ChallengeTemplateData,
          FutureOr<ChallengeTemplateData>
        >
    with
        $FutureModifier<ChallengeTemplateData>,
        $FutureProvider<ChallengeTemplateData> {
  /// Loads and caches challenge template data from JSON.
  ChallengeTemplateDataProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'challengeTemplateDataProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$challengeTemplateDataHash();

  @$internal
  @override
  $FutureProviderElement<ChallengeTemplateData> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ChallengeTemplateData> create(Ref ref) {
    return challengeTemplateData(ref);
  }
}

String _$challengeTemplateDataHash() =>
    r'9f49b40d7d276f1c327ad351347794e576593801';

/// Today's challenge based on user ID and recent IDs.

@ProviderFor(todayChallenge)
final todayChallengeProvider = TodayChallengeProvider._();

/// Today's challenge based on user ID and recent IDs.

final class TodayChallengeProvider
    extends
        $FunctionalProvider<
          AsyncValue<DailyChallengeTemplate?>,
          DailyChallengeTemplate?,
          FutureOr<DailyChallengeTemplate?>
        >
    with
        $FutureModifier<DailyChallengeTemplate?>,
        $FutureProvider<DailyChallengeTemplate?> {
  /// Today's challenge based on user ID and recent IDs.
  TodayChallengeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'todayChallengeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$todayChallengeHash();

  @$internal
  @override
  $FutureProviderElement<DailyChallengeTemplate?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<DailyChallengeTemplate?> create(Ref ref) {
    return todayChallenge(ref);
  }
}

String _$todayChallengeHash() => r'd33ad22ce70818a3015976265389843341c11ad3';

/// Null action when the library failed to load or lacks the id in the
/// challenge's category, so the card falls back to naming the category.

@ProviderFor(todayChallengeAction)
final todayChallengeActionProvider = TodayChallengeActionProvider._();

/// Null action when the library failed to load or lacks the id in the
/// challenge's category, so the card falls back to naming the category.

final class TodayChallengeActionProvider
    extends
        $FunctionalProvider<
          AsyncValue<ChallengeAction?>,
          AsyncValue<ChallengeAction?>,
          AsyncValue<ChallengeAction?>
        >
    with $Provider<AsyncValue<ChallengeAction?>> {
  /// Null action when the library failed to load or lacks the id in the
  /// challenge's category, so the card falls back to naming the category.
  TodayChallengeActionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'todayChallengeActionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$todayChallengeActionHash();

  @$internal
  @override
  $ProviderElement<AsyncValue<ChallengeAction?>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<ChallengeAction?> create(Ref ref) {
    return todayChallengeAction(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<ChallengeAction?> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<ChallengeAction?>>(value),
    );
  }
}

String _$todayChallengeActionHash() =>
    r'd37443d94100e539a9d7ab7a2a2ea689279e8002';

/// Whether today's daily challenge is completed. A completion on a later
/// day, from a clock or timezone ahead, also blocks one today.

@ProviderFor(isTodayChallengeCompleted)
final isTodayChallengeCompletedProvider = IsTodayChallengeCompletedProvider._();

/// Whether today's daily challenge is completed. A completion on a later
/// day, from a clock or timezone ahead, also blocks one today.

final class IsTodayChallengeCompletedProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether today's daily challenge is completed. A completion on a later
  /// day, from a clock or timezone ahead, also blocks one today.
  IsTodayChallengeCompletedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'isTodayChallengeCompletedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$isTodayChallengeCompletedHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return isTodayChallengeCompleted(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$isTodayChallengeCompletedHash() =>
    r'd6529dfa8ce1a8bacd5cdfdaf0904272b5c91d39';

/// Current challenge streak as the user should see it.
///
/// The stored value is only corrected by the next completion, so
/// after a missed day it still holds the old streak; a completion
/// date before yesterday means the streak is already broken.

@ProviderFor(challengeStreak)
final challengeStreakProvider = ChallengeStreakProvider._();

/// Current challenge streak as the user should see it.
///
/// The stored value is only corrected by the next completion, so
/// after a missed day it still holds the old streak; a completion
/// date before yesterday means the streak is already broken.

final class ChallengeStreakProvider extends $FunctionalProvider<int, int, int>
    with $Provider<int> {
  /// Current challenge streak as the user should see it.
  ///
  /// The stored value is only corrected by the next completion, so
  /// after a missed day it still holds the old streak; a completion
  /// date before yesterday means the streak is already broken.
  ChallengeStreakProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'challengeStreakProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$challengeStreakHash();

  @$internal
  @override
  $ProviderElement<int> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int create(Ref ref) {
    return challengeStreak(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$challengeStreakHash() => r'bb80663175ad87c4f1e8e2ca6ce79e0d8fbef3eb';

/// Active multi-day challenge data. After a missed day the next log
/// starts again at day 1, so the progress shown is 0.

@ProviderFor(activeMultiDayChallenge)
final activeMultiDayChallengeProvider = ActiveMultiDayChallengeProvider._();

/// Active multi-day challenge data. After a missed day the next log
/// starts again at day 1, so the progress shown is 0.

final class ActiveMultiDayChallengeProvider
    extends
        $FunctionalProvider<
          ActiveMultiDayChallenge?,
          ActiveMultiDayChallenge?,
          ActiveMultiDayChallenge?
        >
    with $Provider<ActiveMultiDayChallenge?> {
  /// Active multi-day challenge data. After a missed day the next log
  /// starts again at day 1, so the progress shown is 0.
  ActiveMultiDayChallengeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activeMultiDayChallengeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activeMultiDayChallengeHash();

  @$internal
  @override
  $ProviderElement<ActiveMultiDayChallenge?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ActiveMultiDayChallenge? create(Ref ref) {
    return activeMultiDayChallenge(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ActiveMultiDayChallenge? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ActiveMultiDayChallenge?>(value),
    );
  }
}

String _$activeMultiDayChallengeHash() =>
    r'f69a0c92ec66f25c32a5b2d1fb36716416951e3b';

/// Session-scoped flag: has the challenge dialog been
/// shown this session?

@ProviderFor(ChallengeDialogShown)
final challengeDialogShownProvider = ChallengeDialogShownProvider._();

/// Session-scoped flag: has the challenge dialog been
/// shown this session?
final class ChallengeDialogShownProvider
    extends $NotifierProvider<ChallengeDialogShown, bool> {
  /// Session-scoped flag: has the challenge dialog been
  /// shown this session?
  ChallengeDialogShownProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'challengeDialogShownProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$challengeDialogShownHash();

  @$internal
  @override
  ChallengeDialogShown create() => ChallengeDialogShown();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$challengeDialogShownHash() =>
    r'd3ad5dd906a6fb86d34ff6ed51c7c6e8244a167e';

/// Session-scoped flag: has the challenge dialog been
/// shown this session?

abstract class _$ChallengeDialogShown extends $Notifier<bool> {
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

/// Whether the daily challenge dialog should be shown.

@ProviderFor(shouldShowChallengeDialog)
final shouldShowChallengeDialogProvider = ShouldShowChallengeDialogProvider._();

/// Whether the daily challenge dialog should be shown.

final class ShouldShowChallengeDialogProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether the daily challenge dialog should be shown.
  ShouldShowChallengeDialogProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'shouldShowChallengeDialogProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$shouldShowChallengeDialogHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return shouldShowChallengeDialog(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$shouldShowChallengeDialogHash() =>
    r'fd0664793fdce3abba7c7ae591dfc213bb098f89';

/// Notifier for multi-day challenge actions.
///
/// Kept alive: callers only `read` it, so as autoDispose it was disposed
/// while awaiting the template load and the following `state` write threw.

@ProviderFor(MultiDayChallengeNotifier)
final multiDayChallengeProvider = MultiDayChallengeNotifierProvider._();

/// Notifier for multi-day challenge actions.
///
/// Kept alive: callers only `read` it, so as autoDispose it was disposed
/// while awaiting the template load and the following `state` write threw.
final class MultiDayChallengeNotifierProvider
    extends $NotifierProvider<MultiDayChallengeNotifier, AsyncValue<void>> {
  /// Notifier for multi-day challenge actions.
  ///
  /// Kept alive: callers only `read` it, so as autoDispose it was disposed
  /// while awaiting the template load and the following `state` write threw.
  MultiDayChallengeNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'multiDayChallengeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$multiDayChallengeNotifierHash();

  @$internal
  @override
  MultiDayChallengeNotifier create() => MultiDayChallengeNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<void> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<void>>(value),
    );
  }
}

String _$multiDayChallengeNotifierHash() =>
    r'990ab997d5b7252bcbc425652aa704d1c34e0515';

/// Notifier for multi-day challenge actions.
///
/// Kept alive: callers only `read` it, so as autoDispose it was disposed
/// while awaiting the template load and the following `state` write threw.

abstract class _$MultiDayChallengeNotifier extends $Notifier<AsyncValue<void>> {
  AsyncValue<void> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>, AsyncValue<void>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, AsyncValue<void>>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
