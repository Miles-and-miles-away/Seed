import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show kMinInteractiveDimension;
import 'package:flutter/rendering.dart';

import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/gardener.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_hut.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_rain.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_tools.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';
import 'package:seed_app/features/garden/presentation/garden_animator.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart';

const Color _grain = Color(0xFF6B4A2B);
const Color _sparkle = Color(0xFFFFE27A);
const Color _wetSoil = Color(0x8C24140A);
const Color _seed = Color(0xFFE9C98A);
const Color _badge = Color(0xFF4C9138);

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
  }) : super(repaint: Listenable.merge([animator, visible]));

  final GardenView view;
  final GardenAnimator animator;
  final String speciesId;
  final int stage;

  /// The day that decides which plants show a drop.
  final String today;

  /// Empty beds that ask for a seed.
  final Set<GardenTile> openBeds;
  final GardenTile? selected;

  /// How many butterflies visit, up to [maxButterflies].
  final int butterflies;
  final bool dark;

  /// The part of the scene on screen, or null when the whole scene shows.
  final ValueListenable<Rect>? visible;

  static const double _bedRaise = 0.07;
  static const double _windLean = 0.035;
  static const double _windPeriod = 4.2;
  static const double _mascotScale = 0.85;
  static const double _mascotReach = 24;
  static const List<double> _mascotHeights = [44, 66, 78, 88];
  static const double _dropScale = 1.25;
  static const double _dropGap = 15;
  static const Offset _dropAside = Offset(10, 12);
  static const double _dropRisePerOverlap = 6;

  /// How clear a plant before the mascot gets, and the overlap in design
  /// units at which that begins and is complete.
  static const double _fadedOpacity = 0.4;
  static const double _fadeFrom = 5;
  static const double _fadeUntil = 17;
  static const double _walkBounce = 2.6;
  static const double _hopBounce = 7;

  /// Room round the soil for the largest plant with all that it lets fly.
  static const double _plantClearance = 75;
  static const double _plantHeadroom = 125;

  /// Tiles between a plant and a mascot that is fully to one side of it.
  static const double _sideTiles = 1.6;

  /// Where a mascot with no arms makes its tools float, from its side.
  static const Offset _float = Offset(9, -20);
  static const Offset _feet = Offset(
    DrawnMascotPainter.designSize / 2,
    DrawnMascotPainter.groundY,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final gardener = animator.gardener;
    final (:garden, :health, :pending) = animator.picture.value;
    final pulse = 0.5 + 0.5 * math.sin(animator.seconds * 3.4);
    final raining = animator.raining;
    for (final bed in view.world.beds.where(_shows)) {
      if (_isWet(garden[bed])) _paintWetSoil(canvas, bed);
      if (bed == selected) _paintRing(canvas, bed);
    }
    final depth = gardener.position.dx + gardener.position.dy;
    final beds = garden.keys.where(_shows).toList()
      ..sort((a, b) => (a.x + a.y).compareTo(b.x + b.y));
    for (final bed in pending.where(_shows)) {
      if (!garden.containsKey(bed)) _paintSown(canvas, bed);
    }
    for (final bed in openBeds.where(_shows)) {
      _paintPlus(canvas, bed, 1 + 0.12 * pulse);
    }
    var mascotDue = true;
    for (final bed in beds) {
      if (mascotDue && bed.x + bed.y > depth) {
        _paintMascot(canvas);
        mascotDue = false;
      }
      final opacity = opacityOf(bed);
      if (opacity < 1) {
        canvas.saveLayer(
          null,
          Paint()..color = plantOutline.withValues(alpha: opacity),
        );
      }
      _paintBedPlant(canvas, bed, garden[bed]!, health[bed]!);
      if (opacity < 1) canvas.restore();
    }
    if (mascotDue) _paintMascot(canvas);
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
      paintRain(canvas, view, visible?.value ?? Offset.zero & size, raining);
    }
  }

  bool _shows(GardenTile bed) {
    final soil = _soil(bed);
    final unit = view.designScale;
    return visible?.value.overlaps(
          Rect.fromLTRB(
            soil.dx - _plantClearance * unit,
            soil.dy - _plantHeadroom * unit,
            soil.dx + _plantClearance * unit,
            soil.dy + view.tileHeight,
          ),
        ) ??
        true;
  }

  Rect _standing(Offset foot, double halfWidth, double height) => Rect.fromLTRB(
    foot.dx - halfWidth,
    foot.dy - height,
    foot.dx + halfWidth,
    foot.dy,
  );

  Rect get _mascotRect {
    final scale = view.designScale * _mascotScale;
    return _standing(
      view.project(animator.gardener.position),
      _mascotReach * scale,
      _mascotHeights[stage - 1] * scale,
    );
  }

  Rect _plantRect(GardenTile bed) {
    final (:garden, :health, pending: _) = animator.picture.value;
    final top = _topOf(bed);
    return _standing(
      _soil(bed) + Offset(top.dx / 2, 0),
      plantReach(garden[bed]!.kind, health[bed]!) * view.designScale,
      -top.dy,
    );
  }

  /// A plant that hides the mascot lets it show through.
  @visibleForTesting
  double opacityOf(GardenTile bed) {
    final position = animator.gardener.position;
    if (bed.x + bed.y <= position.dx + position.dy) return 1;
    final shared = _plantRect(bed).intersect(_mascotRect);
    final overlap = shared.isEmpty ? 0 : shared.shortestSide / view.designScale;
    final hidden = (overlap - _fadeFrom) / (_fadeUntil - _fadeFrom);
    return 1 - (1 - _fadedOpacity) * hidden.clamp(0.0, 1.0);
  }

  bool _isWet(GardenPlant? plant) => plant != null && !plant.thirstyOn(today);

  void _paintWetSoil(Canvas canvas, GardenTile bed) => canvas.drawPath(
    view
        .bedOutline(bed, inset: 0.1)
        .shift(Offset(0, -view.tileWidth * _bedRaise)),
    Paint()..color = _wetSoil,
  );

  Offset _soil(GardenTile bed) =>
      view.bedCentre(bed) - Offset(0, view.tileWidth * _bedRaise);

  /// Turned soil with a seed, for a bed that the mascot still has to visit.
  void _paintSown(Canvas canvas, GardenTile bed) {
    final soil = _soil(bed);
    canvas
      ..save()
      ..translate(soil.dx, soil.dy)
      ..scale(view.designScale)
      ..inked(
        Path()..addOval(
          Rect.fromCenter(center: Offset.zero, width: 30, height: 17),
        ),
        _wetSoil,
      )
      ..rotate(-0.5)
      ..inked(
        Path()..addOval(
          Rect.fromCenter(center: const Offset(0, -1), width: 13, height: 8),
        ),
        _seed,
      )
      ..restore();
  }

  void _paintPlus(Canvas canvas, GardenTile bed, double scale) {
    final unit = view.tileWidth * scale;
    final arm = unit * 0.09;
    final centre = _soil(bed);
    canvas
      ..drawCircle(centre, unit * 0.2, Paint()..color = plantOutline)
      ..drawCircle(centre, unit * 0.175, Paint()..color = _badge)
      ..stroke(
        Path()
          ..moveTo(centre.dx - arm, centre.dy)
          ..lineTo(centre.dx + arm, centre.dy)
          ..moveTo(centre.dx, centre.dy - arm)
          ..lineTo(centre.dx, centre.dy + arm),
        glowColor,
        unit * 0.055,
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
    canvas
      ..save()
      ..translate(soil.dx, soil.dy)
      ..skew(_windLean * math.sin(phase), 0)
      ..scale(view.designScale * width, view.designScale * pop);
    final aside = view.project(animator.gardener.position).dx - soil.dx;
    paintPlant(
      canvas,
      plant.kind,
      health,
      wet: _isWet(plant),
      moment: (
        // Neighbours of one kind must not move as one.
        time: animator.reduceMotion ? 0 : seconds + bed.x * 1.7 + bed.y * 2.9,
        dark: dark,
        mascotSide: (aside / (view.tileWidth * _sideTiles)).clamp(-1.0, 1.0),
      ),
    );
    canvas.restore();
  }

  Offset _handOf(DrawnMascotPainter painter) =>
      painter.joints.handR + (_armless(painter) ? _float : Offset.zero);

  static bool _armless(DrawnMascotPainter painter) =>
      painter.rig.armLength == 0;

  void _paintMascot(Canvas canvas) {
    final gardener = animator.gardener;
    final walking = gardener.activity == GardenerActivity.walk;
    final painter = drawnMascotPainter(speciesId, stage, animator.pose);
    final armless = _armless(painter);
    final bounce = armless ? _hopBounce : _walkBounce;
    final lift = walking
        ? strollBounce(animator.walkSeconds) * bounce * animator.stride
        : 0.0;
    final ground = view.project(gardener.position);
    final scale = view.designScale * _mascotScale;
    canvas
      ..save()
      ..translate(ground.dx, ground.dy - lift * scale)
      ..scale(scale * animator.turn, scale)
      ..translate(-_feet.dx, -_feet.dy);
    const size = Size.square(DrawnMascotPainter.designSize);
    if (animator.pose.away) {
      _paintHeld(canvas, _handOf(painter));
      painter.paint(canvas, size);
    } else {
      painter.paint(canvas, size);
      _paintHeld(canvas, _handOf(painter));
    }
    canvas.restore();
  }

  void _paintHeld(Canvas canvas, Offset hand) {
    final progress = animator.taskProgress;
    switch (animator.gardener.task?.activity) {
      case GardenerActivity.plant:
        paintSeedPouch(canvas, hand, pourTilt(progress ?? 0));
      case GardenerActivity.water:
        paintWateringCan(canvas, hand, pourTilt(progress ?? 0));
      case _:
    }
  }

  /// The water or seeds in the air.
  void _paintPour(Canvas canvas) {
    final gardener = animator.gardener;
    final progress = animator.taskProgress;
    if (progress == null) return;
    final painter = drawnMascotPainter(speciesId, stage, animator.pose);
    final hand = _handOf(painter);
    final ground = view.project(gardener.position);
    final scale = view.designScale * _mascotScale;
    Offset onScreen(Offset design) =>
        ground + (design - _feet).scale(scale * animator.turn, scale);
    if (gardener.activity == GardenerActivity.water) {
      _paintShower(
        canvas,
        onScreen(canRose(hand, pourTilt(progress))),
        _soil(gardener.focus!),
        progress,
      );
    } else if (gardener.activity == GardenerActivity.plant) {
      _paintSeeds(
        canvas,
        onScreen(hand + const Offset(9, 4)),
        _soil(gardener.focus!),
        progress,
      );
    }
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
    return plantTop(garden[bed]!.kind, health[bed]!) * view.designScale;
  }

  bool _showsDrop(GardenTile bed) {
    final (:garden, health: _, :pending) = animator.picture.value;
    return !pending.contains(bed) && garden[bed]!.thirstyOn(today);
  }

  /// Over the plant, or beside its head where the shop hut stands.
  @visibleForTesting
  Offset dropCentre(GardenTile bed) {
    final unit = view.designScale;
    final top = _soil(bed) + _topOf(bed);
    final over = top - Offset(0, _dropGap * unit);
    final beside = _dropRect(over).overlaps(shopHutRect(view))
        ? Offset(_plantRect(bed).right, top.dy) + _dropAside * unit
        : over;
    return beside - Offset(0, _riseOf(_dropRect(beside)));
  }

  /// How far [drop] rises to clear the mascot, without a jump as it passes.
  double _riseOf(Rect drop) {
    final shared = drop.intersect(_mascotRect);
    return shared.isEmpty
        ? 0
        : math.min(
            drop.bottom - _mascotRect.top,
            shared.shortestSide * _dropRisePerOverlap,
          );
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
    final unit = view.designScale * _dropScale;
    final bob = 1.5 * math.sin(animator.seconds * 2.6 + bed.x);
    final at = dropCentre(bed) - Offset(0, bob * unit);
    paintWaterDrop(canvas, at, unit);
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

  /// What a tap at [point] means: the drop, plant, soil or mascot under the
  /// finger, and next to those the nearest drop.
  ({bool mascot, GardenTile? bed})? hits(Offset point) {
    final garden = animator.picture.value.garden;
    double toDrop(GardenTile bed) => (dropCentre(bed) - point).distance;

    final drops = garden.keys.where(_showsDrop).toList()
      ..sort((a, b) => toDrop(a).compareTo(toDrop(b)));
    final near = drops.firstOrNull;
    if (near != null && _dropRect(dropCentre(near)).contains(point)) {
      return (mascot: false, bed: near);
    }
    final beds = garden.keys.toList()
      ..sort((a, b) => (b.x + b.y).compareTo(a.x + a.y));
    for (final bed in beds) {
      if (_plantRect(bed).contains(point)) return (mascot: false, bed: bed);
    }
    if (_mascotRect.contains(point)) return (mascot: true, bed: null);
    final onSoil = view.nearestBed(
      point,
      view.world.beds,
      reach: GardenView.soilReach,
    );
    return near != null &&
            onSoil == null &&
            toDrop(near) <= kMinInteractiveDimension / 2
        ? (mascot: false, bed: near)
        : null;
  }

  @override
  bool shouldRepaint(GardenLifePainter oldDelegate) => true;
}
