// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'actions_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(actionLibraryDataSource)
final actionLibraryDataSourceProvider = ActionLibraryDataSourceProvider._();

final class ActionLibraryDataSourceProvider
    extends
        $FunctionalProvider<
          ActionLibraryRemoteDataSource,
          ActionLibraryRemoteDataSource,
          ActionLibraryRemoteDataSource
        >
    with $Provider<ActionLibraryRemoteDataSource> {
  ActionLibraryDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'actionLibraryDataSourceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$actionLibraryDataSourceHash();

  @$internal
  @override
  $ProviderElement<ActionLibraryRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ActionLibraryRemoteDataSource create(Ref ref) {
    return actionLibraryDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ActionLibraryRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ActionLibraryRemoteDataSource>(
        value,
      ),
    );
  }
}

String _$actionLibraryDataSourceHash() =>
    r'255eaf6ca3a80c838fe1fabb91c8044e5c552c8b';

@ProviderFor(actionLogDataSource)
final actionLogDataSourceProvider = ActionLogDataSourceProvider._();

final class ActionLogDataSourceProvider
    extends
        $FunctionalProvider<
          ActionLogRemoteDataSource,
          ActionLogRemoteDataSource,
          ActionLogRemoteDataSource
        >
    with $Provider<ActionLogRemoteDataSource> {
  ActionLogDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'actionLogDataSourceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$actionLogDataSourceHash();

  @$internal
  @override
  $ProviderElement<ActionLogRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ActionLogRemoteDataSource create(Ref ref) {
    return actionLogDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ActionLogRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ActionLogRemoteDataSource>(value),
    );
  }
}

String _$actionLogDataSourceHash() =>
    r'a52a90701437ce2029e9acacc2fbad2b90ccd47c';

/// Kept alive: every caller only `read`s it, so as autoDispose it was
/// disposed mid-build and the `ref.watch` after its awaits threw.

@ProviderFor(actionLogRepository)
final actionLogRepositoryProvider = ActionLogRepositoryProvider._();

/// Kept alive: every caller only `read`s it, so as autoDispose it was
/// disposed mid-build and the `ref.watch` after its awaits threw.

final class ActionLogRepositoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<ActionLogRepository>,
          ActionLogRepository,
          FutureOr<ActionLogRepository>
        >
    with
        $FutureModifier<ActionLogRepository>,
        $FutureProvider<ActionLogRepository> {
  /// Kept alive: every caller only `read`s it, so as autoDispose it was
  /// disposed mid-build and the `ref.watch` after its awaits threw.
  ActionLogRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'actionLogRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$actionLogRepositoryHash();

  @$internal
  @override
  $FutureProviderElement<ActionLogRepository> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ActionLogRepository> create(Ref ref) {
    return actionLogRepository(ref);
  }
}

String _$actionLogRepositoryHash() =>
    r'74572b448056c90d877d8a184398d45318e82505';

/// Loads the active actions from the action library.
///
/// keepAlive + one-shot get: the library is read-only reference data,
/// so a persistent snapshots() listener adds overhead for no benefit.
/// Cache first, with one server read a day: a reseed shows on the start or
/// day after the one that fetches it.

@ProviderFor(actionLibrary)
final actionLibraryProvider = ActionLibraryProvider._();

/// Loads the active actions from the action library.
///
/// keepAlive + one-shot get: the library is read-only reference data,
/// so a persistent snapshots() listener adds overhead for no benefit.
/// Cache first, with one server read a day: a reseed shows on the start or
/// day after the one that fetches it.

final class ActionLibraryProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ActionModel>>,
          List<ActionModel>,
          FutureOr<List<ActionModel>>
        >
    with
        $FutureModifier<List<ActionModel>>,
        $FutureProvider<List<ActionModel>> {
  /// Loads the active actions from the action library.
  ///
  /// keepAlive + one-shot get: the library is read-only reference data,
  /// so a persistent snapshots() listener adds overhead for no benefit.
  /// Cache first, with one server read a day: a reseed shows on the start or
  /// day after the one that fetches it.
  ActionLibraryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'actionLibraryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$actionLibraryHash();

  @$internal
  @override
  $FutureProviderElement<List<ActionModel>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ActionModel>> create(Ref ref) {
    return actionLibrary(ref);
  }
}

String _$actionLibraryHash() => r'db6dc522bb4ab3c15688f96693ecd76c1dd352e6';

/// How many pages of history the user has requested.

@ProviderFor(ActionHistoryPages)
final actionHistoryPagesProvider = ActionHistoryPagesProvider._();

/// How many pages of history the user has requested.
final class ActionHistoryPagesProvider
    extends $NotifierProvider<ActionHistoryPages, int> {
  /// How many pages of history the user has requested.
  ActionHistoryPagesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'actionHistoryPagesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$actionHistoryPagesHash();

  @$internal
  @override
  ActionHistoryPages create() => ActionHistoryPages();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$actionHistoryPagesHash() =>
    r'461c607ba2f7c2c7206405bda37858772601d302';

/// How many pages of history the user has requested.

abstract class _$ActionHistoryPages extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Watches action logs for the current user, bounded to the requested
/// number of history pages (the log grows forever; streaming it whole
/// scales cost and memory with user loyalty).

@ProviderFor(userActionLogs)
final userActionLogsProvider = UserActionLogsProvider._();

/// Watches action logs for the current user, bounded to the requested
/// number of history pages (the log grows forever; streaming it whole
/// scales cost and memory with user loyalty).

final class UserActionLogsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ActionLogModel>>,
          List<ActionLogModel>,
          Stream<List<ActionLogModel>>
        >
    with
        $FutureModifier<List<ActionLogModel>>,
        $StreamProvider<List<ActionLogModel>> {
  /// Watches action logs for the current user, bounded to the requested
  /// number of history pages (the log grows forever; streaming it whole
  /// scales cost and memory with user loyalty).
  UserActionLogsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'userActionLogsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$userActionLogsHash();

  @$internal
  @override
  $StreamProviderElement<List<ActionLogModel>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<ActionLogModel>> create(Ref ref) {
    return userActionLogs(ref);
  }
}

String _$userActionLogsHash() => r'5a62cb7fd475f22ba42bcd41f5734c4189f6a2b2';

/// The library actions behind the latest logs, newest first. Read once per
/// visit, so a log does not move the tiles under the user's finger.

@ProviderFor(recentActions)
final recentActionsProvider = RecentActionsProvider._();

/// The library actions behind the latest logs, newest first. Read once per
/// visit, so a log does not move the tiles under the user's finger.

final class RecentActionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ActionModel>>,
          List<ActionModel>,
          FutureOr<List<ActionModel>>
        >
    with
        $FutureModifier<List<ActionModel>>,
        $FutureProvider<List<ActionModel>> {
  /// The library actions behind the latest logs, newest first. Read once per
  /// visit, so a log does not move the tiles under the user's finger.
  RecentActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recentActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recentActionsHash();

  @$internal
  @override
  $FutureProviderElement<List<ActionModel>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ActionModel>> create(Ref ref) {
    return recentActions(ref);
  }
}

String _$recentActionsHash() => r'0b9fff7e5ef4dcbc7fc1c69fc8064130f30764be';

/// Currently selected action category for filtering.
/// Null means "All" categories.

@ProviderFor(SelectedCategory)
final selectedCategoryProvider = SelectedCategoryProvider._();

/// Currently selected action category for filtering.
/// Null means "All" categories.
final class SelectedCategoryProvider
    extends $NotifierProvider<SelectedCategory, ActionCategory?> {
  /// Currently selected action category for filtering.
  /// Null means "All" categories.
  SelectedCategoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'selectedCategoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$selectedCategoryHash();

  @$internal
  @override
  SelectedCategory create() => SelectedCategory();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ActionCategory? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ActionCategory?>(value),
    );
  }
}

String _$selectedCategoryHash() => r'2e71491f4852b087bc7cafab5eb6431a4376232a';

/// Currently selected action category for filtering.
/// Null means "All" categories.

abstract class _$SelectedCategory extends $Notifier<ActionCategory?> {
  ActionCategory? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ActionCategory?, ActionCategory?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ActionCategory?, ActionCategory?>,
              ActionCategory?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Search query for filtering actions.

@ProviderFor(ActionSearchQuery)
final actionSearchQueryProvider = ActionSearchQueryProvider._();

/// Search query for filtering actions.
final class ActionSearchQueryProvider
    extends $NotifierProvider<ActionSearchQuery, String> {
  /// Search query for filtering actions.
  ActionSearchQueryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'actionSearchQueryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$actionSearchQueryHash();

  @$internal
  @override
  ActionSearchQuery create() => ActionSearchQuery();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$actionSearchQueryHash() => r'b8c857e6a68e9b3e2c8919a9aa1d6b86e8b68f67';

/// Search query for filtering actions.

abstract class _$ActionSearchQuery extends $Notifier<String> {
  String build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String, String>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String, String>,
              String,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// One shuffle per Log Action visit, redrawn when Shuffle is picked.

@ProviderFor(actionShuffleSeed)
final actionShuffleSeedProvider = ActionShuffleSeedProvider._();

/// One shuffle per Log Action visit, redrawn when Shuffle is picked.

final class ActionShuffleSeedProvider extends $FunctionalProvider<int, int, int>
    with $Provider<int> {
  /// One shuffle per Log Action visit, redrawn when Shuffle is picked.
  ActionShuffleSeedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'actionShuffleSeedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$actionShuffleSeedHash();

  @$internal
  @override
  $ProviderElement<int> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int create(Ref ref) {
    return actionShuffleSeed(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$actionShuffleSeedHash() => r'4f8e6b6b081b78e708bc06e6a38f8d34aa03de1a';

/// Ranks the whole library so relative order holds as filters change.

@ProviderFor(actionShuffleRank)
final actionShuffleRankProvider = ActionShuffleRankProvider._();

/// Ranks the whole library so relative order holds as filters change.

final class ActionShuffleRankProvider
    extends
        $FunctionalProvider<
          Map<String, int>,
          Map<String, int>,
          Map<String, int>
        >
    with $Provider<Map<String, int>> {
  /// Ranks the whole library so relative order holds as filters change.
  ActionShuffleRankProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'actionShuffleRankProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$actionShuffleRankHash();

  @$internal
  @override
  $ProviderElement<Map<String, int>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Map<String, int> create(Ref ref) {
    return actionShuffleRank(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, int> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, int>>(value),
    );
  }
}

String _$actionShuffleRankHash() => r'28abe16bdbc0a560b7054c0505883d906a697f1a';

/// The Log Action sort for this app session, reset per signed-in user.

@ProviderFor(SelectedSortOption)
final selectedSortOptionProvider = SelectedSortOptionProvider._();

/// The Log Action sort for this app session, reset per signed-in user.
final class SelectedSortOptionProvider
    extends $NotifierProvider<SelectedSortOption, ActionSortOption> {
  /// The Log Action sort for this app session, reset per signed-in user.
  SelectedSortOptionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'selectedSortOptionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$selectedSortOptionHash();

  @$internal
  @override
  SelectedSortOption create() => SelectedSortOption();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ActionSortOption value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ActionSortOption>(value),
    );
  }
}

String _$selectedSortOptionHash() =>
    r'26c4353a0e5f5c7f80e8922f7a12480e0ac0ae9a';

/// The Log Action sort for this app session, reset per signed-in user.

abstract class _$SelectedSortOption extends $Notifier<ActionSortOption> {
  ActionSortOption build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ActionSortOption, ActionSortOption>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ActionSortOption, ActionSortOption>,
              ActionSortOption,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The daily challenge's action, shown first for this Log Action visit.

@ProviderFor(PinnedActionId)
final pinnedActionIdProvider = PinnedActionIdProvider._();

/// The daily challenge's action, shown first for this Log Action visit.
final class PinnedActionIdProvider
    extends $NotifierProvider<PinnedActionId, String?> {
  /// The daily challenge's action, shown first for this Log Action visit.
  PinnedActionIdProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pinnedActionIdProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pinnedActionIdHash();

  @$internal
  @override
  PinnedActionId create() => PinnedActionId();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$pinnedActionIdHash() => r'136c91887856b239aae180a56b00d47d2140dea9';

/// The daily challenge's action, shown first for this Log Action visit.

abstract class _$PinnedActionId extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Selected SDG for filtering actions.
/// Null means "All" SDGs.

@ProviderFor(SelectedSdgFilter)
final selectedSdgFilterProvider = SelectedSdgFilterProvider._();

/// Selected SDG for filtering actions.
/// Null means "All" SDGs.
final class SelectedSdgFilterProvider
    extends $NotifierProvider<SelectedSdgFilter, int?> {
  /// Selected SDG for filtering actions.
  /// Null means "All" SDGs.
  SelectedSdgFilterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'selectedSdgFilterProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$selectedSdgFilterHash();

  @$internal
  @override
  SelectedSdgFilter create() => SelectedSdgFilter();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int?>(value),
    );
  }
}

String _$selectedSdgFilterHash() => r'0332b8af7aa6bfb7ba1651a580ee2eabdff6e43a';

/// Selected SDG for filtering actions.
/// Null means "All" SDGs.

abstract class _$SelectedSdgFilter extends $Notifier<int?> {
  int? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int?, int?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int?, int?>,
              int?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// One-shot fetch of the logs for a single calendar day (used by the
/// calendar's day-detail sheet; a range query instead of streaming
/// the whole history).

@ProviderFor(actionsForDay)
final actionsForDayProvider = ActionsForDayFamily._();

/// One-shot fetch of the logs for a single calendar day (used by the
/// calendar's day-detail sheet; a range query instead of streaming
/// the whole history).

final class ActionsForDayProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ActionLogModel>>,
          List<ActionLogModel>,
          FutureOr<List<ActionLogModel>>
        >
    with
        $FutureModifier<List<ActionLogModel>>,
        $FutureProvider<List<ActionLogModel>> {
  /// One-shot fetch of the logs for a single calendar day (used by the
  /// calendar's day-detail sheet; a range query instead of streaming
  /// the whole history).
  ActionsForDayProvider._({
    required ActionsForDayFamily super.from,
    required DateTime super.argument,
  }) : super(
         retry: null,
         name: r'actionsForDayProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$actionsForDayHash();

  @override
  String toString() {
    return r'actionsForDayProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<ActionLogModel>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ActionLogModel>> create(Ref ref) {
    final argument = this.argument as DateTime;
    return actionsForDay(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ActionsForDayProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$actionsForDayHash() => r'32e706c4c1ef52ecb419853d6bd1585301d86af4';

/// One-shot fetch of the logs for a single calendar day (used by the
/// calendar's day-detail sheet; a range query instead of streaming
/// the whole history).

final class ActionsForDayFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<ActionLogModel>>, DateTime> {
  ActionsForDayFamily._()
    : super(
        retry: null,
        name: r'actionsForDayProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One-shot fetch of the logs for a single calendar day (used by the
  /// calendar's day-detail sheet; a range query instead of streaming
  /// the whole history).

  ActionsForDayProvider call(DateTime day) =>
      ActionsForDayProvider._(argument: day, from: this);

  @override
  String toString() => r'actionsForDayProvider';
}

/// Streams today's action logs for the current user via a day-range
/// query (bounded reads; stays live as new actions land).
///
/// Invalidated at midnight by dayChangeProvider so the captured day
/// rolls over.

@ProviderFor(todayActions)
final todayActionsProvider = TodayActionsProvider._();

/// Streams today's action logs for the current user via a day-range
/// query (bounded reads; stays live as new actions land).
///
/// Invalidated at midnight by dayChangeProvider so the captured day
/// rolls over.

final class TodayActionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ActionLogModel>>,
          List<ActionLogModel>,
          Stream<List<ActionLogModel>>
        >
    with
        $FutureModifier<List<ActionLogModel>>,
        $StreamProvider<List<ActionLogModel>> {
  /// Streams today's action logs for the current user via a day-range
  /// query (bounded reads; stays live as new actions land).
  ///
  /// Invalidated at midnight by dayChangeProvider so the captured day
  /// rolls over.
  TodayActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'todayActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$todayActionsHash();

  @$internal
  @override
  $StreamProviderElement<List<ActionLogModel>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<ActionLogModel>> create(Ref ref) {
    return todayActions(ref);
  }
}

String _$todayActionsHash() => r'25a6e894a696184d7b7eabda225372285a7b729e';

/// Filtered actions (category, SDG, search) -- no sort.
/// Separated so that changing sort doesn't re-filter.

@ProviderFor(baseFilteredActions)
final baseFilteredActionsProvider = BaseFilteredActionsProvider._();

/// Filtered actions (category, SDG, search) -- no sort.
/// Separated so that changing sort doesn't re-filter.

final class BaseFilteredActionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ActionModel>>,
          AsyncValue<List<ActionModel>>,
          AsyncValue<List<ActionModel>>
        >
    with $Provider<AsyncValue<List<ActionModel>>> {
  /// Filtered actions (category, SDG, search) -- no sort.
  /// Separated so that changing sort doesn't re-filter.
  BaseFilteredActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'baseFilteredActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$baseFilteredActionsHash();

  @$internal
  @override
  $ProviderElement<AsyncValue<List<ActionModel>>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<List<ActionModel>> create(Ref ref) {
    return baseFilteredActions(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<List<ActionModel>> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<List<ActionModel>>>(
        value,
      ),
    );
  }
}

String _$baseFilteredActionsHash() =>
    r'03ab42fcf30840d1a5dc2f766576df151cb725c1';

/// Sorts baseFilteredActions, kept separate so a sort change does not re-filter.

@ProviderFor(filteredActions)
final filteredActionsProvider = FilteredActionsProvider._();

/// Sorts baseFilteredActions, kept separate so a sort change does not re-filter.

final class FilteredActionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ActionModel>>,
          AsyncValue<List<ActionModel>>,
          AsyncValue<List<ActionModel>>
        >
    with $Provider<AsyncValue<List<ActionModel>>> {
  /// Sorts baseFilteredActions, kept separate so a sort change does not re-filter.
  FilteredActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'filteredActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$filteredActionsHash();

  @$internal
  @override
  $ProviderElement<AsyncValue<List<ActionModel>>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<List<ActionModel>> create(Ref ref) {
    return filteredActions(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<List<ActionModel>> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<List<ActionModel>>>(
        value,
      ),
    );
  }
}

String _$filteredActionsHash() => r'62d37b3e8130d0cd5b5770cffc8ba1a19e6acfee';

/// Notifier that handles logging actions.
///
/// Kept alive: nothing watches it, so as autoDispose it was disposed
/// mid-log, silently skipping the stats invalidation and the error state.

@ProviderFor(ActionLogNotifier)
final actionLogProvider = ActionLogNotifierProvider._();

/// Notifier that handles logging actions.
///
/// Kept alive: nothing watches it, so as autoDispose it was disposed
/// mid-log, silently skipping the stats invalidation and the error state.
final class ActionLogNotifierProvider
    extends $NotifierProvider<ActionLogNotifier, AsyncValue<ActionLogResult?>> {
  /// Notifier that handles logging actions.
  ///
  /// Kept alive: nothing watches it, so as autoDispose it was disposed
  /// mid-log, silently skipping the stats invalidation and the error state.
  ActionLogNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'actionLogProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$actionLogNotifierHash();

  @$internal
  @override
  ActionLogNotifier create() => ActionLogNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<ActionLogResult?> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<ActionLogResult?>>(value),
    );
  }
}

String _$actionLogNotifierHash() => r'd51224aac054458f51e803c4dac2510a1ddc35a9';

/// Notifier that handles logging actions.
///
/// Kept alive: nothing watches it, so as autoDispose it was disposed
/// mid-log, silently skipping the stats invalidation and the error state.

abstract class _$ActionLogNotifier
    extends $Notifier<AsyncValue<ActionLogResult?>> {
  AsyncValue<ActionLogResult?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<ActionLogResult?>, AsyncValue<ActionLogResult?>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<ActionLogResult?>,
                AsyncValue<ActionLogResult?>
              >,
              AsyncValue<ActionLogResult?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
