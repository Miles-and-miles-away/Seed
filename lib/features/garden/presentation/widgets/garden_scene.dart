import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ground_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_hut.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_life_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_rain.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/garden_animator.dart';
import 'package:seed_app/features/garden/presentation/garden_camera.dart';
import 'package:seed_app/features/garden/presentation/garden_labels.dart';

/// The garden itself, with the mascot at work and beds to tap, as the
/// camera shows it.
class GardenScene extends StatefulWidget {
  const GardenScene({
    required this.animator,
    required this.camera,
    required this.mascot,
    required this.world,
    required this.garden,
    required this.today,
    required this.openBeds,
    required this.liveBeds,
    required this.selected,
    required this.onBed,
    required this.onShop,
    required this.butterflies,
    super.key,
  });

  final GardenAnimator animator;
  final GardenCamera camera;
  final ({String speciesId, int stage}) mascot;

  final GardenWorld world;

  /// The plants as stored, which the picture may still have to reach.
  final Garden garden;
  final String today;

  /// The empty beds that ask for a seed.
  final Set<GardenTile> openBeds;

  /// The beds that do something on a tap.
  final Set<GardenTile> liveBeds;
  final GardenTile? selected;

  /// Gets the tapped bed, or null for a tap beside the beds.
  final ValueChanged<GardenTile?> onBed;
  final VoidCallback onShop;
  final int butterflies;

  @override
  State<GardenScene> createState() => _GardenSceneState();
}

class _GardenSceneState extends State<GardenScene> {
  late double _seconds = widget.animator.seconds;
  double _pinch = 1;

  @override
  void initState() {
    super.initState();
    widget.animator.addListener(_follow);
  }

  @override
  void dispose() {
    widget.animator.removeListener(_follow);
    super.dispose();
  }

  void _follow() {
    final GardenAnimator(:seconds, :gardener) = widget.animator;
    widget.camera.advance(seconds - _seconds, mascot: gardener.position);
    _seconds = seconds;
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final GardenScene(:animator, :camera, :mascot, :world) = widget;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final view = GardenView.fit(size, world);
        camera.show(view, mascot: animator.gardener.position);
        final life = GardenLifePainter(
          view: view,
          animator: animator,
          speciesId: mascot.speciesId,
          stage: mascot.stage,
          today: widget.today,
          openBeds: widget.openBeds,
          selected: widget.selected,
          butterflies: widget.butterflies,
          dark: dark,
          visible: camera,
        );
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapUp: (details) =>
              _tap(camera.toScene(details.localPosition), view, life),
          onScaleStart: (_) => _pinch = 1,
          onScaleUpdate: (details) {
            camera.drag(
              details.focalPointDelta,
              at: details.localFocalPoint,
              zoom: details.scale / _pinch,
            );
            _pinch = details.scale;
          },
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            label: AppLocalizations.of(context).gardenSceneLabel,
            child: Stack(
              fit: StackFit.expand,
              children: [
                for (final painter in <CustomPainter>[
                  GardenSkyPainter(view: view, dark: dark),
                  RainbowPainter(view: view, animator: animator),
                ])
                  RepaintBoundary(child: CustomPaint(painter: painter)),
                ClipRect(
                  child: AnimatedBuilder(
                    animation: camera,
                    builder: (context, scene) =>
                        Transform(transform: camera.transform, child: scene),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        for (final painter in <CustomPainter>[
                          GardenGroundPainter(view: view, dark: dark),
                          life,
                        ])
                          RepaintBoundary(child: CustomPaint(painter: painter)),
                        ..._labels(view),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _labels(GardenView view) {
    final GardenScene(:world, :garden, :liveBeds, :onBed) = widget;
    return [
      for (final (index, bed) in world.beds.indexed)
        Positioned.fromRect(
          rect: _touchRect(view.bedOutline(bed).getBounds()),
          child: Semantics(
            sortKey: OrdinalSortKey(index.toDouble()),
            button: true,
            selected: bed == widget.selected,
            enabled: liveBeds.contains(bed),
            label: _labelOf(context, index + 1, garden[bed]),
            onTap: liveBeds.contains(bed) ? () => onBed(bed) : null,
          ),
        ),
      Positioned.fromRect(
        rect: _touchRect(shopHutRect(view)),
        child: Semantics(
          sortKey: OrdinalSortKey(world.beds.length.toDouble()),
          button: true,
          label: AppLocalizations.of(context).gardenShopHut,
          onTap: widget.onShop,
        ),
      ),
    ];
  }

  void _tap(Offset point, GardenView view, GardenLifePainter life) {
    final GardenScene(:liveBeds, :onBed) = widget;
    final hit = life.hits(point);
    final soil = view.nearestBed(point, liveBeds, reach: GardenView.soilReach);
    if (hit != null && hit.mascot && soil == null) {
      widget.animator.greet();
    } else if (hit == null &&
        soil == null &&
        _touchRect(shopHutRect(view)).contains(point)) {
      widget.onShop();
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
    return plant == null
        ? l10n.gardenBedEmpty(number)
        : l10n.gardenBedPlanted(number, l10n.plantLabel(plant, widget.today));
  }
}
