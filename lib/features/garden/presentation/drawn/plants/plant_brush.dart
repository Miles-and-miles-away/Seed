import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import 'package:seed_app/features/garden/presentation/drawn/garden_ink.dart';

const Color leafGreen = Color(0xFF6DB33F);
const Color leafLit = Color(0xFF8CCB57);
const Color leafDeep = Color(0xFF4C9138);
const Color stemGreen = Color(0xFF5DA03A);
const Color blossomWhite = Color(0xFFFFFBF2);
const Color pollenYellow = Color(0xFFFFC933);

/// How dry each wither level looks, from fresh to flat on the ground.
const List<double> _dryness = [0, 0.125, 0.25, 0.5, 0.75, 1];

/// The driest look: the plant lies on the ground, in the tones of sleep.
const int driestWither = 5;

const Color _dryDark = Color(0xFF6B5B1E);
const Color _dryLight = Color(0xFFEBD98F);
const Color _greyDark = Color(0xFF596152);
const Color _greyLight = Color(0xFFC6CCBB);

// The driest plant turns, leans and sinks by these, a drier one by less.
const double _turn = 0.8;
const double _lean = 0.8;
const double _squash = 0.3;
const double _lift = 3;

/// How much shorter than fresh the driest plant is.
const double _shrink = 0.12;

/// The tip of a plant one unit high, turned, sunk and leant by [dry].
Offset _hung(double dry) {
  final tip = Offset.fromDirection(_turn * dry - math.pi / 2);
  final dy = tip.dy * (1 - _squash * dry);
  return Offset(tip.dx - _lean * dry * dy, dy);
}

/// The scale that keeps a leaning plant from growing longer.
double _size(double dry) => (1 - _shrink * dry) / _hung(dry).distance;

/// Where the tip of a plant of [height] hangs at [wither].
Offset droopedTop(double height, int wither) {
  final dry = _dryness[wither];
  return _hung(dry) * (height * _size(dry)) - Offset(0, _lift * dry);
}

/// What a full-grown plant sees of the garden around it.
typedef PlantMoment = ({
  /// Seconds of motion so far.
  double time,
  bool dark,

  /// Where the mascot is, from -1 on the far left to 1 on the far right.
  double mascotSide,
});

/// Moonlight over the colours of a plant.
const Color plantMoonlight = Color(0xFFBCC2F2);

/// The drawing of one kind, with the origin where the plant leaves the soil.
abstract class PlantArt {
  const PlantArt();

  /// Height of the picture per stage, in design units.
  List<double> get heights;

  /// How far a plant reaches to each side per stage.
  List<double> get reaches;

  /// The parts that never move. They are recorded once and then replayed.
  void paint(PlantBrush brush, int stage);

  /// What moves behind the still parts of the full-grown plant.
  void paintBehind(PlantBrush brush, PlantMoment moment) {}

  /// What moves before the still parts of the full-grown plant.
  void paintFront(PlantBrush brush, PlantMoment moment) {}
}

/// Draws plants in the garden's ink, in the colours of their health.
class PlantBrush {
  const PlantBrush(this.canvas, {this.wither = 0, this.light});

  final Canvas canvas;

  /// From 0, fresh, to [driestWither].
  final int wither;

  /// What shines on every colour but the outline of [inked], or null by day.
  final Color? light;

  /// Only a fresh plant plays.
  bool get fresh => wither == 0;

  Color _tint(Color color) {
    final shown = _wither(color);
    return light == null ? shown : shown.shadedBy(light!);
  }

  Color _wither(Color color) {
    if (fresh) return color;
    final dry = _dryness[wither];
    final tone = Color.lerp(
      Color.lerp(_dryDark, _greyDark, dry),
      Color.lerp(_dryLight, _greyLight, dry),
      color.computeLuminance(),
    )!;
    return Color.lerp(color, tone.withValues(alpha: color.a), 0.5 + 0.4 * dry)!;
  }

  void droop() {
    final dry = _dryness[wither];
    canvas
      ..translate(0, -_lift * dry)
      ..scale(_size(dry))
      ..skew(-_lean * dry, 0)
      ..scale(1, 1 - _squash * dry)
      ..rotate(_turn * dry);
  }

  void inked(Path path, Color color) => canvas.inked(path, _tint(color));

  void inkedStroke(Path path, Color color, double width) =>
      canvas.inkedStroke(path, _tint(color), width);

  void stroke(Path path, Color color, double width) =>
      canvas.stroke(path, _tint(color), width);

  void fill(Path path, Color color) =>
      canvas.drawPath(path, Paint()..color = _tint(color));

  void oval(Offset centre, double width, double height, Color color) =>
      canvas.oval(centre, width, height, _tint(color));

  /// Several shapes in one outline, such as the petals of a blossom.
  void inkedCluster(Path shapes, Color color) {
    stroke(shapes, plantOutline, gardenOutlineWidth * 2);
    fill(shapes, color);
  }

  void inkedOval(Offset centre, double width, double height, Color color) =>
      inked(
        Path()..addOval(
          Rect.fromCenter(center: centre, width: width, height: height),
        ),
        color,
      );

  /// Paints with the origin at [centre], turned by [angle].
  void at(
    Offset centre,
    void Function() paint, {
    double angle = 0,
    double scale = 1,
  }) {
    canvas
      ..save()
      ..translate(centre.dx, centre.dy)
      ..rotate(angle)
      ..scale(scale);
    paint();
    canvas.restore();
  }

  void leaf(
    Offset base,
    double angle,
    double length,
    double width, [
    Color color = leafGreen,
    Color vein = leafDeep,
  ]) {
    inked(leafPath(base, angle, length, width), color);
    stroke(line(base, along(base, angle, length * 0.7)), vein, 1);
  }

  void stem(Offset top, double width, [Color color = stemGreen]) => inkedStroke(
    Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(2.5, top.dy / 2, top.dx, top.dy),
    color,
    width,
  );

  /// A little flower with five petals.
  void blossom(
    Offset centre, {
    Color petals = blossomWhite,
    Color eye = pollenYellow,
    double scale = 1,
  }) {
    final shape = Path();
    for (var i = 0; i < 5; i++) {
      shape.addOval(
        Rect.fromCircle(
          center: along(centre, i * 2 * math.pi / 5, 3.3 * scale),
          radius: 2.7 * scale,
        ),
      );
    }
    inkedCluster(shape, petals);
    oval(centre, 4 * scale, 4 * scale, eye);
  }
}

Path line(Offset from, Offset to) => Path()
  ..moveTo(from.dx, from.dy)
  ..lineTo(to.dx, to.dy);

Path leafPath(Offset base, double angle, double length, double width) {
  final tip = along(base, angle, length);
  Offset side(double share, double offset) =>
      along(along(base, angle, length * share), angle + math.pi / 2, offset);
  final right = side(0.42, width);
  final left = side(0.42, -width);
  return Path()
    ..moveTo(base.dx, base.dy)
    ..quadraticBezierTo(right.dx, right.dy, tip.dx, tip.dy)
    ..quadraticBezierTo(left.dx, left.dy, base.dx, base.dy)
    ..close();
}

/// Progress 0..1 of what ends every [period] and lasts [seconds], or null.
/// Nothing is under way at time 0, the moment of a still picture.
double? recurring(double time, double period, double seconds) {
  final into = time % period - (period - seconds);
  return into < 0 ? null : into / seconds;
}
