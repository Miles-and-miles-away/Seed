// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'progress_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(progressRepository)
final progressRepositoryProvider = ProgressRepositoryProvider._();

final class ProgressRepositoryProvider
    extends
        $FunctionalProvider<
          ProgressRepository,
          ProgressRepository,
          ProgressRepository
        >
    with $Provider<ProgressRepository> {
  ProgressRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'progressRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$progressRepositoryHash();

  @$internal
  @override
  $ProviderElement<ProgressRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ProgressRepository create(Ref ref) {
    return progressRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProgressRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProgressRepository>(value),
    );
  }
}

String _$progressRepositoryHash() =>
    r'58097b6b532cb3efac51e480cb25f5f0cda6c002';

/// Loads and caches impact equivalency metadata (conversion factors
/// and source URLs) from the bundled JSON asset. Cached for the
/// lifetime of the app -- factors are static scientific constants.

@ProviderFor(impactEquivalenciesData)
final impactEquivalenciesDataProvider = ImpactEquivalenciesDataProvider._();

/// Loads and caches impact equivalency metadata (conversion factors
/// and source URLs) from the bundled JSON asset. Cached for the
/// lifetime of the app -- factors are static scientific constants.

final class ImpactEquivalenciesDataProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<EquivalencyMetadata>>,
          List<EquivalencyMetadata>,
          FutureOr<List<EquivalencyMetadata>>
        >
    with
        $FutureModifier<List<EquivalencyMetadata>>,
        $FutureProvider<List<EquivalencyMetadata>> {
  /// Loads and caches impact equivalency metadata (conversion factors
  /// and source URLs) from the bundled JSON asset. Cached for the
  /// lifetime of the app -- factors are static scientific constants.
  ImpactEquivalenciesDataProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'impactEquivalenciesDataProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$impactEquivalenciesDataHash();

  @$internal
  @override
  $FutureProviderElement<List<EquivalencyMetadata>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<EquivalencyMetadata>> create(Ref ref) {
    return impactEquivalenciesData(ref);
  }
}

String _$impactEquivalenciesDataHash() =>
    r'cb3716f2bff898e31491b195a97a1f6b868f8a99';

/// The server's summaries of one month, live.
///
/// Built without the waiting logs, so a log does not restart the listener.
/// Keyed by account, so no account sees the days of another.

@ProviderFor(serverMonthSummaries)
final serverMonthSummariesProvider = ServerMonthSummariesFamily._();

/// The server's summaries of one month, live.
///
/// Built without the waiting logs, so a log does not restart the listener.
/// Keyed by account, so no account sees the days of another.

final class ServerMonthSummariesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<DailySummaryModel>>,
          List<DailySummaryModel>,
          Stream<List<DailySummaryModel>>
        >
    with
        $FutureModifier<List<DailySummaryModel>>,
        $StreamProvider<List<DailySummaryModel>> {
  /// The server's summaries of one month, live.
  ///
  /// Built without the waiting logs, so a log does not restart the listener.
  /// Keyed by account, so no account sees the days of another.
  ServerMonthSummariesProvider._({
    required ServerMonthSummariesFamily super.from,
    required (String, DateTime) super.argument,
  }) : super(
         retry: null,
         name: r'serverMonthSummariesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$serverMonthSummariesHash();

  @override
  String toString() {
    return r'serverMonthSummariesProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $StreamProviderElement<List<DailySummaryModel>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<DailySummaryModel>> create(Ref ref) {
    final argument = this.argument as (String, DateTime);
    return serverMonthSummaries(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is ServerMonthSummariesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$serverMonthSummariesHash() =>
    r'58df238a6367b88c99043d09ada018b038e60d66';

/// The server's summaries of one month, live.
///
/// Built without the waiting logs, so a log does not restart the listener.
/// Keyed by account, so no account sees the days of another.

final class ServerMonthSummariesFamily extends $Family
    with
        $FunctionalFamilyOverride<
          Stream<List<DailySummaryModel>>,
          (String, DateTime)
        > {
  ServerMonthSummariesFamily._()
    : super(
        retry: null,
        name: r'serverMonthSummariesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The server's summaries of one month, live.
  ///
  /// Built without the waiting logs, so a log does not restart the listener.
  /// Keyed by account, so no account sees the days of another.

  ServerMonthSummariesProvider call(String userId, DateTime month) =>
      ServerMonthSummariesProvider._(argument: (userId, month), from: this);

  @override
  String toString() => r'serverMonthSummariesProvider';
}

/// The summaries of one month, with the logs that wait on this device.

@ProviderFor(monthSummaries)
final monthSummariesProvider = MonthSummariesFamily._();

/// The summaries of one month, with the logs that wait on this device.

final class MonthSummariesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<DailySummaryModel>>,
          AsyncValue<List<DailySummaryModel>>,
          AsyncValue<List<DailySummaryModel>>
        >
    with $Provider<AsyncValue<List<DailySummaryModel>>> {
  /// The summaries of one month, with the logs that wait on this device.
  MonthSummariesProvider._({
    required MonthSummariesFamily super.from,
    required DateTime super.argument,
  }) : super(
         retry: null,
         name: r'monthSummariesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$monthSummariesHash();

  @override
  String toString() {
    return r'monthSummariesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<AsyncValue<List<DailySummaryModel>>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<List<DailySummaryModel>> create(Ref ref) {
    final argument = this.argument as DateTime;
    return monthSummaries(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<List<DailySummaryModel>> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<List<DailySummaryModel>>>(
        value,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is MonthSummariesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$monthSummariesHash() => r'5fd9ed1487df762a6be601234bbd0d70de07e350';

/// The summaries of one month, with the logs that wait on this device.

final class MonthSummariesFamily extends $Family
    with
        $FunctionalFamilyOverride<
          AsyncValue<List<DailySummaryModel>>,
          DateTime
        > {
  MonthSummariesFamily._()
    : super(
        retry: null,
        name: r'monthSummariesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The summaries of one month, with the logs that wait on this device.

  MonthSummariesProvider call(DateTime month) =>
      MonthSummariesProvider._(argument: month, from: this);

  @override
  String toString() => r'monthSummariesProvider';
}

/// All summaries of the months that the Impact page shows for [period],
/// out of the same month listeners as the calendar; dayChangeProvider
/// invalidates it at midnight.

@ProviderFor(impactSummaries)
final impactSummariesProvider = ImpactSummariesFamily._();

/// All summaries of the months that the Impact page shows for [period],
/// out of the same month listeners as the calendar; dayChangeProvider
/// invalidates it at midnight.

final class ImpactSummariesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<DailySummaryModel>>,
          AsyncValue<List<DailySummaryModel>>,
          AsyncValue<List<DailySummaryModel>>
        >
    with $Provider<AsyncValue<List<DailySummaryModel>>> {
  /// All summaries of the months that the Impact page shows for [period],
  /// out of the same month listeners as the calendar; dayChangeProvider
  /// invalidates it at midnight.
  ImpactSummariesProvider._({
    required ImpactSummariesFamily super.from,
    required TimePeriod super.argument,
  }) : super(
         retry: null,
         name: r'impactSummariesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$impactSummariesHash();

  @override
  String toString() {
    return r'impactSummariesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<AsyncValue<List<DailySummaryModel>>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<List<DailySummaryModel>> create(Ref ref) {
    final argument = this.argument as TimePeriod;
    return impactSummaries(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<List<DailySummaryModel>> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<List<DailySummaryModel>>>(
        value,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ImpactSummariesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$impactSummariesHash() => r'b1b196976b33b4c141f58cf9c254e6c1e988eac9';

/// All summaries of the months that the Impact page shows for [period],
/// out of the same month listeners as the calendar; dayChangeProvider
/// invalidates it at midnight.

final class ImpactSummariesFamily extends $Family
    with
        $FunctionalFamilyOverride<
          AsyncValue<List<DailySummaryModel>>,
          TimePeriod
        > {
  ImpactSummariesFamily._()
    : super(
        retry: null,
        name: r'impactSummariesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// All summaries of the months that the Impact page shows for [period],
  /// out of the same month listeners as the calendar; dayChangeProvider
  /// invalidates it at midnight.

  ImpactSummariesProvider call(TimePeriod period) =>
      ImpactSummariesProvider._(argument: period, from: this);

  @override
  String toString() => r'impactSummariesProvider';
}

/// Today's summary for the Rainbow Sun visualization, out of the same
/// month as the calendar; dayChangeProvider invalidates it at midnight.

@ProviderFor(todaySummary)
final todaySummaryProvider = TodaySummaryProvider._();

/// Today's summary for the Rainbow Sun visualization, out of the same
/// month as the calendar; dayChangeProvider invalidates it at midnight.

final class TodaySummaryProvider
    extends
        $FunctionalProvider<
          AsyncValue<DailySummaryModel?>,
          AsyncValue<DailySummaryModel?>,
          AsyncValue<DailySummaryModel?>
        >
    with $Provider<AsyncValue<DailySummaryModel?>> {
  /// Today's summary for the Rainbow Sun visualization, out of the same
  /// month as the calendar; dayChangeProvider invalidates it at midnight.
  TodaySummaryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'todaySummaryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$todaySummaryHash();

  @$internal
  @override
  $ProviderElement<AsyncValue<DailySummaryModel?>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<DailySummaryModel?> create(Ref ref) {
    return todaySummary(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<DailySummaryModel?> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<DailySummaryModel?>>(
        value,
      ),
    );
  }
}

String _$todaySummaryHash() => r'3d7a9352d00cd513e1cb1f058573421e75af4422';

/// User's daily goal target from their profile.

@ProviderFor(dailyGoalTarget)
final dailyGoalTargetProvider = DailyGoalTargetProvider._();

/// User's daily goal target from their profile.

final class DailyGoalTargetProvider
    extends $FunctionalProvider<int?, int?, int?>
    with $Provider<int?> {
  /// User's daily goal target from their profile.
  DailyGoalTargetProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dailyGoalTargetProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dailyGoalTargetHash();

  @$internal
  @override
  $ProviderElement<int?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int? create(Ref ref) {
    return dailyGoalTarget(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int?>(value),
    );
  }
}

String _$dailyGoalTargetHash() => r'b0aa8c19aa93ace7fcee6f73b9d2123c46c096c5';

/// The daily goal target in effect: the user's own, else the default.

@ProviderFor(effectiveDailyGoalTarget)
final effectiveDailyGoalTargetProvider = EffectiveDailyGoalTargetProvider._();

/// The daily goal target in effect: the user's own, else the default.

final class EffectiveDailyGoalTargetProvider
    extends $FunctionalProvider<int, int, int>
    with $Provider<int> {
  /// The daily goal target in effect: the user's own, else the default.
  EffectiveDailyGoalTargetProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'effectiveDailyGoalTargetProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$effectiveDailyGoalTargetHash();

  @$internal
  @override
  $ProviderElement<int> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int create(Ref ref) {
    return effectiveDailyGoalTarget(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$effectiveDailyGoalTargetHash() =>
    r'cbe0375b6b14fc1fb0d4ae8fac77ace9b4b7b03b';

/// Whether the user needs to set up their daily goal target.

@ProviderFor(needsDailyTargetSetup)
final needsDailyTargetSetupProvider = NeedsDailyTargetSetupProvider._();

/// Whether the user needs to set up their daily goal target.

final class NeedsDailyTargetSetupProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether the user needs to set up their daily goal target.
  NeedsDailyTargetSetupProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'needsDailyTargetSetupProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$needsDailyTargetSetupHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return needsDailyTargetSetup(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$needsDailyTargetSetupHash() =>
    r'396ab74d05b5178ba75d1e1e45bed1296dec1186';

/// Currently selected month for the calendar view.

@ProviderFor(SelectedMonth)
final selectedMonthProvider = SelectedMonthProvider._();

/// Currently selected month for the calendar view.
final class SelectedMonthProvider
    extends $NotifierProvider<SelectedMonth, DateTime> {
  /// Currently selected month for the calendar view.
  SelectedMonthProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'selectedMonthProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$selectedMonthHash();

  @$internal
  @override
  SelectedMonth create() => SelectedMonth();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime>(value),
    );
  }
}

String _$selectedMonthHash() => r'b0fb5b5d52e66a0b6911f5fcc0ae0c9dbe88055a';

/// Currently selected month for the calendar view.

abstract class _$SelectedMonth extends $Notifier<DateTime> {
  DateTime build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DateTime, DateTime>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DateTime, DateTime>,
              DateTime,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Calendar data for the selected month; dayChangeProvider invalidates it
/// at midnight.

@ProviderFor(monthCalendarData)
final monthCalendarDataProvider = MonthCalendarDataProvider._();

/// Calendar data for the selected month; dayChangeProvider invalidates it
/// at midnight.

final class MonthCalendarDataProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<CalendarDayData>>,
          AsyncValue<List<CalendarDayData>>,
          AsyncValue<List<CalendarDayData>>
        >
    with $Provider<AsyncValue<List<CalendarDayData>>> {
  /// Calendar data for the selected month; dayChangeProvider invalidates it
  /// at midnight.
  MonthCalendarDataProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'monthCalendarDataProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$monthCalendarDataHash();

  @$internal
  @override
  $ProviderElement<AsyncValue<List<CalendarDayData>>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<List<CalendarDayData>> create(Ref ref) {
    return monthCalendarData(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<List<CalendarDayData>> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<List<CalendarDayData>>>(
        value,
      ),
    );
  }
}

String _$monthCalendarDataHash() => r'a795d3a3003657e94d3bdd2353614055ef18a341';

/// Notifier to save the daily goal target.

@ProviderFor(DailyTargetNotifier)
final dailyTargetProvider = DailyTargetNotifierProvider._();

/// Notifier to save the daily goal target.
final class DailyTargetNotifierProvider
    extends $NotifierProvider<DailyTargetNotifier, AsyncValue<void>> {
  /// Notifier to save the daily goal target.
  DailyTargetNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dailyTargetProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dailyTargetNotifierHash();

  @$internal
  @override
  DailyTargetNotifier create() => DailyTargetNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<void> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<void>>(value),
    );
  }
}

String _$dailyTargetNotifierHash() =>
    r'7df191488d27a38d5b60cd2fdb1781a1892baecd';

/// Notifier to save the daily goal target.

abstract class _$DailyTargetNotifier extends $Notifier<AsyncValue<void>> {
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
