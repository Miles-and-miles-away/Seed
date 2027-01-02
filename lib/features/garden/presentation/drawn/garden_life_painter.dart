import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show kMinInteractiveDimension;
import 'package:flutter/rendering.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/gardener.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ground_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_hammock.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_hut.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_rain.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_tools.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/plant_brush.dart'
    show plantMoonlight;
import 'package:seed_app/features/garden/presentation/drawn/still_images.dart';
import 'package:seed_app/features/garden/presentation/garden_animator.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart';

const double _sweepSeconds = 1;
const double _sweepRestSeconds = 1;

const Color _grain = Color(0xFF6B4A2B);
const Color _sparkle = Color(0xFFFFE27A);

/// One butterfly for each colour.
const List<(Color, Color)> _wings = [
  (Color(0xFFFF9F45), Color(0xFFFFD08A)),
  (Color(0xFF6FB7F2), Color(0xFFBFE2FF)),
  (Color(0xFFF58FB8), Color(0xFFFFCBDD)),
  (Color(0xFFFFD84D), Color(0xFFFFF0AE)),
  (Color(0xFFB08CF0), Color(0xFFDCCBFF)),
];
final int maxButterflies = _wings.length;

/// Everything in the garden that lives: the plants, the mascot with its
/// tools, and the marks over the beds. Repaints on every animator frame.
class GardenLifePainter extends CustomPainter {
  GardenLifePainter({
    required this.view,
    required this.animator,
    required this.speciesId,
    required this.stage,
    required this.today,
    required this.openBeds,
    required this.selected,
    required this.dark,
    this.butterflies = 0,
    this.visible,
    this.images,
    this.pixelRatio = 1,
  }) : super(repaint: Listenable.merge([animator, visible]));

  final GardenView view;
  final GardenAnimator animator;
  final String speciesId;
  final int stage;

  /// The day that decides which plants show a drop.
  final GardenDay today;

  /// Empty beds that ask for a seed.
  final Set<GardenTile> openBeds;
  final GardenTile? selected;

  /// How many butterflies visit, up to [maxButterflies].
  final int butterflies;
  final bool dark;

  /// The part of the scene on screen, or null when the whole scene shows.
  final ValueListenable<Rect>? visible;

  /// Holds the still parts for the next frames. Null draws all as shapes.
  final StillImages? images;
  final double pixelRatio;

  static const Rect _dropArea = Rect.fromLTRB(-16, -16, 16, 16);

  /// Pixels per unit of the scene, under the camera.
  double get _density => switch (visible?.value.width) {
    null || 0 => pixelRatio,
    final width => pixelRatio * view.size.width / width,
  };

  static const double _bedRaise = 0.07;
  static const double _windLean = 0.035;
  static const double _windPeriod = 4.2;
  static const double _fullMascotScale = 0.85;
  static const double _mascotReach = 24;
  static const List<double> _mascotHeights = [44, 66, 78, 88];
  static const double _dropScale = 1.25;
  static const double _dropGap = 15;
  static const double _dropGlow = 2.5;

  /// A magic drop with its rim against the plain drop.
  static const double _rimScale = 1.35;
  static const double _dropRadius = 9 * _dropScale;
  static const Offset _dropAside = Offset(10, 12);

  /// The way over which a drop fades, to be gone where it reaches a face.
  static const double _dropFade = 12;
  static const double _openLine = 1.5;

  /// The width of the light sweep, as a share of the shape that it crosses.
  static const double _sweepShare = 0.5;

  static const double _walkBounce = 2.6;
  static const double _hopBounce = 7;
  static const double _hammockHop = 14;

  /// How far a chin shows above the cloth. Legs fold in sleep and lower the
  /// body, so a mascot with no legs starts lower.
  static const double _chinOverRim = 9;
  static const double _leglessChinOverRim = 5;

  /// How far a sleeper rolls onto its side.
  static const double _hammockRoll = 0.3;

  /// Room round the soil for the largest plant with all that it lets fly.
  static const double _plantClearance = 75;
  static const double _plantHeadroom = 125;

  /// Tiles between a plant and a mascot that is fully to one side of it.
  static const double _sideTiles = 1.6;

  /// A tool in the mouth of a mascot with no arms: where it is gripped past
  /// the mouth, its size and its tip.
  static const double _canPastMouth = 2.5;
  static const double _canSize = 0.75;
  static const double _pouchPastMouth = 1.5;
  static const double _pouchSize = 0.8;
  static const double _pouchRest = 1.25;
  static const double _pouchTip = 0.58;
  static const Offset _pouchCorner = Offset(-5, 5);
  static const Offset _feet = Offset(
    DrawnMascotPainter.designSize / 2,
    DrawnMascotPainter.groundY,
  );

  @override
  void paint(Canvas canvas, Size size) {
    images?.startFrame();
    final gardener = animator.gardener;
    final (:garden, :health, pending: _) = animator.picture.value;
    final raining = animator.raining;
    for (final bed in view.world.beds.where(_shows)) {
      if (_isWet(garden[bed])) _paintWetSoil(canvas, bed);
      if (bed == selected) _paintRing(canvas, bed);
    }
    double depthOf(Offset tile) => tile.dx + tile.dy;
    final depth = depthOf(gardener.position);
    final hammockDepth = depthOf(sleepSpotOf(view.world));
    final due = [
      (depth: hammockDepth, paint: _paintHammock),
      if (!_inHammock) (depth: depth, paint: _paintMascot),
    ];
    if (depth < hammockDepth) due.sort((a, b) => a.depth.compareTo(b.depth));
    final beds = garden.keys.where(_shows).toList()
      ..sort((a, b) => (a.x + a.y).compareTo(b.x + b.y));
    openBeds.where(_shows).forEach((bed) => _paintOpen(canvas, bed));
    for (final bed in beds) {
      while (due.isNotEmpty && bed.x + bed.y > due.first.depth) {
        due.removeAt(0).paint(canvas);
      }
      _paintBedPlant(canvas, bed, garden[bed]!, health[bed]!);
    }
    for (final (depth: _, :paint) in due) {
      paint(canvas);
    }
    beds.where(_showsDrop).forEach((bed) => _paintThirst(canvas, bed));
    _paintPour(canvas);
    for (final bed in beds) {
      final sparkle = animator.sparkleOf(bed);
      if (sparkle != null) _paintSparkles(canvas, bed, sparkle);
    }
    for (var i = 0; i < math.min(butterflies, maxButterflies); i++) {
      _paintButterfly(canvas, i);
    }
    if (raining != null) {
      final body =
          DrawnMascotPainter.designSize * view.designScale * _mascotScale;
      paintRain(
        canvas,
        view,
        visible?.value ?? Offset.zero & size,
        _standing(view.project(gardener.position), body * 0.4, body * 0.85),
        raining,
      );
    }
  }

  bool _shows(GardenTile bed) => visible?.value.overlaps(_roomOf(bed)) ?? true;

  /// The soil and all that a plant on it may paint.
  Rect _roomOf(GardenTile bed) {
    final soil = _soil(bed);
    final unit = view.designScale;
    return Rect.fromLTRB(
      soil.dx - _plantClearance * unit,
      soil.dy - _plantHeadroom * unit,
      soil.dx + _plantClearance * unit,
      soil.dy + view.tileHeight,
    );
  }

  Rect _standing(Offset foot, double halfWidth, double height) => Rect.fromLTRB(
    foot.dx - halfWidth,
    foot.dy - height,
    foot.dx + halfWidth,
    foot.dy,
  );

  double get _mascotScale => _fullMascotScale * animator.growth;

  bool get _inHammock => animator.inHammock >= 0.5;

  /// The feet, which hang low enough in the hammock to leave the face above
  /// the cloth.
  Offset get _mascotFoot {
    final foot = view.project(animator.gardener.position);
    final share = animator.inHammock;
    if (share == 0) return foot;
    final mascot = drawnMascotPainter(speciesId, stage);
    final chin = _feet.dy - mascot.chin;
    final legless = mascot.body.bottom >= _feet.dy;
    final shown = legless ? _leglessChinOverRim : _chinOverRim;
    final hung = hammockRim - shown + chin * _mascotScale;
    final hop = _hammockHop * math.sin(share * math.pi);
    return foot + Offset(0, (hung * share - hop) * view.designScale);
  }

  void _paintHammock(Canvas canvas) => paintHammock(
    canvas,
    view,
    seconds: animator.seconds,
    light: dark ? plantMoonlight : null,
    mirrored: animator.turn < 0,
    paintSleeper: _inHammock ? () => _paintMascot(canvas) : null,
    paintCrown: _inHammock ? () => _paintMascot(canvas, crownOnly: true) : null,
  );

  /// The room for a tap, which a small mascot does not shrink.
  Rect get _mascotRect {
    if (_inHammock) return hammockRect(view);
    final scale = view.designScale * _fullMascotScale;
    return _standing(
      _mascotFoot,
      _mascotReach * scale,
      _mascotHeights[stage - 1] * scale,
    );
  }

  /// From the eyes at the top of a hop to the chin, as wide as the body.
  Rect get _faceRect {
    final mascot = drawnMascotPainter(speciesId, stage);
    final scale = view.designScale * _mascotScale;
    final foot = _mascotFoot;
    return Rect.fromLTRB(
      foot.dx - mascot.body.halfWidth * scale,
      foot.dy + (mascot.eyeBounds.first.top - _hopBounce - _feet.dy) * scale,
      foot.dx + mascot.body.halfWidth * scale,
      foot.dy + (mascot.chin - _feet.dy) * scale,
    );
  }

  Rect _plantRect(GardenTile bed) {
    final (:garden, :health, pending: _) = animator.picture.value;
    final top = _topOf(bed);
    return _standing(
      _soil(bed) + Offset(top.dx / 2, 0),
      plantReach(garden[bed]!.kind, health[bed]!) * _plantUnit(garden[bed]!),
      -top.dy,
    );
  }

  double _plantUnit(GardenPlant plant) =>
      view.designScale * gardenScaleOf(plant.kind);

  bool _isWet(GardenPlant? plant) =>
      plant != null && (plant.kind == null || plant.hadWaterOn(today.date));

  Path _soilOutline(GardenTile bed) => view
      .bedOutline(bed, inset: 0.1)
      .shift(Offset(0, -view.tileWidth * _bedRaise));

  void _paintWetSoil(Canvas canvas, GardenTile bed) {
    final wet = _terrainOf(bed).wet;
    if (wet.a > 0) canvas.drawPath(_soilOutline(bed), Paint()..color = wet);
  }

  Offset _soil(GardenTile bed) =>
      view.bedCentre(bed) - Offset(0, view.tileWidth * _bedRaise);

  Terrain _terrainOf(GardenTile bed) =>
      terrainOf(view.world.biomeOf(bed), dark: dark);

  static final Map<Color, LinearGradient> _sweeps = {};

  static const LinearGradient _rainbowSweep = LinearGradient(
    colors: rainbowGlintColors,
  );

  static LinearGradient _sweepOf(Color light) =>
      _sweeps[light] ??= LinearGradient(
        colors: [
          for (final alpha in const [0.0, opacityModerate, 0.0])
            light.withValues(alpha: alpha),
        ],
      );

  /// A clear line round free soil, and a sweep of light across it.
  void _paintOpen(Canvas canvas, GardenTile bed) {
    final soil = _soilOutline(bed);
    final terrain = _terrainOf(bed);
    canvas.stroke(soil, terrain.open, _openLine);
    _paintSweep(canvas, soil, terrain.sweep);
  }

  /// A sweep of [light] across [shape], or of a [rainbow].
  void _paintSweep(
    Canvas canvas,
    Path shape,
    Color light, {
    bool rainbow = false,
  }) {
    if (animator.reduceMotion) return;
    final t =
        animator.seconds % (_sweepSeconds + _sweepRestSeconds) / _sweepSeconds;
    if (t >= 1) return;
    final bounds = shape.getBounds();
    final band = bounds.width * _sweepShare;
    final left = bounds.left - band + (bounds.width + band) * t;
    canvas.drawPath(
      shape,
      Paint()
        ..shader = (rainbow ? _rainbowSweep : _sweepOf(light)).createShader(
          Rect.fromLTWH(left, bounds.top, band, bounds.height),
        ),
    );
  }

  void _paintRing(Canvas canvas, GardenTile bed) {
    final ring = view
        .bedOutline(bed)
        .shift(Offset(0, -view.tileWidth * _bedRaise));
    canvas
      ..stroke(ring, plantOutline.withValues(alpha: 0.7), 6)
      ..stroke(ring, glowColor, 3.5);
  }

  void _paintBedPlant(
    Canvas canvas,
    GardenTile bed,
    GardenPlant plant,
    PlantHealth health,
  ) {
    final soil = _soil(bed);
    final seconds = animator.reduceMotion ? 0.0 : animator.seconds;
    final phase = seconds / _windPeriod * 2 * math.pi - bed.x - bed.y;
    final pop = animator.popOf(bed);
    final width = math.min(pop, 2 - pop);
    final unit = _plantUnit(plant);
    canvas
      ..save()
      ..translate(soil.dx, soil.dy)
      ..skew(_windLean * math.sin(phase), 0)
      ..scale(unit * width, unit * pop);
    final aside = view.project(animator.gardener.position).dx - soil.dx;
    final terrain = _terrainOf(bed);
    paintPlant(
      canvas,
      plant.kind,
      health,
      soil: terrain.plantSoil,
      wet: _isWet(plant) ? terrain.wet : const Color(0x00000000),
      moment: (
        // Neighbours of one kind must not move as one.
        time: animator.reduceMotion ? 0 : seconds + bed.x * 1.7 + bed.y * 2.9,
        dark: dark,
        mascotSide: (aside / (view.tileWidth * _sideTiles)).clamp(-1.0, 1.0),
      ),
      images: images,
      density: _density * unit,
    );
    canvas.restore();
  }

  @visibleForTesting
  DrawnMascotPainter get mascot {
    final painter = drawnMascotPainter(
      speciesId,
      stage,
      animator.pose,
      !_inHammock,
    );
    return _armless(painter)
        ? drawnMascotPainter(speciesId, stage, animator.mouthPose, !_inHammock)
        : painter;
  }

  /// Places a tool in the mouth, and lifts a can clear of the ground.
  @visibleForTesting
  static Matrix4 inMouth(
    DrawnMascotPainter painter,
    double tilt, {
    required bool can,
    double lift = 0,
    double shift = 1,
  }) {
    final DrawnMascotPainter(:pose, :body, :mouthLine) = painter;
    final mouth =
        _feet.dx + (pose.away ? -pose.slide : pose.slide) * body.halfWidth;
    final size = can ? _canSize : _pouchSize;
    final hold = can ? Offset.zero : _pouchCorner.scale(shift, 1);
    final place = painter.bodyTransform
      ..translateByDouble(
        mouth + (can ? _canPastMouth : _pouchPastMouth) * shift,
        mouthLine,
        0,
        1,
      )
      ..rotateZ((can ? canTip * tilt : _pouchRest + _pouchTip * tilt) * shift)
      ..scaleByDouble(size, size, 1, 1)
      ..translateByDouble(-hold.dx, -hold.dy, 0, 1);
    if (!can) return place;
    final corners = canBody.deflate(canCorner);
    final low = MatrixUtils.transformRect(place, corners).bottom;
    final reach = (canCorner + gardenOutlineWidth / 2) * size;
    final sunk = low + reach - _feet.dy - lift;
    return Matrix4.translationValues(0, math.min(-sunk, 0), 0)..multiply(place);
  }

  static bool _armless(DrawnMascotPainter painter) =>
      painter.rig.armLength == 0;

  void _paintMascot(Canvas canvas, {bool crownOnly = false}) {
    final gardener = animator.gardener;
    final walking = gardener.activity == GardenerActivity.walk;
    final painter = mascot;
    final crown = crownOnly ? painter.crownArea : null;
    if (crownOnly && crown == null) return;
    final bounce = _armless(painter) ? _hopBounce : _walkBounce;
    final lift = walking
        ? strollBounce(animator.walkSeconds) * bounce * animator.stride
        : 0.0;
    final ground = _mascotFoot;
    final scale = view.designScale * _mascotScale;
    canvas
      ..save()
      ..translate(ground.dx, ground.dy - lift * scale)
      ..scale(scale * animator.turn, scale)
      ..translate(-_feet.dx, -_feet.dy);
    if (animator.inHammock > 0) {
      final face = painter.rig.face;
      canvas
        ..translate(face.dx, face.dy)
        ..rotate(_hammockRoll * animator.inHammock)
        ..translate(-face.dx, -face.dy);
    }
    if (crown != null) painter.clipToCrown(canvas, crown);
    const size = Size.square(DrawnMascotPainter.designSize);
    final away = animator.pose.away;
    final inFront = _armless(painter)
        ? !away
        : away
        ? painter.isNear(1)
        : !painter.isNear(-1);
    if (!inFront) _paintHeld(canvas, painter, lift);
    painter.paint(canvas, size);
    if (inFront) _paintHeld(canvas, painter, lift);
    canvas.restore();
  }

  void _paintHeld(Canvas canvas, DrawnMascotPainter painter, double lift) {
    final activity = animator.gardener.task?.activity;
    final can = activity == GardenerActivity.water;
    if (!can && activity != GardenerActivity.plant) return;
    final shift = animator.toolShift;
    final armless = _armless(painter);
    void paintTool(Offset hand, double tilt) => can
        ? paintWateringCan(
            canvas,
            hand,
            tilt,
            facing: armless ? shift : shift * painter.across,
            mirrored: painter.pose.mirrored,
          )
        : paintSeedPouch(canvas, hand, tilt);
    final tilt = pourTilt(animator.taskProgress ?? 0);
    if (!armless) return paintTool(_holdingHand(painter), tilt);
    canvas
      ..save()
      ..transform(
        inMouth(painter, tilt, can: can, lift: lift, shift: shift).storage,
      );
    paintTool(Offset.zero, 0);
    canvas.restore();
  }

  Offset _holdingHand(DrawnMascotPainter painter) =>
      DrawnMascotPainter.swivelled(painter.joints.handR, animator.toolShift);

  /// Where the water or the seeds leave the tool, in design units.
  Offset _toolOpening(double progress, {required bool can}) {
    final painter = mascot;
    final tilt = pourTilt(progress);
    final shift = animator.toolShift;
    if (_armless(painter)) {
      return MatrixUtils.transformPoint(
        inMouth(painter, tilt, can: can, shift: shift),
        can ? canRose(Offset.zero, 0, facing: shift) : pouchOpening,
      );
    }
    final hand = _holdingHand(painter);
    return can
        ? canRose(hand, tilt, facing: shift)
        : hand + Offset(9 * shift, 4);
  }

  /// The water or seeds in the air.
  void _paintPour(Canvas canvas) {
    final gardener = animator.gardener;
    final progress = animator.taskProgress;
    if (progress == null) return;
    final can = gardener.activity == GardenerActivity.water;
    if (!can && gardener.activity != GardenerActivity.plant) return;
    final ground = view.project(gardener.position);
    final scale = view.designScale * _mascotScale;
    final opening = _toolOpening(progress, can: can);
    final from = ground + (opening - _feet).scale(scale * animator.turn, scale);
    final paintFall = can ? _paintShower : _paintSeeds;
    paintFall(canvas, from, _soil(gardener.focus!), progress);
  }

  static Offset _arc(Offset from, Offset to, double t, double rise) =>
      Offset.lerp(from, to, t)! - Offset(0, rise * 4 * t * (1 - t));

  void _paintShower(Canvas canvas, Offset from, Offset to, double progress) {
    if (progress < 0.16 || progress > 0.8) return;
    final unit = view.designScale;
    for (var i = 0; i < 12; i++) {
      final t = (progress * 7 + i / 12) % 1;
      final spread = Offset((i % 4 - 1.5) * 5, (i % 3 - 1) * 2.5) * unit;
      final at = _arc(from, to + spread, t, 2 * unit);
      canvas
        ..oval(at, 3.4 * unit, 4.8 * unit, waterColor)
        ..oval(
          at - Offset(0.5, 0.8) * unit,
          1.1 * unit,
          1.6 * unit,
          waterLitColor,
        );
    }
  }

  void _paintSeeds(Canvas canvas, Offset from, Offset to, double progress) {
    final unit = view.designScale;
    for (var i = 0; i < 4; i++) {
      final t = (progress - 0.24 - i * 0.07) / 0.17;
      if (t < 0 || t > 1) continue;
      final spread = Offset((i - 1.5) * 4, (i.isEven ? 1 : -1) * 1.5) * unit;
      canvas.oval(
        _arc(from, to + spread, t, 10 * unit),
        3 * unit,
        4 * unit,
        _grain,
      );
    }
  }

  /// From the soil of [bed] to the top of its plant.
  Offset _topOf(GardenTile bed) {
    final (:garden, :health, pending: _) = animator.picture.value;
    return plantTop(garden[bed]!.kind, health[bed]!) * _plantUnit(garden[bed]!);
  }

  bool _showsDrop(GardenTile bed) => animator.gardener.thirsty.contains(bed);

  Iterable<GardenTile> get thirstyBeds =>
      animator.picture.value.garden.keys.where(_showsDrop);

  /// Over the plant, or beside its head where the shop hut stands.
  @visibleForTesting
  Offset dropCentre(GardenTile bed) {
    final unit = view.designScale;
    final top = _soil(bed) + _topOf(bed);
    final over = top - Offset(0, _dropGap * unit);
    final beside = _dropRect(over).overlaps(shopHutRect(view))
        ? Offset(_plantRect(bed).right, top.dy) + _dropAside * unit
        : over;
    final behind = (x: bed.x - 2, y: bed.y - 2);
    final foot = _soil(behind).dy + _dropRadius * unit;
    return animator.picture.value.garden.containsKey(behind)
        ? Offset(beside.dx, math.max(beside.dy, foot))
        : beside;
  }

  /// How much of the drop shows: none of it over the face of the mascot.
  @visibleForTesting
  double dropOpacity(GardenTile bed) {
    final fade = _dropFade * view.designScale;
    final glow = _dropGlow * _dropScale * view.designScale;
    final drop = _dropRect(dropCentre(bed)).inflate(glow);
    final near = _faceRect.inflate(fade).intersect(drop);
    return near.isEmpty ? 1 : 1 - math.min(near.shortestSide / fade, 1);
  }

  Rect _dropRect(Offset centre) {
    final unit = view.designScale * _dropScale;
    return Rect.fromLTRB(
      centre.dx - 6 * unit,
      centre.dy - 9 * unit,
      centre.dx + 6 * unit,
      centre.dy + 8 * unit,
    );
  }

  void _paintThirst(Canvas canvas, GardenTile bed) {
    final opacity = dropOpacity(bed);
    if (opacity == 0) return;
    final unit = view.designScale * _dropScale;
    final bob = 1.5 * math.sin(animator.seconds * 2.6 + bed.x);
    final at = dropCentre(bed) - Offset(0, bob * unit);
    final magic = bed == animator.magicBed;
    if (images case final images? when !magic) {
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..scale(unit);
      images.draw(
        canvas,
        #drop,
        _dropArea,
        _density * unit,
        (canvas) => paintWaterDrop(canvas, Offset.zero, 1),
        opacity: opacity,
      );
      canvas.restore();
      return;
    }
    if (opacity < 1) {
      canvas.saveLayer(
        _dropRect(at).inflate(waterDropHeight / 2 * unit),
        Paint()..color = Color.fromRGBO(0, 0, 0, opacity),
      );
    }
    paintWaterDrop(canvas, at, unit, magic: magic);
    // Light on the water itself would tint the blue.
    if (magic) {
      _paintSweep(
        canvas,
        waterDropPath(at, unit * _rimScale),
        goldGlintColor,
        rainbow: true,
      );
    }
    if (opacity < 1) canvas.restore();
  }

  void _paintSparkles(Canvas canvas, GardenTile bed, double t) {
    final unit = view.designScale;
    final centre = _soil(bed) + _topOf(bed) * 0.55;
    final reach = (20 + 32 * (1 - math.pow(1 - t, 3))) * unit;
    final size = 8.5 * unit * math.sin(math.pi * math.min(t * 1.2 + 0.1, 1));
    for (var i = 0; i < 8; i++) {
      final star = starPath(
        along(centre, i * 2 * math.pi / 8 + 0.3, reach),
        size,
      );
      canvas
        ..stroke(star, plantOutline.withValues(alpha: 0.55), 1.6 * unit)
        ..drawPath(star, Paint()..color = _sparkle);
    }
  }

  void _paintButterfly(Canvas canvas, int index) {
    final unit = view.designScale;
    final t = animator.seconds * 0.55 + index * 1.9;
    final beds = view.world.beds;
    final home = beds[(index * 4 + 1) % beds.length];
    final at =
        view.bedCentre(home) +
        Offset(34 * math.sin(t), 12 * math.sin(t * 2.3) - 62) * unit;
    final flap = 0.3 + 0.7 * math.sin(animator.seconds * 8 + index * 1.3).abs();
    final (wing, lit) = _wings[index];
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(0.25 * math.cos(t))
      ..scale(unit * flap, unit);
    for (final side in const [-1.0, 1.0]) {
      final shape = Path()
        ..addOval(
          Rect.fromCenter(center: Offset(5 * side, -3), width: 10, height: 9),
        )
        ..addOval(
          Rect.fromCenter(center: Offset(4 * side, 4), width: 7, height: 7),
        );
      canvas
        ..stroke(shape, plantOutline, gardenOutlineWidth * 2)
        ..drawPath(shape, Paint()..color = wing)
        ..oval(Offset(5.4 * side, -3.2), 4.6, 4, lit);
    }
    canvas
      ..restore()
      ..oval(at, 2.6 * unit, 11 * unit, plantOutline);
  }

  /// What a tap at [point] means. A drop also takes the taps close to it.
  ({bool mascot, GardenTile? bed})? hits(Offset point, {double zoom = 1}) {
    final garden = animator.picture.value.garden;
    double toDrop(GardenTile bed) => (dropCentre(bed) - point).distance;

    final near =
        (thirstyBeds.where((bed) => dropOpacity(bed) > 0).toList()
              ..sort((a, b) => toDrop(a).compareTo(toDrop(b))))
            .firstOrNull;
    final onSoil = view.nearestBed(
      point,
      view.world.beds,
      reach: GardenView.soilReach,
    );
    if (near != null &&
        toDrop(near) <= kMinInteractiveDimension / 2 / zoom &&
        (onSoil == null || toDrop(near) <= (_soil(onSoil) - point).distance)) {
      return (mascot: false, bed: near);
    }
    final beds = garden.keys.toList()
      ..sort((a, b) => (b.x + b.y).compareTo(a.x + a.y));
    for (final bed in beds) {
      if (_plantRect(bed).contains(point)) return (mascot: false, bed: bed);
    }
    return _mascotRect.contains(point) ? (mascot: true, bed: null) : null;
  }

  @override
  bool shouldRepaint(GardenLifePainter oldDelegate) => true;
}
