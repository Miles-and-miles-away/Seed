import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _burgerPattyGrams = 113;
const _epaKwhPerPhoneCharge = 0.019404;

List<Map<String, dynamic>> _list(Object? json) =>
    (json! as List<dynamic>).cast<Map<String, dynamic>>();

Object? _read(String path) => jsonDecode(File(path).readAsStringSync());

void main() {
  final items = {
    for (final e in _list(_read('data/app/impact_equivalencies.json')))
      e['type'] as String: e,
  };

  test('carKm equals the average petrol car of the transport data', () {
    final transport =
        _read('data/app/transport_modes.json')! as Map<String, dynamic>;
    final car = _list(
      transport['modes'],
    ).firstWhere((m) => m['id'] == 'car_petrol_avg');
    expect(items['carKm']!['gramsPerUnit'], car['g_co2e_per_km']);
  });

  test('burgers equals the beef factor of the food data x 113 g', () {
    final food = _read('data/app/food_items.json')! as Map<String, dynamic>;
    final beef = _list(food['items']).firstWhere((i) => i['id'] == 'beef');
    final expected = (beef['kg_co2e_per_kg'] as num) * _burgerPattyGrams;
    expect(items['burgers']!['gramsPerUnit'], expected.round());
  });

  test('phoneCharges equals EPA energy per charge x the shared grid', () {
    final energy =
        _read('data/app/energy_behaviors.json')! as Map<String, dynamic>;
    final metadata = energy['metadata'] as Map<String, dynamic>;
    final grid = metadata['grid_factor_g_per_kwh'] as num;
    expect(
      items['phoneCharges']!['gramsPerUnit'],
      (_epaKwhPerPhoneCharge * grid).round(),
    );
  });

  test('trees equals the EPA arithmetic of its calculation note', () {
    final inputs = RegExp(
      r'\(([\d.]+) x ([\d.]+) \+ ([\d.]+) x ([\d.]+)\) lb C',
    ).firstMatch(items['trees']!['calculationNote'] as String)!;
    final [a, b, c, d] = [
      for (var i = 1; i <= 4; i++) double.parse(inputs[i]!),
    ];
    final tonnesCo2 = (a * b + c * d) * 44 / 12 / 2204.6;
    final gramsAsPrinted = (double.parse(tonnesCo2.toStringAsFixed(3)) * 1e6)
        .round();
    expect(items['trees']!['gramsPerUnit'], gramsAsPrinted);
  });

  test('every equivalency has a calculation note and quoted sources', () {
    expect(items.keys, ['trees', 'carKm', 'phoneCharges', 'burgers']);
    for (final item in items.values) {
      expect(item['calculationNote'], isNotEmpty);
      final sources = _list(item['sources']);
      expect(sources, isNotEmpty);
      for (final source in sources) {
        expect(source['quote'], isNotEmpty);
        expect(Uri.parse(source['url'] as String).isAbsolute, isTrue);
      }
    }
  });
}
