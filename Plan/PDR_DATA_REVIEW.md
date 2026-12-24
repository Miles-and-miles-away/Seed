# PDR: Source review of the remaining app data

**Created:** 2026-12-10
**Status:** The quotes and notes of D2 and D4 are in the data. The
quote checker reads the three calculator files (D3). It does not read
the equivalencies. This document does not record the D1 decisions.
**Purpose:** Research brief (DOCUMENT_TYPES 4b). It scopes a
read-only review of the app data that has had no source review, and
it holds the method that each review follows. The owner decides
each major finding before any data changes.
**Not held here:** the bar that eco facts clear, which is
[AUDIT_FACT_DATA.md](./AUDIT_FACT_DATA.md); the bar that actions
clear, which is [AUDIT_ACTION_DATA.md](./AUDIT_ACTION_DATA.md); the
evidence for the calculator values, which is in
[RESEARCH_FOOD.md](./RESEARCH_FOOD.md),
[RESEARCH_TRANSPORT.md](./RESEARCH_TRANSPORT.md) and
[RESEARCH_ENERGY.md](./RESEARCH_ENERGY.md). This document states no
values and no findings. Each review writes its findings to its own
scratch report, which is never committed.

---

## 1. Scope

The eco facts and the action library had this review first. This
document scopes the other three areas.

| Id | Area | Files | State |
|---|---|---|---|
| R1 | Eco-Dex | `data/app/eco_dex_entries.json` | Each entry has a fact, a key figure and a clue in three languages, a `sourceUrl` and a `sourceQuote`. `scripts/check_fact_quotes.py` compares the quotes with the archived copies. |
| R2 | Calculators | `data/app/food_items.json`, `data/app/transport_modes.json`, `data/app/energy_behaviors.json` | Each cited value has sources with quotes. `scripts/check_fact_quotes.py --calc` compares the quotes with the archived copies. |
| R3 | Equivalencies | `data/app/impact_equivalencies.json` | Each value has a calculation note and sources with quotes. `scripts/check_fact_quotes.py --calc` compares the quotes with the archived copies. |

Out of scope: the SDG goal and target text (official UN text, a
translation risk only), `sdg_resources.json` (links only), and the
methodology text in the `.arb` files, except where a review finds
that it contradicts the data.

## 2. The reader and the test

The reader is a curious adult who is not an expert. The test for
every item is one question: **does the app state more than the
source supports?** A value or a text passes only when the quoted
or archived source states it, or when a shown calculation derives
it from sources and marked assumptions.

## 3. Fault types

The earlier reviews found the same faults many times. Look for each
of them on every item.

**F1. The claim is wider than the source.**
- A hedge is lost: "up to", "about", "can", "an estimated".
- A scope is lost: the place, the year, the population, the system
  boundary, the unit.
- One example reads as a general rule.
- The name of an item is wider than its value.

**F2. A clue and its key figure are one claim.** A reader sees the
clue and the figure without the fact. Together they must be true
and must identify one fact. A clue that needs the body text to be
true fails.

**F3. The quote relates to the claim but does not confirm it.** A
quote must state the figure and the claim. For a derived value the
quotes are only inputs, and the text must not say that they confirm
the value.

**F4. The calculation chain.**
- Every step must reproduce from the quoted inputs.
- Every input is a quote or a marked app assumption.
- An upper bound or a worst case is not shipped as the value.
- Sibling items use the same rule (the same statistic, the same
  source family, the same boundary). Where they differ, the note
  says why.
- The source does not forbid the use. Read the caveats of the
  source, not only the table.
- The boundaries match: fuel supply, manufacture, radiative
  forcing, cooking, packaging, land use change.
- The rounding follows the rule of the file.
- The confidence label is not higher than the weakest input.

**F5. Stale text.** A note, a metadata field, a copy in another
format or a methodology text contradicts the current data.

**F6. The three languages differ.** Japanese and Spanish must state
what the English states: the same hedge, scope and figure. Source
names stay untranslated. English is en-GB, Spanish is es-ES, and
`glossary_es.md` is the authority for Spanish terms.

**F7. The source itself.**
- The URL is a homepage, a landing page or a redirect.
- The source is old for a figure that changes. An old source is
  acceptable for a historical or stable fact. Report each one.
- The archived copy is a bot check or a stub, not the document.
- The source names a different publisher than the app does.

**F8. Second places.** A value often appears twice: in the points
formula, in the fact games, in `public/sources.html`, in a test, in
a description file. Find every consumer before you judge a change.

## 4. Method

Each review follows these steps in order.

1. **Read the bar.** Read this document, the two `AUDIT_` documents
   and the `RESEARCH_` document of the area.
2. **Make the inventory by script.** Count the items, the sources
   and the quotes. Find each consumer of the file in `lib/`,
   `scripts/` and `test/`.
3. **Run the mechanical checks.** Run the existing checkers and the
   targeted tests of the area. Compare each quote with its archived
   copy by script, with the same normalisation as
   `scripts/check_fact_quotes.py`. Write new scripts in the scratch
   folder only.
4. **Worker pass.** One worker reads every item against its
   archived source and gives each item a verdict row. No item is
   dropped because a tool has no answer.
5. **Reviewer pass.** One reviewer checks the same items
   independently. The reviewer receives the data and the sources,
   not the worker's conclusions.
6. **Manager check.** The manager compares each major finding with
   the data and the source itself. A finding that the manager did
   not check carries the words "reviewer's reading".
7. **Report.** Write the scratch report (section 6) and stop. The
   owner decides.

Rules for every step:

- The review is read-only for tracked files. It changes no data
  file, no script and no test.
- Never state a guess as a fact. Verify it, or write "not
  verified" and say why.
- Keep every hedge at the strength that the source gives it.
- Never copy a number from memory. Read it from the file or the
  source in the same step.

## 5. Sources and tools

- The source archive is `~/GitRepos/SeedResources/Sources`, outside
  this repository. `index.csv` lists each URL with its status, its
  local file and the data file that uses it.
- A status other than `ok` means that no usable copy exists. Report
  the item as "source not available". Never change a user agent and
  never pass a bot check, a cookie wall or a paywall.
- A public page may be fetched to read it. Send no project detail
  and no personal detail in a request.
- Use the Python of the `seed` conda environment.
- `python scripts/check_fact_quotes.py --grep DAY_OR_URL TERM`
  searches an archived copy. Read the script header for the rest.
- Run only the tests of the area, and read the last line of the
  output through `tr '\r' '\n'`.

Agents:

- The session is the manager. It uses at most one worker agent and
  one reviewer agent at a time, both on the Opus model.
- Give each agent the files, the fault types of section 3 and the
  output format. Do not give a reviewer the expected answer.
- A large file is split into batches. Each batch gets the same two
  passes.
- A report from an agent is evidence, not proof. If an agent
  reports that a permission was denied, do not do that action for
  it.

## 6. The report

Each review writes one scratch file in the repository root. It is
never committed and never referenced from a committed file. The
file name states the review area.

Sections, in this order:

1. **Method.** What ran, with the commands and their results.
2. **Verdict.** Three sentences.
3. **Confirmed.** What the review checked and found correct.
4. **Major findings.** A table: item id, finding, evidence (a short
   verbatim excerpt and its file), options. A finding is major when
   a shown value or statement is wrong, unsupported or forbidden by
   its source.
5. **Minor findings.** Wording, scope words, labels, language
   differences, stale notes.
6. **Findings outside the file.** Consumers, copies, tests and
   texts that a fix must also change.
7. **Not verified.** Each thing that the review did not check, and
   the reason.
8. **Item table.** One row per item with its verdict: `ok`,
   `minor`, `major` or `source not available`.

## 7. Owner decisions required

No code and no data change before these decisions.

- **D1.** For each major finding: which option applies.
- **D2.** R1: whether each Eco-Dex entry gets a `sourceQuote` field
  and a place on the sources page, as the eco facts have.
- **D3.** R2: whether the quote checker is extended to the three
  calculator files and runs in CI.
- **D4.** R3: whether each equivalency gets a quote and a
  calculation note.

## 8. After a decision

A fix follows the bar of the matching `AUDIT_` document. After a
data change: run the quote checker, rebuild `public/sources.html`
with `scripts/site/build_site.py`, run the tests of each
consumer, and compare the three languages again. When a review is
closed, its repeatable lessons move to the matching `AUDIT_`
document and this document keeps one line.
