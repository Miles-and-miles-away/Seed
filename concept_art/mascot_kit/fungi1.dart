// Fungi, stage 1: a round cream spore with one curled soft red thread.
part of 'fungi.dart';

const double fungi1Size = 1.58;
const double _base1 = 37;
const Color _thread = Color(0xFFF8A398);
const Color _threadShade = Color(0xFFE27F76);
const Color _rimShade = Color(0xFFF7CDB2);
const Color _light = Color(0xFFFFF8E6);
// Half an ellipse up and half an ellipse down.
const List<Sec> _secs1 = [Sec(0, 44, 41.4, 38.9), Sec(1, 44, 41.4, 38.9)];
const Face _face1 = Face(
  eye: 16.1,
  eyeAt: (21, 8.5),
  mouth: 0.647,
  mouthY: 2,
  blush: Size(17.5, 10),
  blushAt: (26, -4.5),
  bead: _bead,
  glow: _glow,
  inside: _mouthIn,
  tongue: _tongue,
);

final Map<String, Pose> fungi1Poses = hopPoses(34);

Form fungi1Form(Pose p) => Form(
  _secs1,
  origin: stand + const Offset(0, -_base1),
  yaw: p.yaw,
  tilt: p.tilt,
  capTop: 40.6,
  capBot: _base1,
  rounded: true,
);

const ArmSpec _curl = ArmSpec(1, 1, 2.6, 2.5, 2.1);

/// The curled thread: a stem that goes up and rolls in to the left side.
class _Thread extends ArmView {
  _Thread(this.path) : super(path.first, path.first, path.last, _curl, 0);
  final List<Offset> path;

  @override
  int get steps => path.length - 1;

  @override
  Offset at(double t) {
    final x = t * (path.length - 1);
    final i = x.floor().clamp(0, path.length - 2);
    return Offset.lerp(path[i], path[i + 1], x - i)!;
  }
}

void _drawThread(Canvas canvas, Form s, Pose p) {
  final b = s.pt(0, s.top - 3, 0);
  Offset at(double x, double y, double z) =>
      b + rot(project(V3(x, y, z), p.yaw, Offset.zero).$1, p.topTilt);
  _Thread([
    for (var y = 0.0; y < 13; y += 2) at(0, y, 0),
    // Round the middle of the curl, with a radius that gets smaller.
    for (var a = 180.0; a >= -110; a -= 15)
      at(
        8 + cosD(a) * mix(3.4, 8, (a + 110) / 290),
        13 + sinD(a) * mix(3.4, 8, (a + 110) / 290),
        mix(10, 0, (a + 110) / 290),
      ),
  ]).draw(canvas, _thread, _threadShade);
}

void drawFungi1(Canvas canvas, Pose p) {
  beginBody(canvas, fungi1Size, _line, p);
  final s = fungi1Form(p);
  final o = s.outline();
  holdInMouth(canvas, p, s, _face1, fungi1Size, front: false);
  _drawThread(canvas, s, p);
  tone(
    canvas,
    o.path,
    _stem,
    shade: crescent(o.path, 13),
    shadeColor: _rimShade,
    marks: () {
      if (skin == Skin.cut) carve(canvas, s, _face1);
      if (skin == Skin.brush) return;
      drawMarks(canvas, s, backMarksOn(s, _face1.mouthY, fungiBack), _shade);
    },
  );
  if (skin != Skin.cut) s.sheen(canvas, _light);
  if (!bold) rim(canvas, o.path);
  _face1.draw(canvas, s, p);
  if (bold) rim(canvas, o.path);
  holdInMouth(canvas, p, s, _face1, fungi1Size, front: true);
  canvas.restore();
}
