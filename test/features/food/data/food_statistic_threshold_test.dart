import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/dataset_helpers.dart';

/// Proves the 20% comparison threshold rather than asserting it.
///
/// Poore & Nemecek publish both a mean and a median per product, and
/// the distributions are right-skewed: a minority of high-impact
/// producers pulls the mean above the median. This dataset ships the
/// means (D1). The risk that creates is that two foods sitting close
/// together on means can swap places on medians, so a verdict would be
/// an artefact of the statistic rather than a finding.
///
/// This asserts that, for the products listed below, a gap above 20%
/// keeps the same ordering under either statistic once the items whose
/// OWN mean is 2x their median or more are excluded, with one pinned
/// exception the source tiers cover. Soybean oil vs eggs, outside this
/// list, reverses at 26.1%, so the in-app copy calls 20% a guide, not a
/// guarantee. Cheese and dark chocolate are 48.8% apart on means and
/// still swap.
///
/// The calculator does not rely on this cut-off. It re-totals each meal
/// on medians (mean / statistic_ratio), so the later tests pin every
/// ratio it reads.
///
/// Both statistics come from Poore & Nemecek's Data S2, sheet "Results -
/// Retail Weight", GHG columns Mean (J) and Median (K), both with
/// supply-chain losses. Beef (dairy herd) is omitted -- retired by D5.
void main() {
  // (mean, median) per P&N product row, both with losses.
  const stats = <String, (double, double)>{
    'Apples': (0.43, 0.42),
    'Bananas': (0.86, 0.83),
    'Barley': (1.18, 1.18),
    'Beef (beef herd)': (99.48, 60.36),
    'Beet Sugar': (1.81, 1.76),
    'Berries & Grapes': (1.53, 1.39),
    'Brassicas': (0.51, 0.35),
    'Cane Sugar': (3.2, 3.17),
    'Cassava': (1.32, 1.05),
    'Cheese': (23.88, 18.64),
    'Citrus Fruit': (0.39, 0.34),
    'Coffee': (28.53, 8.15),
    'Dark Chocolate': (46.65, 4.95),
    'Eggs': (4.67, 4.21),
    'Fish (farmed)': (13.63, 7.89),
    'Groundnuts': (3.23, 3.29),
    'Lamb & Mutton': (39.72, 40.61),
    'Maize': (1.7, 1.18),
    'Milk': (3.15, 2.65),
    'Nuts': (0.43, -1.33),
    'Oatmeal': (2.48, 2.59),
    'Onions & Leeks': (0.5, 0.41),
    'Other Fruit': (1.05, 0.72),
    'Other Pulses': (1.79, 1.39),
    'Other Vegetables': (0.53, 0.42),
    'Peas': (0.98, 0.8),
    'Pig Meat': (12.31, 10.57),
    'Potatoes': (0.46, 0.47),
    'Poultry Meat': (9.87, 7.52),
    'Rice': (4.45, 3.73),
    'Shrimps (farmed)': (26.87, 14.71),
    'Root Vegetables': (0.43, 0.4),
    'Tofu': (3.16, 2.58),
    'Tomatoes': (2.09, 0.65),
    'Wheat & Rye': (1.57, 1.27),
    'Wine': (1.79, 1.59),
  };

  /// Own-ratio >= 2x: the statistic choice dominates the value. A
  /// negative median (tree nuts' orchard credit) defines no ratio.
  const sensitive = {'Coffee', 'Dark Chocolate', 'Tomatoes'};
  const threshold = 20.0;

  /// Data S2 rows outside the 36 compared above. Oils are per litre.
  const otherRows = <String, (double, double)>{
    'Beef (dairy herd)': (33.3, 34.14),
    'Soymilk': (0.98, 0.91),
    'Palm Oil': (7.32, 7.19),
    'Soybean Oil': (6.32, 3.87),
    'Olive Oil': (5.42, 5.09),
    'Sunflower Oil': (3.6, 3.53),
    'Rapeseed Oil': (3.77, 3.52),
    // A leg with no median, in kg CO2e: the same on both statistics.
    'Fixed': (1.0, 1.0),
  };
  (double, double) row(String product) => stats[product] ?? otherRows[product]!;

  /// Items that are one Data S2 row, or that row times a mass ratio or
  /// a density. Scaling the mean and the median by one factor keeps
  /// their ratio.
  const rowItems = <String, String>{
    'lamb': 'Lamb & Mutton',
    'goat': 'Lamb & Mutton',
    'pork': 'Pig Meat',
    'cured_meat': 'Pig Meat',
    'chicken': 'Poultry Meat',
    'turkey': 'Poultry Meat',
    'duck': 'Poultry Meat',
    'milk_dairy': 'Milk',
    'yogurt': 'Milk',
    'greek_yogurt': 'Milk',
    'cottage_cheese': 'Milk',
    'butter': 'Milk',
    'cream': 'Milk',
    'milk_powder': 'Milk',
    'cheese': 'Cheese',
    'frozen_pizza': 'Cheese',
    'eggs': 'Eggs',
    'fish_farmed': 'Fish (farmed)',
    'prawns_farmed': 'Shrimps (farmed)',
    'prawns_wild': 'Shrimps (farmed)',
    'tofu': 'Tofu',
    'natto': 'Tofu',
    'tempeh': 'Tofu',
    'soy_tvp': 'Tofu',
    'soy_milk': 'Soymilk',
    'beans_lentils': 'Other Pulses',
    'peanuts': 'Groundnuts',
    'peanut_butter': 'Groundnuts',
    'rice': 'Rice',
    'sake': 'Rice',
    'masa_flour': 'Maize',
    'tortilla_corn': 'Maize',
    'bread_wheat': 'Wheat & Rye',
    'flour_wheat': 'Wheat & Rye',
    'pasta': 'Wheat & Rye',
    'wrap_wheat': 'Wheat & Rye',
    'noodles_fresh': 'Wheat & Rye',
    'cassava': 'Cassava',
    'potatoes': 'Potatoes',
    'sweet_potato': 'Root Vegetables',
    'carrots': 'Root Vegetables',
    'beetroot': 'Root Vegetables',
    'daikon': 'Root Vegetables',
    'gobo': 'Root Vegetables',
    'satoimo': 'Root Vegetables',
    'nagaimo': 'Root Vegetables',
    'tomatoes': 'Tomatoes',
    'tomato_paste': 'Tomatoes',
    'ketchup': 'Tomatoes',
    'pasta_sauce_tomato': 'Tomatoes',
    'cabbage': 'Brassicas',
    'broccoli': 'Brassicas',
    'cauliflower': 'Brassicas',
    'kale': 'Brassicas',
    'hakusai': 'Brassicas',
    'pak_choi': 'Brassicas',
    'brussels_sprouts': 'Brassicas',
    'onions': 'Onions & Leeks',
    'leeks': 'Onions & Leeks',
    'garlic': 'Onions & Leeks',
    'spring_onion': 'Onions & Leeks',
    'edamame': 'Other Vegetables',
    'cucumber': 'Other Vegetables',
    'lettuce': 'Other Vegetables',
    'spinach': 'Other Vegetables',
    'bell_pepper': 'Other Vegetables',
    'chilli': 'Other Vegetables',
    'courgette': 'Other Vegetables',
    'aubergine': 'Other Vegetables',
    'green_beans': 'Other Vegetables',
    'celery': 'Other Vegetables',
    'pumpkin_squash': 'Other Vegetables',
    'sweetcorn': 'Other Vegetables',
    'bean_sprouts': 'Other Vegetables',
    'peas': 'Other Vegetables',
    'takenoko': 'Other Vegetables',
    'okra': 'Other Vegetables',
    'artichoke': 'Other Vegetables',
    'fennel': 'Other Vegetables',
    'chayote': 'Other Vegetables',
    'nopal': 'Other Vegetables',
    'goya': 'Other Vegetables',
    'tomatillo': 'Other Vegetables',
    'olives': 'Other Vegetables',
    'apples': 'Apples',
    'bananas': 'Bananas',
    'plantain': 'Bananas',
    'oranges': 'Citrus Fruit',
    'lemons_limes': 'Citrus Fruit',
    'mandarin': 'Citrus Fruit',
    'grapes': 'Berries & Grapes',
    'strawberries': 'Berries & Grapes',
    'blueberries': 'Berries & Grapes',
    'raisins': 'Berries & Grapes',
    'melon': 'Other Fruit',
    'watermelon': 'Other Fruit',
    'pineapple': 'Other Fruit',
    'kiwi': 'Other Fruit',
    'peaches': 'Other Fruit',
    'pears': 'Other Fruit',
    'plums': 'Other Fruit',
    'persimmon': 'Other Fruit',
    'cherries': 'Other Fruit',
    'coffee': 'Coffee',
    'coffee_instant': 'Coffee',
    'dark_chocolate': 'Dark Chocolate',
    'wine': 'Wine',
    'palm_oil': 'Palm Oil',
    'soybean_oil': 'Soybean Oil',
    'olive_oil': 'Olive Oil',
  };

  /// Per-kg oil values the oil items derive from per-litre stage sums.
  const sunflowerKg = 3.599478 / 0.9205;
  const rapeseedKg = 3.767673 / 0.917;
  const palmKg = 7.955247479195447;

  /// CarbonCloud's tinned beans per kg drained, and its canning share.
  const carbonCloudKg = 1.14 / 0.679;
  const tinnedPulses = {
    'Other Pulses': 0.5 / 2.5,
    'Fixed': (carbonCloudKg + 0.58 * carbonCloudKg) / 2,
  };

  /// kg (litres for oils) of each Data S2 row per kg of the recipe
  /// item, as the item notes derive them.
  const recipeItems = <String, Map<String, double>>{
    'beef': {'Beef (beef herd)': 0.56, 'Beef (dairy herd)': 0.44},
    'sugar': {'Cane Sugar': 0.8, 'Beet Sugar': 0.2},
    'sweets': {'Cane Sugar': 0.98 * 0.8, 'Beet Sugar': 0.98 * 0.2},
    'seed_oil': {
      'Sunflower Oil': 0.5 * sunflowerKg / 3.6,
      'Rapeseed Oil': 0.5 * rapeseedKg / 3.77,
    },
    'margarine': {
      'Sunflower Oil': 0.8 * 0.5 * sunflowerKg / 3.6,
      'Rapeseed Oil': 0.8 * 0.5 * rapeseedKg / 3.77,
    },
    'mayonnaise': {
      'Sunflower Oil': 0.78 * 0.5 * sunflowerKg / 3.6,
      'Rapeseed Oil': 0.78 * 0.5 * rapeseedKg / 3.77,
      'Eggs': 0.079,
    },
    'crisps': {'Potatoes': 4.0, 'Sunflower Oil': 0.342 * sunflowerKg / 3.6},
    'popcorn': {
      'Maize': 0.743 / 0.81,
      'Sunflower Oil': 0.175722 * sunflowerKg / 3.6,
    },
    'instant_noodles': {
      'Wheat & Rye': (3.437716962 - 0.177 * palmKg) / 1.57,
      'Palm Oil': 0.177 * palmKg / 7.32,
    },
    'jam': {
      'Berries & Grapes': 0.45,
      'Cane Sugar': 0.555 * 0.8,
      'Beet Sugar': 0.555 * 0.2,
    },
    'onigiri': {'Rice': 0.499412, 'Fixed': 2.225546 - 0.499412 * 4.45},
    'ice_cream': {'Milk': (5.783013 - 0.156 * 3.2) / 3.15, 'Cane Sugar': 0.156},
    'baked_beans': {
      'Other Pulses': 0.204,
      'Tomatoes': 0.34,
      'Beet Sugar': 0.03,
      'Maize': 0.01,
      'Fixed': 0.67,
    },
    // Half CarbonCloud (no median), half dry pulses plus its canning share.
    'beans_canned': tinnedPulses,
    'chickpeas_canned': tinnedPulses,
    'salsa': {
      'Tomatoes': 0.64 + 0.04 * 28.7 / 6.0,
      'Onions & Leeks': 0.17,
      'Other Vegetables': 0.11,
    },
    'milk_chocolate': {
      'Dark Chocolate': 0.25,
      'Cane Sugar': 0.45 * 0.8,
      'Beet Sugar': 0.45 * 0.2,
      'Milk': 0.245 * 7.69,
      'Palm Oil': 0.055 * palmKg / 7.32,
    },
  };

  /// Items that ship their Data S2 median itself, because it is zero
  /// or below and no positive ratio can express it.
  const medianItems = {'tree_nuts': 'Nuts'};

  /// No published median behind the value: these count as ratio 1.
  const noMedian = {
    'oat_milk',
    'almond_milk',
    'rice_milk',
    'beer',
    'oats',
    'sunflower_seeds',
    'breakfast_cereal',
    'mushrooms',
    'asparagus',
    'dried_shiitake',
    'avocado',
    'mango',
    'tea',
    'matcha',
    'cocoa_powder',
    'sparkling_wine',
    'spirits',
    'soft_drink',
    'orange_juice',
    'apple_juice',
    'coconut_drink',
    'honey',
    'coconut_oil',
    'soy_sauce',
    'miso',
    'salt',
    'vinegar',
    'frozen_chips',
    'canned_soup',
    'salmon',
    'white_fish',
    'tuna',
    'small_fish',
    'squid',
    'bivalves',
    'crab_lobster',
    'seaweed',
    'plant_based_meat',
  };

  /// Reverses above 20%, but no item ranks the pair at that gap: oats
  /// blends the oatmeal mean with a second source and sits in another
  /// source tier from tofu, so the 50% cross-tier bar applies.
  const pinnedReversals = {'Oatmeal vs Tofu'};

  test('no pair above the threshold reverses between mean and median', () {
    final products = stats.keys.where((p) => !sensitive.contains(p)).toList();
    final offenders = <String>{};
    for (var i = 0; i < products.length; i++) {
      for (var j = i + 1; j < products.length; j++) {
        final (meanA, medA) = stats[products[i]]!;
        final (meanB, medB) = stats[products[j]]!;
        if (meanA == meanB || medA == medB) continue;
        final gap =
            (meanA - meanB).abs() / (meanA > meanB ? meanA : meanB) * 100;
        if (gap < threshold) continue;
        if ((meanA > meanB) != (medA > medB)) {
          offenders.add('${products[i]} vs ${products[j]}');
        }
      }
    }
    expect(offenders, pinnedReversals);
  });

  test('the pinned reversal is covered by the cross-tier bar', () {
    final byId = rawDatasetById('data/app/food_items.json', 'items');
    final (oatMean, _) = stats['Oatmeal']!;
    final (tofuMean, _) = stats['Tofu']!;
    expect(byId['tofu']!['kg_co2e_per_kg'], tofuMean);
    expect(byId['oats']!['kg_co2e_per_kg'], isNot(oatMean));
    expect(byId['oats']!['source_tier'], isNot(byId['tofu']!['source_tier']));
  });

  test('the sensitive items are exactly those with a ratio >= 2x', () {
    for (final entry in stats.entries) {
      final (mean, median) = entry.value;
      expect(
        median > 0 && mean / median >= 2.0,
        sensitive.contains(entry.key),
        reason: '${entry.key} ratio ${(mean / median).toStringAsFixed(2)}x',
      );
    }
  });

  test('every item is a row, recipe or median item, or has no median', () {
    final byId = rawDatasetById('data/app/food_items.json', 'items');
    final classified = [
      ...rowItems.keys,
      ...recipeItems.keys,
      ...medianItems.keys,
      ...noMedian,
    ];
    expect(classified.toSet().length, classified.length);
    expect(classified.toSet(), byId.keys.toSet());
    final flagged = byId.values
        .where((i) => i['statistic_ratio'] != null)
        .map((i) => i['id'] as String)
        .toSet();
    expect(flagged, {...rowItems.keys, ...recipeItems.keys});
    final withMedian = byId.values
        .where((i) => i['median_kg_co2e_per_kg'] != null)
        .map((i) => i['id'] as String)
        .toSet();
    expect(withMedian, medianItems.keys.toSet());
  });

  test('a median item ships its row mean and its row median', () {
    final byId = rawDatasetById('data/app/food_items.json', 'items');
    medianItems.forEach((id, product) {
      final (mean, median) = row(product);
      expect(byId[id]!['kg_co2e_per_kg'], mean, reason: id);
      expect(byId[id]!['median_kg_co2e_per_kg'], median, reason: id);
      expect(median, lessThanOrEqualTo(0), reason: '$id needs no ratio');
    });
  });

  test('a row item ships its row mean over its row median', () {
    // The gate re-totals meals on mean / ratio, so a wrong ratio
    // silently changes which verdicts the app is willing to state.
    final byId = rawDatasetById('data/app/food_items.json', 'items');
    rowItems.forEach((id, product) {
      final (mean, median) = row(product);
      expect(
        (byId[id]!['statistic_ratio'] as num).toDouble(),
        closeTo(mean / median, 0.0001),
        reason: '$id ratio must equal $mean / $median',
      );
    });
  });

  test('a recipe item ships its value over the recipe on medians', () {
    final byId = rawDatasetById('data/app/food_items.json', 'items');
    recipeItems.forEach((id, legs) {
      var mean = 0.0;
      var median = 0.0;
      legs.forEach((product, weight) {
        mean += weight * row(product).$1;
        median += weight * row(product).$2;
      });
      final value = (byId[id]!['kg_co2e_per_kg'] as num).toDouble();
      // The legs must rebuild the shipped value, or the ratio is off.
      expect(mean, closeTo(value, value * 0.01), reason: id);
      expect(
        (byId[id]!['statistic_ratio'] as num).toDouble(),
        closeTo(value / median, 0.0001),
        reason: id,
      );
    });
  });
}
