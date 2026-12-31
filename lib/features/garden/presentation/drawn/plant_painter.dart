import 'dart:math' as math;
import 'dart:ui' show Picture, PictureRecorder;

import 'package:flutter/rendering.dart';

import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/dandelion.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/dewdrop.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/dormant.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/fiddlehead.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/golden_lavender.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/gourd.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/lantern.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/mystery_sprout.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/pinwheel.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/plant_brush.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/seeds.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/strawberry.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/sunflower.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/trumpet.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/twin_vine.dart';
import 'package:seed_app/features/garden/presentation/drawn/still_images.dart';

/// The colours of the ground that a plant stands in: under its [foot], the
/// [mound] and [hollow] round a seed, and the [bump] over a sleeping sprout.
typedef PlantSoil = ({
  Color foot,
  Color mound,
  Color hollow,
  Color bump,
  Color bumpLit,
});

const PlantSoil plantEarth = (
  foot: Color(0xFF7A5236),
  mound: Color(0xFF7A5236),
  hollow: Color(0xFF3B2416),
  bump: Color(0xFF8E6242),
  bumpLit: Color(0xFFA97A55),
);

/// A seed in turned soil, in design units.
const double _sownHeight = 19;
const double _sownReach = 14;
const double _sownScale = 0.5;

const PlantMoment _still = (time: 0, dark: false, mascotSide: 1);

PlantArt plantArt(PlantKind? kind) => switch (kind) {
  null => const MysterySprout(),
  PlantKind.sunflower => const Sunflower(),
  PlantKind.pinwheel => const Pinwheel(),
  PlantKind.dandelion => const Dandelion(),
  PlantKind.strawberry => const Strawberry(),
  PlantKind.lantern => const Lantern(),
  PlantKind.gourd => const Gourd(),
  PlantKind.dewdrop => const Dewdrop(),
  PlantKind.twinVine => const TwinVine(),
  PlantKind.trumpet => const Trumpet(),
  PlantKind.fiddlehead => const Fiddlehead(),
  PlantKind.lavender => const GoldenLavender(),
};

const double _gardenScale = 0.85;

/// The tallest plant in the garden, so that the mascot shows behind it.
const double _gardenHeight = 62;

/// The size of a plant in the garden against its art.
double gardenScaleOf(PlantKind? kind) =>
    math.min(_gardenScale, _gardenHeight / plantArt(kind).heights.last);

/// The top of a plant from where it leaves the soil, in design units.
Offset plantTop(PlantKind? kind, PlantHealth health) => health.dormant
    ? const Offset(0, -dormantHeight)
    : health.stage == 0
    ? const Offset(0, -_sownHeight)
    : droopedTop(plantArt(kind).heights[health.stage - 1], _wither(health));

/// How dry a plant looks. The last wither step of a stage looks like the
/// first one of the stage below.
int _wither(PlantHealth health) => health.witherStep == 0 || health.stage == 0
    ? health.witherStep
    : plantStageCount - health.stage + health.witherStep;

/// How far a plant reaches to each side, in design units.
double plantReach(PlantKind? kind, PlantHealth health) => health.dormant
    ? dormantReach
    : health.stage == 0
    ? _sownReach
    : plantArt(kind).reaches[health.stage - 1];

final Map<(PlantKind?, int, int, bool), Picture> _stills = {};
final Map<(PlantKind?, int, bool, PlantSoil), Picture> _sown = {};
final Map<(bool, PlantSoil), Picture> _dormants = {};

/// Room for the line round a plant, and for what hangs over its reach.
const double _stillMargin = 14;

Picture _record(void Function(Canvas canvas) paint) {
  final recorder = PictureRecorder();
  paint(Canvas(recorder));
  return recorder.endRecording();
}

/// Paints one plant with the origin where it leaves the soil, in the
/// design units of the drawn mascots. Its still parts come from [images], if
/// any, for a screen with [density] pixels per unit.
void paintPlant(
  Canvas canvas,
  PlantKind? kind,
  PlantHealth health, {
  PlantSoil soil = plantEarth,
  Color wet = const Color(0x00000000),
  PlantMoment moment = _still,
  StillImages? images,
  double density = 1,
}) {
  final dark = moment.dark;
  final light = dark ? plantMoonlight : null;
  final (:stage, :witherStep, :dormant, wateringsToGrow: _) = health;
  final wither = _wither(health);
  final brush = PlantBrush(canvas, wither: wither, light: light);
  if (soil.foot.a > 0) {
    PlantBrush(
      canvas,
      light: light,
    ).oval(const Offset(0, 1), 24, 9, Color.alphaBlend(wet, soil.foot));
  }
  Picture recorded(void Function(PlantBrush brush) paint) => _record(
    (canvas) => paint(PlantBrush(canvas, wither: wither, light: light)),
  );
  if (dormant) {
    canvas.drawPicture(
      _dormants[(dark, soil)] ??= recorded(
        (brush) => paintDormant(brush, soil.bump, soil.bumpLit),
      ),
    );
    paintSnooze(brush, moment.time);
    return;
  }
  if (stage == 0) {
    canvas.drawPicture(
      _sown[(kind, witherStep, dark, soil)] ??= recorded(
        (brush) => _paintSown(brush, kind!, soil),
      ),
    );
    return;
  }
  final art = plantArt(kind);
  canvas.save();
  brush.droop();
  if (health.fullGrown) art.paintBehind(brush, moment);
  final key = (kind, stage, witherStep, dark);
  final still = _stills[key] ??= recorded((brush) => art.paint(brush, stage));
  if (images == null) {
    canvas.drawPicture(still);
  } else {
    final reach = art.reaches[stage - 1] + _stillMargin;
    final area = Rect.fromLTRB(
      -reach,
      -art.heights[stage - 1] - _stillMargin,
      reach,
      _stillMargin,
    );
    images.draw(
      canvas,
      key,
      area,
      density,
      (canvas) => canvas.drawPicture(still),
    );
  }
  if (health.fullGrown) art.paintFront(brush, moment);
  canvas.restore();
}

/// The seed of [kind] in a hollow of turned soil, ready for its first water.
void _paintSown(PlantBrush brush, PlantKind kind, PlantSoil soil) => brush
  ..oval(Offset.zero, 22, 8, soil.hollow)
  ..at(
    const Offset(0, -7),
    angle: 0.25,
    scale: _sownScale,
    () => paintSeed(brush, kind),
  )
  ..oval(const Offset(-8, 3), 9, 5, soil.mound)
  ..oval(const Offset(1, 4), 12, 5.6, soil.mound)
  ..oval(const Offset(9, 3), 8, 4.6, soil.mound);

/// The seed of [kind], and if [marked] the symbol of its action category.
class SeedPortrait extends CustomPainter {
  const SeedPortrait(this.kind, {this.marked = true});

  final PlantKind kind;
  final bool marked;

  static const double _margin = 2;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.shortestSide / 2 / (seedReach.height + _margin));
    final brush = PlantBrush(canvas);
    paintSeed(brush, kind);
    if (marked) paintSeedMark(brush, kind);
    canvas.restore();
  }

  @override
  bool shouldRepaint(SeedPortrait oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.marked != marked;
}

/// A plant on its own. All stages of a kind share one scale.
class PlantPortrait extends CustomPainter {
  const PlantPortrait(
    this.kind, [
    this.health = fullHealth,
    this.soil = plantEarth,
  ]);

  final PlantKind? kind;
  final PlantHealth health;
  final PlantSoil soil;

  static const double _margin = 6;

  @override
  void paint(Canvas canvas, Size size) {
    final art = plantArt(kind);
    final scale = math.min(
      size.height / (art.heights.last + _margin * 2),
      size.width / (art.reaches.reduce(math.max) + _margin) / 2,
    );
    final leans = plantTop(kind, health).dx / 2;
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(size.width / 2 - leans * scale, size.height - _margin * scale)
      ..scale(scale);
    paintPlant(canvas, kind, health, soil: soil);
    canvas.restore();
  }

  @override
  bool shouldRepaint(PlantPortrait oldDelegate) =>
      oldDelegate.kind != kind ||
      oldDelegate.health != health ||
      oldDelegate.soil != soil;
}
