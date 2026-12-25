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
import 'package:seed_app/features/garden/presentation/drawn/plants/strawberry.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/sunflower.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/trumpet.dart';
import 'package:seed_app/features/garden/presentation/drawn/plants/twin_vine.dart';

const Color _mound = Color(0xFF7A5236);
const Color _wetMound = Color(0xFF472C1C);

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

/// The top of a plant from where it leaves the soil, in design units.
Offset plantTop(PlantKind? kind, PlantHealth health) => health.dormant
    ? const Offset(0, -dormantHeight)
    : droopedTop(plantArt(kind).heights[health.stage - 1], health.witherStep);

/// How far a plant reaches to each side, in design units.
double plantReach(PlantKind? kind, PlantHealth health) =>
    health.dormant ? dormantReach : plantArt(kind).reaches[health.stage - 1];

final Map<(PlantKind?, int, int, bool), Picture> _stills = {};
final Map<bool, Picture> _dormants = {};

Picture _record(void Function(Canvas canvas) paint) {
  final recorder = PictureRecorder();
  paint(Canvas(recorder));
  return recorder.endRecording();
}

/// Paints one plant with the origin where it leaves the soil, in the
/// design units of the drawn mascots.
void paintPlant(
  Canvas canvas,
  PlantKind? kind,
  PlantHealth health, {
  bool wet = false,
  PlantMoment moment = _still,
}) {
  final dark = moment.dark;
  final (:stage, :witherStep, :dormant, wateringsToGrow: _) = health;
  final brush = PlantBrush(canvas, witherStep: witherStep, dark: dark)
    ..oval(const Offset(0, 1), 24, 9, wet ? _wetMound : _mound);
  Picture recorded(void Function(PlantBrush brush) paint) => _record(
    (canvas) => paint(PlantBrush(canvas, witherStep: witherStep, dark: dark)),
  );
  if (dormant) {
    canvas.drawPicture(_dormants[dark] ??= recorded(paintDormant));
    paintSnooze(brush, moment.time);
    return;
  }
  final art = plantArt(kind);
  canvas.save();
  brush.droop();
  if (health.fullGrown) art.paintBehind(brush, moment);
  canvas.drawPicture(
    _stills[(kind, stage, witherStep, dark)] ??= recorded(
      (brush) => art.paint(brush, stage),
    ),
  );
  if (health.fullGrown) art.paintFront(brush, moment);
  canvas.restore();
}

/// A plant on its own, such as a seed's portrait in the tray. All stages
/// of a kind share one scale, so that a portrait shows the growth.
class PlantPortrait extends CustomPainter {
  const PlantPortrait(this.kind, [this.health = fullHealth]);

  final PlantKind? kind;
  final PlantHealth health;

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
    paintPlant(canvas, kind, health);
    canvas.restore();
  }

  @override
  bool shouldRepaint(PlantPortrait oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.health != health;
}
