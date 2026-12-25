import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_decor.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_fence.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_hut.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';

typedef _Sky = ({Color top, Color bottom, Color farHill, Color hill});

const _Sky _day = (
  top: Color(0xFFBFE5F5),
  bottom: Color(0xFFEFF8E4),
  farHill: Color(0xFFCDE8C2),
  hill: Color(0xFFB5DCA2),
);
const _Sky _night = (
  top: Color(0xFF141F46),
  bottom: Color(0xFF263B69),
  farHill: Color(0xFF283F68),
  hill: Color(0xFF22355C),
);

typedef Terrain = ({Color top, Color edge, Color path, List<Color> litter});

const Terrain _meadow = (
  top: Color(0xFF93CC68),
  edge: Color(0xFF6FAE4C),
  path: _road,
  litter: [_pebble],
);
const Terrain _coast = (
  top: Color(0xFFF0CE8E),
  edge: Color(0xFFD9AC66),
  path: Color(0xFFFBF1DC),
  litter: [Color(0xFFF6C9BE), Color(0xFFE9DCC0), Color(0xFFC9DDE0)],
);
const Terrain _forest = (
  top: Color(0xFF5B8A4E),
  edge: Color(0xFF41693B),
  path: Color(0xFFB98A62),
  litter: [Color(0xFFD9853F), Color(0xFF916440), Color(0xFFD8B05A)],
);

/// The clearing is lawn, like the meadow.
Terrain terrainOf(Biome? biome) => switch (biome) {
  Biome.coast => _coast,
  Biome.forest => _forest,
  Biome.meadow || null => _meadow,
};

const Color _lawnShine = Color(0x40FFFFFF);
const Color _earth = Color(0xFF9C6D49);
const Color _earthDeep = Color(0xFF845838);
const Color _road = Color(0xFFF1DDB0);
const Color _roadEdge = Color(0xFFDCC08A);
const Color _pebble = Color(0xFFE2CB9A);
const Color bedRim = Color(0xFFC98F5A);
const Color _rimSide = Color(0xFFA06C3F);
const Color bedSoil = Color(0xFF8A5C3D);
const Color _furrow = Color(0xFF74492E);
const Color _sun = Color(0xFFFFE08A);
const Color _moon = Color(0xFFF4F0D8);
const Color _cloud = Color(0xB3FFFFFF);

/// The light of the night on the ground.
const Color _moonlight = Color(0xFF7A80C6);

const double _pathHalf = 0.4;
const double _fenceInset = 0.18;
const double _fenceEnd = 0.3;
const double _decorInset = 0.24;
const double _decorGap = 1.2;

/// Bare ground at the ends of an edge, where the fence posts stand.
const double _decorEnd = 0.5;
const int _groundSeed = 11;

/// A run along the outside of the garden, in tiles.
typedef _Edge = ({
  Biome? biome,
  bool alongX,
  double line,
  double from,
  double to,
});

/// The part of the garden that never moves. Repaints on a new size or theme
/// only, so keep it under a repaint boundary.
abstract class _StillPainter extends CustomPainter {
  const _StillPainter({required this.view, required this.dark});

  final GardenView view;
  final bool dark;

  @override
  bool shouldRepaint(_StillPainter oldDelegate) =>
      oldDelegate.view.size != view.size ||
      oldDelegate.view.world != view.world ||
      oldDelegate.dark != dark;
}

/// The sky and the hills behind the garden.
class GardenSkyPainter extends _StillPainter {
  const GardenSkyPainter({required super.view, required super.dark});

  @override
  void paint(Canvas canvas, Size size) {
    _paintSky(canvas, size);
    if (dark) _paintMoon(canvas, size.width);
  }

  double get _horizon => view.top + view.tileHeight * 1.5;

  Offset _light(double width) => Offset(width * 0.84, _horizon * 0.3);

  void _paintMoon(Canvas canvas, double w) {
    final light = _light(w);
    Path disc(Offset centre, double radius) =>
        Path()..addOval(Rect.fromCircle(center: centre, radius: radius));
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        disc(light, w * 0.055),
        disc(light + Offset(-w * 0.024, -w * 0.012), w * 0.047),
      ),
      Paint()..color = _moon,
    );
  }

  void _paintSky(Canvas canvas, Size size) {
    final sky = dark ? _night : _day;
    final area = Offset.zero & size;
    canvas.drawRect(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [sky.top, sky.bottom],
          stops: const [0, 0.6],
        ).createShader(area),
    );
    final w = size.width;
    final horizon = _horizon;
    if (dark) {
      final random = math.Random(_groundSeed);
      for (var i = 0; i < 26; i++) {
        final at = Offset(
          random.nextDouble() * w,
          random.nextDouble() * horizon,
        );
        canvas.drawCircle(
          at,
          0.6 + random.nextDouble(),
          Paint()..color = _moon,
        );
      }
    } else {
      canvas.drawCircle(_light(w), w * 0.055, Paint()..color = _sun);
      _paintCloud(canvas, Offset(w * 0.2, horizon * 0.34), w * 0.05);
      _paintCloud(canvas, Offset(w * 0.6, horizon * 0.16), w * 0.035);
    }
    canvas
      ..oval(
        Offset(w * 0.82, horizon + w * 0.2),
        w * 1.1,
        w * 0.62,
        sky.farHill,
      )
      ..oval(Offset(w * 0.3, horizon + w * 0.5), w * 2.2, w * 0.9, sky.hill)
      ..drawRect(
        Rect.fromLTRB(0, horizon + w * 0.5, w, size.height),
        Paint()..color = sky.hill,
      );
  }

  void _paintCloud(Canvas canvas, Offset at, double r) {
    final cloud = Path()
      ..addOval(Rect.fromCircle(center: at, radius: r))
      ..addOval(
        Rect.fromCircle(center: at + Offset(r * 1.1, r * 0.3), radius: r * 0.7),
      )
      ..addOval(
        Rect.fromCircle(
          center: at + Offset(-r * 1.1, r * 0.35),
          radius: r * 0.65,
        ),
      );
    canvas.drawPath(cloud, Paint()..color = _cloud);
  }
}

/// The ground and what stands on it, with nothing behind.
class GardenGroundPainter extends _StillPainter {
  const GardenGroundPainter({required super.view, required super.dark});

  @override
  void paint(Canvas canvas, Size size) {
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
    _paintLawn(canvas);
    _paintPaths(canvas);
    for (final bed in view.world.beds) {
      _paintBed(canvas, bed);
    }
    _paintFences(canvas);
    _paintTrees(canvas);
    paintShopHut(canvas, view);
    _paintDecor(canvas);
    if (dark) {
      canvas.restore();
      paintHutLight(canvas, view);
    }
  }

  static Path _union(Iterable<Path> shapes) => shapes.reduce(
    (all, shape) => Path.combine(PathOperation.union, all, shape),
  );

  Path _rounded(Rect rect, double radius) => view.onGround(
    Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius))),
  );

  void _paintLawn(Canvas canvas) {
    const radius = 0.7;
    final grounds = [
      for (final (:biome, :rect) in view.grounds)
        (biome: biome, rect: rect.inflate(GardenView.lawnMargin)),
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
    for (final (:biome, :rect) in grounds) {
      canvas.drawPath(
        slab(rect, depth * 0.3),
        Paint()..color = terrainOf(biome).edge,
      );
    }
    canvas.stroke(whole, plantOutline, gardenOutlineWidth * view.designScale);
    // The meadow covers its neighbours' rims, then each takes its side back.
    for (final (:biome, :rect) in [...grounds.skip(2), ...grounds.take(2)]) {
      canvas.drawPath(
        _rounded(rect, radius),
        Paint()..color = terrainOf(biome).top,
      );
    }
    for (final (:biome, :rect) in grounds.skip(2)) {
      canvas
        ..save()
        ..clipPath(
          view.onGround(
            Path()..addRect(
              Rect.fromPoints(
                Offset.zero,
                biome == Biome.coast ? rect.bottomLeft : rect.topRight,
              ),
            ),
          ),
        )
        ..drawPath(
          _rounded(rect, radius),
          Paint()..color = terrainOf(biome).top,
        )
        ..restore();
    }
    canvas.stroke(
      _union([for (final ground in grounds) _rounded(ground.rect, radius)]),
      _lawnShine,
      1.5,
    );
  }

  static Path _wall(Offset left, Offset right, double height) => Path()
    ..addPolygon([
      left,
      right,
      right + Offset(0, height),
      left + Offset(0, height),
    ], true);

  /// The biomes share the road along the axes.
  void _paintPaths(Canvas canvas) {
    final [_, meadow, ...others] = view.grounds;
    Path paved(Rect rect) => _rounded(rect.inflate(_pathHalf), 0.36);

    for (final (:biome, :rect) in others) {
      final path = paved(rect);
      canvas
        ..drawPath(path, Paint()..color = terrainOf(biome).path)
        ..stroke(path, _roadEdge, 1.5);
    }
    final road = _union([
      paved(meadow.rect),
      for (final (biome: _, :rect) in others) ...[
        paved(Rect.fromLTRB(rect.left, 0, rect.right, 0)),
        paved(Rect.fromLTRB(0, rect.top, 0, rect.bottom)),
      ],
    ]);
    canvas
      ..drawPath(road, Paint()..color = _road)
      ..stroke(road, _roadEdge, 1.5);
    _paintLitter(canvas);
  }

  void _paintLitter(Canvas canvas) {
    final random = math.Random(_groundSeed);
    for (final tile in view.world.paths) {
      final litter = switch (tile) {
        (x: < 0, y: != 0) => _coast.litter,
        (x: != 0, y: < 0) => _forest.litter,
        _ => _meadow.litter,
      };
      for (var i = 0; i < 1 + math.min(litter.length, 2); i++) {
        final at = view.project(
          Offset(
            tile.x + (random.nextDouble() - 0.5) * 0.6,
            tile.y + (random.nextDouble() - 0.5) * 0.6,
          ),
        );
        final width = view.tileWidth * (0.05 + random.nextDouble() * 0.06);
        canvas.oval(
          at,
          width,
          width * 0.6,
          litter[random.nextInt(litter.length)],
        );
      }
    }
  }

  void _paintBed(Canvas canvas, GardenTile bed) {
    final foot = view.bedOutline(bed);
    final raise = Offset(0, -view.tileWidth * 0.07);
    final top = foot.shift(raise);
    final line = gardenOutlineWidth * view.designScale;
    canvas
      ..stroke(foot, plantOutline, line)
      ..drawPath(foot, Paint()..color = _rimSide)
      ..stroke(top, plantOutline, line)
      ..drawPath(top, Paint()..color = bedRim);
    final soil = view.bedOutline(bed, inset: 0.1).shift(raise);
    canvas
      ..drawPath(soil, Paint()..color = bedSoil)
      ..stroke(soil, _furrow, 1);
    const reach = 0.36;
    for (final row in const [-0.32, 0.0, 0.32]) {
      final (x, y) = (bed.x.toDouble(), bed.y.toDouble());
      canvas.stroke(
        view
            .onGround(
              Path()
                ..moveTo(x - reach, y + row)
                ..lineTo(x + reach, y + row),
            )
            .shift(raise),
        _furrow,
        view.tileWidth * 0.045,
      );
    }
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
      if (start > from) {
        to = math.min(to, front ? start : start + _fenceInset + _fenceEnd);
      } else if (front || low != back) {
        from = math.max(from, end);
      }
    }
    return to - from < 1
        ? null
        : (biome: ground.biome, alongX: alongX, line: line, from: from, to: to);
  }

  void _paintFences(Canvas canvas) {
    for (final (:biome, :alongX, :line, :from, :to) in _edges(
      _fenceInset,
      front: false,
    )) {
      paintFence(
        canvas,
        biome,
        from: view.project(
          alongX
              ? Offset(from + _fenceInset, line)
              : Offset(line, from + _fenceInset),
        ),
        to: view.project(
          alongX ? Offset(to - _fenceEnd, line) : Offset(line, to - _fenceEnd),
        ),
        unit: view.designScale,
      );
    }
  }

  void _paintDecor(Canvas canvas) {
    for (final (:biome, :alongX, :line, :from, :to) in _edges(
      _decorInset,
      front: true,
    )) {
      final length = to - from - 2 * _decorEnd;
      final spots = (length / _decorGap).round();
      for (var i = 0; i < spots; i++) {
        final run = from + _decorEnd + length * (i + 0.5) / spots;
        _at(
          canvas,
          alongX ? Offset(run, line) : Offset(line, run),
          () => paintDecor(canvas, biome, alongX ? i + 2 : i),
        );
      }
    }
  }

  /// Trees along the back of a wide clearing.
  void _paintTrees(Canvas canvas) {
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
      _at(
        canvas,
        Offset(rect.left * x, rect.top * y),
        () => paintTree(canvas, index),
      );
    }
  }

  /// Paints in design units with the origin at [tile].
  void _at(Canvas canvas, Offset tile, void Function() paint) {
    final foot = view.project(tile);
    canvas
      ..save()
      ..translate(foot.dx, foot.dy)
      ..scale(view.designScale);
    paint();
    canvas.restore();
  }
}
