// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'co2_stats_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Aggregated CO2 totals for the Impact dashboard.
///
/// Computes the sum of `totalCo2Grams` across daily summaries in the
/// requested period and the equivalent previous-period total used for
/// the period-over-period comparison badge.
///
/// For [TimePeriod.allTime] we read `user.totalCo2Grams` directly
/// (already aggregated on the user doc) and treat the previous period
/// as zero-width so the comparison badge stays hidden.

@ProviderFor(co2Stats)
final co2StatsProvider = Co2StatsFamily._();

/// Aggregated CO2 totals for the Impact dashboard.
///
/// Computes the sum of `totalCo2Grams` across daily summaries in the
/// requested period and the equivalent previous-period total used for
/// the period-over-period comparison badge.
///
/// For [TimePeriod.allTime] we read `user.totalCo2Grams` directly
/// (already aggregated on the user doc) and treat the previous period
/// as zero-width so the comparison badge stays hidden.

final class Co2StatsProvider
    extends
        $FunctionalProvider<
          AsyncValue<Co2Stats>,
          AsyncValue<Co2Stats>,
          AsyncValue<Co2Stats>
        >
    with $Provider<AsyncValue<Co2Stats>> {
  /// Aggregated CO2 totals for the Impact dashboard.
  ///
  /// Computes the sum of `totalCo2Grams` across daily summaries in the
  /// requested period and the equivalent previous-period total used for
  /// the period-over-period comparison badge.
  ///
  /// For [TimePeriod.allTime] we read `user.totalCo2Grams` directly
  /// (already aggregated on the user doc) and treat the previous period
  /// as zero-width so the comparison badge stays hidden.
  Co2StatsProvider._({
    required Co2StatsFamily super.from,
    required TimePeriod super.argument,
  }) : super(
         retry: null,
         name: r'co2StatsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$co2StatsHash();

  @override
  String toString() {
    return r'co2StatsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<AsyncValue<Co2Stats>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<Co2Stats> create(Ref ref) {
    final argument = this.argument as TimePeriod;
    return co2Stats(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<Co2Stats> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<Co2Stats>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is Co2StatsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$co2StatsHash() => r'2d6b060a45fc64113f10c1f640e861d3cf7b05ce';

/// Aggregated CO2 totals for the Impact dashboard.
///
/// Computes the sum of `totalCo2Grams` across daily summaries in the
/// requested period and the equivalent previous-period total used for
/// the period-over-period comparison badge.
///
/// For [TimePeriod.allTime] we read `user.totalCo2Grams` directly
/// (already aggregated on the user doc) and treat the previous period
/// as zero-width so the comparison badge stays hidden.

final class Co2StatsFamily extends $Family
    with $FunctionalFamilyOverride<AsyncValue<Co2Stats>, TimePeriod> {
  Co2StatsFamily._()
    : super(
        retry: null,
        name: r'co2StatsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Aggregated CO2 totals for the Impact dashboard.
  ///
  /// Computes the sum of `totalCo2Grams` across daily summaries in the
  /// requested period and the equivalent previous-period total used for
  /// the period-over-period comparison badge.
  ///
  /// For [TimePeriod.allTime] we read `user.totalCo2Grams` directly
  /// (already aggregated on the user doc) and treat the previous period
  /// as zero-width so the comparison badge stays hidden.

  Co2StatsProvider call(TimePeriod period) =>
      Co2StatsProvider._(argument: period, from: this);

  @override
  String toString() => r'co2StatsProvider';
}
