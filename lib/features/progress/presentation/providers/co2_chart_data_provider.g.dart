// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'co2_chart_data_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Daily-points + average for the trend scatter chart.
///
/// The window is a rolling N-day range tied to the dashboard's
/// [TimePeriod] selection (7 / 30 / 90 days -- see
/// [TimePeriodRange.trendWindowDays]). Each daily summary in the
/// window contributes one point; missing days are simply absent.
/// The average is taken across days with data only -- folding in
/// implicit zeros would pull the line down for users who skip days.

@ProviderFor(co2TrendData)
final co2TrendDataProvider = Co2TrendDataFamily._();

/// Daily-points + average for the trend scatter chart.
///
/// The window is a rolling N-day range tied to the dashboard's
/// [TimePeriod] selection (7 / 30 / 90 days -- see
/// [TimePeriodRange.trendWindowDays]). Each daily summary in the
/// window contributes one point; missing days are simply absent.
/// The average is taken across days with data only -- folding in
/// implicit zeros would pull the line down for users who skip days.

final class Co2TrendDataProvider
    extends
        $FunctionalProvider<
          AsyncValue<Co2TrendData>,
          AsyncValue<Co2TrendData>,
          AsyncValue<Co2TrendData>
        >
    with $Provider<AsyncValue<Co2TrendData>> {
  /// Daily-points + average for the trend scatter chart.
  ///
  /// The window is a rolling N-day range tied to the dashboard's
  /// [TimePeriod] selection (7 / 30 / 90 days -- see
  /// [TimePeriodRange.trendWindowDays]). Each daily summary in the
  /// window contributes one point; missing days are simply absent.
  /// The average is taken across days with data only -- folding in
  /// implicit zeros would pull the line down for users who skip days.
  Co2TrendDataProvider._({
    required Co2TrendDataFamily super.from,
    required TimePeriod super.argument,
  }) : super(
         retry: null,
         name: r'co2TrendDataProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$co2TrendDataHash();

  @override
  String toString() {
    return r'co2TrendDataProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<AsyncValue<Co2TrendData>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<Co2TrendData> create(Ref ref) {
    final argument = this.argument as TimePeriod;
    return co2TrendData(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<Co2TrendData> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<Co2TrendData>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is Co2TrendDataProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$co2TrendDataHash() => r'4d1c3140e2e2dc059694a9a415ea7890b15e2ccb';

/// Daily-points + average for the trend scatter chart.
///
/// The window is a rolling N-day range tied to the dashboard's
/// [TimePeriod] selection (7 / 30 / 90 days -- see
/// [TimePeriodRange.trendWindowDays]). Each daily summary in the
/// window contributes one point; missing days are simply absent.
/// The average is taken across days with data only -- folding in
/// implicit zeros would pull the line down for users who skip days.

final class Co2TrendDataFamily extends $Family
    with $FunctionalFamilyOverride<AsyncValue<Co2TrendData>, TimePeriod> {
  Co2TrendDataFamily._()
    : super(
        retry: null,
        name: r'co2TrendDataProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Daily-points + average for the trend scatter chart.
  ///
  /// The window is a rolling N-day range tied to the dashboard's
  /// [TimePeriod] selection (7 / 30 / 90 days -- see
  /// [TimePeriodRange.trendWindowDays]). Each daily summary in the
  /// window contributes one point; missing days are simply absent.
  /// The average is taken across days with data only -- folding in
  /// implicit zeros would pull the line down for users who skip days.

  Co2TrendDataProvider call(TimePeriod period) =>
      Co2TrendDataProvider._(argument: period, from: this);

  @override
  String toString() => r'co2TrendDataProvider';
}

/// Top-N category breakdown for the donut, aggregated across daily
/// summaries in the same trend window as [co2TrendData].
///
/// Categories beyond the top [_kTopCategoryCount] roll into a single
/// "Other" slice so the donut stays legible. Unknown category keys
/// (e.g. data written by a future build that introduced a new
/// category) flow into Other rather than being dropped.

@ProviderFor(co2CategoryData)
final co2CategoryDataProvider = Co2CategoryDataFamily._();

/// Top-N category breakdown for the donut, aggregated across daily
/// summaries in the same trend window as [co2TrendData].
///
/// Categories beyond the top [_kTopCategoryCount] roll into a single
/// "Other" slice so the donut stays legible. Unknown category keys
/// (e.g. data written by a future build that introduced a new
/// category) flow into Other rather than being dropped.

final class Co2CategoryDataProvider
    extends
        $FunctionalProvider<
          AsyncValue<Co2CategoryData>,
          AsyncValue<Co2CategoryData>,
          AsyncValue<Co2CategoryData>
        >
    with $Provider<AsyncValue<Co2CategoryData>> {
  /// Top-N category breakdown for the donut, aggregated across daily
  /// summaries in the same trend window as [co2TrendData].
  ///
  /// Categories beyond the top [_kTopCategoryCount] roll into a single
  /// "Other" slice so the donut stays legible. Unknown category keys
  /// (e.g. data written by a future build that introduced a new
  /// category) flow into Other rather than being dropped.
  Co2CategoryDataProvider._({
    required Co2CategoryDataFamily super.from,
    required TimePeriod super.argument,
  }) : super(
         retry: null,
         name: r'co2CategoryDataProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$co2CategoryDataHash();

  @override
  String toString() {
    return r'co2CategoryDataProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<AsyncValue<Co2CategoryData>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<Co2CategoryData> create(Ref ref) {
    final argument = this.argument as TimePeriod;
    return co2CategoryData(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<Co2CategoryData> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<Co2CategoryData>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is Co2CategoryDataProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$co2CategoryDataHash() => r'157f860c0d5587b5ef467c110e9b31413438c74f';

/// Top-N category breakdown for the donut, aggregated across daily
/// summaries in the same trend window as [co2TrendData].
///
/// Categories beyond the top [_kTopCategoryCount] roll into a single
/// "Other" slice so the donut stays legible. Unknown category keys
/// (e.g. data written by a future build that introduced a new
/// category) flow into Other rather than being dropped.

final class Co2CategoryDataFamily extends $Family
    with $FunctionalFamilyOverride<AsyncValue<Co2CategoryData>, TimePeriod> {
  Co2CategoryDataFamily._()
    : super(
        retry: null,
        name: r'co2CategoryDataProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Top-N category breakdown for the donut, aggregated across daily
  /// summaries in the same trend window as [co2TrendData].
  ///
  /// Categories beyond the top [_kTopCategoryCount] roll into a single
  /// "Other" slice so the donut stays legible. Unknown category keys
  /// (e.g. data written by a future build that introduced a new
  /// category) flow into Other rather than being dropped.

  Co2CategoryDataProvider call(TimePeriod period) =>
      Co2CategoryDataProvider._(argument: period, from: this);

  @override
  String toString() => r'co2CategoryDataProvider';
}
