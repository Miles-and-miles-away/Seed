# PDR: Phase 8 Food Carbon Calculator -- Post-Design Review

**Created:** 2026-08-29, retrospectively. The feature shipped in
July 2026 without a PDR; food was the only calculator workstream
without one, which is why its decisions and product rules had
accumulated inside the evidence base.
**Status:** Feature shipped (Phase 8.7-8.12; 166 items since the 2026-09-01 dedup of two duplicate rows). Decisions
D1-D21 settled. The comparison gate enforces the never-rank rules
as of 2026-08-29. `cream` shipped 2026-08-29 and nothing in
section 6 now blocks the feature.
**Purpose:** The working record for the food calculator -- standing
decisions and why, the comparison gating, the action-library
additions, the binding copy and UI rules, and the live open list.
The evidence base (source landscape, scope, verified factors,
chosen values, serving presets, sanity invariants) lives in
[RESEARCH_FOOD.md](./RESEARCH_FOOD.md).

**Authority split** (audited 2026-08-30; the rule-3 dedup pass
ran 2026-09-01). **RESEARCH_FOOD.md is the authority for any item
factor** and this document is the authority for any bar, copy
rule or action value; where the two disagree, fix the copy here
rather than editing the evidence to match. The 2026-09-01 pass
removed the duplicated figures the 2026-08-30 audit found: the
section 4 action-derivation table and copy rules 18-20 now point
at the RESEARCH sections instead of restating item factors, and
RESEARCH_FOOD's R6 and its tier-2 boundary note point here
instead of restating the gate bars. Values still present in both
files are either this document's own (bars, action values) or
dated closure records, which record what happened rather than
stating a live figure.
**Companion docs:**
[RESEARCH_FOOD.md](./RESEARCH_FOOD.md) (evidence base),
[RESEARCH_FOOD_ARCHIVE.md](./RESEARCH_FOOD_ARCHIVE.md) (executed
and closed detail, serving both live documents),
[PLAN_PHASE_8.md](./PLAN_PHASE_8.md) Part 2 (feature plan),
[AUDIT_ACTION_DATA.md](./AUDIT_ACTION_DATA.md) (sourcing and points
rules), [DOCUMENT_TYPES.md](./DOCUMENT_TYPES.md) (what belongs
where).

---

## 1. Scope & Current State

**Shipped:** `data/app/food_items.json` (166 items, every source
object with no empty field), `lib/features/food/` and
`test/features/food/`. The calculator compares exactly
two meals side by side, states a verdict only when the gate allows
it, and banks the avoided difference as a `customActions` entry.

**Verified 2026-08-29:** `flutter analyze` clean, food suite 94
passing (was 91 before the `cream` row and its pin).

**Known not done**, all tracked in section 6: a verification pass
over the 123 v2 additions is still owed, and the app has never
been run on a device -- every claim about the picker, the preset
labels, the no-verdict dialog and the methodology page rests on
unit and widget tests alone.

**This document was assembled from RESEARCH_FOOD.md**, which had
carried both document types since July. The section mapping is in
Appendix A. Cite the rules here by name rather than by number.

---

## 2. Standing Decisions

Owner-approved. Each is evidenced in RESEARCH_FOOD.md at the
section named; the reasoning summary is here so the decisions can
be read without the evidence.

| Id | Date | Decision | Evidence |
|---|---|---|---|
| D1 | 2026-07-18 | Ship Poore & Nemecek **means**, not the famous median set. The medians were retired by OWID in 2022; the means are live-quotable digit for digit. The median set stays an approved fallback, disclosed whenever used | RESEARCH sec 1 |
| D20 | - | Amends D1: the median fallback is Poore & Nemecek's own Data S2 medians with supply-chain losses (the archived copy D12 uses), not the archived OWID medians without losses. Data S2 medians sit on the boundary of the shipped means, so a fallback item would change the statistic only, not the boundary too. The OWID set stays as provenance for the beef 60 and chocolate 19 figures that users meet elsewhere. The two median sets differ widely (dark chocolate 4.95 against 18.7), so a fallback names its set. No item ships a fallback | RESEARCH sec 1, sec 2 |
| D2 | 2026-07-18 | Beer ships 1.2 kg/L. The 0.51-0.84 packaged-LCA range is science-sheet spread context only | RESEARCH sec 3.7 |
| D3 | 2026-07-20 | Oats 1.84 = (2.48 + 1.20)/2, both inputs access-dated; the current read gives 1.90 = (2.48 + 1.32)/2. The live CarbonCloud input drifts; re-read it at every data pass | RESEARCH sec 3.4 |
| D4 | 2026-07-20 | One documented plant-alternative baseline for every meatless action: 200 g CO2e per 100 g serving, rounded **up** so the saving rounds down | sec 4 here |
| D5 | 2026-08-01 | Drop the dairy-herd beef item. A single `Beef` ships, because no label, menu or receipt tells a shopper which herd their beef came from | RESEARCH sec 3.1 |
| D6 | 2026-08-01 | Beef ships 70.3608, the production-weighted mean of the two P&N rows, using OWID's own published weights | RESEARCH sec 4 |
| D7 | 2026-08-01 | Oils were shipped as per-litre values in a per-kg field. Corrected: olive 5.42 -> 5.941953, palm 7.32 -> 7.955247 | RESEARCH sec 3.9 |
| D8 | 2026-08-02 | `cane_sugar` 3.20 -> `sugar` 2.922. Same defect class as D5: a split nobody can answer at the point of eating | RESEARCH sec 4 |
| D9 | 2026-08-02 | Pasta 1.57 -> 2.290444. P&N's "Wheat & Rye" unit is 1 kg of **bread**, not grain | RESEARCH sec 4 |
| D10 | 2026-08-02 | Peas 0.98 -> 0.53 and the item moved to `vegetables`. P&N's "Peas" row is dry peas without pod | RESEARCH sec 4 |
| D11 | 2026-08-08 | The seafood source decision: P&N-anchored with Gephart filling species gaps, mixed sources allowed but **ranking across them is not** | RESEARCH sec 2, archive sec 7 |
| D12 | - | `statistic_ratio` = shipped mean / Poore & Nemecek's own Data S2 median, both with supply-chain losses. Replaces the archived OWID median without losses for this ratio only; D1's fallback is unchanged. Three items carry a ratio: dark chocolate 9.4242, coffee 3.5006, tomatoes 3.2154. Farmed fish, farmed prawns and tree nuts no longer do. Without a ratio, a 20% gap is safe only per kg at equal mass. With free amounts, two items whose mean/median ratios differ by more than 1.25x can reverse above a 20% gap | RESEARCH sec 1, sec 6 |
| D19 | - | Amends D12: items derived from a ratio-bearing product carry a ratio. A child that only scales its parent by a fixed mass ratio carries the parent ratio exactly, because one factor on the mean and the median leaves their ratio unchanged: `coffee_instant` 3.5006, `tomato_paste`, `ketchup` and `pasta_sauce_tomato` 3.2154. A recipe child carries its shipped value over the same recipe priced on Data S2 medians, only at 2x or above: `salsa` 2.8659, `milk_chocolate` 2.4310. `baked_beans` (1.47x) and `frozen_pizza` (1.28x) carry none. D21 supersedes this: they now carry 1.4672 and 1.2811. A sum of medians is not the median of a sum, so the two recipe ratios are approximations. The D12 limit applies below 2x: a 20% gap is safe only per kg at equal mass | RESEARCH sec 6 |
| D21 | - | Supersedes the 2x cut-off in D12 and D19, and the widest-ratio bar. The gate totals each meal twice, on the shipped means and on medians (mean / `statistic_ratio`, or `median_kg_co2e_per_kg` where set), and refuses a verdict whose winner loses or ties on medians. The bar is exact per pair: with R = mean total / median total, the order holds once the gap exceeds 1 - R(best) / R(worst). One ratio item against ratio-free items gives the old 1 - 1/r, so D12 is a special case. Where the ratio item is on the winning side no reversal is possible, and the old bar refused too much. Every item with a positive Data S2 median carries a ratio: 127 items, 124 of them tier 1. A row item takes its row ratio, a scaled child the parent ratio, and a recipe or blend its value over the recipe priced on medians. Tinned beans and chickpeas carry 1.0596: only their dry-pulse leg has a median, and the CarbonCloud half and the canning term count as fixed. Tree nuts have a negative Data S2 median (Nuts, mean 0.43, median -1.33), which no positive ratio can express, so they carry `median_kg_co2e_per_kg` = -1.33. When the meal that emits more on means has a median total of zero or below, the gate refuses at any gap. 38 items have no published median and count as 1, so the 20% and 50% bars alone guard them. Before, on the D12/D19 data and gate with D16: 6,872 dealable food-deck pairs, 18 of them reverse or tie on medians. After: 7,060 pairs, none | RESEARCH sec 6 |
| D13 | - | `source_tier` records the system boundary of the shipped value, not who published it. Tier 1: cradle to retail with land-use change and supply-chain losses, as Poore & Nemecek publish it, including values derived from P&N rows by mass, water or recipe and values from another model that also ends at the store. Tier 2: any other boundary (farm gate, landing, factory or distillery gate, or Agribalyse's direct-only land-use change). A derived item carries its parent's tier. Tier 3 is retired: its eight P&N-derived rows and `butter` moved to tier 1. Replaces the earlier reading of tier as "second source" | RESEARCH sec 1 |
| D18 | - | Amends D13: a derived item carries its parent's tier, except an ingredient-only floor of a processed product, which is tier 2. Such an item counts its ingredients only, and its notes state that the product's own processing and packaging are not counted, so its boundary is narrower than cradle to retail. `sake`, `crisps` and `popcorn` move to tier 2. The borderline items stay tier 1 and are listed in RESEARCH sec 1 | RESEARCH sec 1 |
| D14 | - | The confidence of an item is that of its weakest input. An unsourced app assumption that moves the value caps the item at medium. A derived item is never graded above its parent. A disclosed omission (a floor) or an assumption that only sets a preset does not lower the grade | RESEARCH sec 3 |
| D15 | - | A derived input uses the archived primary figure, and an unsourced intermediate is recomputed from its inputs. Tortilla water is the USDA SR28 value (flour 31.98%, corn 45.89%), replacing a mirror page. `breakfast_cereal` ships the AGRIBALYSE 3.2 row 32014 total, 3.4, whose home stage is 0, replacing the AGRIBALYSE 4 figure 3.33. The `sweets` low end is the half-and-half sugar and corn syrup recipe. Oil densities are the midpoints of the Codex ranges (sunflower 0.9205, rapeseed 0.917), which moves `seed_oil` and its children | RESEARCH sec 3.4, 3.9 |
| D16 | - | The Higher or Lower food deck deals a pair only when `FoodCalculator.checkVerdict` states a verdict on the two default servings, so the quiz never ranks a pair the calculator refuses. The 20% card gap still applies on top | sec 3 here |
| D17 | - | `FoodCalculator.checkVerdict` refuses milk chocolate against dark chocolate at any amounts, with its own block (`VerdictBlock.chocolatePair`), so copy rule 18 is enforced in code. `milk_chocolate` moves to tier 1: its value is a recipe priced on Poore & Nemecek rows, which D13 puts in tier 1, and its cocoa leg (60% of the value) is the dark-chocolate row, which carries manufacture and packaging to retail. With D18 the food deck goes from 131 to 129 cards | RESEARCH sec 3.8 |

**D11 was numbered D8 when it was taken**, colliding with the sugar
decision. It was renumbered on 2026-08-29: the sugar decision is
the rightful member of the dated D1-D10 run, and the seafood
decision postdates all of them. Anything written before that date
calling the seafood decision D8 means D11. A decision id is a
permanent handle, so neither number will be reused.

---

## 3. Comparison Gating

The calculator states a verdict only when the reduction clears
every applicable bar. The bars are product rules and live here; the
numeric pins that test them are data pins and live in
RESEARCH_FOOD.md section 6.

Implemented in `FoodCalculator.checkVerdict`.

| Bar | Value | Applies when |
|---|---|---|
| `verdictMinPercent` | 20% | Always, as the floor |
| `crossTierMinPercent` | 50% | The two meals draw on more than one `source_tier` |
| Median re-total | winner must still win on medians | Always; an item without a `statistic_ratio` or `median_kg_co2e_per_kg` counts as 1 (D21) |
| Tie-group flattening | verdict must survive | A `tie_group` appears on both sides |
| Chocolate pair | always refused | `milk_chocolate` on one side and `dark_chocolate` on another (D17) |

**Why each exists.**

The 20% floor alone is not enough. For the 36 P&N products
in `food_statistic_threshold_test.dart`, with the three
statistic-sensitive items excluded, every pair separated by 20% or
more keeps its ordering per kg, or ties, under either statistic
except oatmeal vs tofu (21.5%). The test skips tied pairs, such as
barley and maize, which are tied on medians. No item ships the oatmeal mean alone, and oats and
tofu sit in different source tiers, so the cross-tier bar covers
that pair. The test re-derives all of this on every run. The other
7 Data S2 rows (the five oils, soy milk and the retired dairy-herd
beef) are not in the test. Over all 43 rows, with the same three
items excluded, one more pair reverses above 20%: soybean oil vs
eggs (RESEARCH sec 6). With free amounts more pairs can reverse, for
example 100 g farmed fish against 225 g eggs (23%). So since D21 the
gate also re-totals both meals on medians.

The Higher or Lower food deck answers to the same gate (D16): it
deals a pair only when `checkVerdict` states a verdict on the two
default servings.

The cross-tier bar exists because a tier-2 row is measured to a
different boundary from a tier-1 row (D13). A farm-gate row reads
about 20-30% low against the tier-1 boundary (an app estimate), and
a row on another accounting can move either way. Only a gap far
wider than that offset survives the mismatch.

The median re-total is **a threshold, not a ban**. A first pass
blocked the statistic-sensitive items outright, which was too
blunt: a 114 g beef portion emits 13.6 times a 12.6 g chocolate
square, and no statistic choice reverses that. Blocking cheese
versus chocolate at 48.8% is right: on medians cheese is the higher
one. Since D21 a 30 g chocolate serving against the same beef
portion (82.6%) gets a verdict. Chocolate is on the winning side,
and on medians it is 0.15 kg against 8.02 kg. When the median check
fails but the exact bar is under the 20% or 50% floor, the floor's
reason is given instead. When the meal that emits more on means has
a median total of zero or below, which only tree nuts can cause, the
gate refuses and states no bar.

The tie-group rule flattens every tie group that spans both options
to its lowest member factor and re-runs the comparison. A verdict
that does not survive that was reading an artefact of the
derivation rather than a measured difference. It is what finally
enforced copy rules 3 and 13: tree nuts versus peanuts cleared the
20% floor at 86.7% (and, before D12, tree nuts' own 53.5% statistic
bar), so nothing else in the gate caught it, and palm versus olive at 25.3%
was rankable against an explicit prohibition. A tie group confined
to one option is ignored, because it adds the same mass either way
and cannot manufacture a delta.

**When the gate declines, the user is owed the reason.** A "why is
there no result?" action names which case applies -- meals
genuinely close, sources incompatible, one ingredient's evidence
too wide, the gap resting on a shared derivation, a winner that
swaps when that derivation is held to one value, or milk chocolate
against dark chocolate -- and, where a gap could help, what gap
would have been needed. Marking a column "best" and
offering the banking action are verdicts too, and answer to the
same gate.

---

## 4. Action-Data Consistency (`co2_actions_database.json`)

Consequences of decision D1 (means) for the existing actions --
corrections land in the SAME PR as the dataset (never two numbers
for one swap in the app):

**Restructured 2026-08-08.** The four per-item swap actions are
retired. `meatless_meal_beef` and `meatless_meal_chicken` merged
into two tier actions, `plant_milk_vs_dairy` was renamed, and
`meatless_meal_pork` moved to `research_only_records` (which the
seeder does not read). Each retired id that has a successor
survives on it as `provenance_research_id`. All three successors
now live in `co2_actions_database.json` -- they used to be
seeder-only -- alongside `skip_fish`, which was never one of the
four.

| Action | Covers | Shipped | Binding derivation |
|--------|--------|--------:|--------------------|
| `skip_high_impact_food` (per 100 g) | beef | **6800 g** | beef 7036 g minus the 200 g plant baseline = 6836, rounded down; arithmetic in the action's calculation_notes, factors in RESEARCH sec 3.1 |
| `skip_medium_impact_food` (per 100 g) | chicken, pork | **780 g** | binds to chicken, the smaller implied saving; arithmetic in the action's calculation_notes, factors in RESEARCH sec 3.1 |
| `plant_milk` (per 250 ml) | oat, soy | **460 g** | binds to soy milk, the smaller saving, and deliberately sits below it; arithmetic in the action's calculation_notes, factors in RESEARCH sec 3.2/3.7 |
| `skip_fish` (per 150 g) | white fish | **460 g** | binds to the white-fish fillet minus a 150 g plant baseline (300 g, rounded up), so both legs are one serving; arithmetic in the action's calculation_notes, factor in RESEARCH sec 3.1 |

The merge had left each tier action crediting its *highest*
item, so a chicken skip paid 1.27x its real saving. That
contradicts the conservative rule `plant_milk` already
followed, so `skip_medium_impact_food` was re-based on the tier
minimum (1000 -> 780, a -22% cut to shipped rewards).
`skip_high_impact_food` is resolved by scope instead (owner
decision): it covers beef only, so lamb is no longer credited
and the action ships the full beef swap, 6800 g. **Both are
points-economy changes.**

Standing rules the table encodes (D4, 2026-07-20):

- **A multi-item action binds to the SMALLEST implied saving
  among the items it names**, never the largest and never a mean
  -- the reward must be honest whichever item the user actually
  skipped. Asserted by `food_action_consistency_test.dart`.

- **One documented plant-alternative baseline**, 200 g CO2e per
  100 g serving (beans/lentils, OWID "Other Pulses" mean
  1.79 kg/kg = 179 g, rounded UP -- rounding the baseline up
  rounds the saving down). Savings round DOWN to two significant
  figures. Asserted by `food_action_consistency_test.dart`.
- **Every food action records statistic + losses basis** in its
  notes ("global MEAN with supply-chain losses, cradle-to-retail")
  and cites the mean, never the legacy median.

`skip_fish` was also re-derived 2026-08-08 with D11, **a -53% cut**
(1200 -> 560 g): it previously read the assembled `fish_wild` 9.5
that D11 retired. The test asserts `fish_wild` is gone so the old
value cannot silently return.

The seeder (`scripts/seed/seed_action_library.js`) hardcodes none
of these -- it reads `actions` from the JSON, so a value change
here needs a re-seed, not a code edit.

The closed fix log for these is in
[RESEARCH_FOOD_ARCHIVE.md](./RESEARCH_FOOD_ARCHIVE.md) section 1.

---

## 5. Copy & UI Rules (binding)

Derived from the coherence audit. Every one is a requirement on
the calculator UI and the science sheets, not a suggestion:

1. **Coffee entry defaults to the per-cup preset**, never the raw
   grams field; any per-kg bar for coffee carries the sublabel
   "per kg of dry grounds -- one cup uses ~10 g (~0.29 kg CO2e)";
   coffee is excluded from auto-generated "worst item" copy.
   (Coffee is the #2 per-kg bar for a food consumed 10 g at a
   time; a user typing 250 "ml" into the grams field computes
   7.13 kg CO2e -- an 18-71x overcount vs the published per-cup
   band, 25x vs the 10 g preset.)
2. **Dark chocolate sublabel**: "mostly land-use change
   (deforestation-linked cocoa); sourcing moves this from
   near-zero to 46+". At 46.65 it is the #3 bar and will be
   disbelieved without it. The science sheet states the statistic
   (mean) explicitly.
3. **Tree-nut credit note** on the science sheet (orchard LUC credit;
   ~3.7 without it); suppress "lowest footprint" copy; never
   display negative values.
4. **Comparative-copy rule**, as shipped in
   `FoodCalculator.checkVerdict`: "X emits less than Y" sentences
   only when the reduction clears every applicable bar. **The bars
   and the reasoning behind each are section 3 of this document
   and are not restated here.** What this rule adds is the copy
   consequence: below the bar, present both totals without a
   verdict, and without the "best" marker or the banking action,
   since both are verdicts too.

   The reasoning is stated in the in-app methodology page, not
   just in this document: users are told that a minority of
   high-impact producers pulls each average above the typical
   farm, that the study also publishes a midpoint, that close
   pairs can swap between the two, and that a few foods need a
   much wider gap before they can be ranked because their own two
   published figures disagree by more than a factor of two. When
   the app declines, the reason is one tap away -- see the "why is
   there no result?" requirement in section 3.
5. **Beer vs wine copy names the serving, not the liquid**: per
   litre wine > beer, but per serving a 330 ml can (0.40 kg) > a
   150 ml glass (0.27 kg).
6. **Rice raw-weight helper in the quantity editor** (not only the
   methodology page): "We count the dry weight you buy -- a
   rice-cooker cup is 150 g raw, ~330 g once cooked; enter the
   raw amount." This is a silent 2.2x error path.
7. **Bread/pasta basis note** (corrected with D9 -- the v1 wording
   "grain factor (Wheat & Rye); baking/drying energy not counted"
   was wrong for bread): P&N's "Wheat & Rye" functional unit IS
   1 kg of bread at retail, so milling and baking are already
   inside `bread` 1.57 and only post-shelf steps are excluded.
   `pasta` 2.290444 is that same anchor re-based for moisture
   (bread 39% water, dry pasta 11%); what stays uncounted there is
   the difference between baking a loaf and drying pasta, and home
   boiling. The shipped `calculation_notes` on both rows already
   say this.
8. **Prawns spread caveat** on the science sheet ("single global
   farmed-prawn category, large spread"); never pin or copy the
   prawns-vs-cheese ordering.
9. **Butter non-P&N note**: "not in Poore & Nemecek; mean of three
   independent published figures (10.18-12.2)". Not "dairy LCAs"
   -- the v2 verification pass established that none of the three
   is a primary dairy study (a national-database portion figure, a
   meta-aggregator, a modelled benchmark, all live pages that
   drift), and the shipped notes say so.
10. **Mean-vs-median methodology explainer** on the methodology
    page: "you may have seen beef = 60 -- that is the median of
    the same study; we show the production-weighted mean." Users
    WILL cross-check against the famous chart.
11. **Tie-cluster sort rule**: stable secondary sort
    (alphabetical) in ranked views so tie-cluster items don't
    jitter.
12. **Berries "includes grapes" note** on the science sheet; no
    berries-vs-bread comparative copy.
13. **Palm-vs-olive: no superlatives or ordering copy**;
    methodology note per section 3.9.
14. **Tea inherits the coffee rule**:
    preset-only entry, per-kg sublabel ("per kg of dry leaves --
    one tea bag uses ~2 g (~18 g CO2e)"), excluded from
    auto-generated "worst item" copy. The methodology sheet states
    prominently that home boiling is excluded and that published
    per-cup tea figures are mostly kettle energy.
15. **Plant-based meat disclosure**: science
    sheet states the category breadth (soy mince to formulated
    patties), that the underlying LCAs are company-commissioned
    with narrower boundaries, and that the value was uplifted and
    rounded up to compensate; never rank it against eggs or rice
    (ties).
16. **Wild fish notes** (re-based with D11 -- the single
    `fish_wild` row this rule was written for is retired): `tuna`
    covers tinned tuna as well as the steak and carries both
    presets; `small_fish` takes sardines, herring, mackerel and
    anchovies; `white_fish` takes cod, haddock and hake. All three
    are tier 2 on an edible-weight basis, so the flatfish and
    species-spread caveats stay on the science sheet, and none of
    them may be ranked against a tier-1 row like chicken under the
    cross-tier bar.
17. **Small fish / canned beans copy rules**:
    small oily fish sits in the same low-impact neighbourhood as
    eggs and plant-based meat -- no ranked-step copy; fish
    presets are drained / edible weights and the quantity editor
    says so (whole-fish grams typed raw would overstate ~2.5x).
    Canned vs dry beans are different weight bases -- the
    quantity editor says "drained weight" on the canned item and
    "dry weight" on the dry item, and no per-kg comparison copy
    is generated between them.
18. **No chocolate-vs-chocolate verdict** (added 2026-08-29). The
    app must never name a winner between `milk_chocolate` and
    `dark_chocolate`, and must never quote the percentage gap
    between them, whatever the arithmetic happens to allow on the
    day. Milk chocolate genuinely is lower per kg, so the ORDERING
    may be stated in prose; the SIZE of the gap may not, because it
    is set by a 2-3x disagreement between the two sources about
    cocoa rather than by anything measured about the two bars. The
    2026-08-29 re-derivation (RESEARCH sec 3.8 carries the values)
    put the pair below dark chocolate's statistic bar (58.52%
    against 89.39% since D12). Since D17 the gate refuses the pair
    at any amounts with its own block, so the refusal no longer
    rests on either number. Same shape as rule 13 (palm vs olive):
    direction sayable, magnitude not.
19. **`peanut_butter` and `peanuts` are one number** (added
    2026-08-29). Both ship the identical groundnut value (RESEARCH
    sec 3.3) -- peanut butter is ground peanuts
    and the dataset now says so. An exact tie is the honest answer:
    no verdict, no "best" marker, no banking action between them.
    Any future divergence needs new evidence for grinding energy or
    packaging, not a re-imported roast-yield uplift, which is a
    double count against the P&N groundnut basis (section 2.1).
20. **No cream-vs-butter verdict, and no lighter cream aliased
    onto the `cream` row** (added 2026-08-29 with the row;
    rationale updated 2026-09-01 when butter was re-derived from
    milk). Butter and cream are now both total-solids derivations
    from the one P&N milk row (RESEARCH sec 3.2), so their roughly
    2x gap is the shared derivation, not a measurement; they share
    `derived_strained_dairy` and the gate refuses the pair. This
    rule keeps the refusal if either number moves. Separately,
    `cream` is heavy cream at 36% milkfat: lighter creams work out
    materially lower on the same arithmetic, so aliasing them here
    would repeat the tree-nut/peanut error. The science sheet
    states the fat basis and that the number is the total-solids
    end of a range whose fat-weighted end is higher (RESEARCH sec
    3.2 carries both ends).

Also required by section 4 of this document: the food actions and the dataset must
ship in the same PR (never two numbers for one swap in the app),
and the beans/lentils item must never carry the OWID peas quote.

---

## 6. Open Items

Closures from the 2026-07-18/19/20 research passes are logged in
[RESEARCH_FOOD_ARCHIVE.md](./RESEARCH_FOOD_ARCHIVE.md) section 2.

Standing rules -- permanent by design, never "done", re-checked
or enforced at every data pass (moved out of the open list
2026-07-20 so they stop reading as pending tasks):

- **Oats live input re-read** (recurring): D3's CarbonCloud input
  drifts (1.25 -> 1.20); re-read at each data pass and recompute
  the average. Last re-read: 1.32 (archived copy),
  average 1.90.
- **Median fallback provenance** (conditional rule, currently
  unused): if any item ever falls back to a median, use Poore &
  Nemecek's Data S2 median with losses (D20), cite the archived
  Data S2 copy (RESEARCH section 1) and disclose the statistic in
  calculation_notes and the science sheet. The archived grapher
  endpoint is provenance for the famous median figures only. No
  item uses the fallback today.
- **CarbonCloud no-URL guard** (prohibition, permanently in
  force): the rows dropped as unverifiable (assorted cheese
  variants, chickpeas, potato starch/chips, NL tomato, red
  cabbage, dry onion, oats-UK farm benchmark) must not be
  resurrected into `sources[]` without full product URLs and
  fresh values.

**This list is the single live record for the food dataset.** The
entries marked "moved here" were previously kept in
[RESEARCH_FOOD_ARCHIVE.md](./RESEARCH_FOOD_ARCHIVE.md) section 0
or section 12.4, both of which are closed and carry no live
instructions.

Closed on the 2026-08-29 pass, one line each. The full closure
records are in
[RESEARCH_FOOD_ARCHIVE.md](./RESEARCH_FOOD_ARCHIVE.md) section 13,
with the longer write-ups in its sections 10 to 12.

| Closed | Outcome |
|---|---|
| `comparable` / `tie_group` read by no code | `tie_group` wired and curated to one meaning; `comparable` deleted |
| `shellfish` / `marisco` 19.2x fork | Closed by completing the category across all five rows, not by cutting the term |
| `plant_based_meat` may be ~3x low | Kept at 4.5; the 3x was a cradle-to-fork boundary artefact |
| `milk_chocolate` below its recipe floor | Re-derived 14.9 -> 19.35 |
| `peanut_butter` withdrawn roast uplift | Withdrawal applied, 3.39202 -> 3.23 |
| actionLibrary re-seed (FR-22) | Re-seeded and verified live, bundled with E1 |
| RESEARCH_FOOD.md carried two types | Split; sections 7-10 became this document |
| The v2 item spec had no sibling type | Folded into the archive, file retired |
| Umbrella-word and homonym forks | Two homonyms fixed; six category words were never defects |
| Cream has no row | Ships at 11.222704, total-solids allocation from milk |
| Two verification reports were lost | Not recoverable; see below |

**On the two lost reports** (closed 2026-08-29, owner decision). The
gap-fill and notes agents died on a session limit after writing their
patches but before writing their reports, so their
flagged-contradiction lists never existed and cannot be reconstructed.
Closing it as unrecoverable rather than carrying a task nobody can do.
The ground they would have covered has since been swept twice: the v2
verification pass produced the concrete defect list that is still open
below, and the 2026-08-29 retrospective re-swept the dataset and found
the derived-row class. What remains owed is that open defect list, not
a report.

Closed on the 2026-09-01 pass, one line each. The full closure
records are in
[RESEARCH_FOOD_ARCHIVE.md](./RESEARCH_FOOD_ARCHIVE.md) section 14.

| Closed | Outcome |
|---|---|
| The v2 verification pass's open defect list | Every entry actioned: D7 oil correction on crisps/popcorn/instant_noodles; the four prepared-weight presets converted to as-purchased with labelled ratios; edamame re-based to the vegetable anchor (D10 precedent); soy_tvp scaled by the Agribalyse dry/tofu ratio; `bread` folded into `bread_wheat` and `palm_soy_oil` became `soybean_oil` (167 -> 166 items); beer's contradicting aggregator source removed; cured_meat's swapped quote and dead URL removed; the synthesised quotes re-transcribed from live fetches; frozen_pizza's 170 g preset sourced; asparagus's Stoessel note corrected; all 153 josephpoore.com citations reached and verified, URLs canonicalized |
| `skip_fish` no sources | Transcribed from white_fish + pulses baseline; confidence medium |
| `skip_food_delivery` at 0 g | Retired to `research_only_records` (use_natural_light precedent); re-seed pending |
| 50% `crossTierMinPercent` boundary unpinned | Pinned: 50.0% exactly passes, a hair under refuses |
| Fourteen numbers in both documents | Rule-3 dedup pass ran; header records the standing authority split |
| Tidaker et al. 2021 full text | Obtained and verified; the steel-tin snippet is not in the paper; beans_canned bounded from below, value unchanged |
| `butter` irreconcilable with `milk_dairy` | Re-derived from milk on total solids, 12.0 -> 21.574980 (AH697 81.30% solids); copy rule 20 rewritten |

Live:

- [x] ~~**Shared dataset-assertion helper**~~ -- rejected
      2026-08-30 in
      [PDR_ENERGY_CALCULATOR.md](./PDR_ENERGY_CALCULATOR.md)
      section 9: only food and transport are near-verbatim twins,
      energy's source rule is the inverse of theirs, and the
      abstraction degrades failure output.
Implementation-PR dependencies recorded at research close are in
[RESEARCH_FOOD_ARCHIVE.md](./RESEARCH_FOOD_ARCHIVE.md) section 3.

Verification gate (food-specific): dataset value changes must
keep the section-6 invariant pins green in a scoped
`flutter test test/features/food` run before moving on -- the
pins are the food equivalent of the transport sweep gate. Any
new or changed source quote is re-verified LIVE before pasting.

---

## 7. FOOD_LOGIC_CHECK

The per-value arithmetic and provenance recomputation record lives
in [RESEARCH_FOOD_ARCHIVE.md](./RESEARCH_FOOD_ARCHIVE.md) section 4. Every
derivation it checks is also stated with its sources in section 3
above; the archive is the independent recomputation, kept out of
this document to keep it readable.

---

## 8. Retrospective review (2026-08-29)

The feature shipped without a review pass; transport had seven.
This is the first, run while the corpus was being restructured. It
looked at four things: rules asserted as binding that nothing
enforces, derived values that do not reproduce, dangling
references, and decisions recorded in only one place.

**All six confirmed findings were fixed the same day**, and each is
closed in section 6 with what changed. They are recorded here
because the shape of the mistake is the durable part: every one was
a field or a rule that looked enforced and was not.

### 8.1 Confirmed

**The `parent` / `mass_ratio` pair carries three incompatible
shapes.** This is the same pathology as the retired `comparable`
field: one name, several meanings, no consumer to keep it honest.

| Shape | Rows | Example |
|---|---|---|
| String parent id, float ratio | 12 | `greek_yogurt` <- `yogurt` x 3.278689 |
| **List** of two parents, list of two ratios | 3 | `crisps` <- `['potatoes','sunflower oil']` x `[4.0, 0.342]` |
| A P&N **category name**, not an item id | 1 | `baked_beans` <- `'Other Pulses'` |

Any code reading `parent` as a string would crash on the three
list-valued rows and silently fail to resolve `baked_beans`.

**`peanut_butter`'s stated derivation no longer reproduces.** It
ships 3.23, while its own `parent` (`peanuts` 3.23) times its own
`mass_ratio` (1.050161) gives 3.39202. The roast-uplift withdrawal
on 2026-08-29 was applied to the value and not to the ratio, so the
row now documents a derivation it does not follow. It is the only
mismatch of the 15 derived rows; every other one reproduces exactly.

**`salsa.composite_of` points at a retired row.** It names
`onions_leeks`, one of the five umbrella rows the v2 work retired
into species rows. The reference has dangled since 2026-08-08.

**The test the v2 spec promised was never written.** That spec
listed a "concentration check (`child ~= parent x mass_ratio x
uplift`)" among the tests the schema additions would unlock. It did
not exist, which is precisely why the findings above were silent.
Writing it (invariants 21 and 22) surfaced three further defects
within minutes: `instant_noodles` carried a fourth `parent` shape,
two names joined by a comma, and `mayonnaise` and `salsa` used
`parent` as a loose "principal ingredient" hint on rows that are
really recipes, so their arithmetic could never close. That is the
root cause of the whole class: one field pair meaning both an exact
derivation and a rough annotation.

**Copy rule 11 (stable secondary sort) is not enforced.** The
ranked ingredient list in `food_display.dart` sorts on CO2 alone,
with no secondary key, and Dart's `List.sort` is not stable. With
21 items sharing 0.53 and seven sharing 0.51, a meal of several
vegetables can reorder its own ingredient summary between rebuilds
-- the jitter the rule exists to prevent.

**Copy rule 19 (peanuts and peanut butter never ranked) holds only
by accident.** The two now carry the identical value 3.23, so the
delta is zero and the gate refuses on `tooClose`. They share no
`tie_group`. If `peanut_butter` is ever re-derived -- and its own
notes say grinding energy and the jar are excluded, so it arguably
should rise -- the accidental tie breaks and the pair becomes
rankable against a rule written the same week.

### 8.2 Checked and clean

- **The other 14 derived rows reproduce exactly** against their
  stated parent and ratio, including the four-stage
  `milk_powder` and the strained-dairy chain.
- **Copy rules 1 and 14** (coffee and tea preset-only entry) are
  enforced in data: all four rows carry
  `entry_mode: preset_only`.
- **Rule 10** (the mean-versus-median explainer) is present in the
  localised strings.
- **Every item has a complete source**, enforced by a test.

### 8.3 Not examined

The per-item evidence for the 123 v2 additions. That verification
pass is still owed (section 6) and is a research task, not a review
one. This pass checked internal consistency, not whether each
figure matches its cited source.

---

## Appendix A: Where this document came from

Assembled 2026-08-29 out of RESEARCH_FOOD.md, which had carried
both an evidence base and a set of product rules since July. The
split follows the energy pattern: the evidence doc keeps the
factor tables, chosen values and sanity invariants, and the PDR
takes the decisions, product rules, action-library additions and
UI/copy requirements.

| Was | Is now |
|---|---|
| RESEARCH_FOOD.md section 7, "Action-Data Consistency" | Section 4 here |
| RESEARCH_FOOD.md section 8, "Copy & UI Rules (binding)" | Section 5 here |
| RESEARCH_FOOD.md section 9, "Open Items" | Section 6 here |
| RESEARCH_FOOD.md section 10, "FOOD_LOGIC_CHECK" | Section 7 here |
| Decisions D1-D11, scattered in RESEARCH_FOOD.md sections 2 and 4 | Indexed in section 2 here, evidence left in place |
| The gate rules, inside RESEARCH_FOOD.md sections 6 and 8 | Section 3 here; the pins stayed in RESEARCH_FOOD.md section 6 |
| `FOOD_ITEMS_V2_LIST.md`, the delivered v2 build spec | Retired as a file; what survives is RESEARCH_FOOD_ARCHIVE.md section 12 |

Section numbers in RESEARCH_FOOD.md were **not** renumbered by the
split: its sections 1-6 kept their numbers and sections 7-10 moved
here as 4-7. Old references of the form "RESEARCH_FOOD.md section
8" therefore mean section 5 of this document.

Cite the rules in this document **by name**, not by section
number. Section numbers rot; "the comparative-copy rule" does not.
