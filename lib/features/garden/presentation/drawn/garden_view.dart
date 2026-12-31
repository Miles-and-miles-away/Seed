import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/rendering.dart';

import 'package:seed_app/features/garden/domain/garden_grid.dart';

/// The ground of one place in tiles, or of the clearing behind the paths.
typedef GardenGround = ({GardenPlace? place, Rect rect});

/// The ground of the shop hut, which grows once both its neighbours exist.
Rect _clearingOf(Map<GardenPlace, BiomeSize> sizes) {
  final (left, right) = (sizes[GardenPlace.left], sizes[GardenPlace.right]);
  if (left == null || right == null) {
    return const Rect.fromLTRB(-2, -2, 0, 0);
  }
  return Rect.fromLTRB(-2.0 * left.cols, -2.0 * right.rows, 0, 0);
}

/// Where the isometric garden lies on the screen.
///
/// Tile centres are one unit apart. The beds take more than their unit and
/// the paths less, so the plants get the room and the walks stay narrow.
class GardenView {
  /// Fits the whole of [world] into [size].
  factory GardenView.fit(Size size, GardenWorld world) {
    final grounds = <GardenGround>[
      (place: null, rect: _clearingOf(world.sizes)),
      for (final MapEntry(key: place, value: size) in world.sizes.entries)
        (
          place: place,
          rect: Rect.fromPoints(
            Offset.zero,
            Offset(
              place.xSign * 2.0 * size.cols,
              place.ySign * 2.0 * size.rows,
            ),
          ),
        ),
    ];
    // Across the screen runs x - y, and down the screen x + y.
    double furthest(
      double Function(Rect rect) edge,
      double Function(double, double) pick,
    ) => grounds.map((ground) => edge(ground.rect)).reduce(pick);
    final left = furthest((rect) => rect.left - rect.bottom, math.min);
    final right = furthest((rect) => rect.right - rect.top, math.max);
    final back = furthest((rect) => rect.left + rect.top, math.min);
    final front = furthest((rect) => rect.right + rect.bottom, math.max);
    final width = (right - left) / 2 + 2 * lawnMargin;
    final height = (front - back) / 2 + 2 * lawnMargin;
    final heightInTiles = height * _flatness + _headroom + _footroom;
    final tileWidth = math.min(
      size.width / (width + 2 * _sideMargin),
      size.height / heightInTiles,
    );
    final spare = size.height - tileWidth * heightInTiles;
    final top =
        spare * _spareAbove + tileWidth * (_headroom + lawnMargin * _flatness);
    return GardenView._(
      size,
      world,
      grounds,
      tileWidth,
      Offset(
        size.width / 2 - (left + right) / 2 * tileWidth / 2,
        top - back * tileWidth * _flatness / 2,
      ),
      top,
    );
  }

  GardenView._(
    this.size,
    this.world,
    this.grounds,
    this.tileWidth,
    this._origin,
    this.top,
  );

  static const double lawnMargin = 0.85;
  static const double lawnRadius = 0.7;
  static const double bedHalf = 0.66;
  static const double _flatness = 0.66;
  static const double _sideMargin = 0.12;
  static const double _headroom = 0.95;
  static const double _footroom = 0.5;
  static const double _spareAbove = 0.6;
  static const double _designShare = 0.0165;
  static const double _tapReach = 1.3;

  /// Reach that takes in the soil of a bed and no more.
  static const double soilReach = bedHalf;

  final Size size;
  final GardenWorld world;

  /// The clearing first, then every biome.
  final List<GardenGround> grounds;
  final double tileWidth;
  final Offset _origin;

  /// Where the ground farthest up the screen lies.
  final double top;

  double get tileHeight => tileWidth * _flatness;

  /// Screen pixels per design unit of the mascots and plants.
  double get designScale => tileWidth * _designShare;

  Matrix4 get _transform => Matrix4.fromFloat64List(
    Float64List.fromList([
      tileWidth / 2, tileHeight / 2, 0, 0, //
      -tileWidth / 2, tileHeight / 2, 0, 0, //
      0, 0, 1, 0, //
      _origin.dx, _origin.dy, 0, 1,
    ]),
  );

  Offset project(Offset tile) => Offset(
    _origin.dx + (tile.dx - tile.dy) * tileWidth / 2,
    _origin.dy + (tile.dx + tile.dy) * tileHeight / 2,
  );

  Offset unproject(Offset point) {
    final a = (point.dx - _origin.dx) / (tileWidth / 2);
    final b = (point.dy - _origin.dy) / (tileHeight / 2);
    return Offset((a + b) / 2, (b - a) / 2);
  }

  /// The ground of all biomes on the screen, with square corners.
  late final Path floor = grounds
      .map(
        (ground) => onGround(Path()..addRect(ground.rect.inflate(lawnMargin))),
      )
      .reduce((all, part) => Path.combine(PathOperation.union, all, part));

  /// Bounds of the ground on the screen, without what stands on it.
  Rect get groundBounds => floor.getBounds();

  Offset bedCentre(GardenTile bed) =>
      project(Offset(bed.x.toDouble(), bed.y.toDouble()));

  /// A shape drawn from above in tile units, laid on the ground.
  Path onGround(Path shape) => shape.transform(_transform.storage);

  Path bedOutline(GardenTile bed, {double inset = 0}) => onGround(
    Path()..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromCircle(
          center: Offset(bed.x.toDouble(), bed.y.toDouble()),
          radius: bedHalf - inset,
        ),
        Radius.circular(0.24 - inset),
      ),
    ),
  );

  /// The one of [beds] that a tap at [point] means, if it is near any.
  GardenTile? nearestBed(
    Offset point,
    Iterable<GardenTile> beds, {
    double reach = _tapReach,
  }) {
    final tile = unproject(point);
    GardenTile? nearest;
    var closest = reach;
    for (final bed in beds) {
      final away = (tile - Offset(bed.x.toDouble(), bed.y.toDouble())).distance;
      if (away < closest) {
        closest = away;
        nearest = bed;
      }
    }
    return nearest;
  }
}
