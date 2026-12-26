/// Honest flight-band selection for a flight leg (Phase 8.3).
///
/// DESNZ bands follow UK geography, so the app picks by distance instead.
library;

const flightModeDomestic = 'flight_domestic';
const flightModeShortHaul = 'flight_shorthaul';
const flightModeLongHaul = 'flight_longhaul';

/// DEFRA's pre-2025 short-haul vs long-haul boundary (straight-line km).
const flightLongHaulMinKm = 3700.0;

/// Midpoint of the DESNZ average domestic and short-haul lengths (km).
const flightDomesticMaxKm = (434.0 + 1484.0) / 2;

/// DESNZ counts the UK, Isle of Man and Channel Islands as one country.
const _ukCountryCodes = {'GB', 'IM', 'JE', 'GG'};

/// The honest flight-mode id for a leg of [straightLineKm] between
/// countries [fromCc] and [toCc] (null when unknown, e.g. manual
/// distance entry with no city pair).
///
/// - Beyond [flightLongHaulMinKm]: long-haul regardless of country
///   -- a long within-country flight is cruise-dominated, not the
///   takeoff-dominated profile the domestic factor describes.
/// - Same country, up to [flightDomesticMaxKm]: domestic.
/// - Otherwise (longer, cross-border or unknown country): short-haul.
String flightBandModeId({
  required double straightLineKm,
  String? fromCc,
  String? toCc,
}) {
  if (straightLineKm > flightLongHaulMinKm) return flightModeLongHaul;
  final sameCountry =
      fromCc != null &&
      (fromCc == toCc ||
          _ukCountryCodes.contains(fromCc) && _ukCountryCodes.contains(toCc));
  return sameCountry && straightLineKm <= flightDomesticMaxKm
      ? flightModeDomestic
      : flightModeShortHaul;
}
