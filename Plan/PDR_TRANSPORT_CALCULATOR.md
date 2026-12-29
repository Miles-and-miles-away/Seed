# PDR: Phase 8 Transport Calculator -- Post-Design Review

**Created:** 2026-07-17
**Status:** Feature shipped. Review rounds 1-7 complete and Fix
Backlogs 1-7 executed; every finding through Round 3 is fixed and
re-verified (or explicitly accepted, see R3-D1), and the Round 4-7
work landed as the water-crossing blocklist, the political
overlays and the political screen. Sweep gate PASS re-run.
**Purpose:** Record of the adversarial review of the
transport-calculator work, the design decisions, and a brief
record of the completed work. Companion docs: [PLAN_PHASE_8.md](./PLAN_PHASE_8.md)
(feature plan), [RESEARCH_TRANSPORT.md](./RESEARCH_TRANSPORT.md)
(evidence base; sec 9 documents the distance-estimation design
and Appendix A the durable rules from all seven rounds).

**Scope warning:** the body below section 2 froze at the Round 3
restructure. Rounds 4-7 produced no per-round findings register in
any file; their durable output is the rule set in
RESEARCH_TRANSPORT.md section 9 and its Appendix A.1, A.2 and A.5,
plus the constants in
`scripts/generators/build_water_blocklist.py`. Section 2 has been
brought forward from those sources; treat them, not this document,
as the regeneration authority. Appendix A.3 and A.4 moved here
as sections 2.2 and 2.3.

---

## 1. Scope & Current State

Shipped. Measured:

- `data/app/transport_modes.json` -- 27 modes, live-verified
  cited factors
- `data/app/cities.json` -- 969 cities; 10 fixed links (9 ferry,
  port-anchored, + the portless Channel Tunnel rail_tunnel);
  `metadata.water_blocked` holds 2,399 index pairs
- `lib/features/transport/` -- models, loaders, calculator,
  distance/suggestion service (generated files committed-style)
- `test/features/transport/` -- 156 tests
- `scripts/generators/build_cities.py` (city list),
  `scripts/generators/build_water_blocklist.py` (water-crossing
  and political blocklist),
  `scripts/generators/sweep_suggestions.py` (regeneration gate)
- `data/reference/natural_earth/` -- Natural Earth 1:50m land
  polygons plus the cached 0.1-degree land raster
- `data/reference/reviewed_cc_ground_pairs.json` -- 1,624
  border-screened cross-country ground pairs, the input to the
  R7 political screen
- Edits to PLAN_PHASE_8.md, RESEARCH_TRANSPORT.md,
  data/app/impact_equivalencies.json

Verification baseline: the full suite was green and the sweep
gate PASSed. Do not read counts out of this
document -- running `scripts/generators/sweep_suggestions.py`
prints the current ones (pairs swept, suggestion kinds, blocked
pairs honored, reviewed cross-country pairs, smallest air
fallback, and ferry pairs per link, which is also how a dead
link shows up). The figures from that run are recorded in
[PDR_TRANSPORT_ARCHIVE.md](./PDR_TRANSPORT_ARCHIVE.md).

Review method (rounds 1-3, the rounds with a written record):
four parallel adversarial agents -- Dart bug hunt, independent
maths recomputation, design red-team with a full all-pairs sweep,
naive-user deception audit with live re-fetches of every cited
URL. RESEARCH_TRANSPORT.md Appendix A describes the same four
lenses running across all seven rounds, but rounds 4-7 have no
per-round write-up to cite.

---

## 2. Standing Decisions (live rules -- read before touching data)

Owner-approved. The warnings exist because earlier decisions
were superseded; do not "fix" data backwards from old text.

- **Active modes ship electricity-only**: walk 0 / cycle 0 /
  ebike 3 (TD1) / escooter_private 7. Do NOT restore cycle 16 / ebike
  8 (a superseded Round 1 decision proposed them). Metabolic
  figures live in the methodology sheet with OWID's
  additionality caveat; never generate copy claiming walking
  beats cycling.
- **SUPERSEDED -- R2-24 (grid factor 386) no longer holds.**
  Decision **E1** raised the house grid factor
  386 -> 458 g CO2e/kWh (Ember GER 2026) and rebased every
  electricity-derived mode: **car_bev 73 -> 86**,
  **escooter_private 6 -> 7**, ebike holds at 2. The three
  values E1 shipped were 458 / 86 / 7 in
  `data/app/transport_modes.json`. car_bev now ships 93, from the
  DESNZ 0.20358 kWh/km x 458. Do NOT restore 386, 73
  or 6 from the R2-24 ledger line or from any pre-August prose;
  regionalisation was explicitly spun out and is NOT part of E1
  ([PDR_GRID_REGIONALISATION.md](./PDR_GRID_REGIONALISATION.md)).
- **SUPERSEDED -- "Private jet ships 1,700" (1,000 derived base
  x 1.7 RF, DESNZ 2026 para 8.42) and "helicopter is
  combustion-only" no longer hold.** TD5 and TD3 replace them.
  Airline factors include RF. In-chart jet footnote is a UI
  requirement.
- **TD1: ebike ships 3.** Grid-side 5.9 Wh/km (BikeRadar, 90%
  charging efficiency) x 458 = 2.70, rounded to 3. The Bosch
  range figure behind it is a maker estimate, and the note says
  so. Do NOT restore 2.
- **TD3: helicopter ships 765.** 450 combustion base x 1.7 RF
  (DESNZ 2026 para 8.42; para 8.44 applies it to all flights
  irrespective of altitude). No well-to-tank term: the quoted
  inputs to the 450 base give none. The travelandclimate.org
  figure behind the 690 end includes a 24% fuel-supply uplift.
  The 450 base inputs other than the 3AF 3.16 factor and the
  travelandclimate.org 180 L/h are app assumptions, and the note
  says so. Do NOT restore 450.
- **TD4: car_bev ships 93.** DESNZ 2026 average battery electric
  car 0.20358 kWh/km x 458 = 93.24, rounded to 93. The EV Database
  average is live-updating (188, then 191 Wh/km) and is no longer
  the source. Do NOT restore 86 or 87.
- **TD5: private jet ships 1,456.** Phenom 300 183 gal/h x
  3.78541 L/gal / 575 km/h / 4 passengers = 0.30119 L/pkm, times
  the DESNZ 2026 aviation turbine fuel factors: CO2 x 1.7 RF, plus
  CH4 and N2O, plus well-to-tank with no RF, the same treatment as
  the airline factors. Derivation in RESEARCH_TRANSPORT.md sec
  8.1. Do NOT restore 1,700.
- **One grid basis for electric rail (REF-12).** Metro, tram and
  international rail use kWh per passenger-km x 458, where
  kWh = the DESNZ direct factor / the DESNZ UK grid factor of the
  same year. National rail uses ORR traction energy totals: the
  electricity at 458, the diesel at DESNZ gas oil plus
  well-to-tank. Do NOT restore the UK-grid DESNZ rail factors.
  The Shinkansen keeps JR East's own figure (no kWh published).
- **TD2: tram uses the DESNZ methodology kWh.** 0.147 kWh/pkm
  (DESNZ 2026 Table 25, weighted by passenger km) x 458 = 67.33
  replaces the REF-12 derivation (74.18) for tram only. Metro
  and international rail keep REF-12: the DESNZ 2026 rail
  paragraphs do not state that their factors include
  transmission and distribution losses.
- **Open point on TD2 (observation, not a decision).**
  0.147 x (130.96 + 12.99 T&D) = 21.16 g CO2e/pkm, close to the
  DESNZ 2026 flat-file light rail factor 21.21, while 0.147 x
  130.96 = 19.25. This may mean that the DESNZ kWh already carry
  T&D losses, but no DESNZ text states it. Tram now uses a
  different kWh basis from metro and international rail.
- **SUPERSEDES the TD2 "keep REF-12" clause for metro and
  international rail. Owner decision: recompute on the T&D
  basis.** kWh = the DESNZ direct factor / (130.96 + 12.99 T&D
  = 143.95), x 458. Metro 15.49 / 143.95 x 458 = 49.28 (was
  54.17). International rail 11.35 / 143.95 x 458 = 36.11 (was
  39.69). This assumes the DESNZ rail factors include T&D
  losses. DESNZ does not state it. The owner chose it after the
  tram cross-check above. The notes say all three points. Metro
  now sits 1.58 g below national rail (50.86), so that order is
  a non-invariant.
- **Lifecycle boundary (REF-02).** Every DESNZ fuel factor ships
  with its well-to-tank term, to match the lifecycle grid factor
  and gas. Radiative forcing applies to the fuel burned only,
  never to well-to-tank. Helicopter and the Shinkansen have no
  published supply-chain term, so they stay direct-only and the
  methodology says so. Private jet carries the DESNZ aviation
  turbine fuel well-to-tank term (TD5).
- **Taxi ships per-vehicle 259.82** (DESNZ, including
  well-to-tank), per_vehicle true,
  max_occupants 4. Do NOT ship the 148.61 per-passenger variant
  (dated 1.4-occupancy embedded invisibly). Deadheading is
  excluded by DEFRA (2026 para 5.41, quoted); note says so.
- **Zero fiction beats convenience**: when a suggestion cannot
  be scoped to a real corridor, kill it (Malta-Sicily link
  removed; Gibraltar cap history in the archive).
- **Ferry links are port-anchored** (R3-D4): port coordinate +
  catchment radius per side; `max_km` remains a backstop.
  rail_tunnel links stay portless.
- **Ireland-France reach ships as documented convention**
  (R3-D2): whole-distance foot-ferry pricing is a single-mode
  approximation, disclosed in research sec 9.
- **Ground suggestions capped at 2,000 km** straight-line
  (product rule); minFlight 250; ferry default cap 500; air
  fallback floor 100; active cap 150; walk cap 40 (applied at
  kind-to-mode mapping).
- **Cities-not-pairs; no points anywhere in v1 (No Fake
  Points); every prefilled distance stays user-editable.**
- **Never ship a self-derived number that contradicts the cited
  set** (PHEV precedent; taxi deadheading precedent).
- **Stop line (R3-D1)**: the Dart-code minors and maths-doc
  minors in the Round 3 register (Appendix B, R3-10/R3-11) are
  accepted as-is; do not fix without new owner direction.
- **After ANY regeneration of cities.json, run
  `scripts/generators/sweep_suggestions.py`**; regeneration is
  not done until the gate passes (R3-D6).

### 2.1 Blocklist rules (Backlogs 4-7)

Added by rounds 4-7 and load-bearing on every regeneration.
Source of truth: RESEARCH_TRANSPORT.md section 9 and Appendix A,
plus the constant block in `build_water_blocklist.py`. Rounds 4-7
left no findings register, so those two are the record.

- **Land-path honesty test (R3-D5/R4, made unconditional in
  R6).** A candidate pair blocks unless an honest land route
  exists. The route is the shortest path on a 0.1-degree
  rasterized land graph (`RASTER_DEG`, 8-connected, geodesic edge
  weights) and it must come in at or under `HONESTY_MAX` = **1.4x
  the estimate the app shows** (that estimate is
  `GROUND_CIRCUITY` 1.3 x straight-line), with grid
  underestimation compensated by `ROAD_OVER_GEODESIC` 1.15 and
  `PATH_SLACK_KM` 30 for short hops. Since Round 6 the test runs
  on **every** candidate pair, dry chords included, so walls and
  front lines block the corridors they cut without hand-curated
  pair lists. Wetness alone no longer decides:
  `WATER_SPAN_BLOCK_KM` (25 km of continuous water) only selects
  which chords are wet. This replaced Round 3's per-pair
  curation, which a Round 4 audit showed had a false-positive
  class in the hundreds.
- **FIXED_CROSSINGS + the crossing self-check.** Real bridges,
  tunnels and causeways are declared explicitly (16 entries
  today) and added to the land graph. The build runs a
  self-check that **warns loudly** when a crossing's snapped
  cells collapse or its edge stops being load-bearing on a
  crossings-free graph. This is not cosmetic: three entries were
  silently dead before Backlog 5 (R5-11). Never add a crossing
  without letting the self-check confirm it carries traffic.
- **CLOSED_BORDERS (R5, extended R6) blocks on politics, not
  geography.** Every pair between two countries whose shared
  border is closed is blocked regardless of water or detour
  honesty. **Owner rule: active fighting between two countries
  closes their border, and doubt resolves to blocked** --
  aid-only, trade-only and pilgrim-only crossings count as
  closed. 22 country pairs are listed today. Verdicts carry
  expiry risk; re-verify live against the border-status watchlist
  in RESEARCH_TRANSPORT.md Appendix A.5 before regenerating.
- **BORDER_WALLS cut edges before pathfinding.** They are
  polyline barriers, so a closed border also stops **third-country
  transit** (Warsaw-Helsinki must round the Gulf of Bothnia,
  measures dishonest, auto-blocks). They double as the repair for
  fake-land raster artifacts, restoring sub-resolution water to
  water (Amazon delta/Marajo, Oslofjord pinch, Dardanelles). 22
  walls today; **each names its basis and must cut at least one
  edge or the build aborts.**
- **DISHONEST_CC_PAIRS** blocks country pairs whose corridors
  measure dishonest as a class, where grid geodesics undercut the
  real detour (IR-AE/OM/QA around Hormuz, CD/CG x NG/TG/BJ around
  the Gulf of Guinea bight, PK-SA at 1.85). 10 entries.
- **MANUAL_BLOCK is the pair-level escape hatch** for what
  neither polygons nor the raster can see (unbridged Congo,
  Parana-delta raster gaps, Narva vehicle closure,
  measured-dishonest bridge chains such as Malmo-Arhus at 1.8x).
  25 entries. **MANUAL_ALLOW is deliberately empty** and is to
  stay that way: an allow entry overrides the honesty test, so
  reach for a FIXED_CROSSING or a threshold argument first.
- **Gaza cities are removed from the dataset outright (R6-1,
  owner ruling).** All crossings are sealed, so no
  honest suggestion of any kind exists. It is a predicate in
  `build_cities.py` (`excluded()`, PS west of lon 34.9), not a
  name list; do not reintroduce the cities by widening the
  top-N cut.
- **Same-settlement dedup at 1.5 km** (`DEDUP_KM` in
  `build_cities.py`): within a country, a city closer than 1.5 km
  to a larger one is the same settlement and is dropped before
  the top-N cut (Majuro's twin listing, Macau/Conakry/Luanda
  district records). 1.5 km is calibrated to keep adjacent
  municipalities (Frederiksberg sits 2.0 km from Copenhagen);
  raise it only with a dataset diff.
- **Political screen (R7) gates the sweep.** Every grounded
  cross-country pair must appear in
  `data/reference/reviewed_cc_ground_pairs.json`; a new,
  unscreened corridor fails the gate. The flow is: screen the
  border for ordinary travelers, block it in
  `build_water_blocklist.py` if closed, and only then rerun the
  sweep with `--update-reviewed` to refresh the list. Refreshing
  first defeats the screen.
- **Regeneration order:** `build_cities.py` ->
  `enrich_city_names.py` -> `build_water_blocklist.py` ->
  `sweep_suggestions.py`. Only the first writes a fresh file; the
  rest enrich it in place, so skipping one silently drops what it
  adds. Regeneration is not done until the gate passes. Note that
  cities.json has been edited in place since the last full
  build, so the next full regeneration backfills freed top-N
  slots with new cities and the political screen will fail until
  each new corridor is screened (RESEARCH_TRANSPORT.md Appendix
  A.5, backfill note).

### 2.2 Copy rules (binding on the comparison view and science sheets)

Moved here from RESEARCH_TRANSPORT.md Appendix A.3;
they are product rules, not evidence.

- "emits X kg less", **never "saves"** -- the delta is
  hypothetical until the trip is actually swapped.
- Comparative superlatives only at a meaningful delta; **never**
  generate copy claiming walking beats cycling, or coach beats
  rail -- both orderings are vintage-fragile
  (RESEARCH_TRANSPORT.md section 6 non-invariants).
- Binding in-UI disclosures: the private-jet bar carries an
  in-chart RF footnote (its bar includes the same high-altitude
  uplift as the airline bars, RESEARCH_TRANSPORT.md section 8.1);
  the EV row carries a global-average-grid sublabel (section 2
  there); active/micro rows carry their electricity-only /
  lifecycle-excluded basis labels (section 3.3 there).
- Owner decision: the helicopter bar carries the same RF sublabel
  as the private jet, because its 765 also includes the 1.7x
  uplift. The sublabel says "non-CO2", not "high-altitude": DESNZ
  applies the uplift "irrespective of distance or altitude" (para
  8.44), and a helicopter does not fly high. This replaces the
  "high-altitude" wording in the rule above.

### 2.3 Flight-band auto-pick (binding methodology, shipped)

Moved here from RESEARCH_TRANSPORT.md Appendix A.4.

The comparison view picks the honest flight band from leg distance
rather than letting a short leg be overstated at the long-haul
rate: **> 3,700 km = long-haul** (the DEFRA boundary,
RESEARCH_TRANSPORT.md section 4), then **both ends in one country and
<= 1,484 km = domestic**, then **any other pair = short-haul**. The rule
is the same in every country. The UK, Isle of Man and Channel Islands
count as one country.
A domestic or short-haul leg blends two factors by its distance, so a
border never changes the figure. It uses the domestic
factor up to 434 km (`flightDomesticAvgKm`) and the short-haul factor
from 1,484 km (`flightShortHaulAvgKm`). Between them the factor moves in
a straight line (`flightShortHaulShare`, applied by
`TransportCalculator.pricedMode`). The two lengths are the average
domestic and short-haul flights in the
[DESNZ 2026 methodology paper](https://assets.publishing.service.gov.uk/media/6a2940543b15d05a7ce3202e/2026-GHG-conversion-factors-methodology-report.pdf),
Table 33. The blend is an app choice: DESNZ defines domestic as a UK
flight with no distance limit (para 8.8) and publishes no cut-off. No
invented medium-haul cutoff -- DEFRA publishes no medium-haul
factor, so the three bands stand (owner Q&A). The
picker offers only the band a city pair resolves to.

### 2.4 Border-status watchlist (enforced by the build guard)

Moved here from RESEARCH_TRANSPORT.md Appendix A.5;
`build_water_blocklist.py` points here (its guard's abort message
and the comment on `BORDER_VERDICTS_VERIFIED`).

Border verdicts (RESEARCH_TRANSPORT.md section 9 CLOSED_BORDERS /
walls) carry expiry risk: a closed border reopens, and a stale
verdict then blocks honest corridors silently. The reminder is no
longer a matter of memory: `build_water_blocklist.py` calls
`check_border_verdicts()` as the first statement of `main()`,
and the build aborts when `BORDER_VERDICTS_VERIFIED` is older than
`BORDER_VERDICT_MAX_AGE_DAYS` (180).
A run inside the window prints the age and continues. The
guard's abort message points at this section instead of
restating the entries, so the list below stays the single
authoritative statement of what re-verifying covers.

Re-verifying means: check every entry below live, then move
`BORDER_VERDICTS_VERIFIED` to the date you did it. Moving the
date without doing the checks is the one failure mode the guard
cannot see. The verdicts themselves live in the script
(CLOSED_BORDERS, BORDER_WALLS, MANUAL_BLOCK); this is the
rationale and the watch reason for each:

- **BJ-NE** -- the 2026-06 reopening accord was prospective;
  likely to genuinely reopen (currently blocked).
- **DZ-LY** -- conflicting sources; blocked under the in-doubt rule.
- **AM-TR** -- reopening conditional on an unsigned AM-AZ treaty.
- **ER-ET** -- owner "fragile-ok" watchlist (kept open).
- **Rafah / Gaza** -- the strip ships no cities; revisit only if
  crossings genuinely reopen to travelers.
- **Sudan front line** (Kordofan; El Obeid the current flashpoint)
  -- a manual wall; recheck as the front shifts.
- **Backfill note** -- cities.json was edited in place (the
  GeoNames inputs are off-disk), so the next full regeneration
  backfills the freed top-5 slots with new cities; the gate's
  political screen (R7, RESEARCH_TRANSPORT.md section 9) fails
  any new grounded cc-pair until it is border-screened and added
  via `--update-reviewed`.
- **Cities can leave the GeoNames input** -- a shipping city can
  disappear from cities15000 upstream: Seria BN was in the export
  at an earlier build and gone by a later one. build_cities.py
  re-selects from that export, so a full regeneration drops the
  vanished city silently and a backfill city takes its top-N
  slot, compounding the note above. enrich_city_names.py joins
  every shipping city against cities15000 and is the only place
  that sees it go: its `KNOWN_UNJOINED` constant pins the
  known-absent set, and the run aborts when the observed set
  differs in either direction (a new absence, or a listed city
  that has returned and left the constant stale).

---

## 3. Fix Backlog 3 -- Structural Robustness (COMPLETE)

Owner-approved and fully executed; nothing remains
open. It delivered port-anchored ferry links (R3-D4), the
water-crossing blocklist (R3-D5), and
`scripts/generators/sweep_suggestions.py` as a committed
regeneration gate (R3-D6). Rounds 4-7 then extended the
blocklist into the honesty and political overlays, and section
2.1 carries the rules as they stand today. Port coordinates and
catchment radii ship in `data/app/cities.json`, which is their
authority, so no archived table can silently disagree with the
data. Full backlog text is in
[PDR_TRANSPORT_ARCHIVE.md](./PDR_TRANSPORT_ARCHIVE.md).

---

## 4. Verification (every pass)

- `flutter analyze` -- zero issues.
- `dart run build_runner build` after model changes (generated
  files are committed).
- `flutter test` -- full suite; read summaries with
  `... | tr '\r' '\n' | tail`.
- `conda activate seed && python
  scripts/generators/sweep_suggestions.py` -- must PASS.
- Every new or changed source quote re-verified LIVE before
  pasting (WebFetch or seed-env requests/trafilatura).

---

## 5. Completed Work (brief record)

Rounds 1-3 produced 65 findings: 20 in Round 1 (PDR-1..20), 26
in Round 2 (R2-1..26), 11 in Round 3 (R3-1..11). All are fixed
and re-verified except R3-10 and R3-11, the Dart and maths-doc
minors, which were accepted as-is rather than fixed under the
R3-D1 stop line. Per-finding detail, the round decisions, the
executed backlogs and the full one-line ledger are in
[PDR_TRANSPORT_ARCHIVE.md](./PDR_TRANSPORT_ARCHIVE.md), whose
ledger also carries the only rounds 4-7 identifiers that exist
anywhere (R4-9, R4-10, R5-11, R6-1, E1, and the round-level
R5/R6/R7 entries). Appendix A says why no register exists.

---

## 6. Open Items

**This is the single live open list for the transport
workstream.** Moved here from RESEARCH_TRANSPORT.md
section 7. Closures from the initial research passes are
logged in
[PDR_TRANSPORT_ARCHIVE.md](./PDR_TRANSPORT_ARCHIVE.md) section 9.

- [ ] **Next DEFRA pass** (when the 2026 numbers become
      quotable): coach, national rail, London Underground, the UK
      BEV anchor and international rail all move, several by more
      than a third. Sizes and directions are recorded per mode in
      RESEARCH_TRANSPORT.md section 5; every invariant pin in its
      section 6 must be **re-derived**, never assumed to survive.
      Cadence is tracked in
      [ANNUAL_RESEARCH_UPDATE.json](./ANNUAL_RESEARCH_UPDATE.json).
- [x] ~~**`enrich_city_names.py` pass 1 is untested, and no Python
      runs in CI**~~ -- closed: `check_pick()` added to
      `scripts/generators/test_enrich_city_names.py` covering the
      colloquial/historic exclusions, empty and whitespace names,
      the preferred-over-full-over-short ordering, the oldest-id
      stable tiebreak, and the JA romaji demotion (including that
      it outranks a preferred flag, and that ES keeps Latin-script
      names). CI gained a `generators` job running the file on the
      runner's system python3 (the checks are pure stdlib).
- [x] ~~**Shared dataset-assertion helper**~~ -- rejected in
      [PDR_ENERGY_CALCULATOR.md](./PDR_ENERGY_CALCULATOR.md)
      section 9: only food and transport are near-verbatim twins,
      energy's source rule is the inverse of theirs, and the
      abstraction degrades failure output.
- [x] ~~**Finish the RESEARCH/PDR split for transport.**~~ --
      closed: A.5 moved here as section 2.4 with a
      redirect stub left at its letter, and both
      `build_water_blocklist.py` pointers (the
      `BORDER_VERDICTS_VERIFIED` comment and the guard's abort
      message) updated to section 2.4. The open item counted a
      third pointer; the script's only other RESEARCH_TRANSPORT
      reference is the docstring's known-gaps note to section 9,
      which is evidence, not the watchlist, and stays.

---

## Appendix A: Review History

- **Rounds 1-3.** The per-round narrative, the severity counts
  and the historical measured baselines are in
  [PDR_TRANSPORT_ARCHIVE.md](./PDR_TRANSPORT_ARCHIVE.md).
- **Rounds 4-7: no per-round narrative exists.**
  Unlike rounds 1-3, these rounds were not written up: there is
  no findings register, severity table or kickoff prompt for
  them in this repo, and the archive does not hold one either.
  Their durable output is the rule set in
  RESEARCH_TRANSPORT.md section 9 and Appendix A, restated in
  section 2.1 above; the only identifiers that exist are the
  ones listed in the archived ledger. Do not reconstruct a
  round-by-round story from them.

  - Unused eco-fact: yacht eco-fact draft is written, translated and pre-audited however used as currently all 366 days have facts. Closure detail in [PDR_TRANSPORT_ARCHIVE.md](./PDR_TRANSPORT_ARCHIVE.md) section 9.

## Appendix B: Where the Detail Went

- **Rounds 1-3:**
  [PDR_TRANSPORT_ARCHIVE.md](./PDR_TRANSPORT_ARCHIVE.md) --
  registers with evidence columns, round decisions, executed
  backlogs 1-3, the completed fix ledger, the review history.
- **Rounds 4-7:**
  [RESEARCH_TRANSPORT.md](./RESEARCH_TRANSPORT.md) section 9 and
  Appendix A, plus the constant block in
  `scripts/generators/build_water_blocklist.py`; section 2.1
  mirrors them. No rounds 4-7 register exists in any file.
- The load-bearing survivors -- standing decisions, supersession
  warnings, the blocklist rules, and verification -- live in
  sections 2-4.
