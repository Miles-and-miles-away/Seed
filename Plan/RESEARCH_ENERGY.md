# Home Energy Emission Factor Research

**Version:** 2.0
**Created:** 2026-08-02
**Status:** Evidence base complete. 32 behaviors (the `fan` was
added 2026-08-30 to pair the `space_cool` singleton, PDR section
3), every factor live-verified, no open items. Restructured 2026-08-02
to match the transport pattern, and finished 2026-08-30: this
document is the **evidence base only**. Decisions, product rules,
action-library additions and their derivations, standing rules,
UI/copy requirements and the methodology screen copy are in
[PDR_ENERGY_CALCULATOR.md](./PDR_ENERGY_CALCULATOR.md) -- the
action-value table and the standing-rule list that survived the
2026-08-02 pass in sections 7 and 8 here moved there on
2026-08-30, and the old section 9 is now section 7.
**Feeds:** `data/app/energy_behaviors.json` (Phase 8.13, see
[PLAN_PHASE_8.md](./PLAN_PHASE_8.md) Part 3)
**Archive:** executed detail -- closed items, superseded values,
rejected alternatives, non-entries and the full recomputation --
moved to
[RESEARCH_ENERGY_ARCHIVE.md](./RESEARCH_ENERGY_ARCHIVE.md)
2026-08-08 so this document stays a working reference.

Every factor that ships must trace back to an entry here with
source, verbatim quote, URL, access date and vintage. Follows the
sourcing rules in [AUDIT_ACTION_DATA.md](./AUDIT_ACTION_DATA.md)
(sections 2 and 8) and
[RESEARCH_STRATEGY.md](./RESEARCH_STRATEGY.md).

Unit for every factor: **kWh per stated unit** (`use`, `minute`,
`hour`, `day`), multiplied at runtime by **458 g CO2e/kWh**
(electricity) or **212 g CO2e/kWh** (gas), both lifecycle. Access date for every
source below: **2026-08-02**, with two dated exceptions: the
oven's EU regulation (re-fetched 2026-08-29) and the fan's
Panasonic spec (live-verified 2026-08-30).

---

## 0. Method in brief

Required by [DOCUMENT_TYPES.md](./DOCUMENT_TYPES.md) section 3:
how these numbers were arrived at, in rules rather than figures.
It is numbered 0 so the existing section numbers, which the
dataset's `calculation_notes` cite by number, keep resolving.
**No value appears in this section**, deliberately -- a summary
that restates a figure becomes a second home for it and drifts.

**Primary sources, and why.** Three, in a fixed order of
authority. The same UK DEFRA/DESNZ conversion factors as
transport supply the gas carrier, because one carrier factor set
across two datasets is what keeps them commensurable. Japanese
government measured figures (METI and its 省エネルギーセンター
measurements) supply appliance consumption where they exist,
because they are measured in service rather than rated on a test
bench. Manufacturer product documentation is tier-1 for the
remaining appliances, quoted from the maker's own spec page for a
named model. Aggregators are corroboration with an access date and
never an anchor; a figure seen only in a search-engine summary may
not enter `sources[]` at all.

**Statistic: measured beats rated, always.** Where a government
measured figure and a manufacturer catalogue rating disagree, the
measured one ships. Cycling appliances -- inverter air
conditioners, kotatsu, blankets, ovens -- draw far less than their
nameplate on average, so a rating is not a conservative choice, it
is simply the wrong number. Sanity pins guard the entries where
the gap is largest.

**Boundary.** The kWh a behaviour consumes at the point of use,
multiplied by a lifecycle carrier factor. Electricity uses Ember's
lifecycle grid intensity, and gas is combustion plus DESNZ's
well-to-tank term, matching the transport scope so the datasets
rest on the same convention. Excluded are appliance
manufacturing, transmission and distribution losses, and the
energy of water supply and treatment. Matching scope is not
permission to add them: food counts a full product lifecycle,
transport counts fuel and energy per trip, and this counts the
electricity or gas to run a home.

**Functional unit: kWh per stated unit** -- a use, a minute, an
hour or a day. **The unit is part of the entry, not a display
choice.** Two entries on different units are not comparable, and
several entries are per use because no per-hour figure exists in
any source; those must never be "fixed" to an hourly basis. This
is the single most common way to misread the dataset: a per-minute
entry read as a per-use one is off by the length of the use.

**Derivation discipline.** Every hot-water entry is built from one
shared thermal load and then divided by the appliance's efficiency
or coefficient of performance, so the family stays internally
consistent and a change to the load moves all of them together.
The calorific basis of a gas efficiency must match the calorific
basis of the gas factor; pairing a net-basis efficiency with a
gross-basis factor is a silent double-digit error, and it happened
once.

**Two more things a reader would otherwise trip over.**

1. **The grid factor matters less here than it looks.** Nearly
   every comparison the calculator offers is within one carrier,
   where the factor cancels out entirely. It dominates the action
   library, not the calculator.
2. **Physics entries never age; their assumptions do.** Heating
   water is heating water. What can go stale is the flow rate, the
   temperature rise, or the efficiency wrapped around it.

---

## 1. Source Landscape (verified 2026-08-02)

### Primary: UK DEFRA/DESNZ GHG Conversion Factors

Same primary as the transport dataset. Both the 2025 and 2026
flat-format spreadsheets were downloaded and parsed directly (the
values are not rendered as page text anywhere on gov.uk):

- 2025: `ghg-conversion-factors-2025-flat-format.xlsx`,
  "Updated: 2025-06-10", Version 1.
  https://www.gov.uk/government/publications/greenhouse-gas-reporting-conversion-factors-2025
- 2026: `ghg-conversion-factors-2026-flat-format-revised.xlsx`,
  "Updated: 2026-07-10", Version 1.2, "Next publication date:
  June 2027".
  https://www.gov.uk/government/publications/greenhouse-gas-reporting-conversion-factors-2026

Natural gas rows extracted (kg CO2e/kWh):

| Vintage | Basis | Combustion (Scope 1) | WTT (Scope 3) | Total |
|---------|-------|---------------------:|--------------:|------:|
| 2025 | Gross CV | 0.18296 | 0.03021 | 0.21317 |
| 2025 | Net CV | 0.20270 | 0.03347 | 0.23617 |
| 2026 | Gross CV | 0.18231 | 0.03021 | 0.21252 |
| 2026 | Net CV | 0.20199 | 0.03347 | 0.23546 |

Two independent aggregator pages reproduce these digits exactly
(corroboration tier): https://carbonpass.co/guides/defra-emission-factors-2025-uk
("Natural gas (Scope 1, Gross CV): '0.18296' kgCO2e per kWh") and
https://carbonpass.co/guides/defra-emission-factors-2026-uk
("0.18231 kg CO2e/kWh (GCV basis)").

**Independent JP cross-check of the combustion part.**
資源エネルギー庁 publishes 都市ガス at **2.05 kgCO2/m3**
(令和7年提出用代替値) with a 45 MJ/m3 heat content
(= 12.5 kWh/m3), implying **164.0 g CO2/kWh**. That is 10% below
DESNZ's 182.31 combustion figure. METI's value is a Japanese
reporting default, not a UK gas mix, so it corroborates the order
of magnitude only. The shipped factor is DESNZ combustion plus
well-to-tank: 0.18231 + 0.03021 = 0.21252, rounded down to
**212 g CO2e/kWh**.

Unlike electricity, the gas factor is essentially flat across
releases (0.18316 -> 0.18296 -> 0.18231 over three years): gas
composition does not change year to year. This is the single
biggest maintenance advantage of Part 3 over Part 1.

UK grid electricity from the same files, for scale: 0.17700
(2025) -> **0.13096** (2026) kg CO2e/kWh, a real ~26% drop in one
release. That number matters far more than it looks -- see 2.1.

### Grid electricity: Ember 458 (decision E1)

The house factor of **386 g CO2/kWh** is replaced by **Ember
*Global Electricity Review 2026*, 458 g CO2e/kWh (2025 data)**,
shared with `transport_modes.json` and pinned by a cross-dataset
test. Ember verbatim: "from 533 grams of CO2 equivalent per kWh
(gCO2e/kWh) in 2015 to 458 gCO2e/kWh in 2025."
https://ember-energy.org/latest-insights/global-electricity-review-2026/electricity-demand-and-supply-trends/

**Do not average IEA and Ember.** IEA's 435 is CO2-only, Ember's
458 is CO2e; averaging produces a figure that is neither. The app
is denominated in CO2e throughout, so Ember is the scope-correct
anchor and also the freshest vintage. The full candidate survey
(IEA, JP 代替値, utility self-reports, regional 2025 table) and the
386 provenance error are in
[archive](./RESEARCH_ENERGY_ARCHIVE.md) 2.

### Japan government sources (primary market)

資源エネルギー庁's 省エネポータルサイト turned out to be the single
most valuable source in this research once it was reachable in a
browser. It publishes per-behavior annual savings sourced to
**一般財団法人省エネルギーセンターの実測値** (measured values from
the Energy Conservation Center), with an explicit calculation
basis including season lengths. Verbatim:

> "※掲載データは、一般財団法人省エネルギーセンターの実測値を使用
> しています。"

> "暖房期間 5.5か月（10月28日〜4月14日）169日
> 冷房期間 3.6か月（6月2日〜9月21日）112日
> 中間期84日"

https://www.enecho.meti.go.jp/category/saving_and_new/saving/general/howto/index.html#konkyo

Those season lengths convert METI's annual savings into
**measured per-hour appliance consumption** -- which is exactly
what the first pass said nobody published. Sections 3.3 and 3.5
now use METI measurements instead of manufacturer rated values
for the two entries where the two disagree most.

Other JP sources:

- 環境省 COOL CHOICE setpoint pages:
  https://ondankataisaku.env.go.jp/coolchoice/setsuden/home/saving03.html
- 環境省 GHG reference table PDF (kerosene):
  https://www.env.go.jp/earth/ondanka/gel/ghg-guideline/search/pdf/sankou.pdf
- 一般財団法人 家電製品協会 「ジャー炊飯器」 guide, sourced to
  省エネルギーセンター実測値:
  https://seihinjyoho.go.jp/frontguide/pdf/guide_rice_cooker_2022.pdf?update=22113
- 東京都水道局:
  https://www.waterworks.metro.tokyo.lg.jp/kurashi/shiyou/jouzu
- TOTO CSR shower page:
  https://jp.toto.com/company/csr/csractivity/usefulinformation/use_shower/
- Panasonic / Mitsubishi / Tiger manufacturer spec pages (per
  entry in section 3)

### Manufacturer consumption tables (tier-1 for appliances)

- Bosch WNA14400GR washer-dryer, 9 kg, **EN50229** (current):
  https://media3.bosch-home.com/Documents/9001533128_A.pdf
- Bosch 9 kg washer, **EN60456** ("valid until 1st March 2021"):
  https://media3.bosch-home.com/Documents/9001553321_B.pdf
- Bosch WQG24509GB heat-pump dryer, 9 kg:
  https://media3.bosch-home.com/Documents/specsheet/en-GB/WQG24509GB.pdf
- Bosch WTM8327SZA condenser dryer, 8 kg:
  https://media3.bosch-home.com/Documents/specsheet/en-ZA/WTM8327SZA.pdf
- Bosch SMS67MW00G dishwasher, 14 place settings:
  https://media3.bosch-home.com/Documents/specsheet/en-GB/SMS67MW00G.pdf

**Trap found and documented (feeds PDR UI rule 7):** the same 9 kg
Bosch drum publishes THREE different "60 C" numbers -- 1.700 kWh
(user-selected Cottons 60 C, EN50229), 1.450 kWh (same programme,
older EN60456) and 0.900 kWh ("Cottons colour 60 C", the EU-label
programme). Bosch discloses why, verbatim: "The actual washing
temperature may differ from the stated programme temperature for
energy-saving reasons." A label-optimised "60 C" cycle does not
reach 60 C.

### Aggregator discipline

Aggregator and blog pages are **corroboration with an access
date**, never a second verification, and every one carries its
URL. Values seen only in a search-engine summary are labelled
**SEARCH-ONLY** and may not enter `sources[]` until re-fetched.
The browser pass on 2026-08-02 cleared Ember, IEA, EPA
WaterSense, LBNL standby and 資源エネルギー庁 off that list;
[archive](./RESEARCH_ENERGY_ARCHIVE.md) 1 tracks what remains.

---

## 2. Scope Decision

Factors represent **use-phase energy on a lifecycle carrier
factor**, identical in boundary to the transport dataset (Part 1) and deliberately
DIFFERENT from the food dataset (Part 2, cradle-to-retail
lifecycle):

- Electricity entries: grid generation emissions for the energy
  the appliance draws.
- Gas entries: combustion of the gas burned plus its
  well-to-tank supply chain.
- **Excluded everywhere:** appliance manufacturing, installation,
  water supply and treatment energy, building fabric and
  refrigerant leakage.

Conventions:

- **Carrier factors live in dataset metadata once.**
  `grid_factor_g_per_kwh` is shared with `transport_modes.json`
  and pinned by a cross-dataset test. `gas_factor_g_per_kwh` is
  new.
- **Gas is lifecycle, Gross CV** (decision E2, revised by
  REF-02). The grid factor is lifecycle, so gas carries DESNZ's
  well-to-tank term too (about +17%). Leaving it out made gas
  look better than electricity purely from a boundary mismatch.
- **Gross CV, not Net CV.** Domestic gas bills are issued on a
  Gross CV basis; the Net CV factor against Gross CV consumption
  overstates by ~11%.
- **Water heating ships electric and gas as separate entries**,
  per the Part 3 plan, plus a heat-pump electric variant (E3).
- **Average use beats rated.** Where a government average-use
  figure and a manufacturer rated figure disagree, the average
  ships and the rated one becomes context. This decides both
  aircon entries (3.3).
- **Physics-derived entries state every input.** Water heating
  uses c = 4.186 kJ/(kg-K), 1 L = 1 kg, so **0.001162777 kWh per
  litre per kelvin**. Cold inlet **12.8 C** (UK SAP 10.1 Table J1
  mains-fed annual average), delivered hot water **40 C** (NHBC
  design standard), so **delta-T = 27.2 K** and **0.03162756
  kWh/L** throughout 3.1. Both are now tier-1 sourced; the
  earlier 10 C / 30 K pair was a
  winter-conservative guess and cut all seven hot-water entries
  by 9.33% when corrected.
- **Average what changed with technology; keep regional variation
  as presets.** Showerheads modernised under flow regulation, so
  the shipped flow rate averages current products (E4). Bath
  volume is regional, not generational, so 180 L (JP) ships with
  the 150 L European case as a preset.
- **Nameplate is never the shipped value for a cycling
  appliance.** Kotatsu, electric blankets, ovens and inverter air
  conditioners all draw far less than their rating on average.
- **Dataset JSON stores exact unrounded values; the UI rounds for
  display.**
- **The methodology sheet must warn against summing across the
  three calculators.**

### 2.1 The electric-vs-gas crossover (binding on copy)

Gas burns **more energy** than resistance electric for the same
hot water (85% boiler efficiency vs ~100%) but emits **less
carbon**, because gas is 212 g/kWh against the grid's 458 -- and
because a real combi boiler is only ~75.6% efficient in hot-water
mode on a gross-CV basis (3.1), not the ~85% first assumed.
Efficiency and carbon intensity pull opposite ways and carbon
intensity wins -- **at today's global grid factor**.

The crossover is a grid factor of **280 g CO2e/kWh**. Below that,
resistance electric beats gas. Applied to the shipped shower
entry (0.248111 kWh/min electric, 0.328036 kWh/min gas), across
candidate grids:

| Grid | Electric | Gas | Winner |
|------|---------:|----:|--------|
| UK, DEFRA 2026 (131) | 32.5 g/min | 69.5 | **electric, 2.1x** |
| **House factor (458, E1)** | **113.6** | **69.5** | **gas, 1.6x** |
| IEA 2030 forecast (360) | 89.3 | 69.5 | gas, 1.3x |
| JP 資源エネルギー庁 (429) | 106.4 | 69.5 | gas, 1.5x |
| Crossover point (280) | 69.5 | 69.5 | tie, by construction |

**The UK has already crossed over.** A gas shower in Britain is
now the higher-carbon option; in Japan it is about two-thirds the carbon of
electric. Same two appliances, opposite answers, decided entirely
by grid.

Three consequences, all binding:

1. Cross-carrier comparisons must never auto-generate a verdict
   (enforced structurally by the comparison gating,
   [PDR_ENERGY_CALCULATOR.md](./PDR_ENERGY_CALCULATOR.md)
   section 3), because the verdict is a fact about the user's
   country, not their behavior.
2. This is the strongest argument for regional grid factors,
   which are no longer a Part 3 open question but their own
   scoped brief
   ([PDR_GRID_REGIONALISATION.md](./PDR_GRID_REGIONALISATION.md)),
   because a single global factor gets the UK answer backwards.
3. The methodology paragraph must NOT say "gas looks better today
   and will flip eventually". It must say **the flip has already
   happened in some markets**, and state the 280 g/kWh crossover
   so a reader can check their own grid.

---

## 3. Verified Factors

> "Verified" means the number was read on a live page or in a
> downloaded primary file, quoted digit-for-digit, with at least
> one independent source corroborating magnitude. Derived entries
> additionally show reproducible arithmetic.

### 3.1 Hot water (verified 2026-08-02)

Constant: **0.03162756 kWh per litre** (1 kg x 4.186 kJ/kg-K x
27.2 K / 3600).

**Temperature basis.** Both ends of
delta-T are now tier-1 sourced.

*Delivered 40 C.* UK SAP 10.1 Appendix J, verbatim:

> "where fhot,shower = (41.0 - Tcold,m) / (52.0 - Tcold,m)"
> "fhot,bath = (42.0 - Tcold,m) / (52.0 - Tcold,m)"

https://www.cibse.org/media/jmomfdzb/sap-10-1-specification.pdf

CIBSE-hosted TMV2/NHBC review, verbatim: "This aligns with NHBC
temperatures for baths, showers and wash basin taps that are all
stated with a 40oC requirement"
(https://www.cibse.org/media/0lpif3b1/the-heat-is-on-hot-water-part-2.pdf).
Building Regs Part G3(4)'s 48 C is a scalding **cap**, not a
design value. JP corroboration -- Rinnai 47-prefecture survey via
nippon.com, verbatim: "冬の時期の湯舟の温度は、「40度」31％が最も多く"
(40 C was the most common winter bath temperature at 31%).
Ships **40 C**.

*Cold inlet 12.8 C.* UK SAP 10.1 Table J1, verbatim:

> "Table J1: Cold water temperatures (°C)"
> "From mains: 7.1 8.2 9.4 13.4 15.3 17.6 18.2 17.3 16.1 13.5 10.3 6.8"

Twelve-month mean of the mains-fed row = **12.8 C** (our
arithmetic, not a stated SAP figure). Ships that, as an **annual
average** -- the app applies no seasonal adjustment anywhere else,
so a single constant should be an annual mean, and the retired
10 C was a winter figure that overstated every hot-water cost by
9.33%. JP city cold-water temperatures span ~4-20 C by source
(river vs groundwater); 12.8 C sits inside that range and is the
only tier-1 published annual mean available -- spread in
[archive](./RESEARCH_ENERGY_ARCHIVE.md) 3.1.

| Item | kWh/unit | Unit | Carrier | Confidence |
|------|---------:|------|---------|------------|
| Shower (electric, resistance) | 0.248111 | minute | electricity | Medium-High |
| Shower (electric, heat pump) | 0.057700 | minute | electricity | Medium |
| Shower (gas) | 0.328036 | minute | gas | Medium-High |
| Bath (electric) | 5.692960 | use | electricity | High |
| Bath (gas) | 7.526854 | use | gas | Medium-High |
| Washing up by hand (electric) | 1.992536 | use | electricity | Medium |
| Washing up by hand (gas) | 2.634399 | use | gas | Medium |

**Flow rate (decision E4): average of current products only.**
The 1990s-vintage 10 L/min head is excluded; the three
live-quotable modern figures are averaged:

| Head | L/min | Source |
|------|------:|--------|
| TOTO Comfort Wave (current JP product) | 6.5 | TOTO CSR |
| EPA WaterSense label cap, 2.0 gpm | 7.570824 | EPA (live) |
| US federal standard, 2.5 gpm | 9.463529 | EPA (live) |
| **Mean (shipped)** | **7.844784** | -- |

EPA WaterSense, verbatim (read live 2026-08-02; the page gives
gpm only, so the litre figures above are our own conversion at
1 US gal = 3.785411784 L):

> "Did you know that standard showerheads use 2.5 gallons of
> water per minute (gpm)? Water-saving showerheads that earn the
> WaterSense label must demonstrate that they use no more than
> 2.0 gpm."

https://www.epa.gov/watersense/showerheads

TOTO CSR page, verbatim:

> "現在TOTOが販売しているコンフォートウエーブシャワーの湯量は1分間に6.5Ｌ"
> (TOTO's currently sold Comfort Wave head uses 6.5 L per minute)

The archived copy (page updated 2026年10月) no longer carries the
earlier "about 10 L for a 1990s head" sentence, so it is not quoted.
The WaterSense 2.0 gpm is the label's maximum flow, not a measured
average.

Derivation: 7.844784 x 0.03162756 = **0.248111 kWh/min**
thermal. Resistance (efficiency 1.0) ships that value directly;
gas / 0.756353 = **0.328036**; heat pump / 4.3 = **0.057700**.

**Electric water heating ships as two entries (decision E3), not
an average.** Resistance and heat pump are two appliances, not
two measurements of one, and weighting them needs installed-base
data nobody publishes. Unlike the beef-herd split that food
decision D5 rejected, this is a question users can answer -- an
Eco Cute owner knows they own one, because it is a branded
product. Heat-pump COP, Heat Pump & Thermal Storage Technology
Center of Japan, verbatim: "COP = 3.5 of the initial model" and
"Eco Cute has improved its efficiency to COP = 5.1 in the recent
model"; shipped COP is the mean, **4.3**.
https://www.hptcj.or.jp/e/learning/tabid/370/Default.aspx

**Not shipped, documented:** the self-contained UK electric shower
unit is a third hardware class (~0.15-0.17 kWh/min); the science
sheet names it. Detail in [archive](./RESEARCH_ENERGY_ARCHIVE.md)
3.2.

**Gas hot-water efficiency: 0.756353 on a gross-CV basis.** The
earlier 0.85 was an unsourced
assumption AND was on the wrong calorific basis. Both are now
fixed.

BRE Technical Paper STP09/B07, reporting GASTEC-at-CRE laboratory
tests commissioned by DECC, is the primary. It defines the metric
explicitly:

> "ηDHW = heat content of the useful hot water drawn / heat in
> fuel consumption (net basis)"

and warns against the figure most sources quote:

> "it is vital to realise that measured DHW efficiency (in Table
> 1) is not the same as the water heating efficiency needed for
> SAP (in Table 2)... DWH efficiency is considerably lower because
> it discounts any heat emitted from stored hot water or that used
> by a keep-hot facility"

https://bregroup.com/documents/d/bre-group/stp09-b07_dhw_boiler_tests_2009

Table 1, test A -- instantaneous condensing combi, keep-hot off,
no cylinder, the arrangement this dataset models -- measures
**81.7% (Schedule 2, ~100 L/day) and 85.9% (Schedule 3, ~200
L/day) net**, mean **83.8% net**. Independently corroborated by
BRE CALCM:02 Table 7, which gives instantaneous combis a summer
(DHW-mode) offset of **-11.3 percentage points** against their
rated space-heating efficiency -- confirming the 92-98% ErP
nameplate figures do not apply to hot water.

**The calorific-basis correction.** BRE's efficiencies are
**net CV**; our gas carrier factor (212 g/kWh, decision E2) is
**gross CV**. Pairing them directly understated every gas entry.
Restating the efficiency on a gross basis:

```
eta_gross = eta_net x GCV/NCV = 0.838 x (0.18231 / 0.20199)
          = 0.756353
```

Cross-check, both routes must agree:

| Route | Arithmetic | g CO2e per thermal kWh |
|-------|------------|-----------------------:|
| Gross (shipped) | 1 / 0.756353 x 212 | 280.3 |
| Net | 1 / 0.838 x 235 | 280.4 |
| **Retired (mismatched)** | 1 / 0.85 x 212 | **249.4** |

The three gas entries were therefore **11.0% too low** (the
corrected figures are 12.4% higher: 280.3 / 249.4 = 1.124). The
retired error was the unsourced 0.85, not only the calorific
basis: pairing BRE's 83.8% net with the gross factor alone would
have understated gas by 9.7%. And the
published electric-vs-gas crossover is **280 g CO2e/kWh**, not
249 (section 2.1). Gross CV stays the shipped convention
because domestic gas bills are issued on it and because METI's
independent cross-check (2.05 kgCO2/m3 at 45 MJ/m3 gross) is on
the same basis.

**Bath volume.** 東京都水道局, verbatim:

> "残り湯は、使用状態によって異なりますが、一般家庭では、約180
> リットルの量があります"
> (leftover bathwater varies with use, but in an ordinary
> household it amounts to about 180 litres)

Ships at **180 L** (JP unit bath, best-sourced, primary market).
European sources converge on 120-150 L (corroboration only); EPA
WaterSense archive's "a bath takes up to 70 gallons" (265 L) is a
rim-full tub, not a fill. 180 x 0.03162756 = **5.692960 kWh**
electric; / 0.756353 = **7.526854** gas. The 150 L European case is a
preset (0.83 units), not a second entry.

**Washing up by hand.** Ships on the **Which? 2026 basis: 63 L
for a 14-place-setting load**, chosen because the same article
measures the dishwasher on the identical load, making the two
entries like-for-like. Which? UK, page-dated 01 Sept 2026
(archived 2026-11-23), verbatim:

> "using a dishwasher for 14 place settings consumes just under
> 13 litres compared to approximately 63 litres when washing by
> hand"

https://www.which.co.uk/news/article/which-research-reveals-how-little-water-dishwashers-use-compared-to-hand-washing-aUDng9Y2iK8E

63 x 0.03162756 = **1.992536 kWh** electric; / 0.756353 =
**2.634399 kWh** gas.

**Spread, peer-reviewed:** hand-washing the same load ranges
**18.3-472.8 L** across real households (Schencking & Stamminger
2022, *Tenside Surfactants Detergents* 59(3), Table 1, open
access). A 26x spread -- technique dominates this entry. The
lineage, the litre-basis sensitivity table and what it implies for
the same-carrier rule are in
[archive](./RESEARCH_ENERGY_ARCHIVE.md) 3.3.

### 3.2 Laundry and dishes (verified 2026-08-02)

| Item | kWh/unit | Unit | Carrier | Confidence |
|------|---------:|------|---------|------------|
| Washing machine, cold (20 C) | 0.350 | use | electricity | High |
| Washing machine, warm (40 C) | 1.300 | use | electricity | High |
| Washing machine, hot (60 C) | 1.700 | use | electricity | High (provenance) / Medium (representativeness) |
| Tumble dryer, vented/condenser | 4.63 | use | electricity | Medium |
| Tumble dryer, heat pump | 2.05 | use | electricity | High |
| Line dry | 0 | use | none | High |
| Dishwasher, eco programme | 0.85 | use | electricity | High |
| Dishwasher, normal programme | 1.12 | use | electricity | High |

**Three wash temperatures, one machine, one standard, one
document (decision E6).** Bosch WNA14400GR, 9 kg, EN50229,
verbatim table rows:

> "Βαμβακερά (Cottons) 20 °C | 9,0 | 0,350 | 89,0 | 3:02"
> "Βαμβακερά (Cottons) 40 °C | 9,0 | 1,300 | 89,0 | 3:48"
> "Βαμβακερά (Cottons) 60 °C | 9,0 | 1,700 | 89,0 | 3:03"
> "Eco 40-60 ** | 9,0 | 1,120 | 58,0 | 3:45"
> "** EU energy label performance tests according to the valid
> version of EN50229 and Directive 96/60/EC for washing with max.
> load, cold water (15°C)"

The plan's "30 C" entry is retired -- no current manufacturer
publishes a full-load 30 C cottons figure
([archive](./RESEARCH_ENERGY_ARCHIVE.md) 4).

Spread for the science sheet: the same drum on the older EN60456
standard gives 0.370 / 1.450; its EU-label "Cottons colour 60 C"
programme gives 0.900 (not in the cited EN50229 table, and the
EN60456 document is not archived, so this figure is unverified);
the cited table's Eco 40-60 programme gives 1.120 kWh at 9.0 kg
("Eco 40-60 ** 9,0 1,120 58,0 3:45"); an independent
single-machine measurement
gives 1.12 kWh at 60 C
(https://www.bentasker.co.uk/posts/blog/house-stuff/how-much-more-energy-efficient-is-eco-mode-on-a-washing-machine.html).
**A "60 C" wash depends on which 60 C the machine means.** The
shipped note cites only the archived table.

**Tumble dryers -- the 2.3x split is the point.** Verbatim:

> "Energy consumption electric dryer, full load - NEW
> (2010/30/EC): 2.05 kWh" (Bosch WQG24509GB, heat pump, 9 kg)

> "Energy consumption of the standard cotton programme at full
> load 4.63 kWh and energy consumption of the standard cotton
> programme at half load 2.61 kWh" (Bosch WTM8327SZA, condenser,
> 8 kg)

Condenser ships at the verified **4.63** (owner decision; it
shipped at 4.5 before, rounded down on aggregator figures with a
7 kg basis that are not archived). No vented-dryer source is
archived: the `dryer_vented` entry rests on this condenser model,
and its note says so. Confidence is therefore Medium, not High.
The action library's `air_dry_clothes` follows it: 4.63 x 458 =
2120.54, rounded down to 2100 g. Ratio to the heat pump: 4.63 /
2.05 = 2.26, shown as 2.3x. Heat pump ships at the verified
**2.05** exactly.

**Line dry = 0, with a caveat that must ship.** Indoor winter
drying assisted by a dehumidifier is not free. The earlier
"300-700 W, 1-4 kWh" figures had no source and are removed from
the shipped note.

**Dishwasher.** Bosch SMS67MW00G, verbatim:

> "Energy Consumption for 100 cycles Eco Programme: 85 kWh"
> "Maximum number of place settings: 14"
> "The water consumption of the eco programme in liters per
> cycle: 9.5 l"
> "Programme duration: 3:15 h"

-> 0.85 kWh/cycle eco. Which?, verbatim from the archived copy
(dated 01 Sept 2026, with a 29.5p price): "Dishwashers on average
use around 1.12kWh of energy per wash". The page states no
programme and no place-setting basis, so the comparison with the
14-place eco figure is approximate. Eco is ~24% below the Which?
average and takes 3h15 -- a real behavior choice, so both ship.

### 3.3 Climate

| Item | kWh/unit | Unit | Carrier | Confidence |
|------|---------:|------|---------|------------|
| Air conditioner, cooling | 0.226607 | hour | electricity | High |
| Electric fan | 0.022 | hour | electricity | Medium |
| Air conditioner, heating | 0.211124 | hour | electricity | High |
| Portable electric heater | 1.2 | hour | electricity | Medium |
| Kotatsu | 0.18 | hour | electricity | Medium |
| Electric blanket | 0.022 | hour | electricity | Medium |

**Air conditioner: average use, not rated.** 資源エネルギー庁
publishes annual savings from shortening runtime by one hour a
day for a 2.5 kW unit, modelled on a JIS C 9612:2013 house.
The season lengths that convert them come from the
calculation-basis page. Verbatim:

> "冷房期間中にエアコン（2.5kW）の使用を1日1時間短縮した場合
> 年間で電気 25.38 kWh の省エネ"

> "暖房期間中にエアコン（2.5kW）を1日1時間短縮した場合 年間で電気
> 35.68 kWh の省エネ"

> "東京をモデルとした木造南向き住宅を想定（JIS C 9612:2013）"

https://www.enecho.meti.go.jp/category/saving_and_new/saving/general/howto/airconditioning/index.html

With 冷房期間 112 days and 暖房期間 169 days from the
calculation-basis page (section 1, archived 2026-11-21, cited on
both aircon entries):

- cooling: 25.38 / 112 = **0.226607 kWh/h**
- heating: 35.68 / 169 = **0.211124 kWh/h**

These are **1.9x and 2.2x LOWER** than the Panasonic CS-227VB JIS
rated figures (定格消費電力 435 W cooling / 455 W heating,
https://panasonic.jp/aircon/housing/p-db/CS-227VBS_spec.html,
archived 2026-12-10: "消費電力 Min 135W 定格 435W Max 700W" /
"消費電力 Min 125W 定格 455W Max 970W").
The rated values are measured at fixed JIS C 9612 conditions at
the rated output (定格), not the maximum (Max). The METI values are seasonal
averages of an operating hour in the model house, which is what
the app actually asks. **The average ships; rated becomes
science-sheet context.** Mitsubishi Electric states the catalogue
caveat verbatim: "実際には地域、気象条件、ご使用条件等により電力量が変わります".
The METI page states no setpoint for these figures, so the
entries carry no setpoint label.

**Setpoint effect.** METI publishes annual per-degree deltas for
the same model house:

> "冷房期間中にエアコン（2.5kW）の設定温度を1℃上げた場合 年間で電気
> 8.80 kWh の省エネ"

> "暖房期間中にエアコン（2.5kW）の設定温度を1℃下げた場合 年間で電気
> 15.80 kWh の省エネ"

The page gives no hours per day for these, so no per-hour step
can be derived from them. The action library uses them as daily
savings over the season (`raise_ac_thermostat`,
`lower_thermostat`). The calculator ships no setpoint presets:
the aircon entries take "1 hour" and "An evening (4 h)". 環境省 COOL
CHOICE states the rule of thumb as "約13%" and "約10%"
(https://ondankataisaku.env.go.jp/coolchoice/setsuden/home/saving03.html).
The science sheet may quote it as a rounded public rule of thumb.

**Electric fan (added 2026-08-30; decision in PDR section 3).**
Ships at **0.022 kWh/h**: the Panasonic F-CV339 リビング扇 at its
highest notch, verbatim from the spec page: "消費電力
[ノッチ 8(強)] 50/60Hz:22W"
(https://panasonic.jp/fan/products/F-CV339/spec.html, accessed
2026-08-30). Same product and basis as the
`use_fan_instead_of_ac` action, so the calculator and the action
library cannot quote different numbers for the same swap. A fan
at a fixed notch draws constant power, so the
nameplate-vs-cycling rule does not bind; the highest notch is the
conservative direction for the fan-vs-aircon lesson (10.30x per
hour, pin 16). Pairs the `space_cool` singleton, making
cross-entry cooling comparisons buildable.

**Portable electric heater** (renamed 2026-08-02; "space heater"
is US usage and reads in British English as the whole category of
space heating, which would include a gas-boiler-fed radiator. This
entry is unambiguously a **portable plug-in electric resistance
heater** -- JP 電気ストーブ／セラミックファンヒーター, ES calefactor
electrico portatil. It is not gas and not hydronic.) Office of
Congressional Workplace
Rights (.gov), verbatim: "Average electric space heaters range
from 400-1,500 watts."
https://www.ocwr.gov/publications/fast-facts/portable-space-heaters/
JP ceramic fan heaters run 600-1,200 W in three steps (no
archived source states this). Ships at **1.2 kWh/h**, an app
choice inside the OCWR range; the US nameplate standard is
1,500 W because a 120 V / 15 A circuit caps it there. Basis:
nameplate on high, with thermostatic cycling reducing the true
average once the room is warm.

**Kotatsu ships at 0.18 kWh/h, MEDIUM confidence.** The
deadlock (nameplate 300-600 W against an unlabelled "2-3割 lower"
aggregator claim -- [archive](./RESEARCH_ENERGY_ARCHIVE.md) 5.1)
broke on a terminology discovery: kotatsu makers publish 標準（平均）消費電力量 in **Wh**,
which is an already-thermostat-averaged per-hour figure, entirely
separate from the 消費電力 nameplate in W.

メトロ電気工業 (Metro Denki Kogyo, kotatsu heater units since 1963,
whose test method the industry uses) states the method verbatim:

> "こたつ：電気代及び標準平均消費電力量は、室温20℃で厚さ約５cmの綿の
> ふとんを使用し、人が入らない状態で５時間運転した時の１時間あたりの
> 平均値です。"

(per-hour average over a continuous 5-hour run, 20 C room, ~5 cm
cotton futon, nobody inside) --
https://www.kotatsu.metro-co.com/our-kotatsu/

Measured averages across four independent manufacturer-grade
sources (Metro spec, Nitori own site, EDION retail spec,
Yamazen-sourced enechange table): **強 145-180 Wh/h**, **弱 70-90
Wh/h**. EDION verbatim: "●消費電力:510W ●消費電力量/電気代目安
(1時間あたり):[強]約170Wh/約5.3円、[弱]約80Wh/約2.5円" -- note the
510 W nameplate against a 170 Wh/h measured average, a 3x gap.

**Source status:** none of the Nitori, EDION or
Yamazen listings is archived, so the EDION quote above and the
145-180 Wh/h cluster are unverified. The archived Metro page gives
only the method, not a figure. Web searches found only aggregators
quoting a Yamazen 510 W unit at 強 about 170 Wh and 弱 about 80 Wh,
with no maker URL. None of them supports the shipped value.

A later search archived one retailer listing with a figure: the
Sundrug Online page for the Metro replacement heater unit
MHU-601ET(DKB)L (600 W maximum), verbatim:
"１時間あたりの標準消費電力量：（強）約180Wh／（弱）約70Wh".
https://sundrug-online.com/en/products/4948309102581 (archived).
This is 0.18 kWh/h on 強. Owner decision: the value
moves from 0.15 to 0.18 and cites this listing. The evidence is one
model on its high setting from a retailer listing, so confidence is
Medium, as for electric_blanket and wash_hot, also one model
each. Not every one-model entry is Medium: wash_cold and wash_warm
are one Bosch machine at High. The
Nitori pages (connection error), the EDION and Iris Ohyama pages
(HTTP 403) and a K's Denki page (HTTP 404) could not be archived.

0.18 kWh/h ships as **the strong-setting, thermostat-averaged
figure of one model**. Resulting ratio to the portable electric
heater: 1.2 / 0.18 = **6.7x** (was 8.0x at 0.15).

**Disclosed judgement call:** a *mixed*-setting average would land
at 0.10-0.12 kWh/h and push the ratio to 10-12x -- the range the
Part 3 plan claimed and this research previously rejected as
unsupported. Not adopted: the 強 framing is better sourced and is
the fairer comparison against a heater run for genuine warmth.
Re-examine if usage data ever shows most users run 中.

**Electric blanket.** Nameplate: Panasonic DB-R31M "定格75W".
Per-setting measured figures (Yamazen single size, via enechange
-- already duty-cycle-averaged, because blanket "settings" ARE
duty cycling), verbatim: "強（約53度）約35Wh、適温（約33度）約22Wh、
弱（約21度）約13Wh". https://enechange.jp/articles/cost-electric-blanket
Ships at **0.022 kWh/h**, the 適温 22 Wh/h exactly (was 0.025,
rounded up, which broke the rule that small loads are never
rounded up). The enechange page names the model, 電気掛敷毛布
「YMS-F36P」, single size.

**The JP heating hierarchy (methodology context, one source).**
METI publishes gas and kerosene fan heaters on the identical
1-hour-per-day basis, so the first three heating options are
directly comparable. The resistance heater row is the 1.2 kW
rating on high (section 3.3), not a METI figure, so its ratios
are upper bounds. Our figures are lifecycle (gas 212 g/kWh, kerosene
DESNZ burning oil 2.54016 + 0.53078 = 3.07094 kg CO2e/L), so they
sit above METI's own combustion-only CO2:

| Option | Per hour | g CO2/h (our factors) | METI's own |
|--------|----------|----------------------:|-----------:|
| Aircon (heat pump), 20 C | 0.211124 kWh | **97** | -- |
| Gas fan heater | 0.075030 m3 + 0.022012 kWh | 209 | 163 |
| Kerosene fan heater | 0.094142 L + 0.023018 kWh | 300 | 244 |
| Electric resistance heater | 1.2 kWh | 550 | -- |

(METI: gas 12.68 m3 + 3.72 kWh, CO2削減量 27.6 kg, and kerosene
15.91 L + 3.89 kWh, CO2削減量 41.2 kg, both over 169 days.)

**A heat-pump air conditioner is 5.7x lower carbon than a
resistance heater, 2.2x lower than gas and 3.1x lower than
kerosene.** That is the flagship heating lesson and it is now
fully sourced from one government page. It also resolves the
kerosene framing worry: kerosene beats resistance electric
(300 vs 550, the table's own lifecycle figures) but loses badly
to the heat pump, so the comparison
must always show all four.

**Kerosene is researched but NOT shipped (decision E5).**
環境省 gives 灯油 CO2排出係数 **2.50 t-CO2/kL**
(https://www.env.go.jp/earth/ondanka/gel/ghg-guideline/search/pdf/sankou.pdf);
資源エネルギー庁 gives 2.489 kgCO2/L. The data is now strong
enough to ship whenever wanted.

**Two researched non-entries.** Whole-home gas central heating
(1,530 kWh/yr per 1 C, DECC/CAR) is ~11.5x the aircon entry and
has no per-hour measurement, so it ships as methodology context
only. A refrigerator is **~0.7 kWh/day** (three JIS-measured JP
specs) but you cannot fridge less, so it is a context line, never
a picker item. Both, plus the resolved 3%-vs-10%-per-degree puzzle
and the gas-boiler-vs-heat-pump grid argument, are in
[archive](./RESEARCH_ENERGY_ARCHIVE.md) 5.2-5.3.

### 3.4 Cooking (verified 2026-08-02)

| Item | kWh/unit | Unit | Carrier | Confidence |
|------|---------:|------|---------|------------|
| Kettle, boil 1 L | 0.116278 | use | electricity | Medium-High |
| IH hob, boil 1 L | 0.116598 | use | electricity | Medium-High |
| Gas hob, boil 1 L | 0.282389 | use | gas | Medium |
| Oven | 0.823 | use (bake cycle) | electricity | Medium |
| Microwave | 0.019444 | minute | electricity | Medium |
| Rice cooker, cook cycle | 0.158 | use | electricity | High |
| Rice cooker, keep warm (保温) | 0.0165 | hour | electricity | High |

**Physics floor, boiling 1 L from 15 C:** 1.000 kg x 4.186
kJ/(kg-K) x 85 K = 355.81 kJ / 3600 = **0.09883611 kWh**. Every
boil entry is this floor divided by a sourced efficiency.
(Specific heat cross-checked against NIST-JANAF, within 0.2% --
[archive](./RESEARCH_ENERGY_ARCHIVE.md) 6.1.)

**Kettle, efficiency 0.85.** Murray, Liao, Stankovic &
Stankovic (Strathclyde), EEDAL 2015, verbatim:

> "Heating efficiency of the element itself is 100% as the energy
> supplied is completely converted to heat. However, most kettles
> are around 80-90% efficient (efficiency is decreased due to
> heat dissipation and transference to the body of the kettle)."

https://strathprints.strath.ac.uk/55059/1/Murray_etal_EEDAL2015_How_make_efficient_use_kettles_understanding_usage_patterns.pdf
Metered cross-check, same paper: 1.50 L from 18 C consumed
0.17 kWh = 0.113 kWh/L. 0.09883611 / 0.85 = **0.116278**.

**IH hob, efficiency 0.847667.** Frontier Energy, "Residential
Cooktop Performance and Energy Comparison Study", Report
#501318071-R0, July 2019, for SMUD, ASTM F1521. Three induction
cooktops measured 85.20%, 86.10%, 83.00% (mean 84.7667%).
https://cao-94612.s3.amazonaws.com/documents/Induction-Range-Final-Report-July-2019.pdf
0.09883611 / 0.847667 = **0.116598**.

**Gas hob, efficiency 0.35.** The spread is physical
(burner-to-pot matching), not measurement noise:

| Efficiency | Basis | Source |
|-----------:|-------|--------|
| 31.9% | ASTM F1521 lab, oversized 17,000 Btu/h US burner | Frontier Energy 2019: "The efficiency of the gas burner for the 12 pounds of water heat-up test was just 32%" |
| 38-39% | home measurement, lidded pan | Protons for Breakfast (NPL physicist), https://protonsforbreakfast.wordpress.com/2022/01/18/a-watched-pan/ |
| 42% | home measurement, 363 g water, 8 trials | https://www.cambridgeclarion.org/108.html |
| **35% (chosen)** | midpoint of the oversized-burner lab test and the two right-sized home measurements | -- |

0.09883611 / 0.35 = **0.282389 kWh/L gas input**. The Protons for
Breakfast page independently corroborates the whole group: kettle
"close to 100% efficient" (as an element), induction
"approximately 86% efficient", microwave "approximately 65%
efficient".

**Oven: 0.823 kWh per bake cycle, unit `use` not `hour`.** No
per-hour oven figure exists anywhere, and that is structural, not
a gap to fill: DOE never adopted an active-mode oven standard and
ENERGY STAR does not certify ovens
([archive](./RESEARCH_ENERGY_ARCHIVE.md) 6.2). **Nobody publishes
an oven duty cycle because ovens are not operated by the hour.**
So the entry ships per bake cycle on the
tier-1 EU anchor: **Commission Regulation (EU) No 66/2014**
(ecodesign requirements for domestic ovens, hobs and range
hoods), Annex II, verbatim -- number corrected 2026-08-29, when
the linked PDF was re-fetched and read: it is OJ L 29/42-44 of
31.1.2014, its Annex II is "Measurements and calculations", and
it covers hobs, which 65/2014 (labelling) does not. The URL was
right all along; only the name was wrong:

> "SECelectric cavity = 0,0042 × V + 0,55 (in kWh)"

https://webgate.ec.europa.eu/reqs2/public/v2/requirement/auxi/eu/32014R0066_energcook_annex_2.pdf
-> 60 L: 0.802 kWh, 65 L: 0.823, 70 L: 0.844 per standardised
EN 60350-1 bake cycle. **Ships 0.823**, the midpoint of the 60-70 L
range that covers most built-in and freestanding ovens.

Cross-validated against DOE's own abandoned rulemaking: the 2009
TSD baseline for a freestanding standard electric oven is
**274.9-370.0 kWh/year** (via 2015 NOPR Table IV-9), which at a
plausible 200-350 cycles/year implies ~0.8-1.85 kWh/cycle --
consistent with the EU figure, especially given larger US
cavities. Confidence Medium, not High: it is a cross-jurisdiction
EU-to-US proxy, and `calculation_notes` must say so.

**Microwave, 0.019444 kWh/minute.** The advertised wattage is
OUTPUT. Wikipedia "Microwave oven": "microwave ovens can be as
low as 50% efficient at converting electricity into microwaves,
but energy-efficient models can exceed 64% efficiency". A 700 W
-output unit at 60% draws 1,167 W -> 0.194444 kWh per 10 minutes ->
**0.019444 kWh/min**. The 50-64% range is from Wikipedia, not an
archived primary, and the 700 W output is an app choice, so the
entry ships with no citation. Confidence stays Medium because PDR
copy rule 21 reserves the low sublabel for standby. Whether it
should be Low is an open owner question. It ships the exact
derivation, 0.7 / 0.6 / 60 = 0.019444 (owner decision: store exact
unrounded values, the UI rounds). Shipped per MINUTE rather than the plan's
"10 min" unit so it fits the `EnergyUnit` enum.

**Rice cooker -- best-sourced entry in the dataset.**
一般財団法人 家電製品協会, sourced to 省エネルギーセンター実測値,
verbatim:

> "炊飯ジャー：IH5.5合以上8合未満平均消費電力量（炊飯時158Wh/回
> 保温時16.5Wh/h）"

> "ご飯の保温は4時間が目安　ご飯を炊飯器で保温するには、4時間まで
> が目安です。保温のためのエネルギーより、電子レンジで温め直す
> エネルギーの方が少なくなります。約7～8時間以上保温するなら、2回に
> 分けて炊いた方がお得になります。"

Tiger states "炊飯時は163Wh、保温時は16.52Whです。" (no archived
copy, so not cited). Ships the sourced **0.158** exactly (was
0.16) and **0.0165**; cook plus 4 hours keeping warm ships as
`rice_cook_keepwarm` = 0.158 + 4 x 0.0165 = **0.224** (was
0.226).

### 3.5 Small loads (verified 2026-08-02)

These are **scale anchors, not targets**. Their honest smallness
is why they ship.

| Item | kWh/unit | Unit | Carrier | Confidence |
|------|---------:|------|---------|------------|
| Phone charge | 0.015271 | use | electricity | Medium |
| Laptop charge | 0.063294 | use | electricity | Medium |
| Television | 0.079096 | hour | electricity | **High** (was Low-Medium) |
| LED bulb (800 lm) | 0.0085 | hour | electricity | High |
| Incandescent bulb (60 W) | 0.06 | hour | electricity | High |
| Household standby | 0.8 | day | electricity | Low |

**Television -- now tier-1.**
資源エネルギー庁, sourced to 省エネルギーセンター実測値, verbatim:

> "1日1時間テレビ（50V型）を見る時間を減らした場合 年間で電気
> 28.87kWhの省エネ、原油換算6.44L、CO2削減量12.4kg"

https://www.enecho.meti.go.jp/category/saving_and_new/saving/general/howto/entertainment/index.html

TVs run year-round, so 28.87 / 365 = **0.079096 kWh/h** (79.1 W
for a 50V型 set). Internal check: METI's own 12.4 kg / 28.87 kWh
= 429.5 g/kWh, matching their stated ※照明・テレビのみ 0.429
kgCO2/kWh exactly -- confirming the 365-day basis. The first
pass's aggregator-derived 0.08 was within 1.1%; the sourced value
now ships.

Same page also gives, on the same basis: desktop PC 31.57
kWh/year (0.0865 kWh/h) and laptop **5.48 kWh/year (0.015
kWh/h)** for one hour a day -- useful context that a laptop
*running* draws about 15 W, distinct from the 0.063 kWh to
*charge* one. `laptop_charge` cites this page for the 5.48 kWh.

**Phone.** iFixit iPhone 15 battery page, verbatim: "12.98 Wh" /
"3349 mAh". https://www.ifixit.com/products/iphone-15-battery
The iFixit listing is for its aftermarket replacement battery
("Manufacturer Aftermarket"), not an Apple figure. The 85% charge
efficiency (attributed to Battery University BU-808c, which is not
archived) is an app assumption in the shipped note: 12.98 /
0.85 = **0.015271 kWh**. At 458 g/kWh that is **7.0 g CO2 per
charge**. Charger no-load draw, independently metered: How-To
Geek measured "between 0.05W to 0.1W or less of power in standby
mode", with five chargers left plugged in year-round costing
"approximately $0.37".

**Laptop.** Apple MacBook Air (13-inch) specs, verbatim: "Built-in
53.8-watt-hour lithium-polymer battery" (the page uses U+2010
hyphens). https://www.apple.com/macbook-air/specs/ (archived
2026-12-10, now cited). 53.8 / 0.85 = **0.063294 kWh**; the 85% is
an app assumption.

**Lighting.** The earlier Philips spec quote had no captured URL
and is replaced by the archived 1000Bulbs.com listing of the
Philips 455576 A19, verbatim: "LED - 8.5 Watt - A19 - 60 Watt
Equal 800 Lumens" / "Designed to replace 60-watt standard
incandescent bulbs".
https://www.1000bulbs.com/product/137759/PLT-10001.html (archived
2026-11-23, now cited on both lighting entries; a retailer
listing, which the owner accepts as the source for bulb watts). The 60 W incandescent at
~800 lm is the definitional comparator. Ratio **7.06x**. US DOE
phase-out context: "LED lamps represent a significant majority of
the current light bulb market and will represent the vast
majority (98%) by the compliance year", under the "Energy
Independence and Security Act of 2007 (EISA)". **Japan never
legally banned incandescents** -- a blanket "phased out" claim is
false for a JP reader (archive 1). No archived primary states this,
so the shipped note does not carry it.

**Household standby -- now tier-1 for the claim, still Low for
the number.** Lawrence Berkeley National Laboratory, read live
2026-08-02, verbatim:

> "Most products draw relatively little standby power – less than
> 0.5 watts – but they still add up. A typical American home has
> many products constantly drawing power. Together these amount
> to 5-10% of residential electricity use."

> "Twenty years ago standby in typical products was typically
> 1 - 3 W, but now they are probably near 0.5. That's a huge
> improvement; unfortunately, the number of products with standby
> have increased by even more, leaving us with approximately the
> same amount of standby energy but now dispersed over many more
> products."

https://standby.lbl.gov/

Per-device draw collapsed, device counts exploded, household total
held roughly steady.

**Ships at 0.8 kWh/day** (25-40 always-on devices at ~1 W, an
app estimate: LBNL's "less than 0.5 watts" per product would need
about 67 devices for 0.8 kWh/day; the ~29 kWh/day US home is also
an assumption).
Against a US home's ~29 kWh/day that is ~2.8%, i.e. **below**
LBNL's 5-10% band, so the shipped value is conservative and the
science sheet says so. Deliberately excludes the 650 kWh/year (not checked against the
archived copy) of builder-installed always-on load LBNL reports
separately (smoke
alarms, thermostats, security) because a user cannot unplug it.

**Not shipped:** Wi-Fi router (0.24 kWh/day at 10 W) and game
consoles -- aggregator-only sourcing.

---

## 4. Chosen Dataset Values

Final proposed table for `energy_behaviors.json`. **Store exact
values unrounded; the UI rounds for display.** Decisions E1-E6
are all applied: E1 resolved on 2026-08-02, so every electricity
row below already sits on the 458 g CO2e/kWh basis.

| id | Behavior | kWh/unit | Unit | Carrier | Group | Conf. |
|----|----------|---------:|------|---------|-------|-------|
| shower_electric | Shower (electric water) | 0.248111 | minute | electricity | hot_water | Med-High |
| shower_heatpump | Shower (heat-pump water) | 0.057700 | minute | electricity | hot_water | Med |
| shower_gas | Shower (gas water) | 0.328036 | minute | gas | hot_water | Med-High |
| bath_electric | Bath (electric water) | 5.692960 | use | electricity | hot_water | High |
| bath_gas | Bath (gas water) | 7.526854 | use | gas | hot_water | Med-High |
| dishwasher_eco | Dishwasher, eco | 0.85 | use | electricity | dishes | High |
| dishwasher_normal | Dishwasher, normal | 1.12 | use | electricity | dishes | High |
| wash_cold | Washing machine, cold (20 C) | 0.350 | use | electricity | laundry_wash | High |
| wash_warm | Washing machine, warm (40 C) | 1.300 | use | electricity | laundry_wash | High |
| wash_hot | Washing machine, hot (60 C) | 1.700 | use | electricity | laundry_wash | High |
| dryer_vented | Tumble dryer (vented/condenser) | 4.63 | use | electricity | laundry_dry | Medium |
| dryer_heatpump | Tumble dryer (heat pump) | 2.05 | use | electricity | laundry_dry | High |
| line_dry | Line drying | 0 | use | none | laundry_dry | High |
| aircon_heating | Air conditioner, heating | 0.211124 | hour | electricity | space_heat | High |
| portable_electric_heater | Portable electric heater | 1.2 | hour | electricity | space_heat | Med |
| kotatsu | Kotatsu | 0.18 | hour | electricity | space_heat | Medium |
| electric_blanket | Electric blanket | 0.022 | hour | electricity | space_heat | Med |
| aircon_cooling | Air conditioner, cooling | 0.226607 | hour | electricity | space_cool | High |
| fan | Electric fan | 0.022 | hour | electricity | space_cool | Med |
| kettle | Electric kettle, 1 L | 0.116278 | use | electricity | boil | Med-High |
| ih_hob | IH hob, boil 1 L | 0.116598 | use | electricity | boil | Med-High |
| gas_hob | Gas hob, boil 1 L | 0.282389 | use | gas | boil | Med |
| oven | Electric oven | 0.823 | use (bake cycle) | electricity | cook | Med |
| microwave | Microwave | 0.019444 | minute | electricity | cook | Medium |
| rice_cooker | Rice cooker, one cycle | 0.158 | use | electricity | cook | High |
| rice_cook_keepwarm | Rice cooker, one cycle + 4 h keeping warm | 0.224 | use | electricity | cook | High |
| led_bulb | LED bulb (800 lm) | 0.0085 | hour | electricity | lighting | High |
| incandescent_bulb | Incandescent bulb (60 W) | 0.06 | hour | electricity | lighting | High |
| phone_charge | Phone charge | 0.015271 | use | electricity | device | Med |
| laptop_charge | Laptop charge | 0.063294 | use | electricity | device | Med |
| tv | Television (50 inch) | 0.079096 | hour | electricity | device | High |
| standby | Household standby | 0.8 | day | electricity | device | Low |

32 behaviors against the plan's "~25". `washup_electric` and
`washup_gas` were withdrawn, and `rice_keepwarm` (0.0165 kWh/h) was
rebased as `rice_cook_keepwarm`. The sections that still name those
three ids record the research, not the dataset. The overshoot is the
water-heating carrier/hardware split (5 entries where the plan
counted 2), plus three genuine behavior choices the research
turned up: heat-pump vs vented dryer, eco vs normal dishwasher,
and the third wash temperature.

### Metadata carrier factors

```
grid_factor_g_per_kwh : 458   (Ember GER 2026, 2025 data, CO2e;
                               shared with transport_modes.json,
                               pinned by a cross-dataset test;
                               decision E1, 2026-08-02)
gas_factor_g_per_kwh  : 212   (DESNZ 2026 natural gas, Gross CV,
                               Scope 1 0.18231 + well-to-tank
                               0.03021 = 0.21252, rounded down;
                               combustion part cross-checked
                               against METI at 164.0)
```

### Decisions

Owner decisions **E1-E6 all resolved 2026-08-02**. The values they
produced are in the table above; the decisions themselves, their
rationale and the derived standing rules live in
[PDR_ENERGY_CALCULATOR.md](./PDR_ENERGY_CALCULATOR.md) section 2.


---

## 5. Usage Presets

Presets fill the `units` field, exactly like Part 2 servings.

| Behavior | Preset | units | Basis |
|----------|--------|------:|-------|
| shower_* | A quick shower (5 min) | 5 | -- |
| shower_* | A typical shower (10 min) | 10 | -- |
| shower_* | A long shower (20 min) | 20 | -- |
| bath_* | A full bath (~180 L) | 1.0 | 東京都水道局 180 L |
| bath_* | A shallow bath (~150 L) | 0.83 | 150/180, European fill |
| washup_* | A full load (14 place settings) | 1.0 | Which? 2026, 63 L |
| washup_* | A few dishes | 0.25 | quarter load |
| wash_*, dryer_*, line_dry | 1 load | 1 | 8-9 kg drum |
| dishwasher_* | 1 cycle (14 place settings) | 1 | Bosch / Which? basis |
| aircon_cooling, aircon_heating | 1 hour | 1 | METI average hour |
| aircon_cooling, aircon_heating | An evening (4 h) | 4 | mirrors the heater evening |
| fan | 1 hour | 1.0 | -- |
| fan | An evening (4 h) | 4.0 | mirrors the heater evening |
| portable_electric_heater, kotatsu, electric_blanket | An evening (4 h) | 4 | -- |
| kettle, ih_hob, gas_hob | 1 litre | 1 | -- |
| kettle, ih_hob, gas_hob | A mug (0.3 L) | 0.3 | -- |
| oven | 1 bake | 1 | EU EN 60350-1 standard cycle, 0.823 kWh |
| oven | 2 bakes | 2 | -- |
| microwave | 2 minutes | 2 | -- |
| microwave | 10 minutes | 10 | -- |
| rice_cooker | 1 cycle (5.5 go) | 1 | 家電製品協会 IH 5.5-8合 |
| rice_keepwarm | 4 hours (the guideline) | 4 | 家電製品協会 「4時間が目安」 |
| rice_keepwarm | Overnight (10 h) | 10 | source's own worked example |
| phone_charge, laptop_charge | 1 full charge | 1 | -- |
| tv, led_bulb, incandescent_bulb | 1 hour | 1 | -- |
| tv | An evening (3 h) | 3 | -- |
| led_bulb, incandescent_bulb | An evening (5 h) | 5 | -- |
| standby | 1 day | 1 | -- |

**Setpoint presets are capped at +/-2 C from the METI baseline on
purpose**, and use METI's absolute per-degree deltas rather than
環境省's rounded percentages so they stay consistent with the
shipped per-hour values. Neither source supports extrapolating
across a wider span.

---

## 6. Sanity Invariants (for the test suite)

**DATA PINS for the values in section 4, not truth claims** --
several would flip under E1 or a different appliance choice, so
re-derive at every data pass.

### Safe pins

1. `bath_electric` is the maximum per single use **among the
   electricity entries** (5.693; margin vs #2 `dryer_vented` 4.63 =
   +23%). Margin narrowed by the 9.3 delta-T correction --
   re-derive before adding any entry above 4.63. Scope clarified
   2026-08-29: `bath_gas` carries a larger *kWh* (7.527) for the
   same delivered hot water, because a gas figure is fuel input
   divided by the 0.756353 efficiency. Never rank a gas kWh
   against an electric one; the carbon comparison is what the two
   carrier factors are for.
2. Hot-water chain: `bath_electric > 10 x shower_electric >
   kettle > phone_charge` (5.693 > 2.481 > 0.116 > 0.0153).
   Thinnest link bath vs 10-min shower at **+129%** -- a ratio,
   so unaffected by the delta-T correction.
3. `shower_electric > 4 x shower_heatpump` (0.248111 > 0.230801,
   +7.5%) -- thin; the COP-4.3 mean is the fragile input.
   Annotate.
4. `dryer_vented > 2 x dryer_heatpump` (4.63 > 4.10, +13%) --
   thin but source-backed. Most likely pin to move.
5. Wash chain: `wash_hot > wash_warm > 2 x wash_cold`
   (1.700 > 1.300 > 0.700). Thinnest link hot vs warm at +31%.
6. `portable_electric_heater > 5 x kotatsu` (1.2 > 0.9, +33%).
   Actual ratio
   6.7x. **The plan's "~10x" does not survive the research.**
7. `portable_electric_heater > 4 x aircon_heating`
   (1.2 > 0.845, +42%).
   Actual ratio 5.68x -- the flagship heating lesson.
8. `incandescent_bulb > 4 x led_bulb` (0.06 > 0.034, +76%).
   Actual ratio 7.06x.
9. `dishwasher_normal < washup_electric` (1.12 < 1.993, -44%) --
   true for electric water only; see never-pin.
10. Heat-vs-light: `dryer_vented > 50 x tv` (4.63 > 3.955, +17%)
    -- thin, prefer `dryer_vented > 10 x tv` (+485%).
11. `rice_keepwarm x 10 > rice_cooker` (0.165 > 0.158) -- the
    4-hour lesson's foundation.
12. **Cross-dataset:** `grid_factor_g_per_kwh` identical in
    `transport_modes.json` and `energy_behaviors.json`.
13. **Zero-carrier rule:** `line_dry` is the only entry with
    carrier `none` and the only entry allowed kWh = 0.
14. **Group integrity:** every entry has a non-empty
    `comparable_group`; every group has >= 1 member; the shipped
    group distribution is hot_water 5, dishes 4, laundry_wash 3,
    laundry_dry 3, space_heat 4, space_cool 2 (`fan` paired the
    singleton 2026-08-30), boil 3, cook 4,
    lighting 2, device 4. **Units are pinned per behavior, not per
    group** -- corrected 2026-08-29, when the build found the
    earlier "no group spans more than one unit" rule does not hold
    and cannot: the unit follows each behavior's physics, so
    `hot_water` mixes minute with use, `cook` mixes use, minute and
    hour, and `device` mixes hour, use and day, while `laundry_dry`
    (named as an exception in the old wording) does not mix at all.
    The per-behavior pin is the stronger guard anyway, and it is
    what catches the oven being "corrected" back to an hourly
    unit.
15. **Assembled-value pins** (RV-1 pattern -- judgement-call
    values unreachable by any ordering pin, so a silent revert
    would otherwise pass the suite): `kotatsu` 0.18 (not the
    0.3-0.6 nameplate), `portable_electric_heater` 1.2 (not 1.5),
    `standby` 0.8 (not
    1.78), `gas_hob` 0.282389 (efficiency 0.35, not 0.32 or
    0.42), `dryer_vented` 4.63 (the source figure, not the
    retired 4.5),
    `oven` 0.823 (the EU 60-70 L midpoint, not 1.0/hour and not the
    2.0 nameplate),
    **`aircon_cooling` 0.226607 and `aircon_heating` 0.211124
    (METI model-house average -- NOT the Panasonic JIS rated 0.435 / 0.455,
    which a well-meaning future edit would "correct" them to)**.
16. `aircon_cooling > 5 x fan` (0.226607 > 0.11, +106%). Actual
    ratio 10.30x -- the flagship cooling lesson, buildable in-app
    since `fan` paired the `space_cool` singleton (2026-08-30).

### Never pin / never generate superlative copy

All of these are blocked structurally by the PDR sec 3 rule;
the list records why.

- **kettle vs IH hob** (0.116278 vs 0.116598, **0.3%**) -- an
  exact tie, deliberately. 53.3 g vs 53.4 g. The dataset's
  flagship "this choice does not matter" pair. Fails rule #3.
- **gas hob vs kettle/IH in CO2** (59.9 g vs 53.3/53.4 at 458,
  +12%) -- 2.4x the kWh, 12% more CO2. Flips under E1. Fails rule #2.
- **washup_gas vs dishwasher_normal** (558 g vs 513 g, +9%) --
  the dishwasher wins clearly against an electric sink (913 g) and
  narrowly against a gas one on the Which? basis. Under the
  peer-reviewed Berkholz 2010 UK litre figure the gas sink won by
  37% (3.1), computed at the earlier combustion-only gas factor.
  Fails rule #2 twice over: wrong carrier AND
  source-dependent direction.
- **shower_gas vs shower_electric** (69.5 vs 113.6 g/min) -- a
  real 1.6x gap that reverses in the UK (section 2.1). Fails
  rule #2.
- **bath_gas vs bath_electric** -- same reason.
- **aircon_cooling vs aircon_heating** (0.226607 vs 0.211124,
  +7%) -- below the delta threshold and in different groups
  (`space_cool` vs `space_heat`); comparing them is meaningless.
  Fails rules #1 and #3.
- **laptop_charge vs incandescent_bulb per hour** (0.063294 vs
  0.06, +5.5%) -- fails #1 and #3.
- **oven vs portable_electric_heater** (0.823/use vs 1.2/hour) --
  different units as well as different groups; no longer
  comparable at all. Fails #1.
- **wash_hot vs dishwasher_normal** (1.700 vs 1.12) -- different
  loads entirely. Fails #1.
- **tv vs anything outside `device`** -- fine within group, but
  the entry is a scale anchor, not a target; no superlatives.
- **dishwasher_eco vs dishwasher_normal** (0.85 vs 1.12, +32%) --
  PASSES all three rules and may be compared, but the copy must
  note eco takes 3h15 so it does not read as a free win.

---

## 7. The Headline Number

The full 38-item recomputation of every shipped value, with its
CO2 and its confidence, is in
[archive](./RESEARCH_ENERGY_ARCHIVE.md) 8. Its conclusion:

**Heat-vs-light hierarchy, the number that justifies Part 3:**

| Behavior | kWh | g CO2 | vs one LED-hour |
|----------|----:|------:|----------------:|
| Bath | 5.693 | 2607 | 670x |
| Tumble dryer (vented) | 4.63 | 2121 | 545x |
| Shower, 10 min (resistance) | 2.481 | 1136 | 292x |
| Wash 60 C | 1.700 | 779 | 200x |
| Portable electric heater, 1 h | 1.2 | 550 | 141x |
| Oven, 1 bake cycle | 0.823 | 377 | 97x |
| Shower, 10 min (heat pump) | 0.577 | 264 | 68x |
| Aircon cooling, 1 h | 0.227 | 104 | 27x |
| Aircon heating, 1 h | 0.211 | 97 | 25x |
| Rice cooker, 1 cycle | 0.158 | 72 | 19x |
| Kettle, 1 L | 0.116 | 53 | 14x |
| TV, 1 h | 0.079 | 36 | 9x |
| Laptop charge | 0.063 | 29 | 7x |
| Incandescent bulb, 1 h | 0.06 | 28 | 7x |
| Electric blanket, 1 h | 0.022 | 10 | 2.6x |
| Electric fan, 1 h | 0.022 | 10 | 2.6x |
| Phone charge | 0.0153 | 7.0 | 1.8x |
| LED bulb, 1 h | 0.0085 | 3.9 | 1x |

**Anything that makes or moves heat costs 20-670x anything that
makes light or computation.** The plan predicted 10-100x. The fan
is the one cooling-group row outside that band, at 2.6x: it moves
air rather than heat, which is exactly the fan-vs-aircon lesson,
so the methodology copy names it as the exception. A bath
is 373 phone charges -- and a heat pump moves the same heat for a
quarter of the carbon, which is the second lesson the dataset now
teaches by itself.

