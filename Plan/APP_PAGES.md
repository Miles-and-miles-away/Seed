# App Pages & Navigation Map

A page-by-page index of every screen in Seed, how users reach it, and what
it links to. Keep this in sync with `lib/app/router.dart` and the screen
files under `lib/features/*/presentation/screens/`.

## Navigation Shell

The app uses go_router with a `StatefulShellRoute.indexedStack` for the
four main tabs plus a modal Log Action button in the center of the bottom
bar.

Bottom nav (shared widget `lib/app/app_bottom_nav.dart`, used by both the
shell and the pushed Log Action screen so every primary screen shows it):

| Index | Label        | Route           | Icon              |
|-------|--------------|-----------------|-------------------|
| 0     | Home         | `/home`         | home              |
| 1     | Progress     | `/progress`     | calendar_today    |
| —     | Log Action   | `/log-action`   | add_circle (push) |
| 2     | Explore      | `/explore`      | explore           |
| 3     | Profile      | `/profile`      | person            |

On the Log Action screen (a pushed route outside the shell) the same bar's
tabs use `context.go` to jump straight into the chosen shell branch.

Anything that explains a term carries the violet info glyph
(`InfoIconButton` / `TermWithInfo`). Nothing else uses the violet, and
only the labelled Settings About row reuses the glyph.

Walkthrough (`lib/features/walkthrough/`), in order for a new account:

1. **Egg.** The shell covers itself with Mascot Selection until a mascot
   exists, so a new user meets no menu first.
2. **Hello** (`tour`). A `WalkthroughTrigger` on Home shows one card above
   the bottom bar, in two steps: the companion says hello, then lists four
   things to find. A gold-edged light rests on the mascot.
3. **Hunt.** Log Action, the daily challenge, Explore and the garden card
   on Explore glow gold (`WalkthroughFind`), in any order. The mascot gives a
   clue for the next one in its bubble, and a row under it counts them
   (`WalkthroughProgress`).
   A tap on a glowing part opens one card that explains it, and not the part
   itself. After "Got it" the part works as normal.

- "Skip" on the hello, "Skip" in the hunt row and the system back button on
  the hello end the walkthrough. A restart continues the hunt.
- A card stays clear of the part it explains if both fit on the screen: the
  page scrolls, and at large text the card text scrolls.
- A user who finished or skipped sees each new feature once, in one card
  with "No thanks" and a button that opens the feature. Today that is the
  garden (`gardenNews`), with a light on the Explore tab. A user who missed
  some updates sees one feature at each start of the app, the oldest first.
  The end of the hunt marks every feature of that version as seen, so new
  users do not get this card.
- To announce a feature, add a value to `WalkthroughItem` with its target,
  step, button label and route, and its texts to the three ARB files. A
  light on a new part of the screen needs a `WalkthroughTarget`. Add it
  to the hunt too.

The hello and the feature card wait until any evolution, egg or other
celebration has closed. A tapped notification opens after the card closes.
If a sign-out takes the card away, nothing is saved. State is the
`settings.walkthroughFound` list on the user doc. It holds `welcome` after
the hello, the name of each found item, `tour` once all are found, and
`skipped` after a skip. From the older tour, `intro` counts as a tour and
the other ids have no effect. Only `tour` opens the Eco-Dex entry "Complete
Ecosystem". Settings > Replay walkthrough empties the list and starts again
at the hello.

Auth redirect logic (in `router.dart`):
- Unauthenticated -> `/login`
- Email/password user, unverified -> `/verify-email`
- Authenticated + verified on auth/splash -> `/home`

The shell (`main_shell.dart`) covers Home and the bottom bar with Mascot
Selection while the loaded account has no mascot. Until the account has
loaded it shows the splash, for at most 5 seconds, then Home.

## Auth Flow

### Splash (`/`)
Shown while auth state resolves; redirects based on user state.
- Links: none (redirect only)

### Login (`/login`)
Email/password sign-in plus social sign-in (Google, Apple on iOS).
- Links: `/register`
- Functionality: language pill (top right: globe plus the current
  language's native name; opens the language picker sheet), email/password
  fields, password visibility toggle, forgot password dialog, Google
  button, Apple button (iOS).
- First launch: the language picker sheet opens once over the screen,
  with the device language pre-selected. A tap applies a language and
  closes it; dismissing keeps following the device language. Either way
  it never opens again on this device, nor after any sign-in.

### Language picker sheet (modal, no route)
Opened by the first launch on Login and by the language pill on Login
and Register.
- Functionality: title and hint, then English / Español / 日本語 tiles
  (the Language Settings tiles); one tap applies the language and closes
  the sheet.

### Register (`/register`)
Create account with email/password and accept terms.
- Links: `/terms`, `/privacy`, `/login`
- Functionality: language pill (as on Login), email/password/confirm
  fields, T&C checkbox with tappable inline links, Google/Apple sign-up.
  A new account starts in the language on screen.

### Email Verification (`/verify-email`)
Post-registration verification gate.
- Links: `/home` (on success), `/login` (sign out)
- Functionality: check verification, resend email, sign out.

### Mascot Selection (`/mascot-selection`)
The first page of a new account. The shell shows it in place, over Home.
- Links: `/home` (on submit)
- Functionality: three eggs (green, blue, red) with one word each and no
  choice made in advance. A tap hatches the egg, then the page asks for a
  name. "Choose another egg" and the system back button return to the eggs.

## Tab 0 — Home (`/home`)

Main hub with mascot summary, challenges, and SDG carousel.
- Links:
  - `/home/mascot` (tap mascot display, a button labelled "Your mascot")
  - `/explore/garden` (sign in the place of a mascot that sleeps, or the
    dry plant card; Back returns to Home)
  - `/home/sdg/:goalNumber` (SDG carousel tap)
  - `/home/daily-fact` (mail icon in app bar)
  - `/profile/settings` (settings gear in app bar; pushed on the Home tab)
  - `/home/challenges` (multi-day challenge card)
  - `/log-action` (bottom nav, via shell)
  - `/log-action?category=<category>&action=<id>` (incomplete daily
    challenge card; `category` alone if the library lacks the action)
  - External: UN SDG page (`AppConstants.sdgGoalsUrl`)
- Functionality: sync button, mail icon and settings gear in the app bar,
  mascot card with streak/points, a level bar and the one Eco-Dex entry
  that is closest to discovery ("Next Up"), daily challenge card in a tertiary
  shade (names one action; any action in its category completes it;
  tap opens Log Action filtered to the category with that action
  first; once complete, the whole card opens today's eco-fact; a bell
  in its top corner, outlined while off and filled while on, opens a
  sheet with the daily challenge reminder switch and time, on both the
  open and the completed card),
  multi-day challenge card, infinite SDG carousel under a "Discover the SDGs" header
  (official UN goal icons bundled per app language, EN/JA/ES),
  "Learn more at UN.org" external link.
- Mascot size: the mascot starts at 70% of its full size and grows with
  its level, once or twice inside each stage. It has its full size from
  level 38.
- Dry plant card: above the daily challenge card on the last two days
  before a garden plant loses a stage. It gives the number of plants. A
  tap opens the garden. It goes away once they have water.
- Sync button: a sync icon with a red dot, first in the app bar, while
  actions wait on this device or the last sync failed. A tap retries
  the sync now and a snackbar gives the result: synced, still waiting
  for a connection, or failed. Taps do nothing during a sync. The
  tooltip (long press, also the semantic label) gives the state, one
  at a time, highest first: a sync in progress, actions within 3 days
  of the 30-day limit, "Sync failed. Tap to retry.", or the count that
  waits.
- Refused actions: a banner under the app bar ("{n} actions could not be
  synced.") names two of the offline actions that expired or that the
  server refused, with the reason. It stays in sight on Home until the
  user closes it, and then marks them as seen. Other messages still show.
- Bed time (22:00 to 07:00, set in Settings): the mascot sleeps in the
  garden and a wooden sign "Asleep in the garden" takes its place. A user
  whose last log was three or more days ago also sees a second sign,
  "Welcome back!". A tap on the mascot in the garden or any logged action
  brings the mascot back to Home, where it mostly yawns. With no touch it
  naps after 1 minute and is back in bed after 2 minutes. The mascot
  stays up until it has said hello to a new user. During the hunt, the
  clue for the next thing to find is in a bubble with no tail, because
  the sign does not speak. While the user data loads, the space stays
  empty.
- Daily greeting: on the first Home visit of a day with no log yet,
  the mascot waves (a smile under reduced motion) and hops down to the
  bottom left of its card. A comic speech bubble shows beside its head
  for 4 s, with the tail level with the mouth. On a narrow phone a
  mascot with a wide head shrinks a little to make room. The name, the
  stage badge and the stats fade while it shows. The bubble says
  "Welcome back!" with "{n}-day streak! Log an action to keep it." while
  the streak is live, "I'm glad you're here." after three or more days
  without a log, a line about the broken streak after a missed day, else
  "Log an action to start a new streak." While the user has an egg, it
  also says "Your egg hatches in {n} more days." One greeting in three
  says "I remember your goal: “{goal}”" for 6 s instead, if a personal
  goal is set and the user is not back after a break. It
  plays as soon as the mascot is loaded and on screen (not while
  covered, on another tab, asleep, during the walkthrough or while an
  evolution or egg celebration is pending). The check runs again when
  the day changes. Once a day: the greeted day is stored in
  `settings.greetedDate`, so a cold start the same day does not greet
  again. Never for a user who has not logged yet.

### SDG Detail (`/home/sdg/:goalNumber`)
Individual SDG goal with targets, resources, actions, impact cards, and a
global progress chart.
- Links:
  - `/home/sdg/{prev}` and `/home/sdg/{next}` (goal nav buttons)
  - External: SDG resource URLs
- Functionality: localised official goal icon in the header,
  prev/next goal navigation, resource link tiles, action
  and impact cards, progress chart that opens a full-screen zoomable view
  (pushed route, no path of its own).

### Eco Fact Inbox (`/home/daily-fact`)
Inbox-style list of daily eco facts; tapping marks as read.
- Reached from: the mail icon and the completed daily challenge card on
  Home, the "See today's eco-fact" snackbar action after the log that
  completes the challenge, and a tap on the daily challenge reminder.
- Links: `/home/daily-fact/:dateKey`
- Functionality: list rows, unread badges, empty state.

### Eco Fact Detail (`/home/daily-fact/:dateKey`)
Single fact display; locked until the day's challenge is complete.
- Links: `/home` (the button of the locked view)
- Functionality: fact card, auto-mark as viewed, locked state UI with the
  fact's teaser.

### Mascot (`/home/mascot`)
Active mascot with evolution timeline and multi-mascot collection.
Pushed (never `go`) so Home's SDG carousel keeps its place; the bottom
nav stays visible and the tab it was opened from stays selected.
- Reached from: tapping the mascot on Home; the Your mascot row on
  Profile.
- Links: none (debug builds: `/home/mascot/lab`)
- Functionality: rename (edit/check/cancel), switch-mascot dialog,
  mascot thumbnails (always shown, with the egg at the end when one
  exists), a line under them that gives the days left to hatch the egg
  and the reset rule (after a missed day it says the count started
  again), or the level that earns an egg while a species is unowned,
  evolution timeline (stage names sit below each
  stage card, up to two lines), next-evolution progress. While the
  mascot loads the screen shows a spinner under a "Mascot" app bar with
  a back arrow.
- A tap makes the mascot wave, and later taps play any of its tap
  gestures. Three quick taps tickle it, and it leans into a finger that
  holds it. A long press from a screen reader makes it lean once.
- Bed time: the mascot stays on this page, but it mostly yawns. With no
  touch it naps after 1 minute, and a tap on it wakes it. By day it makes
  no gesture by itself here. It stays awake for a new user.

### Mascot Lab (`/home/mascot/lab`, debug builds only)
Preview of the code-drawn (v3) mascots and their celebration routines
(PDR_MASCOT_REDESIGN). The route and its entry point do not exist in
release builds.
- Reached from: the flask icon in the Mascot app bar.
- Links: none
- Functionality: the selected code-drawn hero (breathes, blinks,
  follows the pointer, waves when tapped) beside its 48 dp static
  twin, chips that play a routine on the hero from its start (idle,
  dance, cheer, evolve, hatch, stroll, sow, pour), a static cast of every code-drawn stage
  (tap one to select it), and an app bar button that fires the smile
  trigger. The hatch chip hatches stage 1 of the selected species from
  an egg, as the real egg hatch does. The evolve chip plays the smoke
  that hides the previous stage and clears on the selected stage (on
  stage 2 when stage 1 is selected).

### Challenges (`/home/challenges`)
List of six multi-day challenges with state (completed / active /
available / blocked).
- Links: none (inline dialogs only)
- Functionality: start challenge confirm dialog, abandon confirm dialog,
  state badges.

## Tab 1 — Progress (`/progress`)

Rainbow sun daily-goal tracker plus three segmented views: Calendar,
Impact, and Eco-Dex.
- Links: `/log-action` ("Log an Action" under the sun). See also Action
  History below
- Functionality: segmented control (Calendar / Impact / Eco-Dex; text
  labels only, no icons, scaled together when a translation is too long
  for its segment), calendar grid. The daily target is 3 until the user sets
  one. Until then, a button under the sun shows "Log an Action" before the
  first log of a day. After that log, "Set Your Daily Goal" takes the same
  place and opens the target picker (full-screen dialog, no route). The
  button goes away once a target is set. The button and the "Daily goal
  reached!" badge keep their places while hidden, so the calendar does not
  move. The
  sun and the calendar read one live month: a log shows at once, offline
  too, and the day numbers show while the month loads. After one second
  with no data the sun area shows a spinner and the days are dim. If the
  listener fails later, the days it has read stay. At midnight the
  calendar keeps the month on screen, except when a new month starts: then
  it goes to that month. Supports a
  `?tab=` query parameter (`calendar` / `impact` / `ecodex`) so other
  screens can deep-link to a specific segment. While no action is
  logged today, the calendar shows a small sun, and on one visit in
  three the mascot rises from behind it, waves and hides again.

### Impact (embedded in Progress)
CO2 dashboard showing total saved across selectable time periods,
real-world equivalencies (trees over 10 years, car km, phone charges, beef
burgers), and trend / category charts of the same window.
- Links: external source URLs from the equivalencies info sheet
  (EPA, DESNZ, Our World in Data) opened via `url_launcher`.
- Functionality: time-period selector (Today / Week / Month / All
  Time); headline kg total card with period-over-period comparison
  badge (hidden while today is behind yesterday); four equivalency cards (a 2 x 2 grid below 600pt wide, one
  row of four on wider layouts) with an info-icon sheet showing
  per-equivalency explainer, formula, and tappable source citation;
  daily-trend scatter chart with dashed mean line; category donut
  (Top 5 + Other) with center kg total and color-dot legend. Charts
  hide themselves when the window has insufficient data.
- Live data: numbers and charts use the same live months as the
  calendar, so a log counts at once, also while it waits offline. The
  total card and the equivalency cards keep their place while the
  months load, then the total and the charts show together. After one
  second with no data the card shows a spinner. On a change of period
  the last total stays, and it is dim after one second.

### Eco-Dex (embedded in Progress)
Encyclopedia of planet facts organized by category, with a progress
header. The app's single milestone/collection system (the separate
Achievements feature was merged into it; discoveries award knowledge,
never points).
- Links: none
- Functionality: progress header with info icon opening a
  how-discovery-works sheet; "Next Up" cards for the
  closest-to-discovery entries (hint + progress bar, name stays
  hidden); expandable/collapsible category sections; entry cards with
  lock/unlock state — discovered entries open a fact detail sheet
  (fact + source link), locked entries open a hint sheet with unlock
  progress. A full-screen confetti celebration overlay (not a route)
  appears when logging an action discovers entries, showing the entry
  art, name, and fact with a "+N more queued" indicator. While more
  entries wait, an "Open the Eco-Dex" button leaves the queue for the
  Eco-Dex.

### Action History (`/progress/history`, debug builds only)
Timeline of logged actions grouped by date with running points total, to
check on a device that logs, points and offline sync landed. The route and
its entry point do not exist in release builds.
Action names show in the current language, falling back to the name
stored at log time for banked calculator choices.
- Reached from: the history icon in the Progress app bar.
- Links: none
- Functionality: read-only list, retry on error.

## Log Action (`/log-action`)

Pushed route — not a shell branch, but shows the shared bottom nav so users
navigate via the tabs. The implicit AppBar back arrow is suppressed
(`automaticallyImplyLeading: false`) so the bottom nav is the single,
unambiguous exit. Browse and log actions.
- Links: bottom nav tabs (`context.go` to Home/Progress/Explore/Profile);
  `/transport-calculator` and `/food-calculator` from the "Log a Custom
  Transport action" / "Log a Custom Food action" cards shown only in
  their category views; inline confirmation dialog / science bottom
  sheet. The calculators and the energy teaching surfaces live on the
  Explore tab.
- Tile height: the grid sizes a cell to the tile's content
  (`ActionLogScreen.tileHeightFor`) rather than to a fraction of its
  width. A 0.9 aspect ratio made a 179pt cell 199pt tall for a tile that
  drew 180, which read as dead space above and below every card. Only
  the text block scales with the user's text scale, so the chrome does
  not inflate with it; tests pin that the tallest tile still fits at
  scale 0.8, 1.0, 1.3 and 2.0. The top of the symbol is level with the
  top of the bell, whatever the title length.
- Query params: `category` pre-selects the matching category tab on open
  (unknown values fall back to "All"); `sdg` pre-selects that goal's
  filter chip (SDG Detail opens it with `appRoutes.actionLogForSdg`); an
  `action` parameter pins that action first for the visit, under every sort and ahead of the
  custom-action tile, ringed in the scheme's tertiary colour; `log=1`
  (the tap on an action reminder) opens that action's log dialog
  instead, with no pin or ring, since the action is not the challenge.
  A reminder tap while the action log is open replaces it rather than
  stacking a second one; a tap made while signed out is dropped.
- Reminder bell: the top-right corner of every library action card
  (hidden on learn-only actions and the custom-action tiles) opens the
  "Remind me" sheet: time, weekday toggles (Monday first in every
  language), and Forever or a number of times with the last reminder's
  date shown. Counting starts tomorrow when the action is already
  logged today; days skipped by a later log still count, so the last
  day never moves. The bell is outlined with no reminder, filled in the
  category colour once one is set, and filled in grey while the Action
  reminders switch on Reminders is off. A reminder whose last time has
  passed drops off. Up to 10 action reminders; at the limit the bell
  shows a snackbar whose Manage button opens Reminders instead.
- Functionality: no AppBar actions, so the title renders at full size in
  every language. Search, category tabs, sort dropdown (Name A-Z
  by default; Shuffle gives a new order each visit; a chosen sort is kept
  until the app is closed or the account changes), SDG filter chips that
  scroll away with the list, a "Clear filters" button while a category,
  goal, search or pinned action is on, a "Recent Actions" title above
  the full list while none of them is on (for a user with at least one
  log), action cards with log confirmation (the science sheet opens from the info glyph on the
  dialog's description panel); and one custom-action tile in the
  transport and food category views -- "Log a Custom Transport action"
  and "Log a Custom Food action". The energy category has no such tile:
  its calculator banks nothing (decision 8.18), and a tile in a grid of
  loggable actions promises a log it cannot deliver, so the energy
  calculator is reached from the Explore tab only. An empty filter
  result shows the "No actions found" state with no tile at all.
- Recent Actions: closed on each visit, so the list does not move when
  the page opens. The first tap reads the latest 10 logs and shows up to
  4 library actions from them. Later openings in the same visit read
  nothing, and a log does not move the open tiles.
- Search matches the EN/JA/ES name and description of every action,
  ignoring case, accents and surrounding spaces ("carton" finds
  "Reciclar cartón").
- After a log (here or from SDG detail): the points animation and
  snackbar(s), then any Eco-Dex and streak celebrations. Once those
  close, the mascot reacts to the log (`MascotCheer.show`: a mascot
  rising in the root overlay to the bottom third of the space above the
  bottom nav or keyboard, and sinking after its gesture or 3 s; a smile
  under reduced motion). It reacts only to the first of these that
  applies:
  - a streak milestone: nothing, as it has its own celebration
  - a new mascot level: proud in a light of its species colour, saying
    "Level {n}". At a level that makes the mascot larger, it first crouches
    at its old size and springs up to the new one. A level that brings a new
    mascot stage shows a gesture that opens at that stage, if there
    is one
  - a longest streak on a full week: a gesture from the rare pool, saying
    "{n} days: your longest streak yet!". Without a code-drawn mascot:
    proud
  - the day's first log: hops to the left and dances, saying "Streak
    started!" or "{n}-day streak!", with the days left to hatch an egg
    while the user has one. In 20% of these logs, a gesture from the rare
    pool replaces the dance
  - the daily challenge completed: a nod
  - today's count exactly at the daily goal (the user's target, else 3):
    the jump cheer
  - any other log: one of the mascot's gestures, but nothing within 10 s
    of its last reaction, or without a code-drawn mascot

  It does not react while an evolution or egg celebration is pending. A
  log that reaches a new level also shows a "You reached Level {n}!"
  snackbar. A log that completes the daily challenge also shows a
  snackbar with a "See today's eco-fact" button that opens the Eco Fact
  Inbox.

### Calculator colouring (all three)

Every accent inside a calculator is its own action-category colour --
transport blue, food orange, energy amber -- rather than the scheme's
primary, which follows the mascot species and said nothing about which
domain you were in. Fills (bars, tinted panels, token backgrounds, icons)
use the colour as it is -- accent bars, category icons, ranked bars, the
what-if wall and its headline, the slider, the Add buttons -- so a
domain looks the same wherever it appears. Text on a tint of its own colour, and any
label on a solid fill of it, uses `readableTextColor` or the theme's
on-surface ink, which keeps the hue and pushes the lightness
until it clears the contrast bar: the action-card badge, the option
totals, the delta headline and the quiz figures. Two tones are
available, body text at 4.5:1 and a more vivid one at 3:1 for large
text. The judgement per element is the owner's, made against the
rendered screens (2026-09-02); what a test pins is that no label sits
on a fill it cannot be read against. The raw colours are fills, not ink: amber reads 1.6:1 on white and
orange 2.2:1, so figures in the raw colour would be unreadable. A test
pins the contrast for every category on both themes (2026-09-02).

## Tab 2 -- Explore (`/explore`)

The garden, calculators and games as a top-level destination. The Garden
card is at the top. Each calculator and game is a labelled tile with a
one-line description. Every tile pushes its full-screen route.
- Links:
  - `/explore/garden` (Garden card)
  - Calculators: `/transport-calculator` (Transport),
    `/food-calculator` (Food), `/energy-calculator` (Home energy)
  - Learn and play: `/energy-explore` (Where your energy goes),
    `/quiz` (Higher or lower?), `/fact-pairs` (Fact pairs),
    `/fact-recall` (Fact recall)
- Garden card: an `ExploreTile` with a drawn sunflower on a green
  gradient and one line of text. The sunflower never changes. The text is the first that applies: a birthday gift, the first seed
  that waits, a magic drop, the number of thirsty plants, or a
  subtitle. The card is hidden without a mascot.
- Functionality: two sections of `ExploreTile`s, each a disc in the
  tile's colour, a title and a subtitle on a light tint of that colour.
  The calculators are rows with a chevron. The games are a 2 by 2 grid
  without chevrons. At a text scale of 1.5 or more, every tile takes the
  full width with its disc above the text. The colours are the same under
  every mascot theme: the garden and the quiz are green, Fact pairs is
  `categoryWater` cyan and Fact recall is `categoryAdvocacy` pink. The
  other tiles take their category colour. Until the
  user has discovered enough Eco-Dex entries (5 for Fact pairs, 10 for
  Fact recall), a fact game tile reads "N of M Eco-Dex entries
  discovered" and shows a lock; it stays tappable and
  opens the game's locked view. Until the user document has loaded the
  tile shows neither, so an unlocked user never sees a lock flash. No info
  icon: every tile carries its own subtitle.

### Garden (`/explore/garden`)
An isometric garden of flowerbeds and paths in up to three biomes. Each
biome has its own ground: grass in the meadow, yellow sand with shells on
the coast, and leaf litter in the forest. The first mascot that the user
chose decides the home biome: the meadow for the seed, the coast for the
coral and the forest for the fungi. The shop hut stands on cobbles. The
grounds blend at their edges, with leaves, sand and grass that drift
across. The mascot strolls on the paths by itself, and does the planting,
watering and moving that the user asks for.
- Reached from: the Garden card on Explore, and "Plant" on a seed page
  that a deep link opened.
- Parameter: `/explore/garden?plant={kind}` hands a seed to the garden.
  The garden map opens to choose a bed for it. The garden reads a new
  value only while it is already open, so a first open at this address
  does not open the map. An unknown kind, a kind that the user
  does not own, a garden that still loads, or an open map or dialog: no
  effect.
- Links:
  - `/explore/garden/shop` (the shop hut in the garden, the Shop button
    while the hut is not fully in view, and "Visit the shop" on the
    garden map)
  - `/mascot-selection` (if no mascot)
- Planting: the panel shows a tray with the seeds in the bag and a count
  per kind. Choose a seed and then a free bed on the garden map (a
  sheet), or an empty bed and then a seed. A chosen seed and a move can
  be cancelled. A planted seed lies in the soil and stays a seed until its
  first watering. Then it is a sprout.
- Watering: a drop above each thirsty plant marks it (one watering per
  plant per day), and one tap on that plant waters it. A full-grown plant
  is thirsty only when it is dry. A hint explains the tap. The hint
  welcomes the user back after 3 or more days. The days count from the
  newest watering or the last day with a logged action, whichever is
  later.
  With no thirsty plant in view, the hint is a button that shows the
  number and the direction, and moves the camera there.
  The garden map also shows the drop, and its screen reader labels give
  the same state as the garden.
- Magic drop: the first logged action of a day can bring a blue drop with
  a gold rim and a rainbow shimmer to a growing plant of the same
  category. It waits until the user taps it, and adds one growth step on
  top of the daily watering. In 10% of the cases, the tap also starts a
  lucky rain that waters every other thirsty plant.
  The message after the log says that a drop came, and the panel explains
  the drop while it waits.
- Plant details: a tap on any plant shows its stage, the waterings to the
  next stage, Water, and Move, which keeps the growth. After a tap that
  waters, a note says what the water did: the seed sprouted, the growth
  is back, or the plant woke. The story of the plant
  follows, with the number of actions that the user logged in its
  category. A plant that this app does not know asks for an app update
  and has no buttons.
- Camera: shows the whole garden while it is small, else follows the
  mascot. When it shows only a part and no thirsty plant is in view, the
  garden opens on the nearest thirsty plant. Drag to pan, pinch to zoom.
  The Follow button returns to the mascot. So do 4 seconds with no touch
  after a drag or a pinch, and 10 seconds after a look at a place from the
  map or a button. The camera stays on a plant whose details are open, and
  first brings the whole plant into view.
- Garden map: the Map button opens it. It marks the place of the mascot
  and the thirsty plants. A tap on a bed moves the camera there at once
  and sends the mascot there for a look. The camera shows the flowerbed
  while the mascot is busy, and follows the mascot when it starts to walk
  there. It does not follow if the user looks somewhere else first. The
  Map and Follow buttons carry words up to text scale 1.3, then only
  icons. The Shop button always carries its word.
- Birthday gift: a button at the top left while a golden lavender seed
  waits. It opens a celebration with "plant now" or "keep it for later".
- Eco actions: a butterfly visits for each action logged today, up to
  five.
- Panel with a thirsty plant: it names a plant that grows with the next
  watering.
- Panel at rest (nothing is thirsty and no seed is left): it thanks the
  user for today's actions or invites them to log one. It also names the
  locked seed that needs the fewest actions. It has no buttons.
- Empty garden or empty bed with no seed in the bag: a button to the shop
  when the user can pay for a seed, else a Log Action button.
- Withering: a plant without water loses colour, then shows a lower
  stage, and at last is dormant. It never dies, and a seed never withers.
  Only water stops it. One watering makes the plant fresh at the stage
  it shows, and the lost stages do not come back. PLAN_PHASE_5.md section 5.4 has the timing.
- After a purchase the garden shows it: rain with a rainbow, or the
  camera on the new land.
- A watering shows at once and saves a few seconds after the last tap.
  Under reduced motion the mascot's work is done at once and the camera
  jumps. With a screen reader the camera shows the whole garden.
- Tapping the mascot makes it wave. It has the same size for its level as
  on Home.
- At bed time the mascot sleeps in its hammock beside the shop hut. A tap
  wakes it: it yawns, gets out and waves, and is then also on Home. A
  screen reader hears a button "Wake {name}". After 2 minutes with no
  touch it goes back to bed. It gets up for a task and goes back after
  it.
- A load over 5 seconds shows an offline message with a retry. A failed
  load shows an error with a retry. A failed save shows a snackbar.

### Garden shop (`/explore/garden/shop`)
Sells seeds, rain and land for points. A purchase never lowers the level.
- Reached from: the garden (shop hut, Shop button, garden map).
- Links:
  - `/explore/garden/shop/seed/{kind}` (seed tile)
  - Back to the garden (after a purchase, or "Plant" on the seed page)
- Functionality, from the top:
  - Balance card: points to spend, and the number of free beds. With no
    free bed it leads to the land section.
  - Seeds: a grid with one tile per plant kind, at least two in a row. A
    tile shows the drawn seed, with no soil under it, and the price only.
    The golden lavender is never for sale, so its tile has no price. A
    tap opens the seed page, which shows the state. A screen reader hears
    the state on the tile.
  - Rain: waters every thirsty plant. Only a line of text when no plant
    is thirsty.
  - Garden size: per owned biome a row or a column of new beds with a
    small plan, and per missing biome a preview with a buy button. A
    progress bar shows how much of the biome price the balance covers,
    until it covers all of it.
- Each purchase has a confirm dialog with the price and the points that
  remain. For a seed, it warns when no bed is free. Too few points: the
  button says how many more the user needs.
- After a seed or land, a celebration offers the next step. Rain returns
  to the garden at once.
- Offline: the shop refuses the purchase. A slow purchase shows that it
  waits for a connection.
- A skeleton shows while the shop loads. A failed load shows an error
  with a retry.

### Garden seed (`/explore/garden/shop/seed/{kind}`)
Everything about one seed. An unknown kind opens the sunflower.
- Reached from: a seed tile in the garden shop.
- Links:
  - `/log-action?category={category}` (Log Action, on a locked seed)
  - Back to the garden with the seed ("Plant"). After a deep link it
    opens `/explore/garden?plant={kind}`.
  - Back to the land section of the shop ("Add flowerbeds")
- Functionality, from the top:
  - The drawn seed, the plant name, the action category and the story of
    the plant. The sunflower and the golden lavender have no category.
  - How it grows: the seed and the four growth stages in order, and a
    line about the full-grown plant. The "Seed" step shows the seed with
    no soil and no symbol.
  - State of the seed:
    - Buyable: a buy button with the price. The confirm dialog and the
      celebration are those of the shop.
    - In the bag: Plant with the count, then a button to buy another.
    - Locked: a lock, the progress to 10 actions in the category
      ("6/10") with a bar, and Log Action.
    - Golden lavender: "Birthday gift" and the next birthday.
- A spinner shows while the account loads. A failed load shows an error
  with a retry.

## Transport Calculator (`/transport-calculator`)

Pushed full-screen route (Phase 8). Educational side-by-side journey
comparison: two option columns (A and B) are built at once and
totalled live. There is no separate comparison screen — the delta,
its equivalency, the data-honesty basis notes and the banking action
are folded in under the columns.
- Reached from: the Explore tab (Transport tile), and the "Log a Custom
  Transport action" card shown in the Log Action screen's transport
  category view.
- Links (internal Navigator pushes, not named routes): Methodology &
  Sources screen (AppBar science icon). Per-mode science sheets and
  external source URLs open from info icons / tappable links. A
  sheet's calculation notes follow the app language; source names and
  quotes stay as published.
- Layout: an optional journey-level From/To city pair at the top (the
  trip being compared), the two option columns down the middle, the
  result panel, and an "Add leg" button under each column. Columns
  start compact -- a 30% floor of the region above the result -- and
  grow independently with their entries, capping at the region and
  scrolling internally; the result stays pinned to the bottom (shared
  `ComparisonScaffold` behavior, 2026-09-01, so food and energy
  match). The two add buttons share one row directly under the taller
  column rather than riding each column, which left them up to 206px
  apart when one side was empty.
- Adding a leg: tap "Add leg" under the column you are filling. That
  opens the grouped mode picker (groups, per-mode science info), then
  the leg editor, which confirms with a single "Save" because the
  column is already known. The city-pair estimate still prefills the
  editor's distance field; it is confirmed rather than applied
  silently.
- No drag-and-drop (owner call 2026-08-02). It was removed from both
  calculators when their item lists outgrew a reachable chip strip:
  27 transport modes ran to roughly eight screen-widths of horizontal
  scrolling and the food dataset far more. Tap was always the
  primary, accessible path anyway — drag had no VoiceOver or
  switch-control equivalent.
- Leg editor: its own From/To pair, seeded so comparable journeys
  chain without retyping (2026-09-01): within a column the origin
  defaults to the previous leg's destination (Tokyo -> Osaka -> Kobe);
  across columns, an empty column opens on the other journey's whole
  trip, and the column chasing the reference journey (the first to
  get a leg) aims at its end -- so after A enters Tokyo -> Osaka, B
  opens pre-filled Tokyo -> Osaka, and once B detours (Tokyo ->
  Nagoya) its next leg opens on Nagoya -> Osaka. The reference
  column itself gets no destination seed (gated, owner call
  2026-09-01): its end is the destination, so a finished journey is
  never pulled toward the other side's intermediate stop.
  Suggestions only; every field stays editable. Then a
  numeric km field (rejects negative/NaN, always editable, prefill
  labelled as an estimate), an occupancy stepper for per-vehicle modes,
  and a live CO2e preview so adding a passenger visibly divides the
  leg. Both entry styles work: leg-by-leg with stops, or one journey
  distance split manually across modes. Flight bands are honest per
  leg: if the leg's cities imply a different DEFRA band than the air
  mode picked, the correct band is used and a note says so, so a short
  hop can never be priced as long-haul.
- Each column shows its total as a CO2e amount with the info glyph
  (opens a plain-language definition of the unit) and a magnitude bar
  scaled to the worse column, with the lower one highlighted.
- Verdict gate: a gap under 20% (`verdictMinPercent`) shows "No winner
  here" with the reason in place of a winner, and offers no banking. The
  gate does not apply when both columns use one shared mode. Two columns
  whose distances differ by more than 2x (`sameTripMaxRatio`) add a note
  that the trips are not the same length, with or without a verdict.
- Result panel: "Option A emits N CO2e less than Option B (P% lower)"
  — never "saves" (data-review copy rule). The options are named by
  column, plus the item when the column holds only one; the banked action still carries a full description
  ("Train + Bus"). Plus the Phase 6 tree equivalency,
  the electric-car grid / private-jet radiative-forcing / active-mode
  basis notes, and a "Log {greener} as a choice I took today" button
  (reworded 2026-09-01 from "I chose {greener}") that banks the
  avoided emissions (worse minus chosen) as a real transport action
  (Phase 8.6): it creates a user `customActions` template and logs it
  through the standard action transaction (points from `co2^0.4`,
  neutral multipliers). No caps — users are isolated (scoring design
  decision). Until both columns hold something, the panel reads "Build
  both options to compare them".
- Both columns survive navigating away and back (keepAlive providers);
  they reset on app restart or after banking a choice, and nothing is
  persisted to Firestore.
- Banking a choice also shows the mascot's reaction, with the jump cheer
  in place of an ordinary gesture, and the same level and challenge
  messages as a log (see Log Action).

### Methodology & Sources (pushed within the feature)
Markdown page (8.4): scope, occupancy, radiative forcing (1.7×,
DESNZ 2025), electric-grid context, why category averages, the
coach/rail close-call caveat, and a source list derived from the
dataset so it can never drift. Tappable citations.

Banked transport choices appear in the Progress calendar like any
logged action; opening one in the day-detail sheet offers "Do this
again" (reproduce), which re-logs the same template.

## Food Calculator (`/food-calculator`)

Pushed full-screen route (Phase 8, Part 2). Educational side-by-side
meal comparison. Mirrors the transport calculator exactly (shared
`OptionColumn`, `OptionEntryCard`, `ComparisonDeltaCard`,
`Co2eAmount`), minus occupancy and cities.
Never awards points inside the tool.
- Reached from: the Explore tab (Food tile), and the "Log a Custom Food
  action" card shown in the Log Action screen's food category view.
- Links (internal Navigator pushes, not named routes): Methodology &
  Sources screen (AppBar science icon). Per-item science sheets and
  external source URLs open from info icons / tappable links. A
  sheet's calculation notes follow the app language where the item has
  a translation and fall back to English otherwise; source names and
  quotes stay as published.
- Layout: two option columns down the middle, each with its own
  "Add ingredient" button underneath, and the result panel below.
  There is no item-chip pool and no drag-and-drop: the food dataset
  is far too large for a horizontal strip of every item to be
  reachable, so the searchable picker is the only entry point
  (owner call 2026-08-02). The transport calculator matches.
- Adding an ingredient: tap "Add ingredient" under the column you are
  filling. That opens the picker -- a search field over a lazily-built
  list, grouped by food group while the query is empty and flattened
  to ranked results while searching, with per-item science info.
  Search matches EN/JA/ES names regardless of the active locale and
  ignores accents ("platano" finds Plátano). It also matches per-item
  aliases, so the concrete food finds its umbrella category:
  "carrots", "zanahoria" and "にんじん" all find Root vegetables,
  "kale" finds Cabbage & broccoli, "bacon" finds Pork. Aliases rank
  below name matches, and whole-term hits above substrings ("chips"
  finds Potatoes). Only foods a factor genuinely covers are aliased --
  "yoghurt" deliberately matches nothing rather than pointing at milk.
  A dataset invariant test fails if a new item ships without aliases. Because the column is
  known from the button, the quantity editor confirms with a single
  "Save" rather than asking "Add to A" / "Add to B". The
  editor carries serving-preset chips over an editable grams field
  (rejects negative/NaN) and a live CO2e preview of the quantity
  entered. A meal can hold as many ingredients as needed.
- Result panel: "Option A emits N CO2e less than Option B (P% lower)"
  with the Phase 6 driving (car-km) equivalency, and a "Log {column}
  as a choice I took today" button (reworded 2026-09-01) banking the
  avoided emissions as a real food action
  (Phase 8.12) through the same template + transaction path as
  transport. The options are named by column, not by an ingredient
  inside them, which read as an arbitrary pick from the list; the
  banked action still carries a full description ("Beans + Rice").
- All quantities are metric: serving presets state grams (or
  millilitres for drinks) and no display string uses oz, cups or
  pints. The imperial that remains in a few calculation notes is
  load-bearing provenance -- USDA and CarbonCloud define those
  portions in oz and tbsp, and dropping them would make the
  derivations impossible to check against the source.
  Until both columns hold something it reads "Build both options to
  compare them".
- Both columns survive navigating away and back (keepAlive providers);
  they reset on app restart or after banking a choice.
- Banking a choice also shows the mascot's reaction, with the jump cheer
  in place of an ordinary gesture, and the same level and challenge
  messages as a log (see Log Action).

### Methodology & Sources (pushed within the feature)
Markdown page (8.10): cradle-to-retail scope incl. land-use change
(not summable with the transport calculator), the mean-vs-median
explainer ("you may have seen beef = 60"), producer spread, the
no organic/local modifier rationale, and a source list derived from
the dataset so it can never drift. Tappable citations.

Banked food choices appear in the Progress calendar like any logged
action; the day-detail "Do this again" reproduce path applies to them
too.

## Home Energy Calculator (`/energy-calculator`)

Pushed full-screen route (Phase 8, Part 3). Educational side-by-side
routine comparison, same two-column shape as the other calculators
(shared `ComparisonScaffold`, `OptionEntryCard`,
`ComparisonDeltaCard`). A teaching tool, not a decision tool: it never
awards points and has no banking button (decision 8.18 --
a shorter shower has no verifiable counterfactual, and the action
library already covers the same behaviours).
- Reached from: the Explore tab (Home energy tile) -- and only there.
  It has no card in the energy category view: that grid is for actions
  that can be logged, and this calculator banks nothing (decision
  8.18).
- Links (internal Navigator pushes, not named routes): Methodology &
  Sources screen (AppBar science icon). Per-behavior science sheets
  open from the picker's info icons. A sheet's calculation notes
  follow the app language; source names and quotes stay as published.
- Layout: two option columns with an "Add" button under each and
  the result panel below. Adding opens the grouped behavior picker
  (recents on top), then a quantity editor with preset chips over an
  editable amount field (rejects zero/negative/NaN).
- Result panel: gated by decision E2 -- a verdict needs the same
  comparable group, the same carrier and a delta of at least 20%,
  otherwise it reads "No winner here" as a proper heading with the real
  reason stated underneath, in a tinted panel. The reason used to sit
  behind a "Why not?" dialog, which read as a dead end (2026-09-02).
  The option bars and the crowned total carry the category colour, as
  transport's and food's do. When a verdict passes, the grid-invariant
  multiple leads ("Option B costs 2.3x as much CO2e as Option A", decision E7),
  computed in kWh; the gram delta and a phone-charge equivalency
  (anchored on the dataset's own `phone_charge` row, electricity
  deltas only) sit beneath, over basis notes naming the 458 g CO2e/kWh
  world-average grid and the no-points rule. Zero-kWh winners (line
  drying) and mixed-carrier routine pairs fall back to the gram-delta
  sentence, which is the honest form for them.
- Both columns survive navigating away and back (keepAlive providers);
  they reset on app restart.

### Methodology & Sources (pushed within the feature)
Markdown page (8.16): operational-energy scope and the never-sum
warning, the one-global-grid-figure disclosure (458, Ember 2025, with
the regionalisation rationale), the 280 g/kWh crossover between gas
and resistance electric water heating (the UK has already crossed it),
the four-way heating hierarchy, measured-vs-rated and standby honesty notes, the lighting
bulb basis, the avoided-emissions caveat, and the ranked "Where your
energy goes" table (`EnergyRankedTable`, a standalone widget: every
row ranked by the energy of one typical use as a multiple of an
LED-hour, gas included, with the gas note underneath per PDR rule 28),
then a source list derived from the dataset. JA and ES bodies are
written natively, not translated. The ranked table is shared with the
Energy Explore screen below rather than forked, so PDR rules 26-28 stay
enforced in one widget.

## Energy Explore (`/energy-explore`)

Pushed full-screen route (decision E8). "Where your energy goes"
promoted out of the methodology page into its own surface: the ranked
table is the screen.
- Reached from: the Explore tab (Where your energy goes tile,
  `bar_chart`).
- Layout: a 2x2 grid of equally sized baseline buttons switching the
  measuring baseline (LED hour / phone charge / kettle litre / fan hour
  -- each one a dataset row with a one-unit default preset, never an
  equivalency constant, PDR rule 27), the selected one filled with the
  energy category's yellow; a baseline-aware intro; the ranked table
  with square-root-scaled bars; then the mandatory footnote saying the
  bars are distorted and the numbers are what to compare. Switching
  baseline re-expresses every electricity row instantly. Button borders
  are one width in every state, or the selected one sits 2pt taller than
  its neighbours.
- Per-row what-if sheet: tapping a row opens a bottom sheet with a
  slider over the behavior's own unit (minutes 1-60, hours 1-12, uses
  1-10, days 1-7), the resulting multiple leading over its gram figure
  (rule 26), and an animated wall of baseline icons that fills as the
  slider moves. One icon is exactly one baseline and the whole count is
  drawn -- 3,728 phone charges for ten baths -- so the sheet grows and
  scrolls. The icon size follows from how many fill a row rather than
  the other way round: ten icons make one full-width row, a hundred
  about eight rows, five hundred about twenty, interpolated in between
  on a log scale so more icons never means bigger icons. The wall
  therefore always spans the width and grows downward, and the size is
  taken from the icons on screen, not from the slider's maximum -- doing
  the latter drew every state of a row identically (a TV row topping out
  at 112 icons looked the same at 9, 56 and 112).
  Under one baseline the wall is a single icon drawn at that fraction of
  its size (half a phone charge is half an icon), floored at 8pt so a
  small fraction is still a mark. The sheet is capped at 90% of the
  screen and carries a close button: a full-height sheet left no barrier
  to tap and no way back (2026-09-02). The floor is set by
  glyph legibility, not by wall height: a wall of unidentifiable specks
  teaches nothing, so past a few thousand icons the wall runs to several
  screens and scrolls. The wall is a single Text run in the icon font
  rather than thousands of Icon widgets. A gas row carries the same
  energy multiple as any other, its grams priced on the gas factor,
  and the note explaining why those grams do not follow the ranking
  (rule 28, revised 2026-09-02).
- Degrades rather than throws: baselines absent from the loaded dataset
  lose their chip, and a missing anchor drops to grams only.
- Awards nothing, logs nothing, persists nothing (decision 8.18).

## Higher or Lower (`/quiz`)

Pushed full-screen route (decision E8). Two cards, names only: tap or
drag up the one you think produces more carbon.
- Reached from: the Explore tab (Higher or lower? tile,
  `quiz_outlined`).
- Rounds rotate at random between home energy, food and transport, and
  each round is drawn wholly from one domain. A PAIR never mixes
  domains: a serving of beef against an hour of LED light would set a
  cradle-to-retail lifecycle figure beside an operational one. The line
  above the tokens names the round's dataset and what one card of it
  measures (a use, a serving, a passenger-kilometre).
- Layout: a streak / session-best row, the question "Which produces
  more carbon?" (the same wording as the Explore tile), the round's basis line, the instruction "Tap or drag up the
  one that produces more" (above the tokens, so a 320x568 phone shows
  it in round 1 without a scroll that could land on a token), then the
  two tokens side by side, tinted with their domain's category colour
  and always the same size (`QuizTokenPair` lays both out and sets them
  to the taller one's height; an `IntrinsicHeight` mis-measured some
  titles, because a paragraph's intrinsic sizes depend on the order
  they are asked in). Each token ends in an info button, at the same
  height in both tokens (at its side after the answer, when the token
  is wide). Token text never breaks inside a word: a word
  too wide for the token shrinks the text instead (`NoWordBreak`), and
  Japanese phrases are sized to the token's real width, so a wider
  phone keeps more of them whole. Every multi-line text on the page
  goes through `PhraseText`, so no Japanese line ends on a lone
  character. HIGHER and LOWER label the zones above and below. On the
  first round of each visit an up chevron sits over each token, in the
  HIGHER label's row so nothing moves when it goes; it bobs three times then
  rests (still under reduced motion) and goes on the first drag
  or answer, and does not return after "Keep going" or "Start again".
  After the answer: the figures, the correct/wrong copy in the
  instruction's place, a "Keep going" button pinned to the foot of the
  screen, a "Ladder so far" list of the cards revealed in the current
  run, and the basis plus no-points footnotes.
- Info sheet (`QuizItemSheet`): the item's name, for a food one
  or two sentences on what it is or where it comes from (`about` in `food_items.json`, also on the food's science
  sheet and the site's calculator sources page), its type (the
  dataset's group label), the amount compared (the token's subtitle, or
  the basis line when it has none) and the round's basis note. No
  figure before the answer, since it would give the round away; after
  it, the token's figure and a "Where this number comes from" button
  that swaps to the item's science sheet. Opening it never answers.
- Interaction: a finger on either token shrinks both to their names, so
  the turn fits the space the full tokens take, or close to it when a
  name wraps. A finger on an info button shrinks nothing. Letting go
  without an answer restores both. The two tokens ride opposite ends of
  one wheel. Dragging
  either turns it -- up on the right and down on the left are the same
  motion -- so lifting one lowers the other and both swing inward along
  the arc. The tokens never rotate: they hang upright like the cabins of
  a wheel, so their text stays level. A quarter turn is the whole
  travel, and it is where a committed answer settles: both tokens on the
  centre line, one wholly above the other, widened to the page so the
  figures take fewer lines. The wheel is an ellipse, not a circle --
  its vertical radius is half a token's current height plus a gap,
  because a true circle of that width would end the turn with the two
  tokens overlapping. The drag is damped below 1:1 so it feels weighted,
  needs 0.5 rad to commit (a nudge is not an answer), and pops into
  place on `elasticOut` with a medium-impact haptic. Or tap a token: it
  answers the same way, with the same turn and haptic. A press held
  past the long-press time is a look, not a tap: letting go restores
  both tokens unanswered. To a screen
  reader each token is one button (name and amount, "Choose this one",
  a tap action, no scroll actions), and after the answer its label
  carries the figure; the verdict and the streak are announced.
  `QuizTokenPair` places the tokens in layout, so a swung token still
  takes taps, its info button included. After the answer a drag on a token scrolls the page.
- No figures until the answer is in: showing one card's multiple up
  front handed over most of the answer.
- Deck rules: each deck drops the rows it cannot rank honestly -- gas
  behaviors, whose ordering against electricity flips with the user's
  grid (rule 28); the food dataset's tier-2 rows, measured on a
  different boundary from the rest; and per-vehicle transport modes,
  whose figure is per vehicle-km rather than per passenger-km.
  Consecutive cards must differ by at least each calculator's own bar
  (20%), so a pair that displays identically is never asked; line
  drying's zero is dealable because it holds on any grid. A food pair
  must also pass `FoodCalculator.checkVerdict` on the two default
  servings, so the quiz never ranks a pair the calculator refuses
  (food PDR D16). Cards deal
  without replacement and reshuffle when the pile empties, and each
  pair goes on screen in a random order, since the second card is drawn
  against the first. The deck model (`lib/shared/domain/quiz_deck.dart`)
  is domain-generic.
- Warm-up: while the streak is under 3 (the start of every run,
  including after a miss), a round's two cards must be at least 3x
  apart; from a streak of 3 the 20% bar applies. If the deck has no
  card that far from the first, the round falls back to the 20% bar
  rather than ending the run.
- A right answer that beats the session best plays a one-second confetti
  burst (no mascot, none under reduced motion). A tie does not.
- A wrong answer ends the run: the streak and the ladder reset, and the
  session best keeps the maximum. Only that best-streak int survives
  leaving the screen (a keepAlive notifier); it does not survive an app
  restart, and nothing is logged or awarded (decision 8.18).
- Lives in `lib/features/quiz/` rather than under energy: it draws on
  all three datasets equally, and only started in `energy` because
  energy was the first deck it had.

## Fact Pairs (`/fact-pairs`)

Pushed full-screen route. A memory game over facts from across the app:
turn one card at a time to match each fact's clue (what the figure
measures, such as "Share of world CO2 from aviation") to its key figure.
Decisions in `PDR_FACT_GAMES.md`.
- Reached from: the Explore tab (Fact pairs tile, `style`).
- Pool: eco-facts whose date is in `unlockedFactDates` or
  `viewedFactDates` (the inbox's rule), one per `dayOfYear`, with a key
  figure (unread facts count, so a match can show a fact the user
  skipped); every SDG goal and library action with a key figure, since
  their screens are open to all; and discovered Eco-Dex entries with a
  key figure. A fact with no clue is left out. Sources take turns, so no two cards in a row on the deal
  come from one source while another has facts left.
- Board: 6 pairs (3 x 4) from 6 distinct figures, 3 pairs (3 x 2) from 3
  to 5. Never two equal figures on one board, compared on `keyFigureEn`
  because JA and ES can write one value two ways. Three columns at text
  scale 1.0, two taller ones above it. Cards are a little taller than
  wide, so the free number row does not shrink the text. Faces keep the user's text size
  and wrap between words, never inside one: a word or JA figure run
  wider than the face scales that face down instead. JA figures break
  only after 万/億/兆 before a digit, at a space, or before a unit word
  of two or more characters (1万 / 5,400 / リットル).
- Layout: the rule line, a wrapping status row (pairs found, moves),
  the grid, and the no-points footnote. A face-down back tells the two
  kinds apart: a clue shows `?` on `primary`, a figure `!` on `tertiary`.
  A card turned before fades to that colour's container. Face up shows
  the text on `surfaceContainerHigh` (figures in bold tertiary).
  Matched is `outline` text on `surfaceContainerLow`, with the pair's
  number in solving order in the corner. The text always leaves the
  corner's row free.
- Interaction: tap to turn (a 3D flip, none under reduced motion). One
  unmatched card shows at a time: each new card is compared with it, and
  a miss covers the old card and leaves the new one up for the next tap.
  Every comparison counts as a move. A match
  opens the fact in full over the board, so it never depends on
  scrolling: an eco-fact's text and source, an SDG goal's whole
  description (both in the info sheet), an action's info sheet
  (`ActionScienceBottomSheet`) or the Eco-Dex entry's sheet
  (`EcoDexEntrySheet`), the same sheets Fact recall opens. Tapping a
  matched card opens its fact again. The last match opens no sheet:
  it scrolls the finish panel (move count and "Play again") into view
  and plays the win celebration (`MascotCheer`: confetti, and
  the mascot rising from the bottom edge to smile, then sinking back;
  no confetti or slide under reduced motion). Screen readers
  hear each turned card, then "Pair found" or "Not a pair", in one
  announcement, plus the finish line on the last match and the new
  board's pair count after Play again. A face-down card's label says
  whether it is a question or an answer, and whether it was already seen.
- Locked until 5 Eco-Dex entries are discovered: a centred lock, a
  line saying the game opens once enough Eco-Dex entries are
  discovered, the progress count and an "Open the Eco-Dex" button
  (Progress, Eco-Dex tab). The Explore tile shows the same count and a
  lock. The locked view and pool are shared by the fact games.
- The board is widget state: a pool reload keeps it, a locale change
  deals a new one. Awards nothing and persists nothing; no best score,
  since board sizes differ. Analytics: `fact_pairs_opened`,
  `fact_pairs_finished {pairs, moves}`.
- Lives in `lib/features/fact_games/`.

## Fact Recall (`/fact-recall`)

Pushed full-screen route. A quiz over facts from across the app and the
calculators: each question blanks a fact's key figure and offers three
figures.
- Reached from: the Explore tab (Fact recall tile, `psychology_outlined`).
- Pool and lock: the same pool as Fact pairs plus the calculator
  comparisons, which every user gets; locked until 10 Eco-Dex entries
  are discovered (shared locked view). A round asks up to 5 facts with
  distinct figures, taking sources in turn (eco-facts, SDG goals,
  action info, Eco-Dex entries, and the calculator comparisons as one
  source, in a shuffled order) so no two questions in a row come from
  one source while another has facts left; "Play again" asks facts the
  last round left out first.
- Calculator comparisons: a curated set in `calculator_facts.dart`, each
  two items on one basis (food per 100 g or 100 ml, transport per
  passenger-km, with a car at one occupant and said to be driven alone,
  energy per unit of electricity, where the grid factor cancels), drawn
  from Higher or Lower's deck items plus those cars. The multiple is
  computed from the data at runtime: "N times" with one decimal under
  10x, whole above, and a whole percentage more under 2x. The sentence
  is per comparison in the ARB files; the title is the calculator's
  name. A comparison whose data no longer fits its sentence drops out.
- Decoys: a calculator comparison's decoys are always its own figure
  scaled (below), since another fact's multiple could sit too close.
  Other facts take two other facts' real key figures in the answer's exact
  format where there are any, drawn from every playable fact (locked
  ones too; a decoy is a bare number with no title). Otherwise the
  answer's own numbers scaled (a quarter, half, double, four times,
  rounded to two significant figures, at least 1.8x apart), so a range
  gets ranges; the answer then sits low, middle or high. Scaling never
  drops a multiple to 1x or below (a comparison's to below 2x, a
  format its answer never takes; a comparison also scales by 1.5x and
  2.25x, at least 1.4x apart, so its answer can still sit in the
  middle), takes a share past 100% (a
  comparison's "N% more" may pass it), or puts a number below 1 before a
  scale word ("0,9 billones"); in English 1,000 of a scale word carries
  up ("1.8 billion"). Otherwise real figures in the
  answer's unit or its family (mass, time, money and so on). A decoy is
  never a figure the blanked text already states whole ("20 °C" in the
  text does not rule out "20 times"), and the answer is never the only
  one written differently.
- Layout: the rule line, a wrapping status row (question N of 5,
  score), the question card (title, then the text with a blank; after
  an answer the full text with the figure in bold primary) and the
  no-points footnote, scrolling. A panel pinned at the bottom holds the
  result line ("Right!" or "Not this time. It's X."; after a wrong
  answer an "Explore this fact" link beneath it), the three answers
  and Next, so they never leave the screen; Next is always there,
  disabled until the question is answered, and the answers scroll inside
  the panel only past 45% of the screen height. Card text wraps between
  words; a word too wide for a line at large text shrinks the text
  instead, and JA figures and the blank never split.
- Interaction: one tap answers and locks the three; the right answer
  turns `tertiaryContainer` with a check, a wrong choice
  `errorContainer` with a cross. Next scrolls the body back to the top.
  "Explore this fact" shows the fact in full in the same sheet a Fact
  pairs match opens (eco-fact with its source, SDG goal, action info,
  Eco-Dex entry), over the round; a calculator comparison instead
  pushes its calculator (`/food-calculator`, `/transport-calculator`,
  `/energy-calculator`). Closing the sheet or Back returns to the same
  question.
  After the last question "See score" replaces the body with the score
  and "Play again"; a perfect round also plays the win celebration
  (see Fact Pairs). Screen readers hear the card as one label (the
  blank read as "blank"), the verdict on each answer, the new question
  after Next and the score at the end.
- The round is widget state: a pool reload keeps the question, a locale
  change deals a new round from question 1. Awards nothing and persists
  nothing. Analytics: `fact_recall_opened`, `fact_recall_finished
  {questions, correct}` on the last answer.
- Lives in `lib/features/fact_games/`.

## Tab 3 — Profile (`/profile`)

User stats (level, streak, CO2 saved, total actions) and evolution
stage.
- Links: `/profile/settings`, `/home/mascot`, `/progress?tab=ecodex`
- Functionality: settings gear in app bar, My Goal card under the level
  card (the user's personal sustainability goal or a set-goal prompt;
  tap opens the goal picker sheet, where a custom goal has at most
  80 characters, or 40 in Japanese, so that it fits the mascot's
  bubble), a "Your mascot" row under it (pets icon, the mascot's name,
  pushes the Mascot screen; hidden while the user has no mascot),
  sign-out button (asks for confirmation first), stat
  cards, Eco-Dex preview card (up to 3 most recent discoveries + "+N
  more" chip and a "X / Y discovered" counter; thumbnail tap opens
  the entry fact sheet, card tap deep-links to the Eco-Dex segment
  on the Progress tab).

### Settings (`/profile/settings`)
Settings hub.
- Reached from: the gear in the Home app bar and the gear in the
  Profile app bar.
- Links:
  - `/profile/settings/language`
  - `/profile/settings/reminders` (Manage reminders)
  - `/profile/settings/account`
  - `/profile/settings/feedback` (Send Feedback)
  - `/profile/settings/about`
- Functionality: Manage reminders tile (see below), language selector, theme picker, "Replay
  walkthrough" tile under Support (confirm dialog, then clears the
  user's `settings.walkthroughFound` and opens Home so the tour starts
  straight away), "Your mascot's bed time" row (asks for the start, then the end; the same
  time twice means that the mascot never goes to bed), haptics switch, analytics toggle, section tiles.
- Notifications section, at the top, two fixed tiles:
  - Manage reminders: opens Reminders. Its subtitle reads "Notifications
    are blocked" while a reminder switch is on but the OS blocks them
    (not while the OS has yet to ask the user).
  - Notification style: opens the OS notification settings for Seed,
    where sound, vibration and banners are set (per channel on Android:
    "Daily challenge reminder" and "Action reminders").

### Reminders (`.../settings/reminders`)
- Reached from: Manage reminders in Settings, and the Manage button on
  the action-reminder limit snackbar. The daily reminder part is also
  in a sheet from the bell on the Home daily challenge card.
- Links: none
- Functionality:
  - Daily challenge reminder toggle (on by default) and a reminder-time
    tile (system time picker, default 18:00, disabled while the toggle
    is off). One local notification a day nudges the user to complete
    the daily challenge that unlocks the eco-fact; its body is the
    teaser question of that day's fact. A second line warns of garden
    plants that lose a stage within two days. Once today's challenge is
    done, today's reminder is dropped. The app asks the OS for
    notification permission after a completed daily challenge, unless
    the OS already has an answer. A refusal there leaves the toggle on,
    because the setting belongs to the account and not to the device.
  - Action reminders toggle, a line explaining the bell and the limit
    of 10, then one tile per action reminder sorted by action name
    (action icon, name, days, time and last day; a tap opens the
    reminder sheet to edit or delete it, even while the toggle is off),
    or an empty state. Reminders are set from the bell on an action
    card, and saving the first one switches the toggle on once the OS
    allows notifications.
  - Turning a toggle on requests OS notification permission; a refusal
    leaves it off and shows a snackbar with an "Open settings" action.
    While a toggle is on but the OS blocks notifications, a red
    "Notifications are blocked" tile leads the screen, rechecked on
    every resume. It does not show while the OS has yet to ask the
    user.
- Reminder queue: one-shot notifications for the next fortnight,
  refreshed on every app open, on resume and whenever a setting, the
  challenge or today's logs change, so they stop after two weeks away.
  A refresh replaces the pending notifications and removes from the
  tray only the reminders of earlier days. It skips the OS calls when
  the queue is unchanged, or while the settings or action library fail
  to load. A sign-out clears the whole tray.
  iOS holds 64 pending notifications per app: the 14 daily
  challenge reminders come first and action reminders take the rest,
  soonest first, which covers about five days with all ten set for
  every day.

### Language Settings (`.../settings/language`)
- Links: none
- Functionality: English / Spanish / Japanese tiles, live app switching.
  A pick applies to this device and the account (and, on Android 13+,
  the system per-app language, which also follows the account's
  language at sign-in unless an OS-side change is active). The language
  shown is the device language until a pick. A pick is sticky: changing
  the phone's language afterwards does not change the app's. The one
  exception is the Android 13+ per-app language, which the app itself
  sets and so follows when the user edits it in system settings.
  Signing out keeps the language on screen.

### Account Settings (`.../settings/account`)
- Links: `/login` (on account deletion)
- Functionality: profile section (display name dialog, My Goal picker
  sheet with presets + free text), change email dialog, change password
  dialog, "Download My Data" (shares a JSON export of the user doc and
  its subcollections through the system share sheet), delete account
  dialog with re-authentication.

### About (`.../settings/about`)
- Links:
  - `/privacy` (canonical legal route)
  - `/terms` (canonical legal route)
  - External: licenses page (system)
  - External: Sources page on the website (actions and Eco-Facts), in
    the app language
  - External: UN SDG icon guidelines (UNIC Tokyo page in JA)
- Functionality: app version, privacy/terms tiles, licenses button,
  Sources tile, SDG acknowledgement, SDG icons credit tile.

### Feedback (`.../settings/feedback`)
- Functionality: structured form with category chips (Bug / Feature /
  General), description text field, app+device metadata footer. Submit
  launches the user's mail client with a pre-populated `mailto:` URI
  (subject prefixed by category, body bundles description + metadata),
  then pops back with a confirmation SnackBar.

### Privacy Policy (`/privacy`)
Canonical legal document route. Accessible while unauthenticated so the
register screen can link to it. Wraps `LegalDocumentScreen`.

### Terms of Service (`/terms`)
Canonical legal document route. Accessible while unauthenticated so the
register screen can link to it. Wraps `LegalDocumentScreen`.

### Legal Document (internal)
Reusable template for legal docs — title, sections, last-updated date.
Not routable directly.
The same content is published at https://seedahabit.com/privacy,
/terms and /delete-account for the store listings; see the Legal Pages
section of `DEPLOYMENT_STRATEGY.md` for the rebuild command.

## Route Reference

An address that matches no route shows a "not found" screen with a button
to `/home`.

Exposed via the `appRoutes` singleton (`lib/app/router.dart`).
All values are full paths suitable for `context.push` / `context.go`.

| Member                    | Path                              |
|---------------------------|-----------------------------------|
| `splash`                  | `/`                               |
| `login`                   | `/login`                          |
| `register`                | `/register`                       |
| `privacy`                 | `/privacy`                        |
| `terms`                   | `/terms`                          |
| `emailVerification`       | `/verify-email`                   |
| `mascotSelection`         | `/mascot-selection`               |
| `actionLog`               | `/log-action`                     |
| `transportCalculator`     | `/transport-calculator`           |
| `foodCalculator`          | `/food-calculator`                |
| `energyCalculator`        | `/energy-calculator`              |
| `energyExplore`           | `/energy-explore`                 |
| `quiz`                    | `/quiz`                           |
| `factPairs`               | `/fact-pairs`                     |
| `factRecall`              | `/fact-recall`                    |
| `home`                    | `/home`                           |
| `progress`                | `/progress`                       |
| `explore`                 | `/explore`                        |
| `profile`                 | `/profile`                        |
| `mascot`                  | `/home/mascot`                    |
| `garden`                  | `/explore/garden`                 |
| `gardenPlanting(kind)`    | `/explore/garden?plant={kind}`    |
| `gardenShop`              | `/explore/garden/shop`            |
| `gardenSeed(kind)`        | `/explore/garden/shop/seed/{kind}` |
| `mascotLab` (debug only)  | `/home/mascot/lab`                |
| `dailyFact`               | `/home/daily-fact`                |
| `challenges`              | `/home/challenges`                |
| `sdgDetail(n)`            | `/home/sdg/{n}`                   |
| `dailyFactDetail(key)`    | `/home/daily-fact/{key}`          |
| `actionHistory` (debug)   | `/progress/history`               |
| `settings`                | `/profile/settings`               |
| `settingsLanguage`        | `/profile/settings/language`      |
| `settingsReminders`       | `/profile/settings/reminders`     |
| `settingsAccount`         | `/profile/settings/account`       |
| `settingsAbout`           | `/profile/settings/about`         |
| `settingsFeedback`        | `/profile/settings/feedback`      |
