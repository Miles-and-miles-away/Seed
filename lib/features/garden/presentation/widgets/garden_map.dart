import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ground_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_tools.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';
import 'package:seed_app/features/garden/presentation/garden_labels.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_display.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

/// Shows the whole garden from above in a sheet and returns the one of
/// [liveBeds] that the user taps, or null. [onShop] leaves for the shop.
Future<GardenTile?> showGardenMap(
  BuildContext context, {
  required String title,
  required GardenWorld world,
  required Garden garden,
  required GardenDay today,
  required GardenTile? goldenBed,
  required Set<GardenTile> liveBeds,
  required String mascotPath,
  required Offset mascotAt,
  VoidCallback? onShop,
}) => showModalBottomSheet<GardenTile>(
  context: context,
  isScrollControlled: true,
  enableDrag: false,
  shape: sheetShape,
  builder: (context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        spacingLg,
        spacingSm,
        spacingSm,
        spacingLg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: PhraseText(
                    title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const CloseButton(),
            ],
          ),
          const SizedBox(height: spacingSm),
          Flexible(
            child: GardenMap(
              world: world,
              garden: garden,
              today: today,
              goldenBed: goldenBed,
              liveBeds: liveBeds,
              mascotPath: mascotPath,
              mascotAt: mascotAt,
              onBed: (bed) => Navigator.pop(context, bed),
            ),
          ),
          if (onShop != null) ...[
            const SizedBox(height: spacingLg),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(context);
                onShop();
              },
              icon: const Icon(Icons.storefront),
              label: Text(AppLocalizations.of(context).gardenShopOpen),
            ),
          ],
        ],
      ),
    ),
  ),
);

/// Every biome as a grid of beds, seen from above.
class GardenMap extends StatefulWidget {
  const GardenMap({
    required this.world,
    required this.garden,
    required this.today,
    required this.goldenBed,
    required this.liveBeds,
    required this.mascotPath,
    required this.mascotAt,
    required this.onBed,
    super.key,
  });

  final GardenWorld world;
  final Garden garden;
  final GardenDay today;
  final GardenTile? goldenBed;
  final Set<GardenTile> liveBeds;
  final String mascotPath;

  /// In tiles.
  final Offset mascotAt;
  final ValueChanged<GardenTile> onBed;

  @override
  State<GardenMap> createState() => _GardenMapState();
}

class _GardenMapState extends State<GardenMap> {
  static const double _smallestCell = kMinInteractiveDimension;
  static const double _largestCell = 72;
  static const double _nameSize = 16;
  static const double _groundInset = 2;
  static const double _mascotShare = 0.5;
  static const double _closest = 2;

  TransformationController? _place;

  /// The cells of the grid that hold ground, with cell (0, 0) the first of
  /// the home.
  late final Rect _cells = widget.world.sizes.keys
      .map(_cellsOf)
      .reduce((all, part) => all.expandToInclude(part));

  Rect _cellsOf(GardenPlace place) {
    final (:cols, :rows) = widget.world.sizes[place]!;
    return Rect.fromPoints(
      Offset.zero,
      Offset(1.0 * place.xSign * cols, 1.0 * place.ySign * rows),
    );
  }

  @override
  void dispose() {
    _place?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final nameHeight =
          MediaQuery.textScalerOf(context).scale(_nameSize) * 1.5;
      final cell = (constraints.maxWidth / _cells.width).clamp(
        _smallestCell,
        _largestCell,
      );
      final whole = Size(
        _cells.width * cell,
        _cells.height * cell + 2 * nameHeight,
      );
      final shown = constraints.constrain(whole);
      final least = math.min(
        shown.width / whole.width,
        shown.height / whole.height,
      );
      return SizedBox.fromSize(
        size: shown,
        child: InteractiveViewer(
          constrained: false,
          minScale: least,
          maxScale: _closest,
          transformationController: _place ??= TransformationController(
            // A screen reader finds only the beds that are in view.
            MediaQuery.accessibleNavigationOf(context)
                ? Matrix4.diagonal3Values(least, least, 1)
                : _startAt(cell, whole, shown),
          ),
          child: SizedBox.fromSize(
            size: whole,
            child: _buildGrounds(cell, nameHeight),
          ),
        ),
      );
    },
  );

  /// Around the mascot, when the map is larger than the sheet.
  Matrix4 _startAt(double cell, Size whole, Size shown) {
    final mascot = (widget.mascotAt / 2 - _cells.topLeft) * cell;
    double offset(double at, double all, double part) =>
        -(at - part / 2).clamp(0.0, math.max(0, all - part)).toDouble();
    return Matrix4.translationValues(
      offset(mascot.dx, whole.width, shown.width),
      offset(mascot.dy, whole.height, shown.height),
      0,
    );
  }

  Widget _buildGrounds(double cell, double nameHeight) {
    final l10n = AppLocalizations.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    Rect areaOf(Rect cells) {
      final at = cells.shift(-_cells.topLeft);
      return Rect.fromLTRB(
        at.left * cell,
        at.top * cell + nameHeight,
        at.right * cell,
        at.bottom * cell + nameHeight,
      );
    }

    // A crossing between the beds, clear of the signs in the beds.
    final crossing = Offset(
      (widget.mascotAt.dx / 2).roundToDouble(),
      (widget.mascotAt.dy / 2).roundToDouble(),
    );
    final mascot = areaOf(crossing & Size.zero).center;
    final mascotSize = cell * _mascotShare;
    final width = _cells.width * cell;
    final atSide = mascot.dx <= 0 || mascot.dx >= width;
    final top = mascot.dy - mascotSize / 2;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (final place in widget.world.sizes.keys) ...[
          Positioned.fromRect(
            rect: areaOf(_cellsOf(place)).deflate(_groundInset),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: groundColor(
                  terrainOf(biomeAt(place, widget.world.home), dark: dark).top,
                  dark: dark,
                ),
                borderRadius: borderRadiusMd,
              ),
            ),
          ),
          Positioned(
            left: areaOf(_cellsOf(place)).left,
            width: areaOf(_cellsOf(place)).width,
            top: place.ySign < 0 ? 0 : areaOf(_cellsOf(place)).bottom,
            height: nameHeight,
            child: ExcludeSemantics(
              child: Center(
                child: FittedBox(
                  child: Text(
                    l10n.biomeName(biomeAt(place, widget.world.home)),
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
              ),
            ),
          ),
        ],
        for (final bed in widget.world.beds)
          Positioned.fromRect(
            rect: areaOf(
              Offset((bed.x - 1) / 2, (bed.y - 1) / 2) & const Size.square(1),
            ),
            child: _MapBed(
              label: _labelOf(l10n, bed),
              plant: widget.garden[bed],
              terrain: terrainOf(widget.world.biomeOf(bed), dark: dark),
              dark: dark,
              today: widget.today,
              golden: bed == widget.goldenBed,
              onTap: widget.liveBeds.contains(bed)
                  ? () => widget.onBed(bed)
                  : null,
            ),
          ),
        Positioned(
          left: (mascot.dx - mascotSize / 2).clamp(0, width - mascotSize),
          top: atSide
              ? top
              : top.clamp(
                  nameHeight,
                  nameHeight + _cells.height * cell - mascotSize,
                ),
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.primary,
                    width: ringWidth,
                  ),
                ),
                child: MascotAvatar(
                  assetPath: widget.mascotPath,
                  size: mascotSize,
                  animate: false,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _labelOf(AppLocalizations l10n, GardenTile bed) {
    final plant = widget.garden[bed];
    return l10n.gardenMapBed(
      l10n.biomeName(widget.world.biomeOf(bed)),
      (bed.y.abs() + 1) ~/ 2,
      (bed.x.abs() + 1) ~/ 2,
      plant == null
          ? l10n.gardenMapBedFree
          : l10n.plantLabel(
              plant,
              widget.today,
              golden: bed == widget.goldenBed,
            ),
    );
  }
}

class _MapBed extends StatelessWidget {
  const _MapBed({
    required this.label,
    required this.plant,
    required this.terrain,
    required this.dark,
    required this.today,
    required this.golden,
    required this.onTap,
  });

  static const double _inset = 5;

  final String label;
  final GardenPlant? plant;
  final Terrain terrain;
  final bool dark;
  final GardenDay today;
  final bool golden;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final plant = this.plant;
    final free = plant == null && onTap != null;
    final soil = groundColor(terrain.soil, dark: dark);
    final ink = switch (ThemeData.estimateBrightnessForColor(soil)) {
      Brightness.light => plantOutline,
      Brightness.dark => Colors.white,
    };
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadiusMd,
          child: Padding(
            padding: const EdgeInsets.all(_inset),
            child: Ink(
              decoration: BoxDecoration(
                color: soil,
                borderRadius: borderRadiusSm,
                border: Border.all(
                  color: free ? ink : groundColor(bedRim, dark: dark),
                  width: ringWidth,
                ),
              ),
              child: plant != null
                  ? CustomPaint(
                      painter: PlantPortrait(
                        plant.kind,
                        plant.healthOn(today),
                        terrain.plantSoil,
                      ),
                      child: golden || plant.thirstyOn(today)
                          ? ThirstSign(golden: golden)
                          : null,
                    )
                  : free
                  ? Icon(Icons.add, color: ink)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// The drop on a plant that can have water, or a [golden] one.
class ThirstSign extends StatelessWidget {
  const ThirstSign({required this.golden, super.key});

  final bool golden;

  static const double _share = 0.42;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topRight,
    child: FractionallySizedBox(
      widthFactor: _share,
      heightFactor: _share,
      child: CustomPaint(painter: _DropPainter(golden: golden)),
    ),
  );
}

class _DropPainter extends CustomPainter {
  const _DropPainter({required this.golden});

  final bool golden;

  @override
  void paint(Canvas canvas, Size size) => paintWaterDrop(
    canvas,
    size.center(Offset.zero),
    size.shortestSide / waterDropHeight,
    golden: golden,
  );

  @override
  bool shouldRepaint(_DropPainter old) => golden != old.golden;
}
