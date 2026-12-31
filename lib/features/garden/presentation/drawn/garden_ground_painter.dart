import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_decor.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_fence.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_hut.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_sky_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';

typedef Terrain = ({
  Color top,
  Color edge,
  Color path,
  Color soil,
  Color furrow,

  /// The tint of a bed with water.
  Color wet,
  PlantSoil plantSoil,

  /// The line round a bed that asks for a seed.
  Color open,

  /// The light that sweeps across that bed.
  Color sweep,

  /// Paints the path of the biome on its land.
  void Function(Canvas, GardenView, _Land, Path, _Litter)? paving,
});

const Color _wetEarth = Color(0x8C24140A);

const Color _grass = Color(0xFF93CC68);

const Terrain _meadow = (
  top: _grass,
  edge: Color(0xFF6FAE4C),
  path: _grass,
  soil: _soil,
  furrow: _furrow,
  wet: _wetEarth,
  plantSoil: plantEarth,
  open: AppColors.gold,
  sweep: AppColors.gold,
  paving: null,
);

const Color _yellowSand = Color(0xFFFFD35C);
const Color _yellowSandFurrow = Color(0xFFE0A93A);
const Color _pathSand = Color(0xFFE9C48A);

typedef _Tide = ({
  Color ripple,
  Color drying,
  Color foam,
  Color shallows,
  Color deeper,
});

const _Tide _dayTide = (
  ripple: Color(0xFFD3A467),
  drying: Color(0xFFD3AB7C),
  foam: Color(0xFFFDFEFA),
  shallows: Color(0xFF8FDCE0),
  deeper: Color(0xFF63C3D3),
);
const _Tide _nightTide = (
  ripple: Color(0xFFCDB371),
  drying: Color(0xFFBCA76C),
  foam: Color(0xFFFFFFE8),
  shallows: Color(0xFF62B3AD),
  deeper: Color(0xFF418790),
);

/// Sand stays yellow with water, and heaps up without a dark spot.
const Terrain _coast = (
  top: Color(0xFFF0CE8E),
  edge: Color(0xFFD9AC66),
  path: _pathSand,
  soil: _yellowSand,
  furrow: _yellowSandFurrow,
  wet: Color(0x00000000),
  plantSoil: (
    foot: Color(0x00000000),
    mound: Color(0xFFEDB845),
    hollow: Color(0xFFB97F22),
    bump: Color(0xFFF0BC4A),
    bumpLit: Color(0xFFFFE08C),
  ),
  open: plantOutline,
  sweep: Color(0xFFFFFFFF),
  paving: _paveTide,
);

/// Sand by night. The moonlight goes over the ground, not over the marks.
const Terrain _nightCoast = (
  top: Color(0xFFFFF3A0),
  edge: Color(0xFFC0AB6C),
  path: Color(0xFFFFE78E),
  soil: Color(0xFFFFCD4B),
  furrow: Color(0xFFC49739),
  wet: Color(0x73241E28),
  plantSoil: (
    foot: Color(0x00000000),
    mound: Color(0xFF907539),
    hollow: Color(0xFF644F2E),
    bump: Color(0xFFC1A04C),
    bumpLit: Color(0xFFE7C563),
  ),
  open: AppColors.gold,
  sweep: AppColors.gold,
  paving: _paveTide,
);

const Color _humus = Color(0xFF5A3D2E);
const Color _humusFurrow = Color(0xFF3F2920);

const PlantSoil _plantHumus = (
  foot: Color(0xFF4A3125),
  mound: Color(0xFF4A3125),
  hollow: Color(0xFF2A1A12),
  bump: Color(0xFF8E6242),
  bumpLit: Color(0xFFA97A55),
);

const Terrain _forest = (
  top: Color(0xFF4F7F4A),
  edge: Color(0xFF386039),
  path: Color(0xFF9C6238),
  soil: _humus,
  furrow: _humusFurrow,
  wet: _wetEarth,
  plantSoil: _plantHumus,
  open: AppColors.gold,
  sweep: AppColors.gold,
  paving: _paveLeaves,
);

const Terrain _nightForest = (
  top: Color(0xFF5C873E),
  edge: Color(0xFF416431),
  path: Color(0xFF795439),
  soil: Color(0xFF6F5036),
  furrow: Color(0xFF493424),
  wet: Color(0x8C0E0806),
  plantSoil: _plantHumus,
  open: AppColors.gold,
  sweep: AppColors.gold,
  paving: _paveLeaves,
);

Terrain terrainOf(Biome biome, {required bool dark}) => switch (biome) {
  Biome.coast => dark ? _nightCoast : _coast,
  Biome.forest => dark ? _nightForest : _forest,
  Biome.meadow => _meadow,
};

/// Whether a flowerbed hides [spot] by more than [cover].
bool _isOnBed(GardenWorld world, Offset spot, {double cover = 0}) {
  int odd(double at) => (at / 2).floor() * 2 + 1;
  final (x, y) = (odd(spot.dx), odd(spot.dy));
  final reach = GardenView.bedHalf - cover;
  return (spot.dx - x).abs() <= reach &&
      (spot.dy - y).abs() <= reach &&
      world.isBed((x: x, y: y));
}

/// Whether a flowerbed hides all of [outline] but for its round corners.
bool _underBed(GardenWorld world, List<Offset> outline) =>
    outline.every((spot) => _isOnBed(world, spot, cover: 0.08));

/// Where the sea starts, past the path at the clearing.
const double _shoreStart = 1.4;

/// Sand with ripples, and the tide coming in from the open side.
void _paveTide(
  Canvas canvas,
  GardenView view,
  _Land land,
  Path path,
  _Litter litter,
) {
  final tide = litter.dark ? _nightTide : _dayTide;
  final toSea = land.place.xSign;
  // Drawn with the sea on the left.
  Offset turned(Offset at) => Offset(-toSea * at.dx, at.dy);
  final mirror = Matrix4.diagonal3Values(-1.0 * toSea, 1, 1).storage;
  Path onGround(Path shape) => view.onGround(shape.transform(mirror));
  final rect = Rect.fromPoints(
    turned(land.paved.topLeft),
    turned(land.paved.bottomRight),
  );
  Path shore(double reach, double wave) {
    final line = Path()
      ..moveTo(rect.left - 1, _shoreStart - reach)
      ..quadraticBezierTo(
        rect.left + reach,
        _shoreStart - reach,
        rect.left + reach,
        _shoreStart,
      );
    for (var y = _shoreStart; y < rect.bottom + 1; y += 0.8) {
      line
        ..relativeQuadraticBezierTo(wave, 0.2, 0, 0.4)
        ..relativeQuadraticBezierTo(-wave, 0.2, 0, 0.4);
    }
    return line;
  }

  Path sea(double reach, double wave) => onGround(
    shore(reach, wave)
      ..lineTo(rect.left - 1, rect.bottom + 1)
      ..close(),
  );

  final unit = view.designScale;
  final random = math.Random(_groundSeed);
  final ripples = Path();
  for (var x = rect.left + 1.2; x < rect.right; x += 0.26) {
    for (var y = rect.top + 0.1; y < rect.bottom; y += 0.9) {
      final start = Offset(x, y + random.nextDouble() * 0.5);
      final end = start + const Offset(0.09, 0.4);
      if (_underBed(view.world, [turned(start), turned(end)])) continue;
      ripples
        ..moveTo(start.dx, start.dy)
        ..relativeQuadraticBezierTo(0.09, 0.12, 0, 0.24)
        ..relativeQuadraticBezierTo(-0.06, 0.08, 0, 0.16);
    }
  }
  canvas
    ..save()
    ..clipPath(path)
    ..stroke(onGround(ripples), tide.ripple, unit * 1.3)
    ..drawPath(sea(0.92, 0.2), Paint()..color = tide.drying)
    ..drawPath(sea(0.72, 0.24), Paint()..color = tide.foam)
    ..drawPath(sea(0.6, 0.24), Paint()..color = tide.shallows)
    ..drawPath(sea(0.2, 0.2), Paint()..color = tide.deeper)
    ..restore();
}

/// Takes the violet out of shells in the moonlight.
const Color _shellLight = Color(0xFFFFF3C0);

/// Where small things lie on a tile of path, in turn.
const List<List<Offset>> _pathSpots = [
  [Offset(-0.24, 0.1), Offset(0.26, -0.2), Offset(0.14, 0.28)],
  [Offset(0.16, 0.12), Offset(-0.26, -0.24)],
  [Offset(-0.1, -0.24), Offset(0.24, 0.22)],
  [Offset(0.28, -0.06), Offset(-0.2, 0.26)],
  [Offset(-0.28, 0.02), Offset(0.1, -0.28)],
];

/// One flower in so many stays away, so the paths keep some plain grass.
const int _flowerRest = 3;

const Color _leafVein = Color(0x66693A1C);
const List<Color> _fallen = [
  Color(0xFFE8963C),
  Color(0xFFD26A32),
  Color(0xFFF0BC4E),
  Color(0xFFC4522F),
  Color(0xFFB9772F),
];
const double _leafGap = 0.27;

/// The half length of a leaf on the screen at most, in design units per tile.
const double _leafRadius = 21.5;

/// A leaf from [at] to [tip] in tiles, as wide as [left] and [right] pull it.
typedef _Leaf = ({
  Offset at,
  Offset tip,
  Offset middle,
  Offset left,
  Offset right,
  double radius,
  int colour,
});

_Leaf _leafFrom(Offset at, math.Random random) {
  final angle = random.nextDouble() * 2 * math.pi;
  final length = 0.24 + random.nextDouble() * 0.1;
  final tip = along(at, angle, length);
  final side = along(Offset.zero, angle + math.pi / 2, length * 0.75);
  final middle = Offset.lerp(at, tip, 0.45)!;
  return (
    at: at,
    tip: tip,
    middle: middle,
    left: middle + side,
    right: middle - side,
    radius: length * _leafRadius,
    colour: random.nextInt(_fallen.length),
  );
}

/// Leaves that lie on the ground, in one path per colour.
class _Leaves {
  final List<Path> _shapes = [for (final _ in _fallen) Path()];
  final List<Path> _veins = [for (final _ in _fallen) Path()];

  void add(_Leaf leaf) {
    final (:at, :tip, :left, :right, :colour, middle: _, radius: _) = leaf;
    _shapes[colour]
      ..moveTo(at.dx, at.dy)
      ..quadraticBezierTo(left.dx, left.dy, tip.dx, tip.dy)
      ..quadraticBezierTo(right.dx, right.dy, at.dx, at.dy);
    _veins[colour]
      ..moveTo(at.dx, at.dy)
      ..lineTo(tip.dx, tip.dy);
  }

  void paint(Canvas canvas, GardenView view) {
    for (final (index, colour) in _fallen.indexed) {
      canvas
        ..drawPath(view.onGround(_shapes[index]), Paint()..color = colour)
        ..stroke(
          view.onGround(_veins[index]),
          _leafVein,
          view.designScale * 0.8,
        );
    }
  }
}

/// A carpet of fallen leaves. Whole leaves make its edge.
void _paveLeaves(
  Canvas canvas,
  GardenView view,
  _Land land,
  Path path,
  _Litter litter,
) {
  final rect = land.paved;
  final random = math.Random(_groundSeed);
  double jitter() => (random.nextDouble() - 0.5) * _leafGap;
  final leaves = _Leaves();
  final things = [
    for (final item in litter.items)
      if (rect.inflate(1).contains(item.foot)) item,
  ];
  for (var y = rect.top; y <= rect.bottom; y += _leafGap) {
    for (var x = rect.left; x <= rect.right; x += _leafGap) {
      final leaf = _leafFrom(Offset(x + jitter(), y + jitter()), random);
      final outline = [leaf.at, leaf.tip, leaf.left, leaf.right];
      if (_underBed(view.world, outline)) continue;
      final spot = view.project(leaf.middle);
      if ((land.inner.contains(leaf.middle) || path.contains(spot)) &&
          _hasRoom(things, spot, leaf.radius * view.designScale)) {
        leaves.add(leaf);
      }
    }
  }
  leaves.paint(canvas, view);
}

const Color _lawnShine = Color(0x40FFFFFF);
const Color _earth = Color(0xFF9C6D49);
const Color _earthDeep = Color(0xFF845838);
const Color _grout = Color(0xFFA79C8C);
const List<Color> _cobbles = [
  Color(0xFFD2C8B8),
  Color(0xFFC4B9A8),
  Color(0xFFDDD4C6),
];
const Color _cobbleShadow = Color(0x33402A18);
const Color _cobbleEdge = Color(0xFF9A8F80);

/// The cobbles of the clearing, in tiles.
const double _cobbleRow = 0.3;
const double _cobbleLeast = 0.28;
const double _cobbleMost = 0.4;
const double _cobbleGap = 0.05;
const double _cobbleRound = 0.11;
const double _cobbleWobble = 0.0125;
const Color bedRim = Color(0xFFC98F5A);
const Color _rimSide = Color(0xFFA06C3F);
const Color _soil = Color(0xFF8A5C3D);
const Color _furrow = Color(0xFF74492E);

/// The light of the night on the ground.
const Color _moonlight = Color(0xFF7A80C6);

/// [color] of the ground as the garden shows it.
Color groundColor(Color color, {required bool dark}) =>
    dark ? color.shadedBy(_moonlight) : color;

const double _pathHalf = 0.4;
const double _pathCorner = 0.36;
const double _fenceInset = 0.18;
const double _fenceEnd = 0.3;

const double _decorInset = 0.24;
const double _decorGap = 1.2;

/// Bare ground at the ends of an edge, where the fence posts stand.
const double _decorEnd = 0.5;
const int _groundSeed = 11;

/// The edge of a biome beside the clearing, on its path.
const double _clearingLine = -0.27;

/// How far the edge of a biome sways, and how slowly it starts to.
const double _sway = 0.13;
const double _swayStart = 0.4;
const double _swayStep = 0.08;

/// The sway of the rim below the front end of an edge, in tile widths.
const List<(double, double)> _rimSeam = [
  (0.05, 0.02),
  (0.06, 0.05),
  (0.01, 0.07),
  (-0.03, 0.1),
];

/// How far things drift over the edge of a biome, and the gap between them.
const double _driftReach = 0.9;
const double _driftGap = 0.12;

/// The ground of one place. Lists and rects are in tiles.
typedef _Land = ({
  GardenPlace place,
  Path land,

  /// Where it meets the home and the clearing, or empty for the home.
  List<Offset> edge,
  Path? rim,

  /// The paths and the flowerbeds between them.
  Rect paved,

  /// The part of [paved] that no other ground comes near.
  Rect inner,
});

/// The line through [corners] with a natural sway between them.
List<Offset> _swaying(List<Offset> corners, {required bool isRough}) => [
  for (final (index, end) in corners.indexed.skip(1))
    ..._swayingRun(corners[index - 1], end, isRough: isRough),
  corners.last,
];

Iterable<Offset> _swayingRun(
  Offset start,
  Offset end, {
  required bool isRough,
}) sync* {
  final length = (end - start).distance;
  final ahead = (end - start) / length;
  final across = Offset(-ahead.dy, ahead.dx) * _sway;
  for (var at = 0.0; at < length; at += _swayStep) {
    final wave = isRough
        ? math.sin(at * 5.2 + 1) * 0.5 + math.sin(at * 11.7) * 0.35
        : math.sin(at * 3.4 + 2) * 0.7 + math.sin(at * 6.1) * 0.3;
    final ease = math.min(1, math.min(at, length - at) / _swayStart);
    yield start + ahead * at + across * (wave * ease);
  }
}

/// A run along the outside of the garden, in tiles.
typedef _Edge = ({
  GardenPlace? place,
  bool alongX,
  double line,
  double from,
  double to,
});

/// Paints what never moves, so keep it under a repaint boundary.
/// A drawn thing in its place, or a loose leaf when it has no [decor].
typedef GroundItem = ({
  Decor? decor,
  int index,

  /// Where it stands, in tiles.
  Offset foot,

  /// The circle round it on the screen.
  Offset centre,
  double radius,
});

/// Bare ground between two things, in design units.
const double groundItemGap = 4;

/// How far one design unit reaches over the ground at most, in tiles.
const double _tilesPerUnit = 0.03;

/// How much ground behind a flowerbed its raised top hides, in tiles.
const double _bedRise = 0.11;

/// Bare ground before the door of the hut, in design units.
const double _doorstep = 40;

/// Whether each of [items] is [gap] away from a circle on the screen.
bool _hasRoom(
  Iterable<GroundItem> items,
  Offset centre,
  double radius, {
  double gap = 0,
}) => items.every((item) {
  final away = item.radius + radius + gap;
  final (dx, dy) = (item.centre.dx - centre.dx, item.centre.dy - centre.dy);
  return dx * dx + dy * dy >= away * away;
});

/// What lies on the ground. Each thing keeps its distance from all before it.
class _Litter {
  _Litter(this.view, List<_Land> lands, List<_Edge> rim, {required this.dark}) {
    _plantTrees();
    _setRim(rim);
    _fixed = items.length;
    for (final land in lands) {
      switch (_biomeAt(land.place)) {
        case Biome.coast:
          _strew(land, pathShells);
        case Biome.meadow:
          _strew(land, pathFlowers);
        case Biome.forest:
      }
    }
    lands.forEach(_driftOver);
    _settle();
  }

  final GardenView view;
  final bool dark;
  final List<GroundItem> items = [];
  late final int _fixed;

  Biome _biomeAt(GardenPlace place) => biomeAt(place, view.world.home);

  final List<(Decor, int, Offset)> _things = [];
  final List<_Leaf> _loose = [];
  final List<(Color, Offset, double)> _specks = [];
  final Path _ripples = Path();
  final _Leaves _leaves = _Leaves();

  late final Rect _hut = () {
    final rect = shopHutRect(view);
    return Rect.fromLTRB(
      rect.left,
      rect.top,
      rect.right,
      rect.bottom + _doorstep * view.designScale,
    );
  }();

  /// Whether a circle on the screen touches no thing.
  bool isClear(Offset centre, double radius) => _hasRoom(items, centre, radius);

  /// Whether nothing cuts a thing that reaches [room] from [middle] in tiles.
  bool _isOpen(Offset middle, double room) {
    Rect area(double back, double front) => Rect.fromLTRB(
      middle.dx - back,
      middle.dy - back,
      middle.dx + front,
      middle.dy + front,
    );
    const margin = GardenView.lawnMargin;
    final whole = area(room + 2 * _fenceInset, room);
    final Rect(:topLeft, :topRight, :bottomLeft, :bottomRight) = area(
      room,
      room + _bedRise,
    );
    return view.grounds.any((ground) {
          final lawn = ground.rect.inflate(margin);
          return lawn.contains(whole.topLeft) &&
              lawn.contains(whole.bottomRight);
        }) &&
        ![
          topLeft,
          topRight,
          bottomLeft,
          bottomRight,
        ].any((corner) => _isOnBed(view.world, corner)) &&
        !_hut
            .inflate(room / _tilesPerUnit * view.designScale)
            .contains(view.project(middle));
  }

  GroundItem _itemOf(Decor decor, int index, Offset foot) => (
    decor: decor,
    index: index,
    foot: foot,
    centre: view.project(foot) + decor.middle * view.designScale,
    radius: decor.radius * view.designScale,
  );

  bool _place(GroundItem item) {
    final unit = view.designScale;
    final hasRoom =
        _isOpen(
          view.unproject(item.centre),
          item.radius / unit * _tilesPerUnit,
        ) &&
        _hasRoom(items, item.centre, item.radius, gap: groundItemGap * unit);
    if (hasRoom) items.add(item);
    return hasRoom;
  }

  /// Trees along the back of a wide clearing.
  void _plantTrees() {
    final rect = view.grounds.first.rect;
    if (rect.width < 4 || rect.height < 4) return;
    for (final (index, (x, y)) in const [
      (0.94, 0.94),
      (0.62, 0.95),
      (0.95, 0.6),
      (0.3, 0.93),
      (0.93, 0.27),
      (0.7, 0.68),
    ].take(rect.shortestSide ~/ 2 + 1).indexed) {
      items.add(
        _itemOf(Decor.tree, index, Offset(rect.left * x, rect.top * y)),
      );
    }
  }

  void _setRim(List<_Edge> edges) {
    for (final (:place, :alongX, :line, :from, :to) in edges) {
      final decor = rimDecorOf(place == null ? null : _biomeAt(place));
      if (decor.isEmpty) continue;
      final length = to - from - 2 * _decorEnd;
      final spots = (length / _decorGap).round();
      Offset at(double spot) {
        final run = from + _decorEnd + length * spot / spots;
        return alongX ? Offset(run, line) : Offset(line, run);
      }

      for (var i = 0; i < spots; i++) {
        final index = alongX ? i + 2 : i;
        final thing = decor[index % decor.length];
        items.add(_itemOf(thing, index, at(i + 0.5)));
        if (thing == Decor.tuft && index.isOdd) {
          final daisy = _itemOf(Decor.daisy, index ~/ 2, at(i.toDouble()));
          final gap = groundItemGap * view.designScale;
          if (_hasRoom(items, daisy.centre, daisy.radius, gap: gap)) {
            items.add(daisy);
          }
        }
      }
    }
  }

  /// Lays [decor] on the paths of [land], clear of the sea.
  void _strew(_Land land, List<Decor> decor) {
    bool isOnLand(Offset tile) =>
        land.inner.contains(tile) || land.land.contains(view.project(tile));
    final GardenPlace(:xSign, :ySign) = land.place;
    final hasSea = _biomeAt(land.place) == Biome.coast;
    var flowers = 0;
    for (final (:x, :y) in view.world.paths) {
      final tile = Offset(x.toDouble(), y.toDouble());
      if (!land.paved.contains(tile) || tile == Offset.zero) continue;
      final spots = _pathSpots[(-xSign * x - 2 * y) % _pathSpots.length];
      for (final (turn, spot) in spots.indexed) {
        final index = 2 * x + y + turn;
        final thing = decor[index % decor.length];
        if (thing == Decor.daisy && ++flowers % _flowerRest == 0) continue;
        final room = thing.radius * _tilesPerUnit;
        // With a flowerbed too near, it lies in the middle of its path.
        for (final near in [
          spot,
          Offset(spot.dx, -_bedRise / 2),
          Offset(-_bedRise / 2, spot.dy),
        ]) {
          final at = tile + near;
          final isDry =
              !hasSea || land.paved.width - at.dx * xSign > _pathHalf + 1;
          if (isDry &&
              isOnLand(at - Offset(room * xSign, 0)) &&
              isOnLand(at - Offset(0, room * ySign)) &&
              _place(_itemOf(thing, index, at))) {
            break;
          }
        }
      }
    }
  }

  /// What crosses the edge of [land] to both sides, less of it farther out.
  void _driftOver(_Land land) {
    final edge = land.edge;
    final biome = _biomeAt(land.place);
    final random = math.Random(_groundSeed);
    double fall(double reach) =>
        reach * math.pow(random.nextDouble(), 2.4).toDouble();
    for (final (index, end) in edge.indexed.skip(1)) {
      final start = edge[index - 1];
      final length = (end - start).distance;
      final ahead = (end - start) / length;
      final out =
          Offset(ahead.dy, -ahead.dx) *
          (land.place == GardenPlace.right ? -1 : 1);
      for (var run = _driftGap / 2; run < length; run += _driftGap) {
        final at = start + ahead * run;
        final atClearing = _isClearing(at);
        if (!atClearing || biome != Biome.meadow) {
          _drop(random, biome, at + out * fall(_driftReach));
        }
        if (atClearing || random.nextInt(3) > 0) continue;
        final fromPath = _isPath(at + out * 0.2);
        final back = 0.04 + fall(fromPath ? 0.45 : 0.16);
        _drop(random, view.world.home, at - out * back);
      }
    }
  }

  void _drop(math.Random random, Biome from, Offset at) {
    final kind = random.nextInt(8);
    final size = random.nextDouble();
    final index = (size * 12).floor();
    final onPath = _isPath(at);
    final onEarth = !onPath && !_isClearing(at);
    switch (from) {
      case Biome.forest when onEarth && kind == 0:
        _things.add((Decor.fern, index, at));
      case Biome.forest when onEarth && kind < 3:
        _specks.add((terrainOf(from, dark: dark).top, at, 0.05 + size * 0.06));
      case Biome.forest:
        _loose.add(_leafFrom(at, random));
      case Biome.coast when kind == 0:
        _things.add((pathShells[index % pathShells.length], index, at));
      case Biome.coast when kind < 3 && onPath:
        if (!_isOpen(at, 0.2)) return;
        _ripples
          ..moveTo(at.dx, at.dy)
          ..relativeQuadraticBezierTo(0.09, 0.12, 0, 0.24);
      case Biome.coast:
        _specks.add((
          terrainOf(from, dark: dark).path,
          at,
          0.025 + size * 0.04,
        ));
      case Biome.meadow:
        _things.add((index.isOdd ? Decor.daisy : Decor.tuft, index, at));
    }
  }

  /// Gives room to the ferns first, then to the small things and the leaves.
  void _settle() {
    for (final isFern in const [true, false]) {
      for (final (decor, index, at) in _things) {
        if ((decor == Decor.fern) == isFern) _place(_itemOf(decor, index, at));
      }
    }
    for (final leaf in _loose) {
      final hasPlace = _place((
        decor: null,
        index: leaf.colour,
        foot: leaf.middle,
        centre: view.project(leaf.middle),
        radius: leaf.radius * view.designScale,
      ));
      if (hasPlace) _leaves.add(leaf);
    }
  }

  static bool _isClearing(Offset tile) => tile.dx < 0 && tile.dy < 0;

  bool _isPath(Offset tile) => view.grounds
      .skip(1)
      .any((ground) => ground.rect.inflate(_pathHalf).contains(tile));

  /// Paints what drifted and the shells, which the flowerbeds may cover.
  void paintLoose(Canvas canvas) {
    final dots = <Color, Path>{};
    for (final (color, at, radius) in _specks) {
      final reach = radius / _tilesPerUnit * view.designScale;
      if (!_isOpen(at, radius) || !isClear(view.project(at), reach)) continue;
      (dots[color] ??= Path()).addOval(
        Rect.fromCircle(center: at, radius: radius),
      );
    }
    dots.forEach(
      (color, path) =>
          canvas.drawPath(view.onGround(path), Paint()..color = color),
    );
    canvas.stroke(
      view.onGround(_ripples),
      terrainOf(Biome.coast, dark: dark).path,
      view.designScale * 1.4,
    );
    _leaves.paint(canvas, view);
    _paint(canvas, items.skip(_fixed));
  }

  void paintFixed(Canvas canvas) => _paint(canvas, items.take(_fixed));

  void _paint(Canvas canvas, Iterable<GroundItem> things) {
    for (final (:decor, :index, :foot, centre: _, radius: _) in things) {
      final at = view.project(foot);
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..scale(view.designScale);
      final isShell = pathShells.contains(decor);
      decor?.paint(canvas, index, light: dark && isShell ? _shellLight : null);
      canvas.restore();
    }
  }
}

/// The ground and what stands on it, with nothing behind.
class GardenGroundPainter extends StillPainter {
  const GardenGroundPainter({required super.view, required super.dark});

  /// The ground at [place], or null for the clearing.
  Biome? _biomeAt(GardenPlace? place) =>
      place == null ? null : biomeAt(place, view.world.home);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    if (dark) {
      canvas.saveLayer(
        Offset.zero & size,
        Paint()
          ..colorFilter = const ColorFilter.mode(
            _moonlight,
            BlendMode.modulate,
          ),
      );
    }
    final lands = _lands;
    final litter = _litterOn(lands);
    _paintLawn(canvas, lands);
    _paintPaths(canvas, lands, litter);
    litter.paintLoose(canvas);
    for (final land in lands) {
      _paintBeds(canvas, land.place);
    }
    _paintFences(canvas);
    litter.paintFixed(canvas);
    paintShopHut(canvas, view);
    if (dark) {
      canvas.restore();
      paintHutLight(canvas, view);
    }
  }

  Terrain _terrainOf(GardenPlace place) =>
      terrainOf(biomeAt(place, view.world.home), dark: dark);

  /// The home first, then its neighbours, which lie over it.
  List<_Land> get _lands {
    final neighbours = [
      for (final (:place, :rect) in view.grounds.skip(2)) _landOf(place!, rect),
    ];
    return [_homeOf(neighbours), ...neighbours];
  }

  _Litter _litterOn(List<_Land> lands) =>
      _Litter(view, lands, _edges(_decorInset, front: true), dark: dark);

  @visibleForTesting
  List<GroundItem> get items => _litterOn(_lands).items;

  static Path _union(Iterable<Path> shapes) => shapes.reduce(
    (all, shape) => Path.combine(PathOperation.union, all, shape),
  );

  Path _rounded(Rect rect, double radius) => view.onGround(
    Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius))),
  );

  _Land _homeOf(List<_Land> neighbours) {
    final rect = view.grounds[1].rect;
    return (
      place: GardenPlace.home,
      land: neighbours.fold(
        _rounded(rect.inflate(_pathHalf), _pathCorner),
        (home, other) =>
            Path.combine(PathOperation.difference, home, other.land),
      ),
      edge: const [],
      paved: rect.inflate(_pathHalf),
      inner: Rect.fromLTRB(
        rect.left + _sway,
        rect.top + _sway,
        rect.right + _pathHalf,
        rect.bottom + _pathHalf,
      ),
      rim: null,
    );
  }

  _Land _landOf(GardenPlace place, Rect rect) {
    const margin = GardenView.lawnMargin;
    final isRight = place == GardenPlace.right;
    // Measured as the left place lies. The right one is its mirror image.
    Offset turned(double x, double y) => isRight ? Offset(y, x) : Offset(x, y);
    Rect turnedRect(Rect rect) => isRight
        ? Rect.fromLTRB(rect.top, rect.left, rect.bottom, rect.right)
        : rect;
    final own = turnedRect(rect);
    final [clearing, home] = [
      for (final other in view.grounds.take(2)) turnedRect(other.rect),
    ];
    final Rect(:left, :top, :right, :bottom) = own.inflate(margin);
    final back = own.left < clearing.left
        ? clearing.left - margin + _fenceInset
        : left;
    final end = math.min(own.bottom, home.bottom);
    final turn = (own.bottom - home.bottom).sign;
    final hidesLeft = isRight && view.world.sizes.containsKey(GardenPlace.left);
    final corners = [
      Offset(back, _clearingLine),
      const Offset(-2 * _pathHalf, _clearingLine),
      const Offset(-_pathHalf, -_pathHalf),
      if (!hidesLeft) const Offset(0, -_pathHalf),
      Offset.zero,
      if (turn != 0) ...[
        Offset(0, end + _pathHalf),
        Offset(turn * _pathHalf, end + _pathHalf),
      ],
      Offset(turn * margin, end + margin),
    ];
    Offset turnedPoint(Offset at) => turned(at.dx, at.dy);
    final land = Path()
      ..addPolygon([
        for (final at in [
          ..._swaying(corners, isRough: _biomeAt(place) == Biome.forest),
          Offset(right, end + margin),
          Offset(right, bottom),
          Offset(left, bottom),
          Offset(left, top),
          Offset(back, top),
        ])
          turnedPoint(at),
      ], true);
    return (
      place: place,
      land: view.onGround(land),
      edge: [for (final at in corners) turnedPoint(at)],
      paved: rect.inflate(_pathHalf),
      inner: turnedRect(
        Rect.fromLTRB(
          own.left - _pathHalf,
          own.top + _sway,
          own.right - _sway,
          own.bottom + _pathHalf,
        ),
      ),
      rim: _rimFrom(
        view.project(turnedPoint(corners.last)),
        isFlat: turn == 0,
        far: isRight ? view.size.width : 0,
      ),
    );
  }

  /// The screen from [seam] to its side at [far]. Only a flat front sways.
  Path _rimFrom(Offset seam, {required bool isFlat, required double far}) {
    final sway = isFlat ? view.tileWidth : 0.0;
    return Path()..addPolygon([
      Offset(far, 0),
      Offset(seam.dx, 0),
      seam,
      for (final (x, y) in _rimSeam) seam + Offset(x, y) * sway,
      Offset(seam.dx, view.size.height),
      Offset(far, view.size.height),
    ], true);
  }

  void _paintLawn(Canvas canvas, List<_Land> lands) {
    const radius = GardenView.lawnRadius;
    final grounds = [
      for (final (:place, :rect) in view.grounds)
        (place: place, rect: rect.inflate(GardenView.lawnMargin)),
    ];
    final depth = view.tileWidth * 0.34;
    final bulge = Offset(radius * view.tileWidth * math.sqrt1_2, 0);
    // The lawn moved down, and the wall under its left and right ends.
    Path slab(Rect rect, double height) => _union([
      _rounded(rect, radius).shift(Offset(0, height)),
      _wall(
        view.project(rect.bottomLeft + const Offset(radius, -radius)) - bulge,
        view.project(rect.topRight + const Offset(-radius, radius)) + bulge,
        height,
      ),
    ]);
    Path block(double height) =>
        _union([for (final ground in grounds) slab(ground.rect, height)]);
    final whole = block(depth);
    canvas
      ..drawPath(whole, Paint()..color = _earth)
      ..drawPath(
        Path.combine(PathOperation.difference, whole, block(depth * 0.72)),
        Paint()..color = _earthDeep,
      );
    for (final (index, (:place, :rect)) in grounds.indexed) {
      canvas.save();
      if (index > 0) {
        if (lands[index - 1].rim case final rim?) canvas.clipPath(rim);
      }
      canvas
        ..drawPath(
          slab(rect, depth * 0.3),
          Paint()..color = place == null ? _cobbleEdge : _terrainOf(place).edge,
        )
        ..restore();
    }
    canvas.stroke(whole, plantOutline, gardenOutlineWidth * view.designScale);
    final lawn = _union([
      for (final ground in grounds) _rounded(ground.rect, radius),
    ]);
    canvas.drawPath(
      _rounded(grounds[1].rect, radius),
      Paint()..color = _terrainOf(GardenPlace.home).top,
    );
    _paintCobbles(canvas, grounds.first.rect, radius);
    for (final land in lands.skip(1)) {
      canvas.drawPath(
        Path.combine(PathOperation.intersect, lawn, land.land),
        Paint()..color = _terrainOf(land.place).top,
      );
    }
    canvas.stroke(lawn, _lawnShine, 1.5);
  }

  /// The paved clearing round the shop hut, up to the paths of the home.
  void _paintCobbles(Canvas canvas, Rect area, double radius) {
    final random = math.Random(_groundSeed);
    final stones = [for (final _ in _cobbles) Path()];
    double wobble() => (random.nextDouble() - 0.5) * 2 * _cobbleWobble;
    for (var y = area.top - 0.1; y < area.bottom; y += _cobbleRow) {
      var x = area.left - random.nextDouble() * _cobbleMost;
      while (x < area.right) {
        final width =
            _cobbleLeast + random.nextDouble() * (_cobbleMost - _cobbleLeast);
        stones[random.nextInt(stones.length)].addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(
              x,
              y + wobble(),
              x + width - _cobbleGap,
              y + _cobbleRow - _cobbleGap + wobble(),
            ),
            const Radius.circular(_cobbleRound),
          ),
        );
        x += width;
      }
    }
    final home = view.onGround(
      Path()..addRect(const Rect.fromLTRB(-_pathHalf, -_pathHalf, 99, 99)),
    );
    final clearing = Path.combine(
      PathOperation.difference,
      _rounded(area, radius),
      home,
    );
    canvas
      ..save()
      ..clipPath(clearing)
      ..drawPath(clearing, Paint()..color = _grout);
    for (final (index, stone) in stones.indexed) {
      final shape = view.onGround(stone);
      canvas
        ..drawPath(
          shape.shift(Offset(0, view.designScale * 1.4)),
          Paint()..color = _cobbleShadow,
        )
        ..drawPath(shape, Paint()..color = _cobbles[index]);
    }
    canvas.restore();
  }

  static Path _wall(Offset left, Offset right, double height) => Path()
    ..addPolygon([
      left,
      right,
      right + Offset(0, height),
      left + Offset(0, height),
    ], true);

  /// Neighbours share a path, and each paves its half.
  void _paintPaths(Canvas canvas, List<_Land> lands, _Litter litter) {
    final network = _union([
      for (final land in lands) _rounded(land.paved, _pathCorner),
    ]);
    for (final land in lands) {
      final terrain = _terrainOf(land.place);
      // The home runs on under its neighbours, so no seam shows.
      final path = land.place == GardenPlace.home
          ? _rounded(land.paved, _pathCorner)
          : Path.combine(PathOperation.intersect, network, land.land);
      canvas.drawPath(path, Paint()..color = terrain.path);
      terrain.paving?.call(canvas, view, land, path, litter);
    }
  }

  /// The flowerbeds of a biome never touch, so each layer is one path.
  void _paintBeds(Canvas canvas, GardenPlace place) {
    const reach = 0.36;
    final foot = Path();
    final bare = Path();
    final furrows = Path();
    for (final bed in view.world.beds) {
      if (placeOf(bed) != place) continue;
      foot.addPath(view.bedOutline(bed), Offset.zero);
      bare.addPath(view.bedOutline(bed, inset: 0.1), Offset.zero);
      for (final row in const [-0.32, 0.0, 0.32]) {
        furrows
          ..moveTo(bed.x - reach, bed.y + row)
          ..lineTo(bed.x + reach, bed.y + row);
      }
    }
    final terrain = _terrainOf(place);
    final raise = Offset(0, -view.tileWidth * 0.07);
    final top = foot.shift(raise);
    final soil = bare.shift(raise);
    final line = gardenOutlineWidth * view.designScale;
    canvas
      ..stroke(foot, plantOutline, line)
      ..drawPath(foot, Paint()..color = _rimSide)
      ..stroke(top, plantOutline, line)
      ..drawPath(top, Paint()..color = bedRim)
      ..drawPath(soil, Paint()..color = terrain.soil)
      ..stroke(soil, terrain.furrow, 1)
      ..stroke(
        view.onGround(furrows).shift(raise),
        terrain.furrow,
        view.tileWidth * 0.045,
      );
  }

  /// The outer edges, without the runs where one ground meets the next.
  List<_Edge> _edges(double inset, {required bool front}) => [
    for (final ground in view.grounds)
      for (final alongX in const [false, true])
        ?_edge(ground, alongX: alongX, front: front, inset: inset),
  ];

  _Edge? _edge(
    GardenGround ground, {
    required bool alongX,
    required bool front,
    required double inset,
  }) {
    Rect areaOf(GardenGround ground) =>
        ground.rect.inflate(GardenView.lawnMargin);
    (double, double) along(Rect area) =>
        alongX ? (area.left, area.right) : (area.top, area.bottom);
    (double, double) across(Rect area) =>
        alongX ? (area.top, area.bottom) : (area.left, area.right);
    final area = areaOf(ground);
    final (back, near) = across(area);
    final line = front ? near - inset : back + inset;
    var (from, to) = along(area);
    for (final other in view.grounds) {
      if (other == ground) continue;
      final (low, high) = across(areaOf(other));
      if (line < low || line > high) continue;
      final (start, end) = along(areaOf(other));
      // Two fences on one line meet at the edge of the clearing.
      final sharesLine = !front && low == back;
      if (start > from) {
        final stop = sharesLine ? _clearingLine : start + _fenceInset;
        to = math.min(to, front ? start : stop + _fenceEnd);
      } else {
        from = math.max(from, sharesLine ? _clearingLine - _fenceInset : end);
      }
    }
    return to - from < 1
        ? null
        : (place: ground.place, alongX: alongX, line: line, from: from, to: to);
  }

  void _paintFences(Canvas canvas) {
    for (final (:place, :alongX, :line, :from, :to) in _edges(
      _fenceInset,
      front: false,
    )) {
      paintFence(
        canvas,
        _biomeAt(place),
        from: view.project(
          alongX
              ? Offset(from + _fenceInset, line)
              : Offset(line, from + _fenceInset),
        ),
        to: view.project(
          alongX ? Offset(to - _fenceEnd, line) : Offset(line, to - _fenceEnd),
        ),
        unit: view.designScale,
        dark: dark,
      );
    }
  }
}
