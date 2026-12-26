import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/features/transport/domain/services/flight_band.dart';

void main() {
  group('flightBandModeId', () {
    test('beyond 3,700 km is long-haul regardless of country', () {
      expect(
        flightBandModeId(straightLineKm: 4000, fromCc: 'JP', toCc: 'JP'),
        flightModeLongHaul,
      );
      expect(
        flightBandModeId(straightLineKm: 9000, fromCc: 'GB', toCc: 'US'),
        flightModeLongHaul,
      );
    });

    test('a short UK leg is domestic, Crown dependencies included', () {
      expect(
        flightBandModeId(straightLineKm: 400, fromCc: 'GB', toCc: 'GB'),
        flightModeDomestic,
      );
      expect(
        flightBandModeId(straightLineKm: 300, fromCc: 'GB', toCc: 'JE'),
        flightModeDomestic,
      );
      expect(
        flightBandModeId(straightLineKm: 300, fromCc: 'IM', toCc: 'GG'),
        flightModeDomestic,
      );
    });

    test('a short same-country leg is domestic in every country', () {
      for (final cc in ['JP', 'ES', 'US', 'GB']) {
        expect(
          flightBandModeId(straightLineKm: 832, fromCc: cc, toCc: cc),
          flightModeDomestic,
          reason: cc,
        );
      }
    });

    test('a same-country leg is domestic up to the short-haul average', () {
      for (final cc in ['JP', 'ES', 'US', 'GB']) {
        expect(
          flightBandModeId(
            straightLineKm: flightShortHaulAvgKm,
            fromCc: cc,
            toCc: cc,
          ),
          flightModeDomestic,
          reason: cc,
        );
        expect(
          flightBandModeId(
            straightLineKm: flightShortHaulAvgKm + 1,
            fromCc: cc,
            toCc: cc,
          ),
          flightModeShortHaul,
          reason: cc,
        );
      }
    });

    test('the short-haul share grows in a straight line', () {
      expect(flightShortHaulShare(0), 0);
      expect(flightShortHaulShare(434), 0);
      expect(flightShortHaulShare(959), 0.5);
      expect(flightShortHaulShare(1484), 1);
      expect(flightShortHaulShare(3000), 1);
    });

    test('different country under the boundary is short-haul', () {
      expect(
        flightBandModeId(straightLineKm: 400, fromCc: 'GB', toCc: 'FR'),
        flightModeShortHaul,
      );
    });

    test('unknown country falls back to short-haul', () {
      expect(flightBandModeId(straightLineKm: 400), flightModeShortHaul);
      expect(
        flightBandModeId(straightLineKm: 400, fromCc: 'GB'),
        flightModeShortHaul,
      );
    });

    test('exactly at the boundary is not long-haul', () {
      expect(
        flightBandModeId(
          straightLineKm: flightLongHaulMinKm,
          fromCc: 'GB',
          toCc: 'FR',
        ),
        flightModeShortHaul,
      );
    });
  });
}
