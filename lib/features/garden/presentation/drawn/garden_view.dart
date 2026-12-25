import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/rendering.dart';

import 'package:seed_app/features/garden/domain/garden_grid.dart';

/// Where the isometric garden lies on the screen.
///
/// Tile centres are one unit apart. The beds take more than their unit and
/// the paths less, so the plants get the room and the walks stay narrow.
class GardenView {
  /// Fits the whole of [world] into [size].
  factory GardenView.fit(Size size, GardenWorld world) {
    // Across the screen runs x - y, and down the screen x + y.
    final across = [for (final tile in world.paths) tile.x - tile.y];
    final down = [for (final tile in world.paths) tile.x + tile.y];
    final (left, right) = (across.reduce(math.min), across.reduce(math.max));
    final (back, front) = (down.reduce(math.min), down.reduce(math.max));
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
      tileWidth,
      Offset(
        size.width / 2 - (left + right) / 2 * tileWidth / 2,
        top - back * tileWidth * _flatness / 2,
      ),
      top,
    );
  }

  const GardenView._(
    this.size,
    this.world,
    this.tileWidth,
    this._origin,
    this.top,
  );

  static const double lawnMargin = 0.85;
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
  final double tileWidth;
  final Offset _origin;

  /// Where the path farthest up the screen lies.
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
    final a = (point.dx - _origin.dx) / (tileWidth / 2);
    final b = (point.dy - _origin.dy) / (tileHeight / 2);
    final tile = Offset((a + b) / 2, (b - a) / 2);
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
