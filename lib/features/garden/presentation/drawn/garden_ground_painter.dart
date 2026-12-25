import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import 'package:seed_app/features/garden/domain/garden_grid.dart';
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
  top: Color(0xFF142238),
  bottom: Color(0xFF2B4350),
  farHill: Color(0xFF294A46),
  hill: Color(0xFF21403A),
);

const Color _lawn = Color(0xFF93CC68);
const Color _lawnLit = Color(0xFFA6D97C);
const Color _lawnEdge = Color(0xFF6FAE4C);
const Color _earth = Color(0xFF9C6D49);
const Color _earthDeep = Color(0xFF845838);
const Color _sand = Color(0xFFF1DDB0);
const Color _sandEdge = Color(0xFFDCC08A);
const Color _pebble = Color(0xFFE2CB9A);
const Color _rim = Color(0xFFC98F5A);
const Color _rimSide = Color(0xFFA06C3F);
const Color _soil = Color(0xFF8A5C3D);
const Color _furrow = Color(0xFF74492E);
const Color _picket = Color(0xFFFFF8EA);
const Color _rail = Color(0xFFEBDDC2);
const Color _fenceLine = Color(0xFF9A8663);
const Color _sun = Color(0xFFFFE08A);
const Color _moon = Color(0xFFF4F0D8);
const Color _cloud = Color(0xB3FFFFFF);
const Color _dusk = Color(0x7A10264F);

const double _pathHalf = 0.4;
const int _groundSeed = 11;

/// Everything in the garden that never moves. Repaints on a new size or
/// theme only, so keep it under a repaint boundary.
class GardenGroundPainter extends CustomPainter {
  const GardenGroundPainter({required this.view, required this.dark});

  final GardenView view;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    _paintSky(canvas, size);
    _paintLawn(canvas);
    _paintPaths(canvas);
    for (final bed in view.world.beds) {
      _paintBed(canvas, bed);
    }
    // Other biomes grow where the fence of the meadow stands.
    if (view.world.sizes.length == 1) _paintFence(canvas);
    _paintTufts(canvas);
    if (dark) {
      canvas.drawRect(Offset.zero & size, Paint()..color = _dusk);
      _paintMoon(canvas, size.width);
    }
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

  /// The ground of each biome, [margin] wider than its paths.
  List<Rect> _biomeRects(double margin) => [
    for (final MapEntry(key: biome, value: size) in view.world.sizes.entries)
      Rect.fromPoints(
        Offset.zero,
        Offset(biome.xSign * 2.0 * size.cols, biome.ySign * 2.0 * size.rows),
      ).inflate(margin),
  ];

  static Path _union(Iterable<Path> shapes) => shapes.reduce(
    (all, shape) => Path.combine(PathOperation.union, all, shape),
  );

  Path _rounded(Rect rect, double radius) => view.onGround(
    Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius))),
  );

  void _paintLawn(Canvas canvas) {
    const radius = 0.7;
    final rects = _biomeRects(GardenView.lawnMargin);
    final lawn = _union([for (final rect in rects) _rounded(rect, radius)]);
    final depth = view.tileWidth * 0.34;
    final bulge = Offset(radius * view.tileWidth * math.sqrt1_2, 0);
    // The lawn moved down, and the wall under its left and right ends.
    Path block(double height) => _union([
      for (final rect in rects) ...[
        _rounded(rect, radius).shift(Offset(0, height)),
        _wall(
          view.project(rect.bottomLeft + const Offset(radius, -radius)) - bulge,
          view.project(rect.topRight + const Offset(-radius, radius)) + bulge,
          height,
        ),
      ],
    ]);
    final whole = block(depth);
    canvas
      ..drawPath(whole, Paint()..color = _earth)
      ..drawPath(
        Path.combine(PathOperation.difference, whole, block(depth * 0.72)),
        Paint()..color = _earthDeep,
      )
      ..drawPath(block(depth * 0.3), Paint()..color = _lawnEdge)
      ..stroke(whole, plantOutline, gardenOutlineWidth * view.designScale)
      ..drawPath(lawn, Paint()..color = _lawn)
      ..stroke(lawn, _lawnLit, 1.5);
  }

  static Path _wall(Offset left, Offset right, double height) => Path()
    ..addPolygon([
      left,
      right,
      right + Offset(0, height),
      left + Offset(0, height),
    ], true);

  void _paintPaths(Canvas canvas) {
    final paths = _union([
      for (final rect in _biomeRects(_pathHalf)) _rounded(rect, 0.36),
    ]);
    canvas
      ..drawPath(paths, Paint()..color = _sand)
      ..stroke(paths, _sandEdge, 1.5);
    final random = math.Random(_groundSeed);
    for (final tile in view.world.paths) {
      for (var i = 0; i < 2; i++) {
        final at = view.project(
          Offset(
            tile.x + (random.nextDouble() - 0.5) * 0.6,
            tile.y + (random.nextDouble() - 0.5) * 0.6,
          ),
        );
        final width = view.tileWidth * (0.05 + random.nextDouble() * 0.06);
        canvas.oval(at, width, width * 0.6, _pebble);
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
      ..drawPath(top, Paint()..color = _rim);
    final soil = view.bedOutline(bed, inset: 0.1).shift(raise);
    canvas
      ..drawPath(soil, Paint()..color = _soil)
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

  void _paintFence(Canvas canvas) {
    const line = -GardenView.lawnMargin + 0.18;
    const first = line + 0.12;
    const picketsPerBed = 5;
    final (:cols, :rows) = view.world.sizes[Biome.meadow]!;
    final height = view.tileWidth * 0.42;
    final width = view.tileWidth * 0.115;
    for (final alongX in const [false, true]) {
      final beds = alongX ? cols : rows;
      final end = 2 * beds + GardenView.lawnMargin - 0.35;
      final pickets = picketsPerBed * beds;
      Offset at(double run) =>
          view.project(alongX ? Offset(run, line) : Offset(line, run));
      for (final level in const [0.35, 0.72]) {
        final lift = Offset(0, -height * level);
        final rail = Path()
          ..moveTo(at(first).dx, (at(first) + lift).dy)
          ..lineTo(at(end).dx, (at(end) + lift).dy);
        canvas
          ..stroke(rail, _fenceLine, width * 0.62 + 1.6)
          ..stroke(rail, _rail, width * 0.62);
      }
      for (var i = 0; i < pickets; i++) {
        final foot = at(first + (end - first) * i / (pickets - 1));
        final picket = Path()
          ..moveTo(foot.dx - width / 2, foot.dy)
          ..relativeLineTo(0, -height * 0.86)
          ..relativeLineTo(width / 2, -height * 0.16)
          ..relativeLineTo(width / 2, height * 0.16)
          ..relativeLineTo(0, height * 0.86)
          ..close();
        canvas
          ..drawPath(picket, Paint()..color = _picket)
          ..stroke(picket, _fenceLine, 1);
      }
    }
  }

  void _paintTufts(Canvas canvas) {
    final (:cols, :rows) = view.world.sizes[Biome.meadow]!;
    final (right, left) = (2 * cols + 0.63, 2 * rows + 0.63);
    for (final (tile, flower) in [
      (Offset(right, 0.2), null),
      (Offset(right, 1.7), const Color(0xFFFFFBF2)),
      (Offset(right, 3.6), null),
      (Offset(right, 5.2), const Color(0xFFFFC2D4)),
      (Offset(0.6, left), const Color(0xFFFFE08A)),
      (Offset(2.4, left), null),
      (Offset(3.9, left), const Color(0xFFFFFBF2)),
      (Offset(5.6, left), null),
    ]) {
      final at = view.project(tile);
      final unit = view.tileWidth * 0.1;
      final blades = Path();
      for (final lean in const [-0.7, 0.0, 0.7]) {
        blades
          ..moveTo(at.dx + lean * unit * 0.5, at.dy)
          ..lineTo(at.dx + lean * unit * 1.3, at.dy - unit * 1.2);
      }
      canvas.stroke(blades, _lawnEdge, unit * 0.35);
      if (flower == null) continue;
      final head = at + Offset(unit * 1.5, -unit * 0.4);
      for (var i = 0; i < 5; i++) {
        canvas.drawCircle(
          along(head, i * 2 * math.pi / 5, unit * 0.42),
          unit * 0.36,
          Paint()..color = flower,
        );
      }
      canvas.drawCircle(head, unit * 0.28, Paint()..color = _sandEdge);
    }
  }

  @override
  bool shouldRepaint(GardenGroundPainter oldDelegate) =>
      oldDelegate.view.size != view.size ||
      oldDelegate.view.world != view.world ||
      oldDelegate.dark != dark;
}
