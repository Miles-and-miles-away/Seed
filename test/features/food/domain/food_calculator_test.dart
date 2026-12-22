import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/features/food/data/models/food_item_model.dart';
import 'package:seed_app/features/food/data/models/meal_ingredient_model.dart';
import 'package:seed_app/features/food/domain/services/food_calculator.dart';
import 'package:seed_app/shared/domain/carbon_comparison.dart';

import '../../../helpers/dataset_helpers.dart';

FoodItem item(
  String id,
  double kgPerKg, {
  int sourceTier = 1,
  double? statisticRatio,
  String? tieGroup,
}) => FoodItem(
  id: id,
  group: 'test',
  nameEn: id,
  nameJa: id,
  nameEs: id,
  kgCo2ePerKg: kgPerKg,
  sourceTier: sourceTier,
  statisticRatio: statisticRatio,
  tieGroup: tieGroup,
);

/// One ingredient per option, so the gate's inputs read plainly.
List<List<MealIngredient>> meals(String a, String b) => [
  [MealIngredient(itemId: a, grams: 100)],
  [MealIngredient(itemId: b, grams: 100)],
];

void main() {
  group('ingredientCo2eGrams', () {
    test('factor x grams gives grams CO2e', () {
      // beef 99.48 kg/kg over a 113 g patty.
      final grams = FoodCalculator.ingredientCo2eGrams(
        item('beef', 99.48),
        const MealIngredient(itemId: 'beef', grams: 113),
      );
      expect(grams, closeTo(11241.24, 1e-6));
    });

    test('zero grams is zero', () {
      expect(
        FoodCalculator.ingredientCo2eGrams(
          item('chicken', 9.87),
          const MealIngredient(itemId: 'chicken', grams: 0),
        ),
        0,
      );
    });

    test('negative grams throws', () {
      expect(
        () => FoodCalculator.ingredientCo2eGrams(
          item('chicken', 9.87),
          const MealIngredient(itemId: 'chicken', grams: -1),
        ),
        throwsArgumentError,
      );
    });
  });

  group('mealCo2eGrams', () {
    final byId = FoodCalculator.byId([
      item('chicken', 9.87),
      item('potatoes', 0.46),
      item('beer', 1.2),
    ]);

    test('sums every ingredient', () {
      final total = FoodCalculator.mealCo2eGrams(byId, const [
        MealIngredient(itemId: 'chicken', grams: 170),
        MealIngredient(itemId: 'potatoes', grams: 200),
        MealIngredient(itemId: 'beer', grams: 330),
      ]);
      // 1677.9 + 92 + 396 = 2165.9 g
      expect(total, closeTo(2165.9, 1e-6));
    });

    test('empty meal is zero', () {
      expect(FoodCalculator.mealCo2eGrams(byId, const []), 0);
    });

    test('unknown item id throws', () {
      expect(
        () => FoodCalculator.mealCo2eGrams(byId, const [
          MealIngredient(itemId: 'unicorn', grams: 100),
        ]),
        throwsArgumentError,
      );
    });
  });

  group('verdict gating', () {
    // The comparative-copy rule (PDR_FOOD_CALCULATOR.md):
    // no "X emits less than Y"
    // below a 20% delta, because whole clusters of the dataset are
    // statistically tied by construction. Rule R6 additionally
    // requires a doubling when the two sides are not on one source
    // tier -- a tier-2 row is measured to a narrower boundary and
    // reads systematically low against the tier-1 anchors.
    final byId = FoodCalculator.byId([
      item('beef', 70.3608),
      item('chicken', 9.87),
      item('eggs', 4.67),
      item('rice', 4.45),
      item('white_fish', 5.1250386, sourceTier: 2),
    ]);

    VerdictBlock gate(String a, String b) {
      final options = meals(a, b);
      final totals = options
          .map((o) => FoodCalculator.mealCo2eGrams(byId, o))
          .toList();
      return FoodCalculator.checkVerdict(
        compareTotals(totals)!,
        byId,
        options,
      ).block;
    }

    test('a wide, same-tier gap gets a verdict', () {
      // chicken vs beef: 86% reduction.
      expect(gate('chicken', 'beef'), VerdictBlock.none);
    });

    test('the eggs-vs-rice tie gets none', () {
      // 4.67 vs 4.45 = 4.7%. This pair is on the never-pin list
      // precisely because it is inside the dataset's resolution.
      expect(gate('rice', 'eggs'), VerdictBlock.tooClose);
    });

    test('a gap that rounds to 0 g is too close to bank', () {
      final byId = FoodCalculator.byId([item('a', 0.002), item('b', 0.004)]);
      final options = meals('a', 'b');
      final totals = options
          .map((o) => FoodCalculator.mealCo2eGrams(byId, o))
          .toList();
      expect(
        FoodCalculator.checkVerdict(
          compareTotals(totals)!,
          byId,
          options,
        ).block,
        VerdictBlock.tooClose,
      );
    });

    test('20% exactly is enough', () {
      final byId = FoodCalculator.byId([item('a', 10), item('b', 12.5)]);
      final options = meals('a', 'b');
      final totals = options
          .map((o) => FoodCalculator.mealCo2eGrams(byId, o))
          .toList();
      // 1250 -> 1000 is a 20.0% reduction.
      expect(compareTotals(totals)!.deltaPercent, closeTo(20, 1e-9));
      expect(
        FoodCalculator.checkVerdict(
          compareTotals(totals)!,
          byId,
          options,
        ).block,
        VerdictBlock.none,
      );
    });

    test('50% exactly is enough cross-tier', () {
      final byId = FoodCalculator.byId([
        item('a', 10, sourceTier: 2),
        item('b', 20),
      ]);
      final options = meals('a', 'b');
      final totals = options
          .map((o) => FoodCalculator.mealCo2eGrams(byId, o))
          .toList();
      // 2000 -> 1000 is a 50.0% reduction, exactly on the bar.
      expect(compareTotals(totals)!.deltaPercent, closeTo(50, 1e-9));
      expect(
        FoodCalculator.checkVerdict(
          compareTotals(totals)!,
          byId,
          options,
        ).block,
        VerdictBlock.none,
      );
      // A hair under it is refused, so the bar cannot drift.
      final under = FoodCalculator.byId([
        item('a', 10.1, sourceTier: 2),
        item('b', 20),
      ]);
      final underTotals = meals(
        'a',
        'b',
      ).map((o) => FoodCalculator.mealCo2eGrams(under, o)).toList();
      expect(
        FoodCalculator.checkVerdict(
          compareTotals(underTotals)!,
          under,
          meals('a', 'b'),
        ).block,
        VerdictBlock.crossSource,
      );
    });

    test('a cross-tier gap needs a doubling, not 20%', () {
      // white_fish (tier 2) vs chicken (tier 1): 9.87 -> 5.125 is a
      // 48.1% reduction, over the 20% bar but under the 2x one, and
      // the tier-2 boundary offset could account for it.
      // Refused as crossSource, not tooClose: it clears the 20% bar
      // and is blocked by the tier mismatch alone.
      expect(gate('white_fish', 'chicken'), VerdictBlock.crossSource);
      // vs beef the gap is 92.7% -- far wider than the offset.
      expect(gate('white_fish', 'beef'), VerdictBlock.none);
    });

    test('an identical pair gets none', () {
      expect(gate('beef', 'beef'), VerdictBlock.tooClose);
    });
  });

  group('statistic-sensitive items', () {
    // Dark chocolate's own mean and median are 46.65 and 4.95, a 9.42x
    // divergence: a minority of high-impact producers sets its average.
    // A gap involving it is only safe once it outruns that spread, i.e.
    // the better meal emits under 1/9.42 of the other, about an 89.4%
    // reduction.
    final byId = FoodCalculator.byId([
      item('dark_chocolate', 46.65, statisticRatio: 9.4242),
      item('cheese', 23.88),
      item('beef', 70.3608),
    ]);

    VerdictCheck check(List<MealIngredient> a, List<MealIngredient> b) {
      final options = [a, b];
      final totals = options
          .map((o) => FoodCalculator.mealCo2eGrams(byId, o))
          .toList();
      return FoodCalculator.checkVerdict(compareTotals(totals)!, byId, options);
    }

    test('per kg, cheese vs chocolate is refused despite a 48% gap', () {
      // The pair that disproved a flat threshold: 48.8% apart on means
      // and still swaps under medians.
      final result = check(
        const [MealIngredient(itemId: 'cheese', grams: 100)],
        const [MealIngredient(itemId: 'dark_chocolate', grams: 100)],
      );
      expect(result.block, VerdictBlock.uncertainItem);
      expect(result.item?.id, 'dark_chocolate');
      expect(result.requiredPercent, closeTo(89.4, 0.1));
    });

    test('per serving, a beef portion still beats a chocolate square', () {
      // The blanket block got this wrong. A 114 g beef portion is
      // 8.02 kg against 0.59 kg for a 12.6 g square -- a 92.7%
      // reduction, past anything the statistic choice could undo.
      final result = check(
        const [MealIngredient(itemId: 'dark_chocolate', grams: 12.6)],
        const [MealIngredient(itemId: 'beef', grams: 114)],
      );
      expect(result.block, VerdictBlock.none);
    });

    test('a 30 g chocolate serving on the winning side gets a verdict', () {
      // 1.40 kg against 8.02 kg is 82.6%, short of 89.4%. On medians it
      // is 0.15 kg against 8.02 kg, so no statistic choice reverses it.
      final result = check(
        const [MealIngredient(itemId: 'dark_chocolate', grams: 30)],
        const [MealIngredient(itemId: 'beef', grams: 114)],
      );
      expect(result.block, VerdictBlock.none);
    });

    test('the required gap comes from the ratio, not a constant', () {
      final result = check(
        const [MealIngredient(itemId: 'cheese', grams: 100)],
        const [MealIngredient(itemId: 'dark_chocolate', grams: 100)],
      );
      // (1 - 1/9.4242) x 100
      expect(result.requiredPercent, closeTo((1 - 1 / 9.4242) * 100, 1e-6));
    });
  });

  group('shipped ratios', () {
    final items = rawDatasetList(
      'data/app/food_items.json',
      'items',
    ).map(FoodItem.fromJson).toList();
    final byId = FoodCalculator.byId(items);

    VerdictCheck check(List<MealIngredient> a, List<MealIngredient> b) {
      final options = [a, b];
      final totals = options
          .map((o) => FoodCalculator.mealCo2eGrams(byId, o))
          .toList();
      return FoodCalculator.checkVerdict(compareTotals(totals)!, byId, options);
    }

    test('farmed fish against more eggs is refused, not given to eggs', () {
      // 1,363 g against 1,051 g is 23% on means. On Data S2 medians it
      // is 789 g against 947 g, so the winner would be the mean's.
      final result = check(
        const [MealIngredient(itemId: 'fish_farmed', grams: 100)],
        const [MealIngredient(itemId: 'eggs', grams: 225)],
      );
      expect(result.block, VerdictBlock.uncertainItem);
      expect(result.item?.id, 'fish_farmed');
      // 1 - 1.1093 / 1.7275
      expect(result.requiredPercent, closeTo(35.8, 0.1));
    });

    test('the same pair gets a verdict once it holds on medians', () {
      // 1,363 g against 701 g on means, 789 g against 631 g on medians.
      final result = check(
        const [MealIngredient(itemId: 'fish_farmed', grams: 100)],
        const [MealIngredient(itemId: 'eggs', grams: 150)],
      );
      expect(result.block, VerdictBlock.none);
    });

    test('a ratio below 1 on the winning side can reverse the order', () {
      // 348 g of salsa against 119 g of lamb is 65.7% on means, above
      // salsa's own 65.1% bar. On medians it is 121.4 g against 121.8 g.
      final result = check(
        const [MealIngredient(itemId: 'salsa', grams: 185)],
        const [MealIngredient(itemId: 'lamb', grams: 3)],
      );
      expect(result.block, VerdictBlock.uncertainItem);
      expect(result.item?.id, 'salsa');
      // 1 - 0.9781 / 2.8659
      expect(result.requiredPercent, closeTo(65.9, 0.1));
    });

    test('a tree nuts meal below zero on medians gets no verdict', () {
      // 12.9 g against 1.5 g on means; -39.9 g against 1.2 g on medians.
      final result = check(
        const [MealIngredient(itemId: 'tree_nuts', grams: 30)],
        const [MealIngredient(itemId: 'garlic', grams: 3)],
      );
      expect(result.block, VerdictBlock.uncertainItem);
      expect(result.item?.id, 'tree_nuts');
      // 100 is the no-bar sentinel here, not a reachable gap.
      expect(result.requiredPercent, 100);
    });

    test('tree nuts above zero on medians still need the exact gap', () {
      // 62.9 g against 1.5 g on means; 1.1 g against 1.2 g on medians.
      final result = check(
        const [
          MealIngredient(itemId: 'tree_nuts', grams: 30),
          MealIngredient(itemId: 'garlic', grams: 100),
        ],
        const [MealIngredient(itemId: 'garlic', grams: 3)],
      );
      expect(result.block, VerdictBlock.uncertainItem);
      expect(result.item?.id, 'tree_nuts');
      expect(result.requiredPercent, allOf(greaterThan(97.6), lessThan(100)));
    });
  });

  group('milk versus dark chocolate', () {
    final byId = FoodCalculator.byId([
      item('dark_chocolate', 46.65, statisticRatio: 9.4242),
      item('milk_chocolate', 19.35, statisticRatio: 2.431),
      item('beef', 70.3608),
    ]);

    VerdictBlock gate(List<MealIngredient> a, List<MealIngredient> b) {
      final options = [a, b];
      final totals = options
          .map((o) => FoodCalculator.mealCo2eGrams(byId, o))
          .toList();
      return FoodCalculator.checkVerdict(
        compareTotals(totals)!,
        byId,
        options,
      ).block;
    }

    test('is refused at any amounts, on either side', () {
      // 4,665 g against 38.7 g is a 99.2% gap, past both ratio bars.
      const dark = [MealIngredient(itemId: 'dark_chocolate', grams: 100)];
      const milk = [MealIngredient(itemId: 'milk_chocolate', grams: 2)];
      expect(gate(dark, milk), VerdictBlock.chocolatePair);
      expect(gate(milk, dark), VerdictBlock.chocolatePair);
    });

    test('does not block milk chocolate against another food', () {
      final result = gate(
        const [MealIngredient(itemId: 'milk_chocolate', grams: 12.6)],
        const [MealIngredient(itemId: 'beef', grams: 114)],
      );
      expect(result, VerdictBlock.none);
    });

    test('ignores a chocolate entered at 0 g', () {
      final result = gate(
        const [
          MealIngredient(itemId: 'dark_chocolate', grams: 0),
          MealIngredient(itemId: 'beef', grams: 114),
        ],
        const [MealIngredient(itemId: 'milk_chocolate', grams: 12.6)],
      );
      expect(result, VerdictBlock.none);
    });
  });

  group('zero-gram ingredients', () {
    test('are never named as the uncertain item', () {
      final byId = FoodCalculator.byId([
        item('wide', 10, statisticRatio: 5),
        item('narrow', 1, statisticRatio: 2),
        item('flat', 0.6),
      ]);
      // 100 g against 60 g on means; 50 g against 60 g on medians.
      final options = [
        const [
          MealIngredient(itemId: 'wide', grams: 0),
          MealIngredient(itemId: 'narrow', grams: 100),
        ],
        const [MealIngredient(itemId: 'flat', grams: 100)],
      ];
      final result = FoodCalculator.checkVerdict(
        compareTotals([
          for (final o in options) FoodCalculator.mealCo2eGrams(byId, o),
        ])!,
        byId,
        options,
      );
      expect(result.block, VerdictBlock.uncertainItem);
      expect(result.item?.id, 'narrow');
      expect(result.requiredPercent, closeTo(50, 1e-9));
    });
  });

  test('a 0 g line from another source tier does not raise the bar', () {
    final byId = FoodCalculator.byId([
      item('a', 10),
      item('b', 7),
      item('other', 5, sourceTier: 2),
    ]);
    final options = [
      const [MealIngredient(itemId: 'a', grams: 100)],
      const [
        MealIngredient(itemId: 'b', grams: 100),
        MealIngredient(itemId: 'other', grams: 0),
      ],
    ];
    final result = FoodCalculator.checkVerdict(
      compareTotals([
        for (final o in options) FoodCalculator.mealCo2eGrams(byId, o),
      ])!,
      byId,
      options,
    );
    expect(result.block, VerdictBlock.none);
  });

  group('tie groups', () {
    // Shipped values. Tree nuts sit at 0.43 only because of an orchard
    // land-use credit; without it they are ~3.69, just above peanuts.
    final tied = FoodCalculator.byId([
      item('tree_nuts', 0.43, tieGroup: 'nuts_luc'),
      item('peanuts', 3.23, tieGroup: 'nuts_luc'),
      item('carrots', 0.43, tieGroup: 'root_veg'),
      item('beetroot', 0.43, tieGroup: 'root_veg'),
      item('mushrooms', 2.13, tieGroup: 'mushroom_lca'),
      item('dried_shiitake', 18.61701923076923, tieGroup: 'mushroom_lca'),
      item('beef', 70.3608),
      item('tofu', 3.16),
      item('olive_oil', 10),
    ]);

    VerdictCheck check(List<MealIngredient> a, List<MealIngredient> b) =>
        FoodCalculator.checkVerdict(
          compareTotals([
            FoodCalculator.mealCo2eGrams(tied, a),
            FoodCalculator.mealCo2eGrams(tied, b),
          ])!,
          tied,
          [a, b],
        );

    test('tree nuts are not ranked against peanuts', () {
      // 86.7% apart, which clears the 20% floor, so nothing else in
      // the gate catches it. Flattened to one nut figure the meals are
      // identical.
      final result = check(
        const [MealIngredient(itemId: 'tree_nuts', grams: 100)],
        const [MealIngredient(itemId: 'peanuts', grams: 100)],
      );
      expect(result.block, VerdictBlock.tiedBasis);
    });

    test('a tie group inside one option cannot block it', () {
      // Both nuts on one side add the same mass either way, so the
      // beef comparison is untouched.
      final result = check(
        const [
          MealIngredient(itemId: 'tree_nuts', grams: 100),
          MealIngredient(itemId: 'peanuts', grams: 100),
        ],
        const [MealIngredient(itemId: 'beef', grams: 100)],
      );
      expect(result.block, VerdictBlock.none);
    });

    test('a 0 g tie mate does not change the verdict', () {
      // The 0 g nuts would flatten the peanuts to 0.43 and flip the winner.
      final result = check(
        const [
          MealIngredient(itemId: 'olive_oil', grams: 15),
          MealIngredient(itemId: 'tree_nuts', grams: 0),
        ],
        const [MealIngredient(itemId: 'peanuts', grams: 100)],
      );
      expect(result.block, VerdictBlock.none);
    });

    test('a 0 g tie mate does not make a group span both options', () {
      final result = check(
        const [
          MealIngredient(itemId: 'olive_oil', grams: 15),
          MealIngredient(itemId: 'tree_nuts', grams: 0),
        ],
        const [
          MealIngredient(itemId: 'tree_nuts', grams: 100),
          MealIngredient(itemId: 'peanuts', grams: 100),
        ],
      );
      expect(result.block, VerdictBlock.none);
    });

    test('a 0 g tie mate does not lower the shared factor', () {
      final result = check(
        const [
          MealIngredient(itemId: 'peanuts', grams: 100),
          MealIngredient(itemId: 'tree_nuts', grams: 0),
        ],
        const [
          MealIngredient(itemId: 'peanuts', grams: 10),
          MealIngredient(itemId: 'olive_oil', grams: 10),
        ],
      );
      expect(result.block, VerdictBlock.none);
    });

    test('tie mates on one shared value do not block anything', () {
      // carrots and beetroot are the same number, so flattening is a
      // no-op and the beef-vs-tofu answer stands.
      final result = check(
        const [
          MealIngredient(itemId: 'beef', grams: 100),
          MealIngredient(itemId: 'carrots', grams: 100),
        ],
        const [
          MealIngredient(itemId: 'tofu', grams: 100),
          MealIngredient(itemId: 'beetroot', grams: 100),
        ],
      );
      expect(result.block, VerdictBlock.none);
    });

    test('an incidental tie does not veto a real difference', () {
      // The mushrooms differ 8.7x across the sides, but beef vs tofu
      // dominates: flattened the gap widens rather than closing.
      final result = check(
        const [
          MealIngredient(itemId: 'beef', grams: 100),
          MealIngredient(itemId: 'mushrooms', grams: 100),
        ],
        const [
          MealIngredient(itemId: 'tofu', grams: 100),
          MealIngredient(itemId: 'dried_shiitake', grams: 100),
        ],
      );
      expect(result.block, VerdictBlock.none);
    });

    test('a verdict the flattening reverses is refused', () {
      // A is 143 g CO2e against B's 323, so A wins on shipped values.
      // Flatten the nut pair and A is 143 against B's 43 -- B wins.
      // A winner that swaps under its own tie group is not a winner,
      // and it gets its own block: the tiedBasis copy would promise
      // the two sides land within the floor, which here they do not.
      final result = check(
        const [
          MealIngredient(itemId: 'tree_nuts', grams: 100),
          MealIngredient(itemId: 'olive_oil', grams: 10),
        ],
        const [MealIngredient(itemId: 'peanuts', grams: 100)],
      );
      expect(result.block, VerdictBlock.tiedBasisFlips);
    });

    test('a flip 80% wide is not reported as landing within the floor', () {
      // Shipped mushroom pair: 1861.7 vs 1065.0 g, B ahead by 42.8%.
      // Flattened to 2.13 it is 213 vs 1065 -- A ahead by 80%. Naming
      // this tiedBasis told the user the meals land within 20% of each
      // other, which is false in both directions.
      final result = check(
        const [MealIngredient(itemId: 'dried_shiitake', grams: 100)],
        const [MealIngredient(itemId: 'mushrooms', grams: 500)],
      );
      expect(result.block, VerdictBlock.tiedBasisFlips);
    });

    test('a sub-floor gap is too close, not a tied basis', () {
      // Two tie mates on one shared factor, 9.1% apart on quantity
      // alone. Flattening is a no-op, so blaming the tie group told
      // the user their ingredients disagree when they hold one value.
      final byId = FoodCalculator.byId([
        item('cabbage', 0.51, tieGroup: 'pn_brassicas'),
        item('broccoli', 0.51, tieGroup: 'pn_brassicas'),
      ]);
      final options = [
        const [MealIngredient(itemId: 'cabbage', grams: 100)],
        const [MealIngredient(itemId: 'broccoli', grams: 110)],
      ];
      final summary = compareTotals([
        for (final o in options) FoodCalculator.mealCo2eGrams(byId, o),
      ])!;
      expect(summary.deltaPercent, closeTo(9.09, 0.01));
      expect(
        FoodCalculator.checkVerdict(summary, byId, options).block,
        VerdictBlock.tooClose,
      );
    });
  });

  group('unknown ids', () {
    final byId = FoodCalculator.byId([item('beef', 70.3608)]);

    test('checkVerdict throws rather than dropping the ingredient', () {
      // Skipping made the gate more permissive than the totals it
      // guards: the dropped item left the tier set, the statistic scan
      // and the flattened totals alike.
      const options = [
        [MealIngredient(itemId: 'unicorn', grams: 100)],
        [MealIngredient(itemId: 'beef', grams: 100)],
      ];
      expect(
        () => FoodCalculator.checkVerdict(
          const ComparisonSummary(
            bestIndex: 0,
            worstIndex: 1,
            deltaGrams: 100,
            deltaPercent: 90,
          ),
          byId,
          options,
        ),
        throwsArgumentError,
      );
    });
  });
}
