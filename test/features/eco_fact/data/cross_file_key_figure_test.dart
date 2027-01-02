import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// keyFigureEn values that Eco-Dex entries or SDG goals share with another
/// entry, each group reviewed as different statistics. A new collision
/// fails until a person checks it is not the same statistic restated and
/// lists it here; the same statistic gets a different figure instead.
const _reviewedDistinct = {
  '25%': {
    'fact 109',
    'dex food_03',
    'dex food_05',
    'dex selfless_02',
    'dex journey_01',
  },
  '80%': {'fact 11', 'fact 227', 'fact 239', 'fact 296', 'dex oceans_07'},
  '30%': {'fact 38', 'dex oceans_02', 'dex energy_09', 'dex gem_01'},
  '4%': {'fact 53', 'dex energy_10'},
  '50%': {'fact 31', 'dex climate_01'},
  '6%': {'fact 71', 'fact 249', 'dex climate_08'},
  '20%': {'fact 105', 'fact 207', 'fact 244', 'fact 265', 'dex food_08'},
  '10%': {'fact 79', 'fact 320', 'dex energy_07'},
  '60%': {
    'fact 100',
    'fact 148',
    'fact 340',
    'dex circular_02',
    'dex circular_10',
  },
  '39%': {'fact 120', 'SDG 12'},
  '32%': {'fact 352', 'dex food_01', 'SDG 15'},
  '75%': {'fact 76', 'fact 188', 'dex gem_02'},
  '76%': {'fact 316', 'dex food_09'},
  '12%': {'fact 162', 'dex energy_11', 'dex circular_08'},
  '41%': {'dex bio_07', 'dex energy_01'},
  '2.1 billion': {'dex people_08', 'dex selfless_01'},
  '3,000': {'fact 289', 'dex bio_08'},
  '84%': {'fact 123', 'dex energy_02'},
  '200,000': {'fact 151', 'dex food_06'},
  '15%': {'fact 63', 'dex food_11'},
};

List<Map<String, Object?>> _entries(String path) =>
    switch (jsonDecode(File(path).readAsStringSync())) {
      final List<Object?> list => list.cast(),
      {'entries': final List<Object?> entries} => entries.cast(),
      _ => throw FormatException('Unexpected shape', path),
    };

void main() {
  test('figures shared with Eco-Dex or SDG entries are reviewed', () {
    final owners = <String, Set<String>>{};
    void add(String path, String Function(Map<String, Object?>) label) {
      for (final entry in _entries(path)) {
        if (entry['keyFigureEn'] case final String figure) {
          owners.putIfAbsent(figure, () => {}).add(label(entry));
        }
      }
    }

    add('data/app/eco_facts.json', (e) => 'fact ${e['dayOfYear']}');
    add('data/app/eco_dex_entries.json', (e) => 'dex ${e['id']}');
    add('data/app/sdg_goals.json', (e) => 'SDG ${e['number']}');

    final shared = {
      for (final MapEntry(key: figure, value: labels) in owners.entries)
        if (labels.length > 1 && labels.any((l) => !l.startsWith('fact ')))
          figure: labels,
    };
    expect(shared, _reviewedDistinct);
  });
}
