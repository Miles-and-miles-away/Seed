import 'dart:math';

import 'package:seed_app/features/transport/data/models/journey_leg_model.dart';
import 'package:seed_app/features/transport/data/models/transport_mode_model.dart';
import 'package:seed_app/features/transport/domain/services/flight_band.dart';
import 'package:seed_app/shared/domain/carbon_comparison.dart';

/// Pure CO2e arithmetic for transport journeys.
///
/// Results become points only when the user banks a lower-carbon
/// choice through `bankChoice`; the arithmetic here awards nothing.
class TransportCalculator {
  const TransportCalculator._();

  /// CO2e grams for a single leg.
  ///
  /// Per-vehicle modes divide the vehicle factor by occupants,
  /// clamped to 1..[TransportMode.maxOccupants]. Throws
  /// [ArgumentError] on negative distance.
  static double legCo2eGrams(TransportMode mode, JourneyLeg leg) {
    if (leg.distanceKm < 0) {
      throw ArgumentError.value(leg.distanceKm, 'distanceKm', 'must be >= 0');
    }
    if (!mode.perVehicle) return mode.gCo2ePerKm * leg.distanceKm;
    // Guard maxOccupants < 1 (clamp would throw on an inverted
    // range); degrade to solo occupancy instead of crashing.
    final occupants = leg.occupants.clamp(1, max(1, mode.maxOccupants));
    return mode.gCo2ePerKm * leg.distanceKm / occupants;
  }

  /// The mode that prices [leg], or null for an unknown mode id.
  ///
  /// Domestic and short-haul flights share one factor, which moves from
  /// domestic to short-haul with distance (see [flightShortHaulShare]).
  static TransportMode? pricedMode(
    Map<String, TransportMode> modesById,
    JourneyLeg leg,
  ) {
    final mode = modesById[leg.modeId];
    final domestic = modesById[flightModeDomestic]?.gCo2ePerKm;
    final shortHaul = modesById[flightModeShortHaul]?.gCo2ePerKm;
    final blended =
        mode?.id == flightModeDomestic || mode?.id == flightModeShortHaul;
    if (!blended || domestic == null || shortHaul == null) return mode;
    final share = flightShortHaulShare(leg.distanceKm);
    return mode?.copyWith(
      gCo2ePerKm: domestic + (shortHaul - domestic) * share,
    );
  }

  /// Total CO2e grams for a journey.
  ///
  /// Throws [ArgumentError] if a leg references an unknown mode
  /// id -- the dataset is static, so that is a programming error.
  static double journeyCo2eGrams(
    Map<String, TransportMode> modesById,
    List<JourneyLeg> legs,
  ) {
    var total = 0.0;
    for (final leg in legs) {
      final mode = pricedMode(modesById, leg);
      if (mode == null) {
        throw ArgumentError.value(
          leg.modeId,
          'modeId',
          'unknown transport mode',
        );
      }
      total += legCo2eGrams(mode, leg);
    }
    return total;
  }

  /// Smallest gap, in percent, that names a winner between modes.
  static const verdictMinPercent = 20.0;

  /// A small gap is real only when both journeys use one shared mode.
  static bool isTooClose(
    ComparisonSummary summary,
    List<List<JourneyLeg>> options,
  ) =>
      summary.deltaPercent < verdictMinPercent &&
      {
            for (final legs in [
              options[summary.bestIndex],
              options[summary.worstIndex],
            ])
              for (final leg in legs) leg.modeId,
          }.length >
          1;

  /// How many times longer the longer journey is than the shorter one.
  static double lengthRatio(List<List<JourneyLeg>> options) {
    final lengths = [
      for (final legs in options)
        legs.fold<double>(0, (sum, leg) => sum + leg.distanceKm),
    ];
    final shortest = lengths.reduce(min);
    return shortest <= 0 ? double.infinity : lengths.reduce(max) / shortest;
  }

  /// Above this [lengthRatio] the result carries a note.
  static const sameTripMaxRatio = 2.0;

  /// Index for [journeyCo2eGrams] lookups.
  static Map<String, TransportMode> byId(List<TransportMode> modes) => {
    for (final m in modes) m.id: m,
  };
}
