import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ground_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_life_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/garden_animator.dart';
import 'package:seed_app/features/garden/presentation/garden_labels.dart';

/// The garden itself, with the mascot at work and beds to tap.
class GardenScene extends StatelessWidget {
  const GardenScene({
    required this.animator,
    required this.mascot,
    required this.world,
    required this.garden,
    required this.today,
    required this.choosing,
    required this.liveBeds,
    required this.selected,
    required this.onBed,
    required this.butterflies,
    super.key,
  });

  final GardenAnimator animator;
  final ({String speciesId, int stage}) mascot;

  final GardenWorld world;

  /// The plants as stored, which the picture may still have to reach.
  final Garden garden;
  final String today;

  /// Whether the user now picks one of [liveBeds] for a plant.
  final bool choosing;

  /// The beds that do something on a tap.
  final Set<GardenTile> liveBeds;
  final GardenTile? selected;

  /// Gets the tapped bed, or null for a tap beside the beds.
  final ValueChanged<GardenTile?> onBed;
  final int butterflies;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final view = GardenView.fit(size, world);
        final life = GardenLifePainter(
          view: view,
          animator: animator,
          speciesId: mascot.speciesId,
          stage: mascot.stage,
          today: today,
          openBeds: choosing ? liveBeds : const {},
          selected: selected,
          butterflies: butterflies,
        );
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapUp: (details) => _tap(details.localPosition, view, life),
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            label: AppLocalizations.of(context).gardenSceneLabel,
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    painter: GardenGroundPainter(view: view, dark: dark),
                  ),
                ),
                RepaintBoundary(child: CustomPaint(painter: life)),
                for (final (index, bed) in world.beds.indexed)
                  Positioned.fromRect(
                    rect: _touchRect(view.bedOutline(bed).getBounds()),
                    child: Semantics(
                      sortKey: OrdinalSortKey(index.toDouble()),
                      button: true,
                      selected: bed == selected,
                      enabled: liveBeds.contains(bed),
                      label: _labelOf(context, index + 1, garden[bed]),
                      onTap: liveBeds.contains(bed) ? () => onBed(bed) : null,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _tap(Offset point, GardenView view, GardenLifePainter life) {
    final hit = choosing ? null : life.hits(point);
    final soil = view.nearestBed(point, liveBeds, reach: GardenView.soilReach);
    if (hit != null && hit.mascot && soil == null) {
      animator.greet();
    } else {
      onBed(hit?.bed ?? view.nearestBed(point, liveBeds));
    }
  }

  static Rect _touchRect(Rect bed) => Rect.fromCenter(
    center: bed.center,
    width: math.max(bed.width, kMinInteractiveDimension),
    height: math.max(bed.height, kMinInteractiveDimension),
  );

  String _labelOf(BuildContext context, int number, GardenPlant? plant) {
    final l10n = AppLocalizations.of(context);
    if (plant == null) return l10n.gardenBedEmpty(number);
    final label = l10n.gardenBedPlanted(
      number,
      l10n.plantName(plant.kind),
      l10n.plantStageName(plant.healthOn(today)),
    );
    return plant.thirstyOn(today) ? l10n.gardenBedThirsty(label) : label;
  }
}
