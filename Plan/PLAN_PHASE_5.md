# Phase 5: Gamification & Daily Engagement

**Version:** 2.1
**Created:** February 2026
**Updated:** May 3, 2026
**Status:** In Progress (5.1-5.3 complete, 5.4 built, rules not deployed)

---

## Table of Contents

1. [Phase Overview](#phase-overview)
2. [Reward System Design](#reward-system-design)
3. [Implementation Order](#implementation-order)
4. [Daily Eco-Fact](#daily-eco-fact)
5. [Daily Challenges](#daily-challenges)
6. [Eco-Dex](#eco-dex)
7. [Growing Ecosystem (Garden)](#growing-ecosystem-garden)
8. [Art Asset Strategy](#art-asset-strategy)
9. [Testing Strategy](#testing-strategy)
10. [Acceptance Criteria](#acceptance-criteria)

---

## Phase Overview

Phase 5 adds four interlocking engagement systems that give users a
reason to open Seed every day. Each feature reinforces the others:
challenges motivate action, actions earn points for the garden shop and
unlock its seeds, actions also unlock Eco-Dex entries, and completing the
challenge reveals the daily eco-fact.

### Design Philosophy

| Lever | Feature | Effect |
|-------|---------|--------|
| Progress visualization | Growing Ecosystem | "I can see my impact" |
| Variable rewards | Daily Challenges | "What's today's mission?" |
| Completion drive | Eco-Dex | "I want to fill the album" |
| Curiosity / learning | Daily Eco-Fact | "What will I learn today?" |

### Key Objectives

- Add a personal garden that the mascot tends
- Add 1 daily challenge per user that unlocks the daily eco-fact
- Add a milestone-driven collection album (Eco-Dex, ~50 entries)
- Curate 365 sustainability facts, gated behind daily challenges

### Feature Summary

| Feature | Description | Priority | Complexity | Status |
|---------|-------------|----------|------------|--------|
| 5.1 Daily Eco-Fact | 365 facts, mail icon, gated behind challenge | P0 | Low | Done |
| 5.2 Daily Challenges | 1 pseudorandom daily mission per user | P0 | Medium | Done |
| 5.3 Eco-Dex | ~50 collectible entries, milestone/streak triggers | P0 | Medium | Done |
| 5.4 Growing Ecosystem | Garden that the mascot tends, 11 plants, 3 biomes and a shop | P0 | High | Done (rules not deployed) |

---

## Reward System Design

### Core Principle: No Fake Points

Points represent real CO2 savings. They cannot be inflated by
challenges, streaks, or any other engagement mechanic. Every point
earned corresponds to an actual eco-friendly action taken.

### How Everything Connects

```
CORE LOOP (real impact)
  Log action -> earn CO2-based points (real data)
  Points -> level -> mascot evolution
  Actions of the day -> butterflies in the garden
  Daily watering -> garden plants grow
  Points -> spendable balance -> seeds, rain and land in the garden shop
  10 actions in a category -> its seed is for sale in the shop
  Streak -> streak bonus multiplier on points (existing)

DAILY ENGAGEMENT (knowledge reward, not points)
  Complete daily challenge -> unlocks today's eco-fact
  Missed fact is gone forever (strict -- gaps in your calendar)
  Challenge streak tracked (consecutive days completing)

MULTI-DAY CHALLENGES (special achievements)
  User-initiated extended challenges (Veganuary, Recycling Week)
  Completion -> special Eco-Dex entries

META-COLLECTION (completionist hook)
  Eco-Dex entries unlock from ALL progress types:
    - Action milestones (total actions logged)
    - Streak milestones (consecutive days)
    - Level milestones (levels reached)
    - SDG breadth (unique SDGs supported)
    - Category mastery (actions per category)
    - Challenge streak milestones (consecutive challenges completed)
    - Multi-day challenge completion
    - Garden milestones (not built)
```

### The Daily Loop

```
Open app
  |
  v
See daily challenge on home screen
  |
  v
Log actions to complete it
  |                        |
  v                        v
Actions bring          Actions drive Eco-Dex discoveries
butterflies
  |
  v
Challenge complete -> mail icon unlocks -> read daily fact
  |
  v
Challenge streak grows -> more Eco-Dex entries
  |
  v
Come back tomorrow
```

### What Rewards What

| Action | Reward | Type |
|--------|--------|------|
| Log an action | CO2 points (real) | Currency |
| Accumulate points | Level up, mascot evolution | Progression |
| Log an action | A butterfly in the garden today | Visual |
| Water a plant | Garden plant grows | Visual |
| Log 10 actions in a category | Its seed is for sale in the garden shop | Unlock |
| Spend points | Seeds, rain, flowerbeds and biomes (the level stays) | Visual |
| A mascot has its birthday | A golden lavender seed | Gift |
| Hit milestones | Eco-Dex entries unlock | Collection |
| Complete daily challenge | Today's eco-fact revealed | Knowledge |
| Maintain challenge streak | Eco-Dex entries unlock | Collection |
| Complete multi-day challenge | Special Eco-Dex entries | Collection |

---

## Implementation Order

Build order is driven by code dependencies between features:

```
5.1  Daily Eco-Fact       (standalone, creates mail icon + fact system)
 |
5.2  Daily Challenges     (hooks into action logging, gates eco-fact)
 |
5.3  Eco-Dex              (triggered by actions, streaks, challenges)
 |
5.4  Growing Ecosystem    (visual capstone, needs art assets)
```

**Rationale:**

1. **Eco-Fact first** -- simplest feature. Establishes the mail icon
   and fact data infrastructure. No dependencies on other Phase 5
   features.
2. **Challenges second** -- hooks into action logging and gates the
   eco-fact. Once challenges work, the daily engagement loop is
   complete.
3. **Eco-Dex third** -- benefits from having both action logging and
   challenge completion as trigger sources for unlocking entries.
4. **Garden last** -- most complex. Visually ties everything together.

---

## Daily Eco-Fact

### 5.1 Daily Eco-Fact

**Priority:** P0 | **Complexity:** Low | **Status:** Done

365 curated sustainability facts, one per day. A mail icon in the
app bar shows a red notification dot when the daily fact is available.
Fact is locked behind daily challenge completion via
`isEcoFactLockedProvider`. The `isLocked` parameter on `EcoFactCard`
is driven by the challenge completion state. Viewed dates are tracked in `viewedFactDates` on the user doc.

#### Design

```
Home Screen app bar:
+----------------------------------------------+
|  Seed                              [mail]    |
+----------------------------------------------+
                                        ^
                                   red dot when
                                   fact available

Before challenge complete (tapping mail):
+----------------------------------------------+
|          Today's Eco-Fact                    |
|                                              |
|  +----------------------------------------+ |
|  |                                        | |
|  |  Complete today's challenge to         | |
|  |  unlock this fact!                     | |
|  |                                        | |
|  |  [padlock icon]                        | |
|  |                                        | |
|  +----------------------------------------+ |
|                                              |
|  -- Fact Calendar --                         |
|                                              |
|  Mar 2026                                    |
|  M  T  W  T  F  S  S                        |
|  .  .  .  .  .  .  1                        |
|  2  3  4  5  x  7  8     <- x = missed      |
|  9  10 11 12 13 [14]     <- today            |
|                                              |
+----------------------------------------------+

After challenge complete:
+----------------------------------------------+
|          Today's Eco-Fact                    |
|                                              |
|  +----------------------------------------+ |
|  |  "Did you know?"                       | |
|  |                                        | |
|  |  Skipping one beef meal saves ~3 kg    | |
|  |  of CO2 -- the same as not driving     | |
|  |  for 15 km.                            | |
|  |                                        | |
|  |  Source: Poore & Nemecek, Science 2018 | |
|  +----------------------------------------+ |
|                                              |
|  -- Fact Calendar --                         |
|  (tap past dates to re-read earned facts)    |
|  (missed dates show as gaps)                 |
|                                              |
+----------------------------------------------+
```

#### Data Model

Facts are baked into the app as a const list. Updated once a year.

```dart
class EcoFact {
  final int dayOfYear;        // 1-365
  final String category;      // mythBuster, comparison,
                              // positiveNews, individual,
                              // natureWonder
  final String factEn;
  final String factEs;
  final String factJa;
  final String sourceEn;
  final String? sourceUrl;
  final List<int> relatedSdgs;
}
```

#### Fact Categories

| Category | Count | Style |
|----------|-------|-------|
| Myth Busters | ~80 | "Actually, [common belief] is wrong because..." |
| Surprising Comparisons | ~80 | "Doing X saves the same CO2 as Y" |
| Positive News | ~80 | "Renewable energy now powers X% of..." |
| Individual Impact | ~60 | "If everyone did X, it would save..." |
| Nature Wonders | ~65 | "Did you know that [natural fact]..." |

#### Sample Facts

**Myth Busters:**
- "Rinsing recyclables is unnecessary. A quick scrape
  is enough -- recycling facilities wash everything.
  Save water, still recycle." (EPA)

**Surprising Comparisons:**
- "Skipping one beef meal saves ~3 kg of CO2 -- the
  same as not driving for 15 km." (Poore & Nemecek,
  Science 2018)

**Positive News:**
- "The ozone layer is on track for full recovery by
  2066, proving that global environmental action works."
  (UN Environment Programme)

**Individual Impact:**
- "If every household in the US replaced one beef meal
  per week with a plant-based alternative, it would
  save the equivalent CO2 of taking 7.6 million cars
  off the road." (WRI)

**Nature Wonders:**
- "A single mature tree can absorb 48 pounds of CO2 per
  year and release enough oxygen for two people." (USDA
  Forest Service)

#### Storage

- **Fact definitions:** JSON asset (`data/app/eco_facts.json`),
  loaded via `rootBundle.loadString()`, cached in FutureProvider
- **Fact selection:** `dayOfYear(DateTime.now())` determines fact.
  Same fact for all users on the same day. Leap-year day 366 wraps
  to day 1.
- **Viewed facts:** Firestore `users/{uid}` document
  - `viewedFactDates`: List<String> (date strings, e.g. "2026-03-14")
  - Written via `FieldValue.arrayUnion` on screen open
- **Mail icon state:** Derived from whether today's date is in
  `viewedFactDates` AND whether the daily challenge is complete
  (via `isEcoFactLockedProvider`)

All 365 facts are complete and audited.

#### Tasks

| Task | Description | Status |
|------|-------------|--------|
| Create EcoFact model | Plain immutable class with locale-aware getters | Done |
| Write 365 eco-facts | All 365 curated with sources, EN only (JA/ES deferred) | Done |
| Create eco_facts_data.dart | JSON asset loader + dayOfYear helper | Done |
| Create EcoFactScreen | Fact card + calendar, auto-marks viewed | Done |
| Create MailIconButton widget | Icon with Badge red dot | Done |
| Create EcoFactCard widget | Category chip, source, SDG icons, locked state | Done |
| Create FactCalendar widget | Month grid with viewed/today/future styling | Done |
| Create eco_fact_providers | 7 providers: facts, today, viewed, calendar, notifier | Done |
| Add viewedFactDates to AppUserModel | Freezed field + codegen | Done |
| Add mail icon to home screen app bar | Red dot when unread | Done |
| Add route | `/home/daily-fact` nested under home tab | Done |
| Localize strings | 11 keys in EN/JA/ES (5 categories + 6 UI) | Done |
| Write tests | 57 tests across 7 files, all passing | Done |

#### Files Created

```
lib/features/eco_fact/
+-- eco_fact.dart                        # Barrel file
+-- data/
|   +-- models/
|   |   +-- eco_fact_model.dart          # Plain immutable class
|   +-- eco_facts_data.dart              # JSON loader + helpers
+-- presentation/
    +-- providers/
    |   +-- eco_fact_providers.dart       # 7 providers + notifier
    |   +-- eco_fact_providers.g.dart     # Generated
    +-- screens/
    |   +-- eco_fact_screen.dart          # Main screen
    +-- widgets/
        +-- eco_fact_card.dart            # Fact display + locked state
        +-- fact_calendar.dart            # Month grid
        +-- mail_icon_button.dart         # Badge icon button
```

#### Files Modified

- `lib/features/auth/data/models/app_user_model.dart` -- added
  `viewedFactDates` field
- `lib/features/sdg/presentation/screens/home_screen.dart` -- added
  `MailIconButton` to app bar actions
- `lib/app/router.dart` -- added `dailyFact` route under home tab
- `lib/core/l10n/app_en.arb` -- 11 new localization keys
- `lib/core/l10n/app_ja.arb` -- 11 new localization keys
- `lib/core/l10n/app_es.arb` -- 11 new localization keys

#### Test Files

```
test/features/eco_fact/
+-- data/
|   +-- models/eco_fact_model_test.dart       # 11 tests
|   +-- eco_facts_data_test.dart              # 15 tests
+-- presentation/
    +-- providers/eco_fact_providers_test.dart # 11 tests
    +-- screens/eco_fact_screen_test.dart      # 4 tests
    +-- widgets/
        +-- eco_fact_card_test.dart            # 8 tests
        +-- fact_calendar_test.dart            # 4 tests
        +-- mail_icon_button_test.dart         # 4 tests
```

---

## Daily Challenges

### 5.2 Daily Challenges

**Priority:** P0 | **Complexity:** Medium | **Status:** Done

One daily challenge per user. Pseudorandom, different per user,
avoids recent repeats. Completing the challenge unlocks the daily
eco-fact. No bonus points awarded -- the reward is knowledge, not
currency inflation.

Includes a multi-day challenge framework for extended challenges
like Veganuary or Recycling Week.

#### Design

```
Home Screen:
+----------------------------------------------+
|                                              |
|  +----------------------------------------+ |
|  |  Today's Challenge                     | |
|  |                                        | |
|  |  "Log a Food action today"            | |
|  |                                        | |
|  |  [ ] Not yet completed                | |
|  |  -- or --                             | |
|  |  [x] Complete! Eco-fact unlocked      | |
|  +----------------------------------------+ |
|                                              |
|  +----------------------------------------+ |
|  |  Active: Veganuary (Day 12/30)        | |
|  |  =================>........  12/30    | |
|  +----------------------------------------+ |
|                                              |
+----------------------------------------------+
```

#### Daily Challenge Templates

~30 templates covering different action categories and engagement
patterns. No difficulty tiers -- each challenge is roughly equal
effort (log 1-2 actions of a specific type).

| Type | Example | Condition |
|------|---------|-----------|
| Category | "Log a Food action" | Log any action in category X |
| SDG | "Log an action for SDG 13 (Climate)" | Log action with SDG X |
| Any action | "Log any action today" | Log 1 action |
| Multiple | "Log 2 actions today" | Log N actions |
| New action | "Try an action you haven't logged before" | Log new action |
| Streak | "Keep your streak alive!" | Log at least 1 action |
| High impact | "Log an action worth 20+ points" | Log high-CO2 action |
| Multi-category | "Log in 2 different categories" | Category breadth |

```dart
class ChallengeTemplate {
  final String id;
  final ChallengeType type;
  final String titleEn;
  final String titleEs;
  final String titleJa;
  final Map<String, dynamic> params; // category, sdgNumber, count
}
```

#### Selection Algorithm

Pseudorandom, deterministic per user per day, avoids recent repeats:

```dart
int _dailySeed(String userId, DateTime date) {
  final dateKey = '${date.year}-${date.month}-${date.day}';
  return '$userId:$dateKey'.hashCode;
}

ChallengeTemplate selectDailyChallenge(
  String userId,
  DateTime date,
  List<String> recentIds,
) {
  final rng = Random(_dailySeed(userId, date));
  final available = TEMPLATES.where(
    (t) => !recentIds.contains(t.id),
  ).toList();
  return available[rng.nextInt(available.length)];
}
```

- Different users get different challenges on the same day
- Exclude last 7 completed challenge template IDs
- Store recent IDs on the Firestore user doc (`recentChallengeIds`)

#### Multi-Day Challenge Framework

Extended challenges that span multiple days. User-initiated from
a challenges detail screen.

| ID | Template | Duration | Eco-Dex Reward |
|----|----------|----------|----------------|
| `md_vegan_week` | Log one of 5 meat-free, fish-free or plant-milk actions each day for 7 days | 7 days | "Plant Pioneer" entry |
| `md_veganuary` | Log one of 5 meat-free, fish-free or plant-milk actions each day for 30 days | 30 days | "Veganuary Champion" entry |
| `md_zero_waste_week` | Log refuse_disposables + reusable actions daily | 7 days | "Zero Waste Warrior" entry |
| `md_transport_week` | Log only non-car transport for 7 days | 7 days | "Green Commuter" entry |
| `md_streak_14` | Log any action for 14 consecutive days | 14 days | "Fortnight Force" entry |
| `md_streak_30` | Log any action for 30 consecutive days | 30 days | "Monthly Momentum" entry |

Multi-day challenges require a streak counter that persists across
days and resets on a missed day. Stored in Firestore user doc.

```dart
class MultiDayChallenge {
  final String templateId;
  final DateTime startDate;
  final int currentDay;       // consecutive days completed
  final int targetDays;
  final bool completed;
}
```

#### Data Storage

- **Challenge templates:** Const list in app code
- **Recent daily challenge IDs:** Firestore `users/{uid}` doc (`recentChallengeIds`, last 7)
- **Daily completion state:** Firestore `users/{uid}` document
  - `challengeCompletedDate`: Timestamp (last completion date)
  - `challengeStreak`: int (consecutive days completing challenges)
  - `challengesCompleted`: int (lifetime count, for Eco-Dex)
- **Active multi-day challenge:** Firestore `users/{uid}` document
  - `activeMultiDayChallenge`: Map (templateId, startDate,
    currentDay, targetDays)
  - `completedMultiDayChallenges`: List<String> (template IDs)

#### Completion Detection

Evaluated reactively via Riverpod providers that watch the user's
action log stream. When a newly logged action satisfies the
challenge condition, the challenge is marked complete and the
daily eco-fact is unlocked.

#### Tasks

| Task | Description | Status |
|------|-------------|--------|
| Create ChallengeTemplate model | DailyChallengeTemplate + MultiDayChallengeTemplate classes | Done |
| Create DailyChallenge model | Today's resolved challenge with state (via providers) | Done |
| Create MultiDayChallenge model | Extended challenge state (Map on user doc) | Done |
| Write ~30 daily challenge templates | 27 daily templates (3 per category), localized EN/ES/JA | Done |
| Define ~6 multi-day challenge templates | 6 templates with category + duration | Done |
| Create challenge_templates_data.dart | Const list in challenge_templates.dart | Done |
| Create challenge_selection_service.dart | Deterministic selection with recent-ID exclusion | Done |
| Create challenge_providers | 6 providers: today, completion, streak, multi-day, dialog, notifier | Done |
| Add challenge fields to AppUserModel | challengeCompletedDate, streak, recentIds, activeMultiDayChallenge | Done |
| Integrate with action logging | Category match detection + streak update in action_log_repository | Done |
| Challenge completion snackbar | Shown in handle_action_tap after logging | Done |
| Store challenge streak in Firestore | Consecutive completions tracked | Done |
| Store recent challenge IDs | Firestore recentChallengeIds (last 7) | Done |
| Create DailyChallengeCard widget | Home screen card with status | Done |
| Create MultiDayChallengeCard widget | Progress bar for active | Done |
| Create ChallengesScreen | Start/view multi-day challenges | Done |
| Gate eco-fact unlock on completion | isEcoFactLocked provider watches challenge state | Done |
| Add challenge card to home screen | Daily challenge + multi-day progress | Done |
| Add route for challenges screen | go_router route under home tab | Done |
| Localize strings | Challenge UI text (card, screen, dialog) | Done |
| Write tests | Widget tests for cards + screen, eco-fact gating, day change | Done |
| Add day change provider | Detects midnight rollover for reactive updates | Done |

#### Files Created

```
lib/features/challenge/
+-- challenge.dart                         # Barrel file (exports all)
+-- data/
|   +-- challenge_templates_data.dart      # Template data loader
+-- domain/
|   +-- models/
|   |   +-- challenge_templates.dart       # 27 daily + 6 multi-day templates
|   |   +-- active_multi_day_challenge.dart # Multi-day state model
|   +-- services/
|       +-- challenge_selection_service.dart # Deterministic selection algorithm
+-- presentation/
    +-- providers/
    |   +-- challenge_providers.dart        # 6 providers + notifier
    |   +-- challenge_providers.g.dart      # Generated
    +-- screens/
    |   +-- challenges_screen.dart          # Multi-day start/view
    +-- widgets/
        +-- daily_challenge_card.dart       # Home screen card
        +-- multi_day_challenge_card.dart   # Progress bar card

lib/shared/providers/
+-- day_change_provider.dart               # Midnight rollover detection
```

#### Files Modified

- `lib/features/auth/data/models/app_user_model.dart` -- added
  challengeCompletedDate, challengeStreak, challengesCompleted,
  recentChallengeIds, activeMultiDayChallenge fields
- `lib/features/actions/data/repositories/action_log_repository.dart`
  -- challenge completion detection + streak tracking in logAction
- `lib/features/actions/presentation/utils/handle_action_tap.dart`
  -- challenge completion snackbar
- `lib/core/constants/app_constants.dart` -- recentChallengeIdsLimit
- `lib/features/sdg/presentation/screens/home_screen.dart` -- added
  DailyChallengeCard and MultiDayChallengeCard to home screen
- `lib/features/eco_fact/presentation/providers/eco_fact_providers.dart`
  -- added isEcoFactLocked provider gating fact on challenge completion,
  updated hasUnreadFact to respect lock state
- `lib/app/router.dart` -- added challenges route under home tab
- `lib/app/main_shell.dart` -- updated for challenge navigation
- `lib/shared/providers/providers.dart` -- exports day_change_provider
- `lib/core/l10n/app_en.arb` -- challengeLocked key
- `lib/core/l10n/app_ja.arb` -- challengeLocked key
- `lib/core/l10n/app_es.arb` -- challengeLocked key

#### Test Files

```
test/features/challenge/
+-- presentation/
    +-- screens/challenges_screen_test.dart
    +-- widgets/
        +-- daily_challenge_card_test.dart
        +-- multi_day_challenge_card_test.dart

test/features/eco_fact/
+-- presentation/
    +-- providers/eco_fact_gating_test.dart

test/shared/providers/
+-- day_change_provider_test.dart
```

---

## Eco-Dex

### 5.3 Eco-Dex

**Priority:** P0 | **Complexity:** Medium | **Status:** Done

A collection album of ~50 discoverable entries unlocked by reaching
milestones, maintaining streaks, and completing challenges. Framed
as "discovery" rather than "achievement" -- users are explorers
uncovering knowledge about the natural world.

Lives under the **Progress tab** alongside the calendar. Later
phases add Achievements (Phase 6) and CO2 Dashboard (Phase 6) to
make Progress a comprehensive "My Progress" hub.

#### Difference from Achievements (Phase 6)

> **Update (June 2026):** this distinction did not survive contact
> with reality -- the Phase 6 Achievement system was built, found to
> near-duplicate the Eco-Dex (overlapping unlock conditions, colliding
> thresholds, and bonus points that violated No Fake Points), and was
> merged into the Eco-Dex. The Eco-Dex is now the app's single
> milestone/collection system (108 entries); discoveries reward
> knowledge, never points. The table below is the original rationale,
> kept for the record.

| Aspect | Eco-Dex | Achievements |
|--------|---------|-------------|
| Frame | Discovery / exploration | Accomplishment / badge |
| Content | Real-world knowledge | Congratulatory |
| Visual | Cards with facts | Badge icons |
| Feel | "I learned something" | "I did something" |
| Count | ~50 entries | ~19 badges |

#### Design

```
Progress tab (segmented control at top):

  [Calendar]  [Eco-Dex]

Eco-Dex view:
+----------------------------------------------+
|                                              |
|  23 of 50 discovered                         |
|  ==================>..........  46%          |
|                                              |
|  -- Flora (6/10) --                          |
|  [Oak] [Bamboo] [Mangrove] [???]             |
|  [???] [???]    [Fern]     [???]             |
|  [???] [???]                                 |
|                                              |
|  -- Fauna (4/10) --                          |
|  [Bee] [Otter] [???] [Whale]                 |
|  [???] [???]   [???] [???]                   |
|  [???] [???]                                 |
|                                              |
|  -- Milestones (3/8) --                      |
|  [1kg] [10acts] [???] [???]                  |
|  [???] [???]    [???] [???]                  |
|                                              |
|  (more categories below...)                  |
+----------------------------------------------+

Tapping a discovered entry (bottom sheet):
+----------------------------------------------+
|                                              |
|         [Tree icon]                          |
|                                              |
|            Mighty Oak                        |
|            Flora                             |
|                                              |
|  ------------------------------------------ |
|                                              |
|  A single oak tree absorbs ~22 kg of CO2     |
|  per year and can live for 500+ years.       |
|  Ancient oak forests are among the most      |
|  biodiverse habitats in temperate regions.   |
|                                              |
|  Source: UK Forestry Commission              |
|                                              |
|  ------------------------------------------ |
|                                              |
|  Discovered: March 14, 2026                 |
|  Unlocked by: 5 recycling actions           |
|                                              |
+----------------------------------------------+

Tapping a locked entry (bottom sheet):
+----------------------------------------------+
|                                              |
|         [??? silhouette]                     |
|                                              |
|            ???                               |
|            Flora                             |
|                                              |
|  ------------------------------------------ |
|                                              |
|  Log 5 more recycling actions to discover    |
|  this entry.                                 |
|                                              |
+----------------------------------------------+
```

#### Entry Categories (~50 entries)

| Category | Count | Trigger Types |
|----------|-------|---------------|
| Flora | 10 | Category actions (food, recycling) |
| Fauna | 10 | Category actions (water, consumption) |
| Elements | 8 | Category actions (energy, transport) |
| SDG World | 8 | SDG breadth (support N different SDGs) |
| Eco-Pioneers | 7 | Level milestones |
| Milestones | 7 | Total actions, CO2 saved, streaks |
| Challenge | ~6 | Challenge streak, multi-day completion |
| Garden | ~4 | Garden plant milestones |

#### Sample Entries

**Flora (unlocked by Food/Recycling actions):**

| ID | Name | Unlock Criteria | Fact |
|----|------|----------------|------|
| `flora_01` | Mighty Oak | 5 recycling actions | A single oak tree absorbs ~22 kg of CO2 per year and can live for 500+ years. |
| `flora_02` | Bamboo Sprint | 10 food actions | Bamboo can grow up to 91 cm in a single day, making it the fastest-growing plant on Earth. |
| `flora_03` | Mangrove Shield | Save 5 kg CO2 | Mangrove forests store up to 4x more carbon per hectare than rainforests. |

**Fauna (unlocked by Water/Consumption actions):**

| ID | Name | Unlock Criteria | Fact |
|----|------|----------------|------|
| `fauna_01` | Honeybee | 5 consumption actions | Bees pollinate ~75% of the world's flowering plants and 35% of food crops. |
| `fauna_02` | Sea Otter | 10 water actions | Sea otters maintain kelp forests that absorb 12x more CO2 than open ocean. |

**Challenge (unlocked by challenge engagement):**

| ID | Name | Unlock Criteria | Fact |
|----|------|----------------|------|
| `chal_01` | Steady Hand | 7-day challenge streak | Consistency beats intensity: small daily actions compound to massive impact over time. |
| `chal_02` | Plant Pioneer | Complete Vegan Week | A plant-based diet reduces food-related emissions by up to 73%. (Poore & Nemecek, 2018) |
| `chal_03` | Veganuary Champion | Complete Veganuary (30 days) | If everyone went plant-based, global farmland use would drop 75%. |

**Garden (unlocked by garden growth):**

| ID | Name | Unlock Criteria | Fact |
|----|------|----------------|------|
| `garden_01` | First Bloom | 3 garden plants unlocked | Even small green spaces in cities reduce local temperatures by up to 5C. |
| `garden_02` | Thriving | 10 garden plants unlocked | Urban gardens support up to 35% of local pollinator populations. |

#### Data Models

Entry definitions are stored in `data/app/eco_dex_entries.json` and
loaded at runtime. Categories are defined in a separate section of
the same JSON. The `EcoDexEntry` is a plain immutable class (not
Freezed) with locale-aware getters. Conditions use Freezed for
JSON union deserialization.

```dart
class EcoDexEntry {
  final String id;
  final String categoryId;
  final String nameEn;
  final String nameJa;
  final String nameEs;
  final String factEn;
  final String factJa;
  final String factEs;
  final String? sourceUrl;
  final String iconName;
  final EcoDexCondition condition;
}

@Freezed(unionKey: 'type')
sealed class EcoDexCondition with _$EcoDexCondition {
  const factory EcoDexCondition.totalActions({required int count}) = TotalActionsCondition;
  const factory EcoDexCondition.categoryActions({required String category, required int count}) = CategoryActionsCondition;
  const factory EcoDexCondition.co2Saved({required int grams}) = Co2SavedCondition;
  const factory EcoDexCondition.streakDays({required int days}) = StreakDaysCondition;
  const factory EcoDexCondition.levelReached({required int level}) = LevelReachedCondition;
  const factory EcoDexCondition.sdgBreadth({required int count}) = SdgBreadthCondition;
  const factory EcoDexCondition.challengeStreak({required int days}) = ChallengeStreakCondition;
  const factory EcoDexCondition.multiDayChallenge({required String templateId}) = MultiDayChallengeCondition;
  const factory EcoDexCondition.ecoFactsViewed({required int count}) = EcoFactsViewedCondition;

  // A gardenPlants condition is not built
}
```

#### Discovery Detection

Evaluated reactively after each action log. The provider compares
user stats (from Firestore user doc) against entry conditions:

- `totalActions >= threshold`
- `categoryCount[X] >= threshold`
- `totalCo2Grams >= threshold`
- `currentStreak >= threshold`
- `level >= threshold`
- `uniqueSdgsLogged >= threshold`
- `challengeStreak >= threshold`
- `completedMultiDayChallenges.contains(templateId)`
- `viewedFactDates.length >= threshold` (eco-facts viewed)
- `gardenPlantsUnlocked >= threshold` (not built)

Most stats already exist in the user document from Phases 1-4.
The `ConditionEvaluator` service evaluates each condition against
user stats. The `EcoDexDiscoveryNotifier` diffs current discoveries
against the stored `ecodexDiscovered` list and surfaces newly
unlocked entries.

#### Data Storage

- **Entry definitions:** JSON asset (`data/app/eco_dex_entries.json`),
  loaded via `rootBundle.loadString()`, cached in FutureProvider
- **Discovered entries:** Firestore `users/{uid}` document
  - `ecodexDiscovered`: List<String> (entry IDs)

#### Tasks

| Task | Description | Status |
|------|-------------|--------|
| Create EcoDexEntry model | Plain immutable class with locale-aware getters | Done |
| Create EcoDexCondition model | Freezed union type with JSON serialization | Done |
| Create EcoDexCategory model | Category grouping with locale-aware names | Done |
| Define ~50 entries | Categorized, localized EN/ES/JA in JSON asset | Done |
| Create eco_dex_entries_data.dart | JSON asset loader for entries + categories | Done |
| Create condition_evaluator.dart | Evaluates all condition types against user stats | Done |
| Create EcoDexEntryState model | Combined entry + discovery status | Done |
| Create eco_dex_providers | Discovery evaluation, unlocked list, notifier | Done |
| Create EcoDexScreen | Grid with categories, progress header | Done |
| Create EcoDexEntryCard | Grid card for discovered/locked entries | Done |
| Create EcoDexEntrySheet | Detail bottom sheet for discovered entry | Done |
| Create EcoDexLockedSheet | Hint for undiscovered entry | Done |
| Create EcoDexProgressHeader | Discovery count and progress bar | Done |
| Create EcoDexCategorySection | Category header with entry grid | Done |
| Discovery notification | Snackbar when new entry found | Done |
| Add ecodexDiscovered to user doc | Firestore field on AppUserModel | Done |
| Update Progress screen | SegmentedButton for Calendar / Eco-Dex | Done |
| Localize strings | 8 keys in EN/JA/ES (tab, title, progress, locked, etc.) | Done |
| Write tests | Condition evaluation, discovery logic | Done |

#### Files Created

```
lib/features/eco_dex/
+-- eco_dex.dart                          # Barrel file
+-- data/
|   +-- models/
|   |   +-- eco_dex_entry_model.dart      # Plain immutable class
|   |   +-- eco_dex_category_model.dart   # Category with locale names
|   |   +-- eco_dex_condition_model.dart  # Freezed union type
|   +-- eco_dex_entries_data.dart          # JSON asset loader
+-- domain/
|   +-- models/
|   |   +-- eco_dex_entry_state.dart      # Entry + discovery status
|   +-- services/
|       +-- condition_evaluator.dart       # Evaluates conditions vs user
+-- presentation/
    +-- providers/
    |   +-- eco_dex_providers.dart         # Providers + discovery notifier
    |   +-- eco_dex_providers.g.dart       # Generated
    +-- screens/
    |   +-- eco_dex_screen.dart            # Main screen with categories
    +-- widgets/
        +-- eco_dex_entry_card.dart        # Grid card (discovered/locked)
        +-- eco_dex_entry_sheet.dart       # Detail bottom sheet
        +-- eco_dex_locked_sheet.dart      # Hint for locked entry
        +-- eco_dex_progress_header.dart   # Count + progress bar
        +-- eco_dex_category_section.dart  # Category header + grid
```

#### Files Modified

- `lib/features/progress/presentation/screens/progress_screen.dart`
  -- added SegmentedButton for Calendar / Eco-Dex
- `lib/features/auth/data/models/app_user_model.dart` -- added
  `ecodexDiscovered` field
- `lib/core/l10n/app_en.arb` -- 8 new localization keys
- `lib/core/l10n/app_ja.arb` -- 8 new localization keys
- `lib/core/l10n/app_es.arb` -- 8 new localization keys

#### Test Files

```
test/features/eco_dex/
+-- data/
|   +-- eco_dex_entries_data_test.dart        # JSON asset integrity (100 entries, 9 categories)
|   +-- models/
|       +-- eco_dex_category_model_test.dart   # fromJson + locale getters
|       +-- eco_dex_condition_model_test.dart   # fromJson/toJson for all 14 condition types
|       +-- eco_dex_entry_model_test.dart       # fromJson + locale-aware name/fact/hint
+-- domain/
    +-- services/
        +-- condition_evaluator_test.dart       # All condition types + helper functions
```

---

## Growing Ecosystem (Garden)

### 5.4 Growing Ecosystem

**Priority:** P0 | **Complexity:** High | **Status:** Done (rules not deployed)

A personal garden where the user's mascot lives. The user chooses what
grows in each flowerbed. The mascot walks there and does the work.

Screens: `/explore/garden`, from the Garden card at the top of Explore,
`/explore/garden/shop`, and `/explore/garden/shop/seed/{kind}` for each
seed. The bottom nav stays at five tabs. `APP_PAGES.md` describes the
three screens.

#### Design

- **Grid.** Isometric tiles. Flowerbeds stand between alternating rows
  and columns of paths. The mascot walks on paths only. The garden
  starts with nine beds in the home biome and grows by biomes (see
  "Biomes and expansion").
- **The mascot is not controlled.** It strolls, rests and looks at
  plants. A request goes in its task queue. It walks to a work spot
  beside the bed and does the work. A long queue makes it work faster.
- **Facing.** Each bed has two fixed work spots, on the crossings beside
  its left and right corners. There, the plant that it tends does not
  cover the mascot. The mascot goes to the nearer spot. It shows its back
  while it walks up the screen. It faces the user at every stop, for
  every task and to answer a tap. A plant in front of the mascot
  covers it and stays solid.
- **Gestures.** At some stops the mascot looks round, hums, yawns, giggles
  or makes the gesture of its species. A full-grown plant can make it
  proud or star-struck. It can also hum while it walks. The same gesture
  never comes twice in a row. A rest lasts as long as its gesture, and a
  task ends a gesture at once. After a break of 3 or more days, the
  mascot greets the user once per visit, at its first stop: a bird lands
  on the seed mascot, a fish kisses the coral and the fungi tips its cap.
  A mascot that is too young for its greeting waves. A mascot that
  sleeps or has a task gives no greeting. From stage 3, a mascot can also
  point at the user and wink. It does this on Home and after a log, not
  in the garden.
- **Bed time.** From 22:00 to 07:00 on the clock of the device, the mascot
  sleeps in a hammock beside the shop hut (`sleepSpotOf`). The user can
  change both times in Settings. The dark theme has no effect on this.
  Home and the garden read one state (`mascotAsleepProvider`): an awake
  mascot is with the user, and a sign on Home says when it is asleep. A
  tap on the mascot or a logged action wakes it. It goes back to bed
  after 2 minutes with no touch. A task gets it up only for the task. The
  welcome tour and a birthday gift keep it awake. The garden card in
  Explore also shows it asleep.
- **Growth.** A planted seed stays a seed in the soil until its first
  watering. The four plant stages start at 1, 2, 4 and 6 waterings
  (`plantStageWaterings`). Planting does not count as a watering. One
  watering counts per plant per calendar day, and the first can be on
  the day of planting. A magic drop adds one more step (see "Eco
  actions and the garden").
- **Little guilt.** A plant without water withers, but it never dies.
  Only water stops the withering, and a stage lost to dryness is lost.
  One watering makes the plant fresh at the stage it shows. The mascot
  is never sad.
- **Butterflies.** One visits for each action logged today, up to
  five. This only reads today's log. It changes no growth.
- **Art.** Code-drawn, like the mascots. The walk, sow and pour
  gestures are pure functions on `MascotPose`, so they work for every
  species and stage. Stage 1 mascots have no arms, so their tools
  float beside them.
- **Seeds.** Each of the eleven kinds has its own drawn seed. In the
  shop, on the seed page, in the bag and in the celebrations, the seed
  carries the symbol of its action category. The sunflower carries a sun
  and the golden lavender a present. In the shop the seed has no soil
  under it. In the garden soil and in the "Seed" step of the growth
  strip, the same seed has no symbol. That step shows no soil.
- **Reduced motion.** The mascot stands still and tasks finish at once.
  It makes no gestures. At bed time it is asleep in a still hammock.
  The camera jumps and does not glide.

#### Garden state

One document per user, `users/{uid}/garden/state` (`GardenAccount`):

| Field | Content |
|-------|---------|
| `beds` | Bed id -> `kind`, `waterings`, `lastWatered` (yyyy-MM-dd, empty until the first watering) |
| `seeds` | Plant kind -> count in the seed bag |
| `biomes` | Biome -> `cols` and `rows` |
| `birthdaySeeds` | Number of birthday seeds that the user took |
| `welcomed` | The user has the walkthrough's sunflower seed |
| `wateredOn` | Latest day with a watering (yyyy-MM-dd) |
| `magicDrop` | `day`, `bed` and `kind` of the last magic drop. `bed` is empty after its use |
| `planted` | Id of the bed that the last planting filled. The rules check this bed |
| `moved` | `from` and `to`, the bed ids of the last move. The rules check both |

The user document has one more field, `pointsSpent`. The app derives the
stage, the withering and the balance.

- **Planting and moving.** `GardenRepository` plants in one write: the
  seed leaves the bag and the bed gets its plant. A move is also one
  write.
- **Watering.** `Waterings` collects the taps. It saves them together 3
  seconds after the last tap, when the app goes out of view, when the
  garden screen closes, and before a move. The app shows each watering
  at once.
- **Purchase.** `GardenPurchase` writes the garden document and
  `pointsSpent` in one batch. One purchase runs at a time. The app
  refuses a purchase while it is offline.
- **Indexes.** `firestore.indexes.json` exempts `garden.beds` and
  `garden.seeds` from indexing.

`firestore.rules` hold:

- Only the verified owner writes, and only the document `state` with the
  known fields.
- Beds stay inside the land that the user has. `wateredOn` never goes
  back.
- A write that adds bought seeds, beds or a biome raises `pointsSpent`
  by the full price.
- `pointsSpent` only rises, and never above `points`.
- A new magic drop needs a new day. On the same day, the only change
  allowed is to clear its bed.
- The welcome seed comes once. A golden lavender seed raises
  `birthdaySeeds`.

The rules do not hold the price of rain, the growth of a plant, the
unlock at 10 actions, the true number of birthdays or the use of a seed
for each new plant. Each of these changes only the user's own garden.

Two devices of one user can plant in the same empty bed. The rules refuse
the second planting, because `planted` names a filled bed. The app then
reads the bed again, plants the later seed and puts the earlier seed back
in the bag. "Later" is the order in which the writes reach the server. If
the app closed before the refusal, the earlier plant stays and the later
seed is back in the bag. In both cases the number of seeds is right.

The rules also refuse a late move. The bed `moved.to` must be free, and
the plant of that kind must still be in `moved.from`. The app then tells
the user that the change failed, and the plants stay where they are. No
other write can empty a bed.

Two devices can still lose a little, because the last write wins:

- One device saves a watering or a magic drop late on the same day: a
  newer growth step can be lost.
- A device that stays offline, or that still has old data, can store an
  old, smaller number of waterings. A magic drop, rain or a late save can
  do this. A tap on a plant is safe when the newer data arrives before
  its save.

The deploy of the rules and of the index exemption is manual. The rules
deploy comes first, and the release of the app with the garden comes after
it.

#### Tasks

| Task | Status |
|------|--------|
| Grid, paths and the mascot's free movement | Done |
| Growth, persistence and security rules | Done |
| Walk, sow and pour for every species and stage | Done |
| Garden screen: plant, water, move | Done |
| Garden card at the top of Explore | Done |
| Butterflies for today's eco actions | Done |
| Spendable balance and shop: seeds, rain, beds, biomes | Done |
| Seed bag with a count per kind | Done |
| Ten plants and the golden lavender | Done |
| Seed unlock at 10 actions in a category | Done |
| Withering and the dormant state | Done |
| Seed stage before the first watering | Done |
| Magic drop for the first action of a day | Done |
| Lucky rain from a magic drop | Done |
| Mascot gestures and the sleep in the hammock at bed time | Done |
| Eleven drawn seeds, seed tiles and the seed page | Done |
| Biomes and garden expansion | Done |
| Camera that follows the mascot, pan and the garden map | Done |
| Walk speed by mascot stage and distance | Done |
| Garden walkthrough, also for existing users | Done |
| Deploy the security rules and the index exemption | Planned |

#### Eco actions and the garden

The garden grows from the daily watering. The first logged action of a day
can add one more step. Actions do five things for the garden:

- They earn points, and the user spends points in the shop.
- 10 actions in a category put its seed in the shop.
- Each action of today brings a butterfly, up to five.
- An action does not water a plant or keep it fresh (see "Watering and
  withering").
- The first action of a day brings a magic drop to one growing plant of
  its category.

The magic drop:

- A later action of the day brings no drop, also when it matches a plant.
  This is intended, and the app shows no message.
- `bedHelpedBy` chooses the plant. With no growing plant of the category,
  no drop comes. The sunflower and the golden lavender have no category,
  so they never get one.
- It waits until the user taps it, also on later days. One drop waits at
  a time, and a later action does not move it.
- A tap starts the usual walk and pour. On a plant that had its water
  that day, it adds one growth step. On a thirsty plant, it is also the
  water of the day: the plant gets its water and then the extra step.
- On a plant that lost growth, the water makes the lost stage real first.
  The extra step then counts from the stage that the plant shows.
- Rain does not use it. When its plant moves or is replaced, the app
  clears the drop.
- It is the blue water drop with a gold rim and two sparkles. The shimmer
  sweep of the walkthrough crosses it in rainbow colours. The body and
  the poured water stay blue.
- Each magic drop that the user takes has a 10% chance of a lucky rain
  (`luckyRainChance`). The rain waters every other thirsty plant for free,
  and a message says so. With no other thirsty plant, no rain comes.
- Water or rain that makes its plant full grown also ends the drop.
- The claim sends the day of the drop and the latest day with a watering.
  So the rules refuse a claim for an older drop, or one sent after a
  watering on a later day. They accept a late claim on the same day.
- `ActionLogNotifier` offers the drop after the log succeeds. The write is
  separate from the log, so a retry of the outbox cannot add a second one.

When nothing is thirsty and no seed is left, the garden panel gives
information only and has no buttons. It invites the user to log an action,
or thanks the user for the actions of today. It also names the locked seed
that needs the fewest actions. When the user has no seed, an empty
garden or an empty bed shows a button to the shop, or a Log Action button
if the points are too few for a seed.

#### Story and flow

The story: eco actions earn points and unlock seeds. The user buys
seeds, and the user and the mascot raise them together. The garden
becomes a picture of the user's habits.

##### Points and the shop

- `points` stays the lifetime total that sets the level. A second field,
  `pointsSpent`, only rises. The spendable balance is
  `points - pointsSpent`, so a purchase never lowers the level.
- Points that a user has at release are spendable from the first day.
- The balance counts only points that the server has.
- The shop sells seeds, rain, new rows and columns of beds, and biomes.
- The seed bag has no limit in the app. It stores a count per plant
  kind.
- The shop shows the seeds as tiles with the drawn seed and the price
  only. The state and every growth stage are on the seed page.
- A biome that the balance does not cover shows a progress bar toward
  its price.

| Item | Price in points | Constant |
|------|-----------------|----------|
| Seed | 75 | `seedPrice` |
| Rain | 15 | `rainPrice` |
| New bed, sold by the row or column | 40 | `bedPrice` |
| Biome | 600 | `biomePrice` |

The rules repeat the prices of seeds, beds and biomes. A unit test
compares them with the constants. Change both together.

##### Plants

Each action category has one plant. A seed is in the shop after 10
logged actions in its category. Actions from before the release count.
An uneven garden is intended. Any plant can grow in any biome.

| Category | Plant | The link | When full grown |
|----------|-------|----------|-----------------|
| None (intro) | Sunflower | Given in the walkthrough, then for sale to all | No effect of its own |
| Recycling | Pinwheel flower | Three curved petals chase each other, like the recycling arrows | Turns one third every few seconds |
| Transport | Dandelion | A wheel with spokes, and its seeds travel with no fuel | Seeds float away |
| Food | Strawberry | Food that grows at home | A berry grows, ripens and starts again |
| Energy | Lantern plant | The pods look like light bulbs | The pods glow, brighter in the dark theme |
| Consumption | Bottle gourd | A natural bottle that people reuse | Its cork pops out and back |
| Water | Dewdrop | A snowdrop whose flowers are blue water drops | A drop falls and makes ripples |
| Community | Twin vine | Two stems with different flowers hold each other up | The stems join in a heart that beats |
| Advocacy | Trumpet flower | The trumpet is a megaphone | Faces the mascot and toots a music note |
| Learning | Fiddlehead fern | A question mark that unrolls | The frond turns over like a page of a book |

Every full-grown plant sparkles at each watering. An effect plays only
while the plant is not withered.

The golden lavender is the one gift plant. A mascot gives one seed on
each true birthday (`createdAt`). Every mascot that the user owns
counts. A missed birthday seed waits for the next visit. It is never for
sale. A glint moves over its gold flowers, so it does not read as one
more yellow flower.

A plant kind that the app does not know shows as a mystery plant. The
user cannot water or move it, and the panel asks for an app update.

##### Watering and withering

- The user taps each plant to water it, and the mascot walks to each.
- A drop above a plant shows that it is thirsty. A seed or a growing
  plant is thirsty on each day until it gets water. A full-grown plant is
  thirsty only when it is dry: from the first colour step, or dormant.
- Rain waters every thirsty plant at once for a flat, small price. It
  follows the same rules as a watering by hand.
- A plant that gets no water withers: the first colour step after 3
  missed days, the second after 5 and one stage lower after 7. This
  repeats for each 7 missed days. The constants are `witherStepDays` and
  `daysPerStageLost`.
- The missed days count from the last watering only. A logged action
  does not keep a plant fresh. The garden is a game of its own.
- A seed never withers, and no plant becomes a seed again.
- While a stage is lost, the plant keeps at least the first colour step
  until it gets water.
- A watering of a plant that lost no stage adds one growth step.
- A watering of a plant that lost a stage makes it fresh at the stage it
  shows, and adds no growth. The lost stages do not come back: the stored
  `waterings` count drops to the first count of that stage. The user
  waters on the next days to grow the plant again.
- So a plant needs water at least every 6 days to grow. Water once a
  week keeps it at the first stage.
- The last state is dormant: a bump in the soil with a sprout tip. One
  watering wakes it at the first stage. A plant never dies.
- One shared colour shift and one shared dormant drawing serve every
  plant.
- The app derives the loss from `lastWatered`. `wateredOn` in
  `garden_plant.dart` makes the loss real at the next watering.
- The hint for the thirsty plants welcomes the user back after 3 or more
  days. The days count from the newest watering of any plant or the last
  day with a logged action, whichever is later.
- When a plant is withered or dormant and the seed bag is empty, the first
  note under that hint says that water makes a dry plant fresh again.

##### Biomes and expansion

- Three places sit in three quadrants round one centre point: home in
  front, left and right. Each expands in its two outward directions.
  The fourth quadrant is a clearing with the shop hut. A tap on the hut
  opens the shop.
- The first mascot that the user chose decides the biome of each place.
  The user does not choose the sides. A later mascot changes nothing.

  | First mascot | Home | Left | Right |
  |---|---|---|---|
  | Seed | Meadow | Coast | Forest |
  | Coral | Coast | Meadow | Forest |
  | Fungi | Forest | Coast | Meadow |

- The garden stores places (`home`, `left`, `right`), not biomes, so the
  security rules are the same for every user.
- Home starts at 3x3 beds. A new biome starts at 2x2. Each biome
  grows to 5x5 at most (`maxBiomeSide`), so a garden has 75 beds at most.
- The user buys a biome. Any mascot can use every biome.
- A biome is a ground theme only. Its plants get water like the others.
  The meadow has grass, with tufts and flowers on its paths. The coast has yellow sand, and
  its sandy paths have ripples and shells. The forest has paths of leaf
  litter. The clearing has cobbles in every garden, so it stands out from
  each biome. The edge between two grounds sways round the middle of the
  path they share, and goes on over the lawn to the rim. Leaves, sand, shells, grass and flowers drift over that edge,
  and keep clear of beds, the hut and the fences. Things with an outline
  keep a small gap to each other.
- An expansion adds one row or one column to one biome. The price is
  the number of new beds times `bedPrice`: a 3x3 biome pays for 3 beds
  for a row, then for 4 beds for a column.
- Each biome counts its beds from the centre, so an expansion never
  renames a stored bed.

##### Camera and map

- The camera shows the whole garden while the plants stay readable. In a
  larger garden it zooms on the mascot and follows it.
- When the camera shows only a part of the garden and no thirsty plant is
  in view, the garden opens on the nearest thirsty plant.
- A drag pans and a pinch zooms. Both stop the follow. The Follow button,
  4 seconds with no touch, or leaving the screen starts the follow again.
  After a look at a place from the map or a button the wait is 10
  seconds, so that the mascot has time to walk there. The camera stays on
  a plant whose details are open.
- A 2D map shows free and filled beds. The user chooses a seed and then
  a bed on the map, and the view changes to the mascot at that bed. The
  same map is the overview of a large garden, and it marks the place of
  the mascot.
- In the overview, a tap on a bed moves the camera there at once and sends
  the mascot there for a look. The camera shows the flowerbed while the
  mascot is busy, and follows the mascot when it starts to walk there. It
  does not follow if the user looks somewhere else first.
- The Shop button shows only while the hut is not fully in view.
- The Map and Follow buttons carry words up to text scale 1.3.
- A camera move repaints only the scene, not the page around it.
- An evolved mascot walks faster. A far walk is faster again, so an
  errand takes about 4 seconds at most, up to a top speed.
- With a screen reader, the camera shows the whole garden and does not
  follow the mascot.

##### Walkthrough

The walkthrough item `garden` has five pages: the garden, the gift seed,
planting, daily watering and the shop. It gives the sunflower seed one
time, also when the user skips the pages. `settings.walkthroughFound`
stores each item that the user found, so an existing user sees only the
garden item. A user who already has the welcome seed does not see the
gift page and the planting page. The text of the walkthrough card
scrolls when it does not fit. The space for the card stops growing at
text scale 1.5, so the spotlight stays on screen. While more text
follows, an arrow shows at the lower edge, and a tap there scrolls on.
All walkthrough items share this card.

##### Open decisions

- The four prices, and the long wait before a user can pay for the first
  biome.
- Existing users start with all their lifetime points as balance.
- The shop refuses purchases while the app is offline.
- Holiday grace: whether a user who is away can pause the withering.
- Bonus seeds for milestones.
- The time that the mascot needs to walk to every plant when the user
  waters a very large garden by taps.
- Screen reader users see the whole garden, and no camera follows the
  mascot.

The code already has these choices. The owner must confirm them:

- A full-grown plant asks for water only when it is dry.
- The biome price is 600.
- The seed stage and the thresholds of 1, 2, 4 and 6 waterings. A test
  plant from before this change can show one stage lower.
- The shared walkthrough card scrolls its text when it does not fit.

---

## Art Asset Strategy

### Overview

The garden is drawn in code (section 5.4) and needs no art files. The
options below are the first plan and apply only if that changes.
Eco-Dex uses Material icons (no custom art needed).

### Option 1: AI Generation + Cleanup (fastest for MVP)

1. **Generate** base designs with [Recraft](https://recraft.ai) --
   text prompts like "simple flat vector seedling, minimal style."
   Outputs true editable SVG (not rasterized-then-traced).
   Free tier: 30-50 daily credits. Pro ($20/mo) for commercial use.
2. **Clean up** in [Inkscape](https://inkscape.org) (free, desktop) or [Boxy SVG](https://boxy-svg.com) (browser) -- normalize
   style, match app color palette, consistent sizing.
3. **Optimize** with [SVGO](https://svgo.dev) for minimal file size
   (under 5KB per SVG).

### Option 2: Rive (best for future animation)

[Rive](https://rive.app) is a vector animation tool with first-class
Flutter support (`rive` package). State machines map directly to
plant growth stages.

- **Free plan:** Full editor access for creation and testing
- **Cadet plan ($9/mo):** Required to export .riv files for Flutter
- **Pros:** Interactive state-driven animations (seed -> sprout ->
  plant -> bloom driven by Riverpod state), GPU-accelerated, tiny
  file sizes. Perfect for mascot walking in garden later.
- **Cons:** Learning curve for editor and state machines. Overkill if only doing static crossfade between growth stages.

### Option 3: SVGator (animated SVGs to Dart)

[SVGator](https://svgator.com) can export animated SVGs directly
as Flutter .dart files. Good middle ground for simple growth
animations without Rive's complexity. Free plan available;
Pro at $24/mo.

### Recommendation

Start with **Option 1** (Recraft + Inkscape) for the MVP. Gets
functional assets in hours rather than days. Consider upgrading
to **Option 2** (Rive) when adding mascot garden interactions --
Rive's state machines are ideal for an animated mascot walking
between plants.

### Art Style Guidelines

- Simple flat/geometric shapes, consistent across all plants
- Earthy natural color palette matching app theme
- Small file size: under 5KB per SVG
- 3 growth stages should be visually distinct at a glance
- Mascot should look natural at the same scale as the plants

### Art Prompt Style Guide

#### Recraft V4 Vector Model Notes

The pipeline uses `recraftv4_vector` which differs from V3:

- **No `style`/`substyle` params** -- all style control is
  prompt-driven. The suffix in config.yaml is critical.
- **No `negative_prompt`** -- explicit negations ("no gradients")
  must appear in the prompt suffix itself.
- **No `no_text` control** -- this V3 flag is silently ignored.
  Text suppression must be in the prompt suffix.
- **Aspect ratios only** -- vector models accept `"1:1"` not
  `"1024x1024"`. SVG output is resolution-independent.
- **10,000 char prompt limit** (vs 1,000 in V3) -- ample room
  for precise style direction.
- **`controls.colors`** -- 3-5 RGB palette colors (soft
  constraint; model uses visual judgement to apply them).
- **`controls.background_color`** -- separate from palette.
- **V4 "design taste"** -- the model makes better compositional
  and color decisions than V3, so simpler prompts often work
  better than overly prescriptive ones.

#### Prompt Assembly

The pipeline builds the final prompt as:
`{artPrompt}, {category suffix}, {style suffix}`.

Subject-first ordering follows Recraft's recommendation. The
suffix already provides format (flat vector, minimal geometric,
cute rounded shapes), explicit constraints (no gradients, no
shadows, no texture, no text, no labels), and tone (natural
tones, centered composition, single subject). The category suffix
adds genre context (e.g. "ocean or marine scene, underwater or
coastal").

The `artPrompt` field only needs to describe the unique scene.

#### Rules

1. **No text or labels** -- Recraft renders text as garbled shapes.
   Never include words like "CO2", "pH", "H2", or any label the
   model would try to render as text. Use visual metaphors instead.
   - Bad: `graph line with CO2 label`
   - Good: `red line curving steeply upward on a white grid`

2. **Name specific real things, not generic categories** -- Generic
   nouns produce generic images. Be specific about the recognizable
   subject.
   - Bad: `planet Earth` (produces generic planet)
   - Good: `blue-green globe with visible continents`

3. **One clear focal subject** -- The suffix already says "single
   subject, centered composition." Describe one main visual idea,
   not a busy multi-part scene.
   - Bad: `graph AND calendar AND person AND arrows`
   - Good: `calendar page with green checkmarks forming a curve`

4. **Don't repeat what the suffix provides** -- Don't restate
   "white background", style directions, or category context.
   Focus only on what is unique.
   - Bad: `simple flat illustration of a coral reef underwater`
   - Good: `vibrant coral reef teeming with colorful fish`

5. **Lead with the main subject, then visual qualities** --
   Structure: `{subject}, {key visual details}`.
   - Example: `white ghost hovering next to a power strip,
     red-orange indicator light`

6. **Use concrete colors, not moods** -- Specify actual colors
   for key elements. Avoid abstract descriptors.
   - Bad: `atmospheric, dramatic, conceptual`
   - Good: `grey wolves, green valley, blue river`

7. **Avoid gradient-implying language** -- Words like "glow",
   "gleaming", "fading", "halo", "shimmering", and "radiant"
   fight flat vector rendering and produce messy results. Use
   solid visual equivalents instead.
   - Bad: `lightbulb with a soft green halo`
   - Good: `lightbulb with a green ring around it`
   - Bad: `golden sun rays gleaming off panels`
   - Good: `golden sun with straight ray lines above panels`
   - Bad: `bioluminescent jellyfish glowing in dark water`
   - Good: `bright blue-green jellyfish on navy background`

8. **Avoid dark/black backgrounds** -- The suffix specifies white
   background. If the concept implies darkness, reframe the subject
   to work on white or describe just the subject with bright colors.
   - Bad: `dark room with glowing outlets`
   - Good: `power strip with red-orange standby dots`

9. **Avoid abstract concepts that can't be drawn** -- Things like
   "chain reaction", "planetary boundaries" need to be translated
   into drawable subjects.
   - Bad: `nine concentric circles representing planetary boundaries`
   - Good: `nine concentric rings, green inner shifting to red outer`

10. **Limit nouns to 3 or fewer** -- Each noun becomes an object
    the model tries to render. More than 3 creates a cluttered,
    unfocused image. Strip to the essential subject and 1-2
    supporting elements.
    - Bad: `person walking and cycling on a tree-lined path,
      green trees, grey path, blue sky, warm silhouettes`
    - Good: `bicycle leaning against a tree on a leafy path`

11. **Keep prompts concise** -- Aim for 10-20 words. Longer
    prompts dilute the signal. Every word should contribute to
    what appears in the image.

12. **Use solid shapes, not effects** -- Describe physical objects
    and bold color blocks rather than light effects, particle
    systems, or atmospheric phenomena. Flat vector excels at clean
    geometry.
    - Bad: `golden particles drifting downward`
    - Good: `small golden circles scattered below`

#### V4 Migration Implementation Plan

The pipeline has three issues to fix and one batch of art prompt
refinements. Ordered by priority:

**Step 1: Fix config.yaml (critical)**
- Change `size: "1024x1024"` to `size: "1:1"` (V4 vector
  requires aspect ratio format, not pixel dimensions)

**Step 2: Fix style suffix (critical)**
- Add explicit negations to the suffix since V4 has no
  `negative_prompt` or `no_text` control:
  ```
  simple flat vector illustration, minimal geometric style,
  cute rounded shapes, natural tones, centered composition,
  single subject, no gradients, no shadows, no texture,
  no text, no labels, no lettering
  ```

**Step 3: Remove dead `no_text` from generate.py**
- Remove `"no_text": True` from `build_controls()` since V4
  ignores it (now handled by the suffix in step 2)

**Step 4: Refine gradient-implying art prompts**
- Audit all `artPrompt` values for gradient-implying words
  ("glow", "gleaming", "fading", "halo", "shimmering",
  "bioluminescent", "radiant", "drifting") and replace with
  solid vector equivalents per rule 7 and rule 12 above
- Affected entries (at minimum):
  - `climate_03`: "red-orange glow" -> "red-orange light"
  - `climate_08`: "sunbeams bouncing off" -> "sun lines above"
  - `oceans_02`: "golden particles drifting" -> "golden circles"
  - `oceans_07`: "bioluminescent jellyfish" -> "bright jellyfish"
  - `oceans_08`: "golden ripple arcs" -> "golden curved lines"
  - `energy_01`: "gleaming under golden sun rays" -> "under golden sun lines"
  - `energy_02`: "green energy sparks" -> "green energy lines"
  - `energy_04`: "soft green glow" -> "green ring"
  - `energy_06`: "glowing green nodes" -> "bright green nodes"
  - `energy_07`: "faint red-orange standby glow" -> "red-orange standby dots"
  - `energy_09`: "soft green efficiency halo" -> "green ring"
  - `hidden_gems_04`: "golden detail highlights" -> "golden details"

**Step 5: Regenerate affected assets**
- Run `generate.py --dry-run` to verify prompt changes
- Regenerate candidates for entries updated in step 4
- Review and select best candidates per the existing pipeline

---

## Testing Strategy

### Unit Tests

| Component | Key Scenarios |
|-----------|---------------|
| Eco-fact provider | Correct fact for day of year, unlock gating |
| Fact calendar | Gaps for missed days, unlocked dates |
| Challenge selection | Deterministic per user+date, avoids repeats |
| Challenge completion | Condition evaluation per challenge type |
| Multi-day challenge | Streak tracking, reset on miss, completion |
| Eco-Dex conditions | Each trigger type evaluates correctly |
| Eco-Dex discovery | Detects newly unlocked, ignores already found |
| Garden growth | Seed stage, stages, one watering per day, withering, action days, dormant state, magic drop target |
| Garden world | Beds and paths per biome, expansion, stable bed ids |
| Garden shop | Prices, seed unlock, birthday seeds, same prices as the rules |
| Garden purchase | One at a time, refused offline, late answer, failure |
| Garden repository | Planting takes a seed, move, collected waterings, magic drop once per day |
| Garden camera | Follow, pan, zoom, return to the mascot, whole world view, first view |
| Plant and life painters | Every plant and stage, full-grown effects |
| Gardener | Stays on paths, does tasks in order, faces the right way, gestures, night sleep |
| Garden picture | Changes only when the mascot has done the work |

### Widget Tests

| Screen | Key Scenarios |
|--------|---------------|
| EcoFactScreen | Locked state, unlocked state, calendar gaps |
| MailIconButton | Dot visible/hidden based on state |
| DailyChallengeCard | Challenge text, completion state |
| MultiDayChallengeCard | Progress bar, day count |
| EcoDexScreen | Grid renders, locked vs unlocked cards |
| EcoDexEntrySheet | Detail content, discovered date |
| EcoDexLockedSheet | Hint text for locked entry |
| GardenScreen | Plant, water, move, cancel, butterflies, magic drop, lucky rain, night, semantics, layout |
| GardenScreen story | Walkthrough, birthday gift, garden map |
| GardenShopScreen | Seed tiles, confirm dialog, too few points, celebration |
| GardenSeedScreen | Growth stages, locked progress, golden lavender, Plant |
| GardenCard | Opens the garden, text by priority |
| DryPlantsCard | Count of plants, hidden without one, opens the garden |

### Security Rules Tests

`npm run test:rules` runs the rules on the Firestore emulator. The block
`users/{userId}/garden/state` covers the garden document and
`pointsSpent`.

### Integration Tests

| Flow | Scenarios |
|------|-----------|
| Daily loop | Log action -> challenge complete -> fact unlocks |
| Eco-Dex discovery | Action -> milestone hit -> entry unlocked |
| Multi-day challenge | Start -> daily progress -> completion -> Eco-Dex |

---

## Acceptance Criteria

### 5.1 Daily Eco-Fact -- COMPLETE
- [x] Mail icon visible in home screen app bar
- [x] Red dot appears when daily fact is available
- [x] Tapping shows locked state before challenge completion
- [x] Tapping shows fact after challenge completion
- [x] Fact changes each day (based on day of year)
- [x] Fact calendar shows unlocked dates and gaps
- [x] Missed facts are gone forever (gaps remain)
- [x] Previously earned facts can be re-read from calendar
- [x] All facts localized (EN/ES/JA)
- Note: Fact gating is now active via `isEcoFactLockedProvider`,
  which watches `isTodayChallengeCompletedProvider`.

### 5.2 Daily Challenges -- COMPLETE
- [x] One challenge shown on home screen each day
- [x] Challenge differs per user (pseudorandom with user ID)
- [x] Does not repeat within last 7 challenges for same user
- [x] Completing challenge unlocks daily eco-fact
- [x] Completion detected automatically after logging action
- [x] Challenge streak tracked (consecutive days completing)
- [x] Challenge text localized (EN/ES/JA)
- [x] Multi-day challenges can be started from challenges screen
- [x] Multi-day progress persists across days
- [x] Multi-day challenge resets on missed day
- [x] Completed multi-day challenges unlock Eco-Dex entries
  (implemented in 5.3 via `MultiDayChallengeCondition` evaluator)

### 5.3 Eco-Dex -- COMPLETE
- [x] Grid of ~50 entries with categories
- [x] Undiscovered entries show as locked with hint
- [x] Discovered entries show name and icon
- [x] Tapping discovered entry shows detail sheet with fact
- [x] New discoveries triggered by actions, streaks, challenges
- [x] Discovery notification snackbar on new unlock
- [x] Discovery count shown (e.g., "23/50")
- [x] Accessible from Progress tab (segmented control)
- [x] All entry text localized (EN/ES/JA)
- [x] Tests for condition evaluation and discovery logic
  (`condition_evaluator_test.dart` + 16 tests in
  `eco_dex_providers_test.dart` covering the discovery notifier)
- [ ] Create assets for all eco_dex entries using generate_assets.py
  (33 of 102 generated -- `climate`, `oceans`, `food` complete;
  `bio`, `energy`, `circular`, `people`, `journey`, `gem`,
  `selfless` outstanding. Missing assets fall back to a white
  placeholder via `EcoDexEntryImage`, so the feature ships without
  blocking on this; remaining generation is gated on Recraft API
  token budget.)

### 5.4 Growing Ecosystem -- BUILT, rules not deployed
- [x] The user chooses which seed goes in which flowerbed
- [x] The mascot moves by itself and plants, waters and moves plants
- [x] Every species and stage has a walk, sow and pour gesture
- [x] Eleven plant kinds grow from a seed through four visible stages
- [x] A plant without water withers, becomes dormant and never dies
- [x] Only water keeps a plant fresh, and a lost stage does not come back
- [x] The first action of a day brings a magic drop to a matching plant
- [x] The mascot makes gestures by day and sleeps in its hammock at bed time
- [x] The shop sells seeds, rain, flowerbeds and biomes for points
- [x] A purchase never lowers the level
- [x] 10 logged actions in a category unlock its seed
- [x] Each seed has its own page with its state and every growth stage
- [x] The garden has three biomes that grow by a row or a column
- [x] The camera follows the mascot, and the user can pan and zoom
- [x] The walkthrough gives the first seed, also to existing users
- [x] Tapping a plant shows its name, stage and waterings to go
- [x] Works offline, with a screen reader and with reduced motion
- [ ] Security rules and index exemption deployed

---

## Dependencies

### External
- 50-365 curated eco-facts with scientific sources
- ~50 Eco-Dex entry facts with sources

### Internal
- Phase 4 complete (action logging, points, streaks, analytics)
- User doc contains category counts, streak, level, SDG stats
- Firestore `users/{uid}` doc for recent challenge IDs (`recentChallengeIds`)
- Code-drawn mascots and their poses for the garden

### New Package Dependencies

None required. Existing packages cover all needs:
- `share_plus` may be needed if fact sharing is added later

---

## Risk Mitigation

| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| Art assets take too long | Medium | High | Use AI generation (Recraft) for MVP, polish later |
| 365 facts is a lot of content | Medium | Medium | Start with 50-100, cycle on shorter period |
| Challenge feels pointless without points | Low | Medium | Eco-fact reward + challenge streak are motivating |
| Garden layout looks cluttered | Medium | Medium | Fixed positions, careful spacing, start with fewer |
| Eco-Dex unlock pacing | Low | Medium | Tune thresholds with simulated user data |
| Strict fact gating frustrates users | Low | Medium | Challenges are achievable (log 1-2 actions) |

---

## Notes

- Start with Daily Fact and Challenges for immediate engagement
  impact (both are zero-art features)
- The garden is the crown jewel but ships last, on the code-drawn
  mascots
- All 4 features reinforce each other through the coherent reward
  system -- no fake points, no currency inflation
- Challenge difficulty should be accessible: most challenges
  require logging just 1-2 actions. The point is daily engagement,
  not frustration.
- 365 facts is aspirational; 50-100 is a solid MVP that cycles
  every 2-3 months until the full set is written

---

*This plan will be updated as implementation progresses.*
