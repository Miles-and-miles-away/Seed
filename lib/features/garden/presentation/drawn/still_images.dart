import 'dart:math' as math;
import 'dart:ui';

/// Small still drawings as images, each at the pixels of the screen. The GPU
/// copies an image far faster than it fills and lines the same shapes.
class StillImages {
  /// The one used last comes last.
  final Map<(Object, int), ({Image image, Rect area, int frame})> _images = {};
  int _bytes = 0;
  int _frame = 0;

  /// Steps of size between two images of one drawing.
  static const double _step = 1.19;

  /// The closest view of a phone needs up to 29 MB.
  static const int mostBytes = 32 << 20;

  void startFrame() => _frame++;

  void dispose() {
    for (final still in _images.values) {
      still.image.dispose();
    }
    _images.clear();
    _bytes = 0;
  }

  /// Draws [key] in [area] of its own units, with [paint] for a new image.
  /// [density] is how many pixels one unit takes on the screen. Without room
  /// for one more image in this frame, [paint] draws on the canvas itself.
  void draw(
    Canvas canvas,
    Object key,
    Rect area,
    double density,
    void Function(Canvas canvas) paint, {
    double opacity = 1,
  }) {
    final size = (math.log(density) / math.log(_step)).ceil();
    final shade = Paint()
      ..filterQuality = FilterQuality.low
      ..color = Color.fromRGBO(0, 0, 0, opacity);
    final still =
        _images.remove((key, size)) ??
        _render(area, math.pow(_step, size).toDouble(), paint);
    if (still == null) {
      if (opacity == 1) return paint(canvas);
      canvas.saveLayer(area, shade);
      paint(canvas);
      return canvas.restore();
    }
    final image = still.image;
    _images[(key, size)] = (image: image, area: still.area, frame: _frame);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      still.area,
      shade,
    );
  }

  ({Image image, Rect area, int frame})? _render(
    Rect area,
    double density,
    void Function(Canvas canvas) paint,
  ) {
    final width = (area.width * density).ceil();
    final height = (area.height * density).ceil();
    final bytes = width * height * 4;
    while (_bytes + bytes > mostBytes) {
      final oldest = _images.entries.firstOrNull;
      if (oldest == null || oldest.value.frame == _frame) return null;
      final image = oldest.value.image;
      _bytes -= image.width * image.height * 4;
      image.dispose();
      _images.remove(oldest.key);
    }
    _bytes += bytes;
    final recorder = PictureRecorder();
    paint(
      Canvas(recorder)
        ..scale(density)
        ..translate(-area.left, -area.top),
    );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(width, height);
    picture.dispose();
    return (
      image: image,
      area: area.topLeft & Size(width / density, height / density),
      frame: _frame,
    );
  }
}
