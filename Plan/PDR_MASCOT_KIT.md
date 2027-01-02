# PDR: Mascot Kit -- 2.5D Skeleton Drawings

**Created:** 2026-12-28
**Status:** Design study, not in the app. The stills of all 12
characters (3 species, stages 1 to 4) are drawn, and the owner
approved the kit.
Animation is in progress on the smooth method (K31). `Walker` in
`smooth.dart` computes the walk, wave, jump and dance of stages 2 to 4.
It also computes the hop, greeting, jump and dance of stage 1. The kit
also has a skip, 18 gestures, a sleep, routines (hatch, evolve, idle and
follow), drawn effects and garden work with held tools (section 4). The
port has not started. Open faults are in section 5.1.
**Purpose:** Post-design review (DOCUMENT_TYPES 4a). The standing
rules for a mascot that is drawn from a 3D skeleton and shown from any
side, the reasons for them, and the one open list for the work that
follows.
**Companion docs:** [PDR_MASCOT_REDESIGN.md](./PDR_MASCOT_REDESIGN.md)
(the app mascots, generation v3, and the form of each stage in its
section 5.3).
**Not held here:** bone lengths, joint limits, pose names and the
helper list live in
[design_notes.md](../concept_art/mascot_kit/design_notes.md). The
light direction lives in `lightDir` in
[kit.dart](../concept_art/mascot_kit/kit.dart). The motion values of
each stage live in `gaits` in
[smooth.dart](../concept_art/mascot_kit/smooth.dart). The `Gesture` enum
in [gestures.dart](../concept_art/mascot_kit/gestures.dart) is the authority
for the table in section 4.1. Stage names and
level thresholds live in `data/app/mascot_species.json`.

---

## 1. Why this exists

The app draws each mascot from the front only. The garden needs a
mascot that walks in a circle, so each view of the body must be
correct. A style study produced a look that the owner likes: a
three-quarter view, a hard-edged shade and an ink line. The study also
showed that the app mascots were better at physics: what is visible,
what covers what, where the light is. This kit keeps the new look and
takes the physics from the app.

The kit is in `concept_art/mascot_kit/`. It is design code. It is not
imported by `lib/`. The analyzer checks it with the rules of the app.

## 2. Standing rules

Rule ids are permanent. The groups set the order, and the numbers have
gaps.

### Judge and process

- **K19. The owner is the judge.** The owner judges motion at speed.
  Agent checks and still frames find faults, but they approve nothing. A
  blind test, side by side with the app and without names, settles a
  motion question.
- **K21. Design before motion.** Films are allowed for all stages. A film
  of a stage whose stills the owner has not approved is a study, and it
  approves nothing. Change an approved drawing only for a named fault,
  because more rounds add code and make it worse.
- **K30. Check with facts.** Test the draw order, the joints and the
  colours at many yaws, between the sheet views also. Measure a small part
  alone, because the change of the body hides its fault. A report is not a
  check, so look at enlarged crops before a sheet goes to the owner.
- **K18. Pure white background** for each sheet and film. No scenery.
- **K17. Tone.** Warm and cute, never sad, guilty or accusing. No design
  that reads as a stereotype of a people.

### Design

- **K1. The app mascot is the baseline.** For shape, proportion, draw
  order and light, look first at the app painter and at
  `test/features/mascot/presentation/drawn/goldens/cast_line_up.png`.
  Depart from the app only for a stated reason. Each stage looks like
  growth from the stage before.
- **K2. One pose, each view.** A pose is a set of joint angles on a
  skeleton with fixed bone lengths. The view is only a yaw. Never correct
  one view by hand. Correct the skeleton or the rule.
- **K3. Draw only what the camera can see.** The camera is slightly above
  the character and never below it (`pitch` in `kit.dart`). A level fungi
  cap shows no gills, because they make it look flat. The cap tips from
  stage 2 (`Pose.tip`). At stages 3 and 4 a cap that tips back shows the
  gills, and they grow from zero by geometry. A cap that tips to the viewer
  shows none.
- **K4. Similar volume,** in sheets and in films. The body areas in one
  stage are almost equal, and the volume tests in `skeleton_test.dart`
  hold the limit. Volume wins over equal height, so one scale applies to a
  whole stage, also in stage 2 films. The outline weight does not follow
  the size of a character.
- **K6. The body covers the arm roots.** The shoulder joint is inside the
  body surface, with no gap and no second line beside the outline. Only
  the near arm goes in front, in the side views. In a front view an arm
  goes in front only when it crosses the body. A gesture can put one arm,
  also the far one, before the body and the cap (`Pose.ahead`).
- **K7. A far arm that shows too little slides behind the body**
  (`_leastArm` in `kit.dart`). It does not vanish in one step.
- **K8. The body covers the top of each foot,** at least about one third.
  In the walk view both feet stay in view most of the time, but not at
  every angle. The test `both feet show in the walk view` holds the limit.
  A foot that vanishes on each step reads as a heavy plod (owner verdict).
  This rule comes before stride width, but never change the step speed to
  achieve it.
- **K9. Joints bend one way.** The elbow bends to the front, or up when
  the arm is lifted. Each joint has a limit, and `solve` clamps to it.
- **K10. Weight.** The body rests on the leg that reaches down most. That
  foot is flat and stays on the ground with no visible slide, so the
  travel of the body matches the steps. The slide tests in
  `smooth_test.dart` hold the limit.
- **K11. One hand design and one foot design** for each character, in each
  view. The hand is a round hand, a flat pointed coral fin (confirmed by
  the owner), or a twig with a leaf. No thumb and no mitten. Arms do not
  meet or hold each other. In `pointWink` the arm comes straight at the
  viewer and gets wider to a plain round end (`_drawPoint`, owner decision).
- **K16. The face is the app face.** The eye construction comes from
  `FacePainter`. The fungi face is on the stem, never on the cap. The
  wave, the stage 1 greeting, the air part of the jump and the dance use
  the happy face: closed arch eyes, an open mouth and blush lines. In each
  stage, the eye width of the seed and the fungi keeps the app's
  proportion to the coral eye (`Face.eye`, owner decision). With one film
  scale, any other proportion shows as unequal eyes.

### Light

- **K13. One light, fixed to the camera** at the upper left. `lightDir`
  controls body shade, limb tone, cast shade, sheen and line weight. Draw
  the other side from its own yaw. Never flip a drawing, because a flip
  moves the light, the eye glints and any letters to the wrong side. Draw
  no shade on the ground, because the app has none.
- **K14. One sheen on a plain rounded form,** small and at the upper left,
  as in the app. A form with surface marks that show the curve gets none.
  A form gets none when another part covers the place of the sheen.

### Turn

- **K23. All parts that grow from the body turn with it,** at different
  depths. One part that stays flat makes the whole character look flat. No
  view puts leaves, branches or crown parts in one line or in a stack.
- **K24. Marks narrow and fade at the edge.** No mark appears or
  disappears while it still has a visible width. This includes the eyes of
  the companions (`eyesAt`). Leave out detail that is
  too small for the film, because it flickers (`_thin` in `fungi.dart`,
  `_thinFlower` in `seed4.dart`).
- **K25. The back has a few quiet marks** in the shade colour of the body,
  and the front has none. As one mark goes out at one side, another comes
  in at the other side.
- **K27. A companion (the bird or a fish) moves by itself.** It never
  slides on the body and never waddles, and it follows a walk late. The
  bird leaves before the first step and lands before the wave.
- **K39. Ground parts belong to a place.** They are the sea grass, the
  baby mushrooms and the threads. They sink into the
  ground before a walk, and the mascot starts when they are gone. They grow
  again, one after the other, when the mascot is at rest (`Pose.ground`, owner
  decision). They stay up when the mascot stays on its spot (K48).

### Motion

- **K31. Compute a pose for each frame.** Motion is continuous. Do not
  hold a drawing for several frames.
- **K32. The walk of stages 2 to 4 is a waddle. Stage 1 hops.** The body
  leans, sways, squashes and bounces with the steps, and the hips shift
  over the support foot. The stage 2 values come from the app (K1).
- **K33. The body turns into the direction of travel.** The mascot walks
  in three-quarter view. It turns to the viewer to wave. It rests in
  three-quarter view.
- **K34. Something always moves at rest.** The mascot breathes and blinks.
- **K35. The face changes gradually.** The eyes narrow to a line, the line
  bends to the happy arch, and the mouth opens. Do not fade between two
  faces, because two pairs of eyes show.
- **K36. The near arm lifts clear before it changes draw order.** The hand
  is outside the body outline when the arm goes from behind the body to in
  front.
- **K37. Motion shows weight.** The top parts lag behind the body. From
  stage 2, a heavier stage steps more slowly and bounces less (`gaits`).
- **K38. Actions join.** An action starts at the yaw where the last one
  stopped. No hard cut shows between two actions.

### Gestures and garden

- **K42. Heavy tops move less** (owner decision). The tree canopy (seed
  stage 4) and the mushroom caps (fungi stages 2 to 4) take a smaller share
  of the top motion in actions (`heavyTop` in `Walker`). With the full
  motion they looked as if they could fall off. The `nod` may tilt the top a
  little more than the other gestures, because the owner asked for more tilt.
  There the top moves only with the body.
- **K43. The giggle has laughing eyes (`> <`)** (owner decision).
  `Pose.laugh` jumps from the smile face to full in one or two frames
  (`_giggleSnap`). The values between look like cross brows. This is the one
  exception to K35.
- **K44. The mascot skips toward a plant that the user taps in the garden**
  (owner decision). The pattern is a step, then a hop on the same foot with
  the other knee up, then the same on the other side. The owner said that
  the skip looks happy and that the knee is fine. Stage 1 hops.
- **K45. A gesture that shows the eyes holds the rest blink back**
  (`_awake`), as the wink does (owner decision). If not, a blink can hide a
  look.
- **K46. A held object follows its holder.** It has the draw order of the
  hand, or of the face when the mouth holds it. The hand on the side of the
  bed holds the tool. For the way back, the tool changes hands behind the
  back, with no spin. Stage 1 has no hands, so it holds the tool in its
  mouth.
- **K47. The small foot stamp in the cheer stays** (owner decision).
- **K48. Companions make way before a walk and garden work** (owner
  decision). No companion jumps. In the first half second the fish swim
  behind the body to their usual places, and the bird flies over the canopy
  to its perch. At the end, they go back to where `idle` has them.
  The ground parts sink only for a walk (K39). They stay up for a gesture on
  the spot, for garden work and while the mascot stands with a tool (owner
  decision). The arms and the tool go in front of them (K50).
- **K49. The breath and the blinks have one clock.** A walk or an action
  goes on from the breath of the rest (`clock` in `Walker.at`). It does not
  start a new breath.
- **K50. The arms and the tool go in front of the ground parts** (owner
  decision). Up to a turn of 36 degrees the near ground parts go before the
  body and all arms in the drawing order. In a larger turn they go between
  the body and the near arm (`groundFirst`).

Retired: K5 (now K6), K12 (now K11), K15 and K29 (now K13), K20 (now
K30), K22 (now K21), K26 (now K23), K40 and K41 (now K19), K28 (now K46).

## 3. What we learned

- **A style without a skeleton does not hold.** Hand-placed limbs gave
  arms that bent backward, shoulders that left the body and a light
  that changed from drawing to drawing. Each repair made a new fault.
  The skeleton removed these fault classes at once.
- **A general depth sort is harder than the app trick.** A sort put
  the arms in front of the body in the front view and showed each
  shoulder joint. K6 is simpler and looks better.
- **Agent verdicts mislead** (K19). In a game of designers against a
  detective agent, the score stayed flat while the look got worse. The
  detective never asked for volume and advised less shade, which is the
  opposite of what the owner wants. A persona panel gave opinions, not a
  verdict. In its blind test, six of eight agents preferred the app stills.
  - For the app: closed happy eyes and a thicker outline.
  - For the kit: the coral crown at stages 3 and 4, and the cap spots.
- **Reused held drawings lost to the app** (K31). An earlier lesson said that
  fewer, plainly reused drawings read better. The films of walk, wave,
  jump and dance tried this for all 4 stages. The owner played them and
  judged them worse than the app. The code showed these causes:
  - The walk changed 4 times per second, against 24 in the app.
  - The body had no lean, squash, bounce or sway.
  - The cadence was 2 steps per second, against about 3.9 in the app.
  - Nothing moved at rest, the face snapped between states, and the
    actions cut hard.
- **Smooth motion with the kit legs won the blind test** (K31, K32). The
  test at stage 2 compared 4 versions: held drawings, smooth with the kit
  legs, smooth with short paddle feet as in the app, and the app. The
  owner chose smooth with the kit legs. In the three-quarter view the
  owner could not tell the paddle feet from the kit legs, so the paddle
  feet were dropped.
- **A turn into the direction of travel looks better** (K33). The app mascot
  faces the viewer while it walks. The owner compared both walks and
  said that the one that turns "looks way better".
- **An arm vanishes in a turn** when its hand is inside the body outline at
  the change of order (K36).
- **Visible gills at rest made the cap look flat,** so the owner rejected
  them (K3).
- **A stage must look like growth from the stage before** (K1). The first
  caps of fungi stages 3 and 4 were flat discs far above the face, too
  different from the bell of stage 2. They are now lower and more domed.
- **A partial turn looks worse than its parts,** because the parts that do
  not turn look flat (K23).
- **Turn faults pass the usual checks,** because the app goldens showed only
  the front (K30).

## 4. How to work with the kit

Run each command from the repo root. CI runs `skeleton_test.dart`,
`smooth_test.dart` and `joins_test.dart`. The commands that write a film or a
picture with labels need macOS: `harness.dart` uses a system font and the
Homebrew `ffmpeg`.

- Look at one character and play its gestures on a phone or a simulator:
  `flutter run -t concept_art/mascot_kit/lab.dart`
- Check the skeleton and the light:
  `flutter test --no-pub concept_art/mascot_kit/skeleton_test.dart`
- Render named drawings to `table.png`:
  `flutter test --no-pub --dart-define=SHOW=seed:rest,front
  concept_art/mascot_kit/table_test.dart`
- Check the smooth motion (foot slide, feet at a contact, near arm, path,
  squash, joins between actions), the gestures, the sleep, the skip and the
  garden work:
  `flutter test --no-pub concept_art/mascot_kit/smooth_test.dart`.
  Add `--dart-define=OUT=<folder>` to write the frames as images.
- Check that nothing jumps where one motion joins the next, from any turn and
  with the companions away:
  `flutter test --no-pub concept_art/mascot_kit/joins_test.dart`
- Render the films of the held drawings in `actions.dart`:
  `flutter test --no-pub concept_art/mascot_kit/film_test.dart`.
  It writes `film_stage1.mp4` to `film_stage4.mp4`. The smooth method
  supersedes these four films.
- Test an outline weight: add `--dart-define=LINE=110` to a render
  command for a weight of 1.1.

To add a named drawing, add its pose to `castPoses` in `kit.dart`.
Computed motion lives in `Walker` in `smooth.dart`. With `acts: true` it
adds the jump and the dance after the wave. To add a character, write one
file with a `Skel` and a draw function, as `seed.dart` does. The review
sheets are `sheet.png` (11 poses), `rotation.png` (rest at 8 yaws) and
`rotation_walk.png` (walk contact at 8 yaws).

### 4.1 The gesture layer

- A `Move` makes a pose from a pose and a progress of 0 to 1. A `Gesture`
  holds its move, its seconds and its limits (`kind`, `firstStage`).
- `playGesture` is the entry point. It gives the pose and the place of the
  body on the ground. At progress 0 and 1 the pose is exactly the rest pose.
- `fitMove` fits the move to the character and the stage. It scales the
  arms, the top, the roll and the squash. It puts the feet back on their
  places. At stage 1 the body rolls, so it also gives a new body place.
- `finish` runs after the fit. It is for a part that must meet another part,
  such as a fish and a cheek.
- `playGesture` does not refuse a move that does not fit the character. The
  caller must check `Gesture.fits`.

| Gesture | Character | First stage | Seconds |
|---|---|---|---|
| `nod` | all | 1 | 1.5 |
| `lookAround` | all | 1 | 4.2 |
| `giggle` | all | 2 | 2.4 |
| `wink` | all | 3 | 3 |
| `yawn` | all | 1 | 2.9 |
| `nuzzle` | all | 1 | 2.8 |
| `cheer` | all | 1 | 2.5 |
| `hum` | all | 2 | 4.8 |
| `proud` | all | 1 | 3.6 |
| `sparkle` | all | 1 | 3 |
| `rustle` | seed | 1 | 3 |
| `sporePuff` | fungi | 2 | 3.2 |
| `fishDart` | coral | 3 | 3.2 |
| `perch` | seed | 4 | 4.4 |
| `kiss` | coral | 3 | 4 |
| `hatTip` | fungi | 2 | 3 |
| `pointWink` | all | 3 | 3 |
| `wave` | all | 1 | 2.4 |

`perch`, `kiss`, `hatTip` and `pointWink` are the owner's own ideas. The app
has them too.

The `nod` is mostly a tilt: down, back, then down again, with only a small
squash (owner decision).

The `wave` turns the body to the viewer and swings one hand. Stage 1 has no
hand, so it rocks.

The sleep is not a `Gesture`. `playSleep` has a way in, a loop and a way out:

- With `asleep` set to infinity, the loop has no end, so the mascot can sleep
  all night.
- To wake it `since` seconds after the start, set `asleep` to
  `since - sleepIn`. This works at any moment and the pose does not jump.
- The body starts to wake immediately, and the "Zzz" fades
  (`Pose.snoozeOut`, owner decision).

`inHammock(pose, share)` puts the sleeper in the hammock of the app. `share`
goes from 0 on the grass to 1 in the cloth:

- The body turns to the viewer and the face looks a little up, so the rim
  leaves the eyes free.
- From `share` 0.5 on, the legs, the ground parts and the companions are away.
  The shoulders go in, so the body hides the arms.
- Stages 3 and 4 are smaller there (`Skel.bedSize`), to fit between the posts.
- `crowns` in `cast.dart` draws only the cap or the canopy, to go over the
  rope.

`toBed(walker, sleeper, at)` gives the whole way to bed, 2.1 seconds long
(owner decision). The mascot yawns with its arms up and hops in. In the hop its
arms fold in behind its body, so no arm shows past a post. Run `at` backwards to
get out.

### 4.2 Face values in `Pose`

The values go from 0 to 1, unless the table says more.

| Value | Effect |
|---|---|
| `blink` | Closes both eyes |
| `smile` | Rest face to happy face |
| `gaze` | Moves the eyes, x right and y down, each -1 to 1 |
| `faceUp` | Moves the whole face up, in body units, below 0 for down |
| `glad` | Happy arch eyes, mouth unchanged |
| `laugh` | Happy face at 0.5, `> <` eyes at 1 (K43) |
| `wow` | Larger eyes and a round mouth |
| `yawn` | Makes the round mouth tall and large |
| `wink` | 1 closes the eye on the right of the screen, -1 the other |
| `sparkle` | Star lights in the eyes, which stay open in a smile |
| `grin` | Open happy mouth, eyes unchanged |
| `blush` | Redder cheeks |
| `blushR`, `blushL` | One redder cheek |

### 4.3 Effects (`effects.dart`)

Each effect follows a progress in the pose. At 0 and 1 it draws nothing.

| Effect | Progress | Driven by |
|---|---|---|
| Notes | `tune` | `hum` |
| Gold stars | `stars` | `sparkle` |
| Gold light with rays, behind the body | `glow` | `proud` |
| "Zzz" | `snooze` | `playSleep` |
| Notes of the bird | `Free.song` | `perch` |
| Heart of a fish | `Free.song` | `kiss` |
| Leaves | `quirk` | `rustle` |
| Spores | `quirk` | `sporePuff` |
| Star at the hand | `Ahead.glint` | `pointWink` |

The character files draw the leaves and the spores. `kit.dart` draws the star
at the hand.

### 4.4 Companions on their own way

`Pose.free` gives each companion a place in body space and a turn (`Free`).
Its depth gives the draw order. With null, each companion is in its usual
place. These use it:

- `fishDart`: each fish swims once round the crown.
- `perch`: the bird flies to an arm and sings.
- `kiss`: each fish swims to a cheek.
- `rustle`, seed stage 4: the bird flies in a circle round the canopy and
  comes back to its perch (owner decision).
- The routines `evolve` and `idle`.
- `makeWay`: the companions go from their places in `idle` to their usual
  places for a walk or garden work, and back at the end (K48).

### 4.5 Garden work (`garden.dart`, `tools.dart`)

- `Pose.held` (`Held`) holds the tool, its hand, its tip and the flow of the
  drops or seeds. The tools are the can and the seed pouch (`Tool`).
- `carry` gives the pose with a tool. `work` puts a `GardenAct` on it:
  `water` (2.6 s, can), `plant` (2.4 s, pouch) or `admire` (2.6 s, either
  tool). With `over` it brings the companions home (K48). Neither of them
  sinks the ground parts.
- The garden films use a scale of 0.84 (`_gardenScale` in
  `smooth_test.dart`), so that the water stays in the cell. This is a film
  value, not a rule for the app.

### 4.6 Routines (`routines.dart`)

- **Hatch** (`playHatch`, `paintHatch`): the stage 1 character comes out of
  its egg, looks round, sees the viewer and dances.
- **Evolve** (`playEvolve`, `paintEvolve`): smoke hides the change of stage.
  The new stage looks at its body and dances. Then its new companions and
  ground parts come. The glow is soft and there are no stars (owner
  decision). The dance is half as long as the hatch dance (`evolveBeats`,
  owner decision).
- **Idle** (`idle`): at rest, the bird flies across the tree and the fish
  swim.
- **Follow** (`lookTo`, `chase`, `follow`): the eyes go to the pointer first,
  and the body goes after them. Left and right turn the body. Up and down
  move the face, stretch or lower the body, and tip the top down
  (`Pose.faceUp`). The up and down motion must be as clear as the turn
  (owner verdict).

### 4.7 Outputs and process

The repository holds the code, the notes and the review sheets. The films, the
frames and the `compare/` and `panel/` folders are local outputs and are not
committed.

- Films in `compare/`:
  - Comparisons: `compare_*`, `front_*`, `walk_before_after`,
    `turn_before_after`.
  - Actions: `smooth_*`, `smooth_all_*`, `skip_*`, `skip_slow_*`.
  - Gestures and garden: `gestures_*`, `gestures2_*`, `gestures3_*`,
    `garden_*`.
  - Routines: `hatch`, `evolve`, `idle_companions`, `follow_*`. The film
    `evolve` still shows the older, longer dance.
- Stills in `panel/`:
  - Storyboards: `gestures_*`, `gestures2_*`, `garden_*`, `own_*` (the
    owner's 4 gestures, `rustle` and `nod`), `hatch`, `evolve`, `idle`,
    `follow`, `skip_strip`.
  - Sheets: `faces_*`, `tools`, `tools_turn`, `gills_tilt`, `ground_sink`,
    `line_*`.
  - Studies: `style_*`, `eye_*`, `bird_*`, `scale_before_after`.
- Encode each film for the owner with `-movflags +faststart`. `renderFilm` in
  `harness.dart` does not set this flag.
- No agent can judge motion at speed (K19, W5). Only the owner can.

## 5. Open list

This is the one live list for this workstream.

### 5.1 Known weak points

- **W2.** The stride is short. K8 is not the direct cause in the smooth
  walk. There the way to one side (`legPixels`, `_legs`) and the number of
  `steps` set the stride. This item needs a new look at speed.
- **W3.** In the held pass drawings (`p1`, `p2`) the lifted foot
  covers up to one third of the support foot.
- **W4.** The raised arm in the wave is all in shade.
- **W5.** No agent has played a film at speed. Only the owner has. All
  agent motion checks are from still frames.
- **W12.** Seed stages 3 and 4: where a twig arm passes the body
  outline, the twig and its leaf still move fast. This is the largest
  step that remains in a turn.
- **W13.** Two small steps have no known cause: stage 4 coral near
  yaw 100, and the stage 4 seed walk near yaw 87 and 267.
- **W14.** Stage 4 coral: yaw 270 is still the tightest view of the
  reef garden. The tubes are mostly hidden behind the other parts.
- **W15.** Stage 4 fungi: in the side views the baby mushrooms gather
  in front of the feet.
- **W19.** The far arm of the coral and the fungi is a stub in the walk
  view. This needs a drawing change.
- **W20.** Seed stage 3: in the front walk a foot shows at the side of
  the hem at wide steps.
- **W22.** A cap that tips to the viewer (negative `Pose.tip`) now works, and
  `hatTip` uses it. The other direction is open. Fungi stages 3 and 4, cap
  tipped back only: the gill strip has square ends at the stem edges at 10
  degrees. The rim corners are angular. The stem line has a small step at 20
  degrees.
- **W24.** The raised foot in the dance is now lower (`_danceLift` in
  `smooth.dart`), so that the body hides it less. The owner has not judged
  this yet.
- **W25.** The feet cross on the screen for 1 to 3 frames in each step of
  the walk view. The feet overlap test checks contacts only. The owner has
  not judged the crossing yet.
- **W26.** Fungi stage 1: the curl closes to a lump when the character
  faces left.
- **W27.** Seed stage 4: the trunk skirt hides most of the feet on landing.
- **W28.** Seed stage 4: in the walk the far foot is at times only a thin
  strip below the root hem.
- **W29.** The stage 4 film jumps in place when it loops, because the walk
  ends lower on the screen than it starts. The owner must decide.
- **W31.** Sleep, stage 4: the sit is hard to see.
- **W32.** `proud`: the gold rays are strong. The arms go up, not onto the
  hips.
- **W33.** The eyes move at most by `_gazeReach`, so the look down in `water`
  and `plant` is weak. The app also moves the whole face with the gaze
  (`_gazeTurn`). In the kit only `follow` and `nod` do this
  (`Pose.faceUp`). `water` and `plant` can use it too.
- **W34.** Stage 1: the can covers the mouth, and the pouch is close to one
  eye.
- **W35.** Coral: in the walk the body hides most of the can. In the change of
  hands, part of the can shows between the feet for a few frames.
- **W37.** Skip: one foot hides the other at the first landing and near the
  last step. The rear fish of coral stage 4 trails.
- **W38.** From other turns than the rest view, the tests check only the joins
  of a gesture and the order of the arms.
- **W39.** A fish seen from the front or the back is very narrow for a few
  frames. In `hum` a note passes over a coral fish.
- **W40.** Each ground part has its own ground line.
- **W41.** `idle`: the bird turns by about 108 degrees in one frame.
- **W42.** Hatch leaves a small stub of the shell. In `evolve`, slivers of the
  smoke show.
- **W43.** `follow`: the far arm partly disappears in a turn to the right.

W31, W32, W34 to W37, W39 and W41 to W43 come from a look at the films and
stills. No test holds them.

Closed, and kept here so that the ids stay permanent: W1 (near arm
step), W6 (blank backs), W7 (blossoms), W8 (canopy shade), W9 (bird),
W10 (coral crown and tube openings), W11 (baby mushrooms), W16 (films
of stage 2 only), W17 (feet overlap at a contact), W18 (level arms in a
turn), W21 (bird beak in a turn), W23 (stage 2 film scale), W30 (hand of
`pointWink`).

- W17: the feet of the walk view go almost on one line (`_narrow`), and the
  passing foot goes round the other one (`_round`). W25 holds the rest.
- W18: an arm lifts in a turn only while it changes its order (`_passes`),
  and only to a low angle (`_passLift`).
- W21: the bird still has no front drawing. It now turns past the front
  view at the top of a small arc (`_birdYaw`).
- W23: stages 2 to 4 now use one film scale (`_limbScale`). The test `stage 2
  volume in the film` holds it.
- W30: the thumb and the finger are gone (K11). The owner has not judged the
  new arm yet.

### 5.2 Next work, in order

Done: the turn test of stage 2, the stills of stages 1, 3 and 4, the
smooth motion of all stages (`Walker`, `gaits`), the skip, the gestures, the
effects, the garden work and the routines. The bird wing of seed
stage 4 now joins behind the body middle and below the eye, with a narrower
base (`_drawBird` in `seed4.dart`). The owner had said that the wing sat too
near the eye. The turn repairs and the motion lessons are in
`design_notes.md`.

1. **Repair the open faults:** W19, W20, W22, W26 to W28, W31 to W35
   and W37 to W43.
2. **Owner review** of the motion at speed, with W2, W24, W25 and W29.
3. **Persona panel** on the present kit. It gives opinions, not a verdict
   (K19).
4. **Port to the app,** on top of the home biome work. Q1 comes first.
   - The app must use the kit `Pose` in place of `MascotPose`. The kit uses
     degrees, and the app uses radians.
   - The app must call `playGesture`, not `move` alone. If not, the arms, the
     top and the feet do not fit the character.
   - `playGesture` reads its rest pose from a `Walker`, or from `over`. The app
     must pass the pose that shows now, so that a tap does not jump. This pose
     must come from `idle` or `follow`, not from a gesture that still plays.
   - A tap in a gesture needs the queue of the app. A gesture that the app cuts
     needs a fade, as `MascotPose.lerp` gives now. The kit has no such fade.
   - `follow` and `playSleep` take the same `over`. Pass the pose of `idle`, so
     that the fish and the bird start from where they are (owner decision).
   - `follow` also returns a body place. If its pose is the `over` of a gesture or
     of the sleep, add that place to the place that `playGesture` or `playSleep`
     returns.
   - For a walk, pass each pose through `makeWay`. For a garden act, pass `over`
     to `work`. Give both the pose of `idle` in each frame. If not, the bird or
     the fish jumps (K48).
   - Give `Walker.at` the clock of `idle`. If not, the breath steps at the
     start of a walk (K49).
   - The way to bed is `toBed`. The hop starts at 0.9 seconds, so the animator
     must hold the mascot in its place for the yawn before it. The way out has
     its own yawn, so do not play the `yawn` gesture too.
   - The app has the gestures `smile`, `sleepyEyes` and `grow` (the level-up
     in `mascot_cheer.dart`). The kit does not.
   - The app draws a mascot with no ground under it (`grounded: false` in
     `mascot_peek.dart`). In the kit, zeros in `Pose.ground` hide the ground
     parts.
   - The app supports reduced motion. The kit has no rule for it yet.
   - `lookAround`, `yawn` and `rustle` are longer in the kit than in the app.
   - Stage 1 needs the body place that `playGesture` returns. Without it the
     body slides when it rolls.
   - `cheer` is a gesture in the kit. In the app it is a routine that runs on
     seconds. The wave of the app is the gesture `wave`, not the wave of
     `Walker`, which is for the walk film.
   - A tap must wake the sleeping mascot (section 4.1). In the kit, only a
     timer does this.
   - The app places the mascot in the hammock, so it must do 4 things there:
     move the mascot 3 units to the right, keep `_hammockRoll` of the garden
     painter at 0.3, use the chin of the kit times `bedSize` in its
     `_mascotFoot`, and draw `crowns[who]` after the rope with the place, tilt
     and pose of the sleeper.
   - Measure the paint cost on a phone first. On a Mac with Metal the kit
     takes about 3 to 6 times the UI thread time of the app painters (5 of the
     12 characters measured). The highest value is 1.03 ms for each frame (seed,
     stage 4), against 0.17 ms.

### 5.3 Open questions for the owner

- **Q1.** Does the kit replace the app painters, or only add the views
  that the garden needs?
- **Q2.** Settled: the gills show only when the cap tips back (K3). The
  owner accepted that no pose shows them yet. This is still true, because
  `hatTip` tips the cap to the viewer.
- **Q3.** Do the companions get a skeleton? For now the fish and the
  bird are flat drawings. The bird has no front drawing, and its turn skips
  the front view (`_birdYaw`).
- **Q4.** After the 12 stage drawings, do we draw other characters
  from the earlier story board in this kit?
- **Q5.** Settled: the ground parts sink before a walk and grow again
  at rest (K39). The owner has not judged the motion at speed yet.
- **Q6.** Which outline weight? The test images show 1.0, 1.1 and 1.2.
  The owner said that the current line is nice, maybe a little thicker,
  and has not chosen a value. The default of `lineWeight` in `kit.dart`
  stays 1.0.
