// Fungi, stage 3: a taller stem under a wide red dome.
part of 'fungi.dart';

const Skel fungi3Skel = Skel(
  base: 36,
  shoulderX: 37,
  shoulderY: 56,
  hipX: 17.2,
  hipZ: -6,
  leg: 45,
  arm: ArmSpec(12.5, 12.5, 5.5, 5.8, 7.6),
  foot: Size(27, 20.5),
  size: 1.5,
  bedSize: 0.82,
);
const Face _face3 = Face(
  eye: 12,
  eyeAt: (16.5, 19),
  mouth: 0.72,
  mouthY: 13.5,
  blush: Size(20.5, 12),
  blushAt: (20.5, 8.8),
  bead: _bead,
  glow: _glow,
  inside: _mouthIn,
  tongue: _tongue,
  lash: true,
);
const List<Sec> _secs3 = [
  Sec(0, 44.5, 42.5, 39.5),
  Sec(20, 44, 42, 39),
  Sec(38, 38, 36.5, 34),
  Sec(54, 31, 30, 28),
  Sec(66, 27, 26, 24.5),
];
const double _rimY3 = 39;
// A step between the bell of stage 2 and the open cap of stage 4.
const List<Sec> _dome3 = [Sec(13, 64.5, 62.5, 63.5), Sec(14, 64.5, 62.5, 63.5)];
const List<List<double>> _spots3 = [
  [-34, 27, 21, 15],
  [6, 21, 18, 11],
  [2, 46, 18, 17],
  [38, 32, 20, 15],
  [-72, 21, 16, 11],
  [74, 23, 17, 12],
  [108, 38, 19, 15],
  [142, 23, 18, 12],
  [178, 37, 20, 16],
  [-146, 21, 17, 11],
  [-108, 34, 20, 15],
  [66, 52, 17, 17],
  [142, 52, 17, 17],
  [-140, 51, 18, 17],
  [-66, 51, 18, 17],
];

final Map<String, Pose> fungi3Poses = castPoses(
  34,
  const ArmPose(lift: 38, bend: 15),
  const ArmPose(lift: 72, bend: 25),
);

Form stem3Form(Pose p) => Form(
  _secs3,
  origin: stand + Offset(0, -(fungi3Skel.base + solve(fungi3Skel, p).rise)),
  yaw: p.yaw,
  tilt: p.tilt,
  capBot: 26,
);

Form cap3Form(Pose p) =>
    _wideCap(p, _dome3, stem3Form(p).pt(0, _rimY3, 0), capBot: 13);

/// A wide cap that tips round [origin]. Its front rim goes down when it tips to
/// the viewer.
Form _wideCap(
  Pose p,
  List<Sec> dome,
  Offset origin, {
  required double capBot,
}) => Form(
  dome,
  origin: origin,
  yaw: p.yaw,
  tilt: _capTilt(p),
  k: _capPitch(p),
  capTop: 46,
  capBot: capBot + dome.first.rx * math.max(_capPitch(p) - pitch, 0),
);

void drawFungi3(Canvas canvas, Pose p) => _drawWide(
  canvas,
  p,
  fungi3Skel,
  stem3Form(p),
  cap3Form(p),
  _face3,
  _spots3, //
);

void drawFungi3Crown(Canvas canvas, Pose p) => _drawWideCrown(
  canvas,
  p,
  fungi3Skel,
  stem3Form(p),
  cap3Form(p),
  _spots3, //
);

// The lip as a share of the half width, the middle angle between 2 gills and
// the half angle of one.
const double _lip = 0.937;
const double _gillStep = 12;
const double _gillHalf = 0.9;

double _halfWide(Form cap) {
  final y = cap.secs.first.y;
  return (cap.on(cap.aRight(y), y) - cap.on(cap.aLeft(y), y)).distance / 2;
}

/// The way from the middle of the cap to the front of the lip at [x]. The power
/// makes the lip leave the rounded side of the cap with no hook.
double _front(double r, double x) => r * (1 - math.pow(x.abs() / r, 3));

/// The underside at [x] to the right of the middle and [z] to the viewer.
///
/// It is a shallow bowl inside the lip. The level camera looks along its front
/// edge, so the view opens from 0 when the cap tips back.
Offset _under(Form cap, double x, double z) {
  final w = _halfWide(cap);
  final r = w * _lip;
  final front = _front(r, x);
  final side = math.sqrt(math.max(1 - x * x / (w * w), 0));
  final edge = cap.capBot * side - cap.secs.first.y;
  final bowl = pitch * (front * front - z * z) / (2 * r);
  final down = edge + bowl + cap.k * z - pitch * front;
  return cap.origin + rot(Offset(x, down), cap.tilt);
}

/// The points of [_under] at 61 places from -[wide] to [wide].
List<Offset> _row(Form cap, double wide, double Function(double) z) => [
  for (var a = -90.0; a <= 90; a += 3)
    if (wide * sinD(a) case final x) _under(cap, x, z(x)),
];

/// The red part of [cap]. Its lower edge is the front of the lip.
Path capPath(Form cap) {
  if (cap.k >= pitch) return cap.outline().path;
  final r = _halfWide(cap) * _lip;
  final end = cap.capBot * math.sqrt(1 - _lip * _lip) - cap.secs.first.y;
  bool above(Offset q) => rot(q - cap.origin, -cap.tilt).dy < end - 0.5;
  return smooth([
    ...cap.side(left: true).where(above),
    ...cap.side(left: false).reversed.where(above),
    ..._row(cap, r, (x) => _front(r, x)).reversed,
  ]);
}

/// The part of the underside that the viewer sees. It is empty when the cap is
/// level. With [stem] it is only the part in front of a stem of that half
/// width, and its lower edge is where the stem meets the cap.
Path gillPath(Form cap, {double? stem}) {
  if (cap.k >= pitch) return Path();
  final (wide, back) = _seen(cap, stem);
  final r = _halfWide(cap) * _lip;
  return Path()..addPolygon([
    ..._row(cap, wide, (x) => _front(r, x)),
    ..._row(cap, wide, back).reversed,
  ], true);
}

// The gills cover half the stem line above the place where the stem ends.
const double _edge = 2;

/// The half width of the seen underside and its far edge at each place.
(double, double Function(double)) _seen(Form cap, double? stem) {
  final r = _halfWide(cap) * _lip;
  final far = r * cap.k / pitch;
  final wide = far > 0 ? r * math.pow(1 - far / r, 1 / 3) : r;
  if (stem == null) return (wide, (x) => math.max(far, -_front(r, x)));
  return (
    math.min(wide, stem + _edge),
    (x) => math.max(far, math.sqrt(math.max(stem * stem - x * x, 0))),
  );
}

/// One gill from the lip in, as far as the viewer sees it.
Path _gill(Form cap, double angle) {
  final r = _halfWide(cap) * _lip;
  final far = r * cap.k / pitch;
  List<Offset> line(double a) {
    final c = cosD(a);
    final from = far > 0 ? (c > 0 ? math.min(far / c, r) : r) : 0.0;
    final to = c < 0 && far < 0 ? math.min(far / c, r) : r;
    return [
      for (var i = 0; i <= 6; i++)
        if (mix(from, to, i / 6) case final q) _under(cap, q * sinD(a), q * c),
    ];
  }

  final a = cap.rel(angle);
  return Path()..addPolygon([
    ...line(a - _gillHalf),
    ...line(a + _gillHalf).reversed,
  ], true);
}

void _drawGills(Canvas canvas, Form cap, {double? stem}) {
  final under = gillPath(cap, stem: stem);
  if (under.getBounds().isEmpty) return;
  tone(
    canvas,
    under,
    _spot,
    marks: () {
      final paint = Paint()..color = _shade;
      for (var a = 0.0; a < 360; a += _gillStep) {
        canvas.drawPath(_gill(cap, a), paint);
      }
    },
  );
  if (stem == null) return rim(canvas, under);
  final (wide, back) = _seen(cap, stem);
  final line = _row(cap, math.min(wide, stem), back);
  penPts(canvas, line, const [1.8, 2.4]);
}

/// The half width of [stem] where it meets [cap].
double stemAt(Form stem, Form cap) =>
    stem.sec((cap.origin - stem.origin).distance + cap.secs.first.y / 2).rx;

void _drawHat(
  Canvas canvas,
  Pose p,
  Skel k,
  Form s,
  Form cap,
  List<List<double>> spots,
) {
  _drawGills(canvas, cap, stem: stemAt(s, cap));
  _drawSpores(canvas, p, k, s, cap);
  _drawCap(
    canvas,
    cap,
    capPath(cap),
    cap.shade(under: 0.2, crown: 0.96, bare: true),
    spots,
  );
}

/// Only the cap, to go over the rim of the hammock.
void _drawWideCrown(
  Canvas canvas,
  Pose p,
  Skel k,
  Form s,
  Form cap,
  List<List<double>> spots,
) {
  beginBody(canvas, k.sizeOf(p), _line, p);
  _drawHat(canvas, p, k, s, cap, spots);
  canvas.restore();
}

/// The mushroom with a wide cap, from stage 3. [behind] and [before] draw the
/// ground parts on the far and the near side of the body.
void _drawWide(
  Canvas canvas,
  Pose p,
  Skel k,
  Form s,
  Form cap,
  Face face,
  List<List<double>> spots, {
  void Function()? behind,
  void Function()? before,
}) {
  const root = stand;
  final b = solve(k, p);
  beginBody(canvas, k.sizeOf(p), _line, p);
  final o = s.outline();
  if (behind != null) onGround(canvas, p, behind);
  if (before != null && groundFirst(p)) onGround(canvas, p, before);
  drawArms(canvas, root, p, k, b, _stem, _shade, o.path, front: false);
  drawFeet(canvas, root, p, k, b, _stem, _shade);
  _drawGills(canvas, cap);
  _drawStem(canvas, s, o.path, face);
  castShade(canvas, o.path, cap.outline().path, 14, _shade);
  face.draw(canvas, s, p);
  rim(canvas, o.path);
  if (before != null && !groundFirst(p)) onGround(canvas, p, before);
  void near() => drawArms(
    canvas,
    root,
    p,
    k,
    b,
    _stem,
    _shade,
    o.path, //
    front: true,
    cover: p.ahead == null ? null : minus(o.path, capPath(cap)),
  );
  if (p.ahead == null) near();
  _drawHat(canvas, p, k, s, cap, spots);
  if (p.ahead != null) near();
  canvas.restore();
}
