# Mascot kit: design notes

The rules are in `Plan/PDR_MASCOT_KIT.md`. This file holds the values.

## Look (unchanged)

- Camera: slightly above the character and never below it (`pitch` = 0.14). No
  underside shows, except the gills of the fungi stages 3 and 4 when the cap
  tips back (`Pose.tip`).
- Shape model: the app drawing of stage 2. The kit gives volume, line, shade.
- Face: `drawEye`, `drawMouth`, `drawBlush` port the app `FacePainter`.
- Hands: round, with no thumb. In `pointWink` the arm gets wider to a round end
  (`_drawPoint`). The coral has a flat side fin
  (`ArmSpec.fin`) with a wide root and a soft pointed tip.
- Face at the edge: from turn 58 (`_faceTurn`) to 80 a mark changes to the real
  width on the surface (`Form.facing`). It goes only when it is a line
  (`_faceLine`). The front and three-quarter faces do not change.
- Happy face: `shut` and `open` together (`Pose.happy`). The eyes close into
  arches, the mouth is open and `drawBlushLines` puts 3 lines on each cheek.
  With open eyes the happy poses read almost like standing. The waves, the
  greeting of stage 1, the air part of the jump and the dance use it. The arches
  and the lines get narrow with the turn, and the lines fade near the edge.
- Line: `lineWeight` in `kit.dart` scales all outlines, and 1 is the approved
  line. The marks of the face do not follow it. `--dart-define=LINE=110` tests
  a line of 1.1. `panel/line_compare.png` shows 1.0, 1.1 and 1.2.
- Fungi: the cap is a dome. Stages 1 and 2 have no gills.
- Cap spots: `[angle, height, width, length]`, fixed on the surface.
  `Form.disc` draws a spot flat on the surface, so it gets narrow near the
  edge and thin near the top line. It fades out before it is thinner than
  about 4 film pixels (`_thin`). Each cap has a high ring of 4 to 6 spots,
  so no view has a large bare centre.

## Light (`kit.dart`)

- `lightDir` is the only light: upper left, a little toward the viewer. It
  is fixed to the camera. A turn of the body does not move it.
- `Form.shade`: the side away from the light plus the underside. It stays
  on the right of the screen.
- `limbShade(x, d)`: the tone of an arm or a foot from its place at the
  body. The shade crescent grows with no jump.
- `Form.shade(bare: true)`: for the caps. No shade is on the top line.
- Leaf: the shade half is on the side away from the light. When the leaf
  points along the light, the shade slides off one edge (`_leafLit`), and
  then it comes back on the other side.
- `castShade`: one hard shade away from the light. The arm on the body and
  the cap on the stem use it. The cap shade is under the face and the
  near arm.
- `rim`: the outline is heavier on the side away from the light.
- `Form.sheen`: only for a form with `rounded: true`. These are the seed
  and coral bodies. The place comes from `lightDir`.
- There is no ground shade, because the app has none.

## Skeleton (`kit.dart`)

- Body space (`V3`): x to the left of the character, y up, z to the face
  side. The origin is on the ground under the body centre. 1 unit is
  `Skel.size` box units: 1.52 for the seed, 1.6 for the other two. The
  body areas are then within 4 percent in the front view. The outline
  weight does not follow the size.
- `project(point, yaw, root)` gives the screen place and the depth
  (orthographic). A larger depth is nearer to the viewer.
- `Skel` holds the fixed lengths of one character (`seedSkel`,
  `coralSkel`, `fungiSkel`):

  | value | seed | coral | fungi |
  |---|---|---|---|
  | `base`, form origin height | 44 | 43 | 33 |
  | `shoulderX`, `shoulderY` | 41, 82 | 48, 62 | 36, 53 |
  | `hipX`, `hipZ` | 21, -8 | 22.5, -8 | 16.4, -6 |
  | `leg`, thigh + shin, equal | 54 | 58 | 42 |
  | upper arm, forearm (`ArmSpec`) | 15.5, 15.5 | 13, 13 | 11, 11 |
  | arm half width: root, middle, hand | 6.4, 6.7, 8.7 | fin: 11 at the root, 2.8 at the tip | 5.3, 5.6, 7.3 |
  | foot oval (`foot`) | 33 x 25.5 | 28 x 21.5 | 25 x 19 |

  The shoulder is inside the body surface, so the arm grows out of it.
- `Pose` holds joint angles in degrees, not screen angles:
  - `ArmPose(swing, lift, bend)`: forward swing, lift to the side, elbow.
  - `LegPose(swing:, knee:, cross:)`: forward swing of the hip, knee bend,
    angle of the leg to the body middle. A leg that stands has a knee bend
    of `standKnee` (90). More bend lifts the foot. Less bend makes the leg
    long, so a long step does not lower the body much.
  - `yaw`, `lean` (forward), `roll` (sideways), `sway` (lag of the top
    part), `shut`, `open`.
  - `blink`, `smile`: 0 to 1, the same faces in between, for motion only.
  - `gaze`: x and y from -1 to 1, right and down are positive.
  - `glad`, `wow`, `blush`: 0 to 1. Happy eyes with the closed mouth, the round
    mouth with larger eyes, the redder blush.
  - `laugh`: 0 to 1. The happy face is at 0.5 and the > < eyes are at 1.
  - `wink`: 1 closes the eye on the right of the screen, -1 the other one.
  - `nearFrom`: the yaw where the near arm starts to come before the body.
  - `tip`: the fungi cap tips by this angle in depth, from stage 2. Above 0 it
    tips back, and below 0 it tips to the viewer. The default is 0.
    `hatTip` and `follow` use it, below 0. The lean and the sway
    turn the drawing on the screen only, so they do not show the gills.
  - `armR`, `legR` are the right side of the character (x below 0).
- Limits, all clamped in `solve`: swing -25 to 60, lift 0 to 160, bend 0
  to 120, hip swing -50 to 50, cross -25 to 25 (below 0 the leg goes
  out), knee 0 to 150. The elbow bends to the front when the arm hangs and up when the arm is lifted.
- Ground and weight, in `solve`: the body rests on the leg that reaches
  down most. That foot is at y = 0 and flat. `Bones.rise` is the body
  height above the stand height, and it is never above 0.
- Drawing: `ArmView` draws an arm as a row of discs on the curve through
  shoulder, elbow and hand. An arm that points at the viewer becomes one
  disc. `drawArms` draws the arms behind the body, as in the app, so the
  body covers the shoulders. Only the near arm goes in front of the body.
  Between yaw 34 (the fungi rest view) and 44 (the walk view) it comes out
  from the hand to the shoulder (`Pose.nearFrom`, `_nearTo`, `_drawPart`). The
  other 3 quarters do the same.
  Its round end has a line only on the body. The far arm slides
  behind the body while its part outside goes from one third (`_leastArm`) to
  one tenth (`_noArm`). It moves 14 units in all (`_tuckWay`). A plain arm is
  hidden when only a thin line of it shows (`_thinArm`). A twig arm is not,
  because its leaf would go in one frame. The feet are
  always drawn before the body, the far foot first.
  `_backTuck` (4) lifts the feet in back views, so less of them shows.
- Stride: `strideOf(skel)` comes from `leg`, `walkSwing` (42), `walkKnee`
  (48) and `walkCross` (22.5): seed 30.5, coral 32.8, fungi 23.7 units. On
  the screen at yaw 44 that is 54, 58 and 42 film pixels for each walk
  drawing. `cast.dart` moves the body by this
  value, so a support foot does not slide. It also moves the drawing up
  while the character is farther away.
- Check: `flutter test --no-pub concept_art/mascot_kit/skeleton_test.dart`.
- Turn check: `turn_test.dart` draws a strip of any yaw range, or writes the
  changed pixels of each frame. `TOP` and `HIGH` keep one band of rows, so a
  fault in a small part is not lost in the change of the body. The usage is
  at the top of the file.
- Back marks of the seed, all stages: `backMarks` holds 5 upright marks in the
  body shade colour, at fixed places on the back half of the body. A mark gets
  narrow and fades near the edge. None shows in the front, rest or
  three-quarter view. The front half stays plain, so the sheen agrees with it.
- Back marks of the coral and the fungi, all stages: `coralBack` holds 5 soft
  dots and `fungiBack` 5 upright lines on the stem. They follow the same rules.
  `drawMarks` and `backMarksOn` in `kit.dart` draw them.

## How to write a pose

Add it to the map in `castPoses` (`kit.dart`). Example, a pass with the
left foot lifted:

```dart
'p1': Pose(
  lean: 4,
  legL: const LegPose(swing: 42, knee: 66, cross: walkCross),
  armR: hang,
  armL: hang,
),
```

- `pose.mirror` exchanges left and right. `c2` and `p2` use it.
- `pose.blend(other, t)` gives a pose between two poses.
- `pose.copy(...)` changes some values.
- `pose.at(yaw)` gives the same pose from another side. `r0` to `r315` are
`rest` and `w0` to `w315` are `c1` at 8 yaws.

## Poses

- `rest`, `blink`, `front`.
- `waveA`, `waveB`: front view, 30 degrees of elbow bend apart, `roll` 4.
- `c1`, `p1`, `c2`, `p2`: contact and pass, then their mirrors.
- `t1`, `t2`: the turn. Only the yaw changes the view.
- `crouch`, `rise`, `air`, `land`: the jump. Both knees bend, the feet stay
  flat, and the legs tuck in the air because the foot has no visible leg.
- `dip`, `grooveA`, `grooveB`: the dance. One arm goes up and the foot on the
  same side leaves the ground.

## Stage 1

- Files: `seed1.dart`, `coral1.dart`, `fungi1.dart`. Each is a `part` of
  the species file, so it uses the same private colours and helpers.
- No arms and no feet. The body stands on the ground line.
- `Face` holds the face sizes and places of one stage and draws the face.

  | value | seed | coral | fungi |
  |---|---|---|---|
  | size | 1.25 | 1.25 | 1.58 |
  | `_base1`, form origin height | 48 | 41 | 37 |
  | widest half width | 51 | 60 | 44 |
  | eye | 16.3 | 18.5 | 16.1 |
  | rest yaw | 30 | 24 | 34 |
  | front body area, box units | 13461 | 13705 | 13608 |

- The areas are within 2 percent of each other. The test limit is 10
  percent.
- Top parts: the seed has a stem with one leaf. The coral has 5 short
  tentacles, the centre one taller. The fungi has one curled thread.
- Shade: `crescent` of the body outline (seed 15, coral 16, fungi 13 wide).
  `Form.shade` of stage 2 made a wavy edge on these round forms.
- All 3 bodies are plain and rounded, so each has one sheen.

### Move: hop

- A slide shows no cause of the motion and looks like a dragged picture.
  The app also has a hop gesture.
- `hopPoses(restYaw)` has `crouch`, `rise`, `air`, `land`. `Pose.up` lifts
  the body. `Pose.stretch` is the height share, and the width is
  1 / sqrt(stretch).
- The body turns only in the air. One circle is 8 hops of 45 degrees.
- Greeting: stage 1 has no arm. `dip`, `hiA` and `hiB` bounce the body from
  side to side with an open smile. `Pose.flop` makes the leaf, the tentacles
  or the thread arrive late.

### Commands

- `flutter test --no-pub --plain-name stage
  concept_art/mascot_kit/film_test.dart` writes `film_stage1.mp4` to
  `film_stage4.mp4`, 24 frames each second.
- `flutter test --no-pub concept_art/mascot_kit/sheet_test.dart` writes
  `sheet_stage1.png` and `rotation_stage1.png`. For stage 2 it writes
  `sheet.png`, `rotation.png` and `rotation_walk.png`.
- `flutter test --no-pub --plain-name turn
  concept_art/mascot_kit/film_test.dart` writes `turn/film.mp4`: a turn of
  stage 2 in 10 seconds, then one walk cycle.

## Stage 3

- Files: `seed3.dart`, `coral3.dart`, `fungi3.dart`. They use the skeleton,
  the solver, the limbs and the walk of stage 2.

  | value | seed | coral | fungi |
  |---|---|---|---|
  | size | 1.58 | 1.64 | 1.5 |
  | base, form origin height | 44 | 48 | 36 |
  | widest half width | 50 (hem) | 62 | 64.5 (cap), 44.5 (stem) |
  | leg | 56 | 60 | 45 |
  | arm bones | 19 + 19 | 14.5 + 14.5 | 12.5 + 12.5 |
  | eye | 12.5 | 14.6 | 12 |
  | rest yaw | 30 | 24 | 34 |
  | front body area, box units | 25560 | 26526 | 25479 |

- The areas are within 5 percent of each other. The fungi area is the stem
  and the cap as one shape. Leaves, crown, fish and limbs do not count.
- Seed: a plain trunk with a domed top and a low hem, 5 leaves, thin twig
  arms with one leaf near each hand. The trunk has no bark, so it has a sheen.
- Top leaves: the middle leaf is always behind the other 4. When depth set its
  place, 2 leaves changed order with it in full view at yaw 33 and 213.
- Twig leaf: it always grows from the upper side of the twig (`twigLeaf`). On
  a high arm it leans back to the body. It never hangs below the twig.
- Coral: a centre stalk with 3 forks and 4 low stalks with 1 fork each. The 3
  forks go all round the stalk, so each side view shows some of them.
  `drawLimbs` paints a stalk and its forks as one shape. `Path.combine` failed
  on the many discs of a stalk, so do not use it there.
- Fish: a flat drawing at the upper left, behind the mascot. It keeps its
  place and its own direction at all yaws, and it rises with the body.
- Fungi: a wide cap on a taller stem. The spotted cap and the stem have no
  sheen.
- Growth of the cap, in body units. The first caps of stages 3 and 4 were flat
  discs far above the face, too different from the bell of stage 2:

  | value | stage 2 | stage 3 | stage 4 |
  |---|---|---|---|
  | widest half width | 52 | 64.5 (was 68) | 75.5 (was 79) |
  | cap height | 55 | 60 (was 55) | 62 (was 62) |
  | height / width | 0.53 | 0.47 (was 0.40) | 0.41 (was 0.39) |
  | rim above the eyes | 20 | 20 (was 32) | 22 (was 37) |

- Gills: a level cap shows none, at any yaw. Its rim closes over the underside.
  The underside is a shallow bowl inside the rim (`_under`). With a level cap
  the camera looks along its front edge. When `Pose.tip` lifts the front rim,
  the view opens from 0 with no threshold (`gillPath`). The outlines hide the
  band up to about 5 degrees. At 20 degrees it is about 8 units high in stage 3
  and 10 in stage 4. The radial lines (`_gill`) go round with the cap.
- `tilt_test.dart` writes `panel/gills_tilt.png`: the wave and the jump of both
  stages with a tip of 0 to 20 degrees.
- The raised arm of stages 3 and 4 has a lift of 72, not 85, so the hand is
  clear of the low cap from the front.
- Face: `lash` draws the heavy upper eye line that the app adds at stage 3.
- `sheet_test.dart` also writes `sheet_stage3.png`, `rotation_stage3.png` and
  `rotation_walk_stage3.png`.

## Stage 4

- Files: `seed4.dart`, `coral4.dart`, `fungi4.dart`. They use the skeleton,
  the solver, the limbs and the walk of stage 2, and the twig leaf, the coral
  stalk, the fish and the wide mushroom of stage 3.

  | value | seed | coral | fungi |
  |---|---|---|---|
  | size | 1.58 | 1.64 | 1.5 |
  | base, form origin height | 44 | 51 | 38 |
  | widest half width | 62 (hem) | 67.5 | 75.5 (cap), 47.5 (stem) |
  | leg | 56 | 62 | 48 |
  | arm bones | 20 + 20 | 15.5 + 15.5 | 13.5 + 13.5 |
  | eye | 12.9 | 15 | 12.4 |
  | rest yaw | 30 | 24 | 34 |
  | front body area, box units | 30656 | 31161 | 30726 |

- The areas are within 2 percent of each other. The seed area is the trunk
  with its root toes. The canopy, garden, companions, ground parts and limbs
  do not count.
- Parts that turn with the body, because they grow from it: the canopy and
  its blossoms, the root toes, the reef garden.
- Parts on the ground: the sea grass, the baby mushrooms and the thread
  network. They have fixed 3D places round the body and go round with the yaw.
  The near ones are in front of the body, the far ones behind it. Each root is
  farther out than the body side, so the order changes beside the body.
  `onGround` keeps them still in a hop. They belong to a place, so they sink
  before the smooth walk and grow again at the rest (`Pose.ground`).
- Canopy: 12 round lobes at 3D places, drawn as one shape with one shade. The
  shade is low and to the right. The 5 high lobes have none. Circles make the
  lit part, because `Path.combine` gave a wrong shade at a few angles. The
  outline must be one contour that holds every lobe. `puff` builds it from
  exact arcs.
- Blossoms: 11, at fixed places on the outer sides of the outer lobes, on the
  back also. `blossomAt` gives the place and the width share. Petals and
  pollen get narrow together in the direction from the middle of the lobe.
  They fade when they are almost a line, at the edge of the canopy.
- Root toes: 8 round the hem, one shape with the trunk. A toe gets small
  behind the hem, or it cuts a notch in the side outline.
- The trunk has no sheen. The canopy covers the place where it would be, and
  the app has none on this stage.
- Bird: a flat drawing. It has one place on the right of the top line and
  always looks to the right. It moves only with the lean of the canopy.
- The wing joins the bird behind the middle of the body, below the eye. When it
  joined next to the eye, the raised wing touched the eye.
- Bird in a film: it never slides and never turns with the yaw. While the tree
  turns, the bird rises a little from the canopy and keeps its screen place.
  It sits down again when the turn ends. The app does the same (`_birdUp`).
  `Pose.fly` is the height share and `Pose.wing` is the wing angle.
- Reef garden: branching coral in the middle, 2 tube sponges on the right side
  of the character, a bubble coral on its left side. The far parts come first.
  Neighbours have different depths, so a side view shows them apart.
- Tube opening: a thin oval that follows the top in 3D. It is hidden when the
  top points away from the viewer.
- Bubble coral: 3 circles in one shape with one shade.
- The 2 fish keep their places and directions at all yaws and rise with the
  body.
- Baby mushrooms: 2 at each side. A small stem and cap with the shared cap
  code, 5 spots that go round, and 2 dot eyes. Each has its own turn. A baby
  from the back shows no face. The mouth is too small to draw.
- `sheet_test.dart` also writes `sheet_stage4.png`, `rotation_stage4.png` and
  `rotation_walk_stage4.png`.

## Films (`actions.dart`)

- `actions` holds the actions in film order. To add one, write a frame function
  for a body that hops and one for a body with limbs. Then add one map entry.
  The films, the label, the length and the `motion` check read this map.
- A frame function gets the named drawings of a character and returns one
  `(name, pose)` for each film frame.
- Walk: 168 frames for the circle, 6 frames for each drawing. The yaw changes
  on twos by 4.3 degrees.
- Jump: 82 frames, two jumps on the spot. Dance: 122 frames, two beats of 12
  frames at yaw 44, 0 and -44, then a small hop that turns back to rest.
- `Pose.fly` above 1 takes the companions off the body. The bird flies to a
  place beside the canopy in the first rest and returns in the last rest. The
  fish keep their screen place. Grass, babies and threads stay on the ground.

## Smooth motion (`smooth.dart`)

- `Walker` computes one pose for each film frame, for all stages. With `front`
  the character faces the viewer and goes sideways, as in the app.
- `smooth_test.dart` checks the slide and the pivot of the drawn support foot,
  the gap between the feet, the near arm, the turn of the bird and the path.
- Move the hand clear of the body before the arm changes its order. A hanging
  hand is inside the outline at that yaw. Then nothing shows, and a round
  button appears on the body.
- Lift the arm first and turn after that. The first turn starts at the rest
  yaw, so there is no other time for the lift.
- Lift an arm in a turn only while it changes its order, and only to 45
  degrees. The other arm keeps its swing. When both arms went to 80 for the
  whole turn, they stood out level (stage 2 frames 66 to 78).
- The body leans into the turn (`_turnLean`), with a small lean against it
  before and after. The top part follows late (`_turnTop`).
- A planted foot keeps its yaw (`LegPose.turn`), and the free foot takes the
  new yaw in its step. Before this, the foot turned 46 degrees on the spot. The
  check of the ankle did not see this. Measure the drawn foot.
- Measure the slide after the squash of the drawing. The squash makes the
  drawing wide and moved a planted foot. `at` corrects this in the walk view.
- Measure the arm alone. The changed pixels of the whole picture come from the
  body, and they do not show the button.
- Do not fade between two faces. Two pairs of eyes show. Close the eyes to a
  line, bend the line to the arch, and open the mouth at the same time.
- Keep the passing foot below the body. When it went up behind the body, each
  foot was hidden for about half of the walk. One leg came and one leg went, and
  the walk looked heavy. A lift of 0.12 of the leg (`_lift`) keeps it in view.
- The feet must cross on the screen, because a step is longer than a foot is
  wide. The foot passes fast (`_passStart`, `_passEnd`) and on the viewer side
  (`_round`), so the feet overlap for only 1 to 3 frames. They never overlap at
  a contact.
- The foot goes up early and comes down softly (`_liftEarly`).
- The test `both feet show in the walk view` needs 20% of each foot in view for
  85% of the walk view. The old walk gave 53% to 61%. This one gives 93% to 99%.
  The far foot of the seed stage 4 is lowest, because its hem is wide.
- Put the feet of the walk view almost on one line (`_narrow`). With the full
  hip width, the gap on the screen was long at one contact and closed at the
  next one. In the front part of a turn the feet go apart again.
- Keep the direction of the path apart from the yaw of the body. When the front
  walk used the yaw, it went 80 film pixels sideways, not 270 to 355. The slide
  check did not see this.
- A side-step closes the feet at each second contact. They touch for about 2
  frames. Only a slide or shorter steps can prevent this.
- The far fin of the coral and the far arm of the fungi are too short to pass
  the body or the cap at yaw 44. Only the seed swings its far arm.

### Stages 3 and 4

One method makes all three stages. `gaits` holds the values that change:

| Stage | Steps/s | Wave starts | Waddle | Top sway | Squash | Bounce | Lag |
|---|---|---|---|---|---|---|---|
| 2 | 3.9 | 5.6 s | 4.3 deg | 5.7 deg | 0.045 | 0.040 | 0.90 |
| 3 | 3.6 | 5.9 s | 3.9 deg | 5.2 deg | 0.040 | 0.034 | 1.05 |
| 4 | 3.3 | 6.3 s | 3.4 deg | 4.6 deg | 0.035 | 0.028 | 1.20 |

- The way to one side is 4.0 (seed), 4.2 (coral) and 5.35 (fungi) lengths of
  the leg. These are study values. The app gives no value for these stages. The
  walk view of the seed uses 1.27 times this value (`_treeWay`), because its
  steps were shorter than its feet are wide.
- One film scale (0.75, `_limbScale`) applies to stages 2 to 4, so the volumes
  are alike and a tall character looks tall.
- `Pose.drift` moves a companion apart from the body. It follows the path 0.35 s
  late, turns after the body, and has its own slow float. It never waddles.
- A fish on the side of the lag leads by a quarter of the lag. When it was late
  it swam into the crown.
- Draw a companion from its own turn. A mirror flip would show a jump, and a
  bird that keeps its way flies backward.
- The bird has no front view. In a turn at the mid yaws its beak went away and
  its wing became a thin spike (stage 4 frames 83 to 86). Now it turns at the
  top of a small arc in a wing flap, and goes from yaw 40 to 140 in one frame.
  A fish has a front view, so it still turns through it.
- The bird leaves before the first step, and sits down before the wave.
- `Pose.ground` holds how much of each ground part shows, 0 to 1. The sea grass
  and the babies sink through the ground line before the first step. The thread
  goes in to the feet. All of them grow again after the dance, one after the
  other. The root toes are part of the trunk and stay.
- `Pose.leaf` lets the leaf on a twig follow the arm late.
- With `drift` null, `leaf` 0 and `ground` null, the stills do not change.

### All actions in one film

- `Walker(who, height, acts: true)` adds the turn to the rest yaw, the jump and
  the dance after the wave. Stage 1 uses the same class with hops as its steps.
- `gaits` has one row for each stage. No species has its own values.

| Stage | Leap (share of height) | Crouch, push, air, settle (s) | Squash | Landing (share of squash) | Beat (s) | Lean (degrees) |
|---|---|---|---|---|---|---|
| 1 | 0.30 | 0.30, 0.10, 0.46, 0.46 | 0.15 | 0.90 | 0.48 | 11 |
| 2 | 0.19 | 0.32, 0.12, 0.44, 0.50 | 0.09 | 0.90 | 0.50 | 5 |
| 3 | 0.15 | 0.36, 0.13, 0.42, 0.58 | 0.08 | 1.10 | 0.55 | 4.5 |
| 4 | 0.10 | 0.42, 0.15, 0.38, 0.70 | 0.07 | 1.35 | 0.62 | 4 |

- One curve gives the squash of the hop and of the jump: crouch, stretch,
  landing, one small overshoot. The arms and the top part read it late.
- A hop moves and turns only in the air. The place on the ground stays.
- In the dance a body with no feet rolls. Its middle moves by the length that it
  rolls.
- After the wave the feet turn one by one, with a small lift, to the rest yaw.
- The arms take a full beat to join the dance. With 0.22 s the hand of the seed
  moved 18.7 film pixels in one frame. Now it moves 5.0.
- The free foot of the dance goes up by 0.12 of the leg. With 0.2 the body hid
  most of it (coral and fungi).
- The bird flies during the jump and the dance, above the crown.
- The curl of the fungi stage 1 closes to a lump when it goes left
  (`smooth_all_stage1.mp4`, frames 104 to 160). This is a fault of the drawing.

### Gestures (`gestures.dart`)

- A gesture is a `Move`: a function from a pose and a progress (0 to 1) to a
  pose. The enum `Gesture` holds the seconds, the first stage and the character.
- Write the degrees for the seed of stage 2. `playGesture` fits them to each
  character: arms by the way from hanging to raised, tops by `heavyTop`, roll and
  squash by the gait of the stage.
- `Walker.still` gives the rest pose with the breath and the blinks.
- `playGesture` puts the feet back on their rest places with `legTo`. More knee
  bend lifts a foot.
- `Pose.groundYaw` holds the grass, the babies and the threads while the body
  turns.
- At progress 0 and 1 the pose is the rest pose. Use a swell for each part.
- Films: the test `frames of the gestures` with `--dart-define=OUT=<folder>`.
- The second film has its own tests: `frames of the second gestures` and
  `storyboards of the second gestures`.
- Loose pieces (`effects.dart`): notes, stars, "Zzz" and the gold light follow a
  progress in the pose (`tune`, `stars`, `snooze`, `glow`). At 0 and 1 they draw
  nothing. `Walker.paintPose` draws them in the ink of the character.
- `quirk` is the progress of what one character does: leaves and petals (seed),
  spores (fungi). The spores are behind the cap, so they come from under it.
- `flop` with the sign of the body tilt makes the top go further. Use the other
  sign, so that the top stays more upright than the body.
- `playSleep` is a loop with a way in and a way out, not a `Gesture`. The body
  goes down on its feet, and the feet go ahead so that they stay in view.

### Companions and the third gestures

- `Pose.free` gives each companion a place in body space, a turn, a wing, a beak
  and a song. With null, the companion is at rest and the drawing is the same as
  before. `Free.before` gives the draw order from the depth.
- Change the draw order only where the companion is clear of the body and top.
- `Gesture.finish` runs after the pose is fitted. Use it when a companion must
  meet a part of the body: `perch` (the hand) and `kiss` (the cheek).
- `Pose.ahead` puts one arm before the body or the cap. `point` draws that
  arm straight at the viewer, with a plain round end.
- `blushR` and `blushL` redden one cheek. `grin` opens the smile.
- In `hatTip` the cap turns down at the front: `tip` is negative. The front rim
  goes down with it, so the cap keeps its volume and the gills stay hidden. The
  hand goes out to the rim edge, and only the hand shows before the cap.
- Films: `frames of the third gestures`, `storyboards of the third gestures`.

### Garden work and held tools (`garden.dart`, `tools.dart`)

- `Pose.held` holds the tool: which tool, which hand, the tip and the flow of
  the drops or seeds. With null, the drawing is the same as before.
- The tools are points in 3D around the grip. They turn with the body and have
  the draw order of the hand.
- The hand on the side of the path holds the tool. This is the far arm, so the
  tool is before the body and does not cover the face.
- Before the way back, the arms go down and the tool goes behind the back to
  the other hand. The body hides most of it. There is no spin.
- At stage 1 the mouth holds a smaller tool. The pouch hangs from a corner,
  clear of the eyes.
- In `water` and `plant` the body turns near the front view. In a large turn the
  body hides the far hand and the can. Stage 1 turns more, because the mouth
  must reach past the body.
- `Walker.wait` gives time for the work between the two trips.
- The ground parts stay up for garden work and sink only for the walk (owner
  decision). They grow when the mascot arrives, before the work starts.
- The arms and the tool go in front of the ground parts (`groundFirst`). Beyond
  36 degrees the near parts touch the body in the view, so they go after it.
- `Walker.at` takes the `clock` of the rest. If not, the walk starts at breath 0
  and the body steps by up to about 3 px.
- `makeWay` brings the companions home in the first 0.5 s of a walk or of the
  work, and back in the last 0.5 s. If not, a fish jumps up to 174 units in one
  frame. It reads `idle` in each frame, so `idle` needs no restart after it.

### Hatch, change of stage, pointer and idle (`routines.dart`)

- `paintHatch`: the egg shakes and cracks for 1.4 s. The child jumps out, wakes,
  looks left and right, gasps and dances. It ends at rest after 6.6 s.
- `paintEvolve`: the old stage trembles, smoke hides it, and the new stage takes
  its place at 1.25 s. The new companions and the ground parts come after the
  dance. This dance is `evolveBeats` long, half of the hatch dance.
- `lookTo`, `chase` and `follow`: the eyes go to a point first and the body turns
  after them. The turn to the left is larger, because the rest view faces right.
  Up and down move the face (`faceUp`), stretch the body and tip the top.
- `idle`: a loop of 12 s. The bird crosses the canopy and comes back. The fish
  swim behind the crown to the other side and back.

## Skins (`skin.dart`)

**Status: prototype, not for release.** A skin changes only the paint. The
skeleton, the poses and the motion stay the same, so each skin works for all 12
characters. `sheet_skins.png` shows stage 4 in each skin, in the order of this
table.

| No. | Style | `Skin` | Look |
|---|---|---|---|
| 1 | Cartoon outline | `ink` | The present look. It does not change. |
| 2 | Candy gradient | `gradient` | No line, a bright gradient in each part |
| 3 | Coloured pencil | `pencil` | Only strokes: no line and no fill |
| 4 | Midnight flat | `flat` | A dark body, a cream line on the face |
| 5 | Linocut print | `cut` | A wide cut border, knife cuts in the light |
| 6 | Ink and watercolour | `brush` | Mixed wet colours, a brown brush line |
| 7 | Earthy gradient | `grove` | No line, quiet colours, one accent hand |

- Set the global `skin` before a draw. `kit.dart` asks it for each paint.
- `pencil.dart` and `strokes.dart` hold the paint of style 3. `wet.dart` holds
  the paint of style 6. The other styles need only `skin.dart`.
- A style can go to the app alone. The map in `skin.dart` with the colours of
  that style, its branches and its paint file go with it.
- `boil` is the drawing number of the pencil strokes. A new number moves them.
- `flow`, `slosh` and `wet` move the watercolour with the walk. `clock` and
  `moved` let the petals of the tree fall in style 6.

```bash
flutter test concept_art/mascot_kit/skins_test.dart --plain-name 'line-up'
flutter test concept_art/mascot_kit/skins_test.dart --plain-name 'cast brush'
flutter test concept_art/mascot_kit/skins_test.dart --plain-name 'film brush'
```

The pictures and the films go to `skins/`, which git ignores.

Open: the drawing speed on a phone, the look of the jump and the dance at
speed, the tools and the garden in each skin, and how users unlock a skin.

## Animation lessons

Frame numbers count from 0 in `film_stage1.mp4` to `film_stage4.mp4`.

- Move a companion to its flight place before the turn starts. In the first
  version the bird slid 5 units sideways during the first walk frames. Now it
  rises in place, and it moves less than 1 unit (stage 4, frames 4 to 187).
- Do not let a companion inherit the step of the body. The fish go up and down
  by 12 to 13 film pixels with each passing drawing (stages 3 and 4, coral).
- Do not stop a turn at a yaw where the far eye is only a sliver. The stage 1
  body lands there, and the sliver stays for about 10 frames (seed 44 to 54).
- Clip the lashes and the far eye to the body outline. They stick out near the
  side view (coral stages 3 and 4, frames 40 and 112).
- Check a limb where it passes the body edge. The fin becomes a small round nub
  (coral stages 2 and 3, frame 68). The arm becomes a cut piece (fungi
  stage 2, frame 64).
- Keep the feet apart when the walk faces the viewer. The feet overlap and
  their outlines join into one dark edge (seed stage 2 and
  fungi stage 3, frames 162 to 166).
- Keep a raised hand clear of the head shape at the yaw of the wave. The cap
  hides most of the hand at the rest yaw (fungi stage 2, frames 216 to 226).
  From the front the hand is clear (frame 300).
- A turn about the body middle also moves the support foot. The foot has no
  other slide: the test allows 0.000001 units. In a held drawing the turn alone
  moves it by at most 5.3 film pixels in 2 frames (coral stage 4).
- Compare a jump with the same change of drawing, not with all frames. The
  largest jumps are changes of drawing. Each is at most about 1.3 times the
  median of its own pair, so none is a pop.
- Give the companions a fixed place on the screen before the body jumps. The
  bird leaves in the first rest (stage 4, frames 350 to 360) and hovers at one
  point. The crown jumps past the fish, which do not move (frames 370 to 416).
- Bend the knees of a short leg only until some foot still shows. In the first
  version of the crouch, the body hid almost all of both feet (fungi stage 2,
  frame 364).
- Do not return to the rest pose between two jumps. The first version stood up
  for 2 frames between the landing and the next crouch. Now the landing leads
  directly into the crouch (stage 2, frames 386 to 392).
- Do not hide the raised arm behind the body. At yaw 44 and -44 the far hand is
  only a small bump at the edge (fungi stages 2 to 4, frames 450 and 510). At
  yaw 0 the raised arm is clear (frames 474 and 486).
- Give the near arm a drawing between behind and in front of the body. The fin
  changes from a point behind the edge to a full fin on the body in 2 frames
  (coral stage 3, frames 494 and 496).
- Check a flat curl at each yaw where a pose holds. At yaw -44 the curl closes
  to a lump with a slit (fungi stage 1, frames 488 to 516).
- Do not turn the ground when only the body turns. The grass and the babies
  circle the body in the dance. One baby stops in front of a foot (fungi
  stage 4, frames 496 to 524).
- Start an action at the yaw where the last one stopped. The wave ends at the
  front and the jump starts at the rest yaw. The cut changes up to 54,425
  pixels in one frame (stage 4, frame 350).
- Check the space above the tallest top at the highest point of the jump. The
  leaves stop 5 pixels below the picture edge (seed stage 3, frame 376).
