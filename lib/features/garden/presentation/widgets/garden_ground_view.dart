import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:seed_app/features/garden/presentation/drawn/garden_ground_painter.dart';
import 'package:seed_app/features/garden/presentation/garden_camera.dart';

/// The ground under [camera] as an image, which costs the GPU one copy per
/// frame where the shapes cost it several layers.
class GardenGroundView extends StatefulWidget {
  const GardenGroundView({
    required this.painter,
    required this.camera,
    super.key,
  });

  final GardenGroundPainter painter;
  final GardenCamera camera;

  @override
  State<GardenGroundView> createState() => _GardenGroundViewState();
}

class _GardenGroundViewState extends State<GardenGroundView> {
  /// The camera is at rest this long after its last step.
  static const Duration _restTime = Duration(milliseconds: 100);

  final _GroundImage _image = _GroundImage();
  final ValueNotifier<bool> _moves = ValueNotifier(false);
  Timer? _rest;

  @override
  void initState() {
    super.initState();
    widget.camera.addListener(_move);
  }

  void _move() {
    _moves.value = true;
    _rest?.cancel();
    _rest = Timer(_restTime, () => _moves.value = false);
  }

  @override
  void didUpdateWidget(GardenGroundView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.painter.shouldRepaint(oldWidget.painter)) _image.clear();
    if (widget.camera != oldWidget.camera) {
      oldWidget.camera.removeListener(_move);
      widget.camera.addListener(_move);
    }
  }

  @override
  void dispose() {
    widget.camera.removeListener(_move);
    _rest?.cancel();
    _moves.dispose();
    _image.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _GroundImagePainter(
      ground: widget.painter,
      camera: widget.camera,
      moves: _moves,
      image: _image,
      pixelRatio: MediaQuery.devicePixelRatioOf(context),
    ),
  );
}

class _GroundImage {
  ui.Picture? _shapes;
  ui.Image? _image;

  /// The part of the scene in the image, and its pixels per scene unit.
  Rect _area = Rect.zero;
  double _density = 0;

  /// More of the scene on each side of the screen, so that a walk stays on
  /// one image for some time.
  static const double _margin = 0.25;

  /// How coarse and how fine an image may be for the screen during a zoom.
  static const double _coarsest = 0.65;
  static const double _finest = 1.7;

  /// In pixels of the image.
  static const double _sameEdge = 0.01;
  static const double _sameDensity = 1e-5;

  void clear() {
    _shapes?.dispose();
    _shapes = null;
    _image?.dispose();
    _image = null;
  }

  /// Paints the part of [ground] that is [seen], at [density] pixels per unit.
  void paint(
    Canvas canvas,
    GardenGroundPainter ground,
    Size size,
    Rect seen,
    double density, {
    required bool moves,
  }) {
    final shown = seen.intersect(Offset.zero & size);
    if (shown.isEmpty) return;
    if (!_covers(shown) ||
        !(moves ? _isNear(density) : _fits(shown, density))) {
      _render(ground, size, shown, density);
    }
    final image = _image!;
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      _area,
      Paint()..filterQuality = FilterQuality.low,
    );
  }

  bool _covers(Rect shown) {
    final area = _area.inflate(_sameEdge / _density);
    return _image != null &&
        area.contains(shown.topLeft) &&
        area.contains(shown.bottomRight);
  }

  bool _isNear(double density) =>
      _density >= density * _coarsest && _density <= density * _finest;

  /// Whether each pixel of the image falls on one pixel of the screen.
  bool _fits(Rect shown, double density) {
    bool isWhole(double pixels) =>
        (pixels - pixels.roundToDouble()).abs() < _sameEdge;
    final corner = (shown.topLeft - _area.topLeft) * density;
    return (_density / density - 1).abs() < _sameDensity &&
        isWhole(corner.dx) &&
        isWhole(corner.dy);
  }

  void _render(
    GardenGroundPainter ground,
    Size size,
    Rect shown,
    double density,
  ) {
    double pixels(double room, double length) =>
        (math.min(room, length * _margin) * density).ceilToDouble();
    final left = pixels(shown.left, shown.width);
    final top = pixels(shown.top, shown.height);
    final right = pixels(size.width - shown.right, shown.width);
    final bottom = pixels(size.height - shown.bottom, shown.height);
    final width = left + (shown.width * density).ceil() + right;
    final height = top + (shown.height * density).ceil() + bottom;
    _density = density;
    _area =
        shown.topLeft - Offset(left, top) / density &
        Size(width, height) / density;
    final shapes = _shapes ??= _record((canvas) => ground.paint(canvas, size));
    final picture = _record(
      (canvas) => canvas
        ..scale(density)
        ..translate(-_area.left, -_area.top)
        ..drawPicture(shapes),
    );
    _image?.dispose();
    _image = picture.toImageSync(width.toInt(), height.toInt());
    picture.dispose();
  }

  static ui.Picture _record(void Function(Canvas canvas) paint) {
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder));
    return recorder.endRecording();
  }
}

class _GroundImagePainter extends CustomPainter {
  _GroundImagePainter({
    required this.ground,
    required this.camera,
    required this.moves,
    required this.image,
    required this.pixelRatio,
  }) : super(repaint: Listenable.merge([camera, moves]));

  final GardenGroundPainter ground;
  final GardenCamera camera;
  final ValueNotifier<bool> moves;
  final _GroundImage image;
  final double pixelRatio;

  @override
  void paint(Canvas canvas, Size size) => image.paint(
    canvas,
    ground,
    size,
    camera.value,
    camera.zoom * pixelRatio,
    moves: moves.value,
  );

  @override
  bool shouldRepaint(_GroundImagePainter oldDelegate) =>
      oldDelegate.camera != camera ||
      oldDelegate.pixelRatio != pixelRatio ||
      ground.shouldRepaint(oldDelegate.ground);
}
