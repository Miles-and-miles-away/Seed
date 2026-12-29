import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/features/transport/transport.dart';
import 'package:seed_app/shared/domain/carbon_comparison.dart';

TransportMode _mode({
  String id = 'test_mode',
  double gCo2ePerKm = 100,
  bool perVehicle = false,
  int maxOccupants = 1,
}) {
  return TransportMode(
    id: id,
    group: 'rail',
    nameEn: 'Test',
    nameJa: 'テスト',
    nameEs: 'Prueba',
    gCo2ePerKm: gCo2ePerKm,
    perVehicle: perVehicle,
    maxOccupants: maxOccupants,
  );
}

void main() {
  group('legCo2eGrams', () {
    test('per-passenger mode multiplies factor by distance', () {
      final mode = _mode(gCo2ePerKm: 20);
      const leg = JourneyLeg(modeId: 'test_mode', distanceKm: 515);
      expect(TransportCalculator.legCo2eGrams(mode, leg), 10300);
    });

    test('per-vehicle mode divides by occupants', () {
      final car = _mode(gCo2ePerKm: 162.72, perVehicle: true, maxOccupants: 4);
      const leg = JourneyLeg(modeId: 'test_mode', distanceKm: 10, occupants: 2);
      expect(TransportCalculator.legCo2eGrams(car, leg), closeTo(813.6, 1e-9));
    });

    test('occupants above maxOccupants are clamped down', () {
      final car = _mode(gCo2ePerKm: 200, perVehicle: true, maxOccupants: 4);
      const leg = JourneyLeg(modeId: 'test_mode', distanceKm: 10, occupants: 9);
      expect(TransportCalculator.legCo2eGrams(car, leg), 500);
    });

    test('occupants below 1 are clamped up to 1', () {
      final car = _mode(gCo2ePerKm: 200, perVehicle: true, maxOccupants: 4);
      const leg = JourneyLeg(modeId: 'test_mode', distanceKm: 10, occupants: 0);
      expect(TransportCalculator.legCo2eGrams(car, leg), 2000);
    });

    test('maxOccupants below 1 degrades to solo instead of throwing', () {
      // Guards the max(1, ...) in the occupancy clamp: an int
      // clamp over an inverted range throws.
      final broken = _mode(gCo2ePerKm: 200, perVehicle: true, maxOccupants: 0);
      const leg = JourneyLeg(modeId: 'test_mode', distanceKm: 10, occupants: 3);
      expect(TransportCalculator.legCo2eGrams(broken, leg), 2000);
    });

    test('occupants are ignored for per-passenger modes', () {
      final bus = _mode(gCo2ePerKm: 90);
      const leg = JourneyLeg(modeId: 'test_mode', distanceKm: 10, occupants: 4);
      expect(TransportCalculator.legCo2eGrams(bus, leg), 900);
    });

    test('zero distance yields zero', () {
      final mode = _mode();
      const leg = JourneyLeg(modeId: 'test_mode', distanceKm: 0);
      expect(TransportCalculator.legCo2eGrams(mode, leg), 0);
    });

    test('negative distance throws', () {
      final mode = _mode();
      const leg = JourneyLeg(modeId: 'test_mode', distanceKm: -1);
      expect(
        () => TransportCalculator.legCo2eGrams(mode, leg),
        throwsArgumentError,
      );
    });
  });

  group('pricedMode', () {
    final modes = {
      'flight_domestic': _mode(id: 'flight_domestic', gCo2ePerKm: 260),
      'flight_shorthaul': _mode(id: 'flight_shorthaul', gCo2ePerKm: 150),
      'flight_longhaul': _mode(id: 'flight_longhaul', gCo2ePerKm: 140),
    };
    double factor(String id, double km) => TransportCalculator.pricedMode(
      modes,
      JourneyLeg(modeId: id, distanceKm: km),
    )!.gCo2ePerKm;

    test('both short flight modes share one factor for each distance', () {
      for (final km in [300.0, 434.0, 959.0, 1484.0, 3000.0]) {
        expect(
          factor('flight_shorthaul', km),
          factor('flight_domestic', km),
          reason: '$km km',
        );
      }
    });

    test('a domestic flight blends towards the short-haul factor', () {
      expect(factor('flight_domestic', 300), 260);
      expect(factor('flight_domestic', 959), closeTo(205, 1e-9));
      expect(factor('flight_domestic', 2000), 150);
      expect(
        TransportCalculator.journeyCo2eGrams(modes, const [
          JourneyLeg(modeId: 'flight_domestic', distanceKm: 959),
        ]),
        closeTo(205 * 959, 1e-6),
      );
    });

    test('other modes keep their own factor', () {
      expect(factor('flight_longhaul', 300), 140);
    });
  });

  group('journeyCo2eGrams', () {
    test('sums legs across modes', () {
      final modes = TransportCalculator.byId([
        _mode(id: 'taxi', gCo2ePerKm: 170, perVehicle: true, maxOccupants: 4),
        _mode(id: 'flight', gCo2ePerKm: 229.28),
      ]);
      const legs = [
        JourneyLeg(modeId: 'taxi', distanceKm: 20),
        JourneyLeg(modeId: 'flight', distanceKm: 515),
      ];
      expect(
        TransportCalculator.journeyCo2eGrams(modes, legs),
        closeTo(20 * 170 + 515 * 229.28, 1e-9),
      );
    });

    test('empty journey is zero', () {
      expect(TransportCalculator.journeyCo2eGrams(const {}, const []), 0);
    });

    test('unknown mode id throws', () {
      final modes = TransportCalculator.byId([_mode(id: 'known')]);
      const legs = [JourneyLeg(modeId: 'unknown', distanceKm: 1)];
      expect(
        () => TransportCalculator.journeyCo2eGrams(modes, legs),
        throwsArgumentError,
      );
    });
  });

  group('isTooClose', () {
    JourneyLeg leg(String modeId, double km) =>
        JourneyLeg(modeId: modeId, distanceKm: km);
    final modes = TransportCalculator.byId([
      _mode(id: 'car'),
      _mode(id: 'rail', gCo2ePerKm: 10),
    ]);
    bool tooClose(List<List<JourneyLeg>> options) =>
        TransportCalculator.isTooClose(
          compareTotals([
            for (final legs in options)
              TransportCalculator.journeyCo2eGrams(modes, legs),
          ])!,
          options,
        );

    test('a gap of exactly 20% names a winner, a smaller one does not', () {
      expect(
        tooClose([
          [leg('car', 10)],
          [leg('rail', 80)],
        ]),
        isFalse,
      );
      expect(
        tooClose([
          [leg('car', 10)],
          [leg('rail', 81)],
        ]),
        isTrue,
      );
    });

    test('a small gap on one shared mode names a winner', () {
      expect(
        tooClose([
          [leg('car', 10)],
          [leg('car', 11)],
        ]),
        isFalse,
      );
    });

    test('a small gap between mixes of the same modes does not', () {
      expect(
        tooClose([
          [leg('car', 10), leg('rail', 1)],
          [leg('car', 1), leg('rail', 85)],
        ]),
        isTrue,
      );
    });
  });

  test('lengthRatio of exactly 2.0 is still within the same-trip limit', () {
    final ratio = TransportCalculator.lengthRatio(const [
      [JourneyLeg(modeId: 'a', distanceKm: 10)],
      [
        JourneyLeg(modeId: 'a', distanceKm: 15),
        JourneyLeg(modeId: 'b', distanceKm: 5),
      ],
    ]);
    expect(ratio, 2.0);
    expect(ratio > TransportCalculator.sameTripMaxRatio, isFalse);
  });

  group('real dataset journeys', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    test(
      'Tokyo-Osaka comparison: shinkansen beats flying and driving',
      () async {
        final byId = TransportCalculator.byId(await loadTransportModes());
        const rail = [JourneyLeg(modeId: 'rail_shinkansen', distanceKm: 515)];
        const fly = [
          JourneyLeg(modeId: 'car_petrol_avg', distanceKm: 20),
          JourneyLeg(modeId: 'flight_domestic', distanceKm: 515),
        ];
        const drive = [JourneyLeg(modeId: 'car_petrol_avg', distanceKm: 500)];
        final railTotal = TransportCalculator.journeyCo2eGrams(byId, rail);
        final flyTotal = TransportCalculator.journeyCo2eGrams(byId, fly);
        final driveTotal = TransportCalculator.journeyCo2eGrams(byId, drive);
        expect(railTotal, lessThan(driveTotal));
        expect(driveTotal, lessThan(flyTotal));
        expect(railTotal, closeTo(10300, 1));
      },
    );
  });
}
