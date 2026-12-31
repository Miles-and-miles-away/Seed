// The loose drawn extras of a gesture: notes, stars, "Zzz", glow and pieces.
import 'dart:math' as math;
import 'dart:ui';

import 'kit.dart';

/// The room round a character at rest, in cell units: the half width with the
/// top part, and the height of the face.
typedef Room = ({double wide, double face});

const Map<String, Room> rooms = {
  'seed1': (wide: 64, face: 64),
  'coral1': (wide: 75, face: 64),
  'fungi1': (wide: 70, face: 70),
  'seed': (wide: 78, face: 100),
  'coral': (wide: 96, face: 98),
  'fungi': (wide: 83, face: 75),
  'seed3': (wide: 86, face: 134),
  'coral3': (wide: 102, face: 111),
  'fungi3': (wide: 100, face: 80),
  'seed4': (wide: 116, face: 115),
  'coral4': (wide: 110, face: 118),
  'fungi4': (wide: 113, face: 88),
};

/// The cell units for one design unit of the app.
const double design = 3.2;

const double _life = 0.6;
const double _edge = 0.2;

/// Runs [draw] for each of [count] loose pieces, one after the other, each with
/// its own progress. A piece grows in and shrinks out.
void drawPieces(
  Canvas canvas,
  int count,
  double progress, {
  required Offset Function(int i, double t) at,
  required void Function(int i, double t) draw,
  double life = _life,
}) {
  if (progress <= 0 || progress >= 1) return;
  for (var i = 0; i < count; i++) {
    final t = (progress - (1 - life) * i / math.max(count - 1, 1)) / life;
    if (t <= 0 || t >= 1) continue;
    final c = at(i, t);
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..scale(math.min(math.min(t, 1 - t) / _edge, 1));
    draw(i, t);
    canvas.restore();
  }
}

const Color _pale = Color(0xFFFFFBF5);
const Color _gold = Color(0xFFFFD54A);

// Beside the head, then up and out.
const double _floatFrom = 0.95;
const double _floatUp = 28;
const double _floatHigh = 112;
const double _floatOut = 58;
const double _drift = 6;

Offset _floatAt(Room r, double side, double t) =>
    stand +
    Offset(
      side * (r.wide * _floatFrom + _floatOut * t) +
          _drift * math.sin(t * 2 * math.pi),
      -r.face - _floatUp - _floatHigh * t,
    );

Paint _brush(Color color, double wide) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = wide
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

const double _stroke = 5.4;
const double _inkWide = 11.5;
const List<double> _zSizes = [0.7, 0.85, 1];
final Path _z = Path()
  ..addPolygon(const [
    Offset(-10, -11), Offset(10, -11), Offset(-10, 11), Offset(10, 11), //
  ], false);

void _drawSnooze(Canvas canvas, double progress, Room r) => drawPieces(
  canvas,
  _zSizes.length,
  progress,
  at: (_, t) => _floatAt(r, 1, t),
  draw: (i, _) => canvas
    ..scale(_zSizes[i])
    ..drawPath(_z, _brush(ink, _inkWide))
    ..drawPath(_z, _brush(_pale, _stroke)),
);

const int _notes = 3;
const double _noteTurn = 11.5;
final Rect _noteHead = Rect.fromCenter(
  center: const Offset(-4.5, 8.3),
  width: 13.4,
  height: 10.2,
);
final Path _noteStem = Path()
  ..moveTo(0.6, 8.3)
  ..lineTo(0.6, -12.8)
  ..quadraticBezierTo(2.6, -6.4, 9.6, -4.5);

void _drawNote(Canvas canvas, double t) => canvas
  ..rotate(rad(_noteTurn * math.sin(t * 4 * math.pi)))
  ..drawPath(_noteStem, _brush(ink, _inkWide))
  ..drawOval(_noteHead, _brush(ink, _inkWide - _stroke))
  ..drawPath(_noteStem, _brush(_pale, _stroke))
  ..drawOval(_noteHead, Paint()..color = _pale);

void _drawTune(Canvas canvas, double progress, Room r) => drawPieces(
  canvas,
  _notes,
  progress,
  at: (i, t) => _floatAt(r, i.isEven ? 1 : -1, t),
  draw: (_, t) => _drawNote(canvas, t),
);

const Color _love = Color(0xFFFF6F80);
final Path _heart = Path()
  ..moveTo(0, 10)
  ..cubicTo(-16, -1, -11, -13, 0, -5)
  ..cubicTo(11, -13, 16, -1, 0, 10)
  ..close();

void drawHeart(Canvas canvas, double t) {
  tone(canvas, _heart, _love, shade: crescent(_heart, 2.5));
  rim(canvas, _heart, scale: 0.9);
}

/// Up and out from a companion, for its share of the life of a piece.
const Offset _tuneWay = Offset(44, -20);
const Offset _heartWay = Offset(12, -34);
const double _songSize = 0.62;
const int _chirps = 2;

/// What the companions of [p] leave in the air: 2 notes, or 1 piece of [draw].
void drawSongs(Canvas canvas, Pose p, [void Function(Canvas, double)? draw]) {
  final way = draw == null ? _tuneWay : _heartWay;
  for (final f in p.free ?? const <Free>[]) {
    if (f.song case (final from, final progress)?) {
      final at = project(from, p.yaw, stand).$1;
      drawPieces(
        canvas,
        draw == null ? _chirps : 1,
        progress,
        life: draw == null ? _life : 1,
        at: (_, t) => at + way.scale((at.dx - stand.dx).sign * t, t),
        draw: (_, t) {
          canvas.scale(_songSize);
          (draw ?? _drawNote)(canvas, t);
        },
      );
    }
  }
}

// Round the character: shares of its half width and of its height over the
// face, then the size.
const List<(double, double, double)> _stars = [
  (-1.35, 0.45, 3.2), (1.3, 0.72, 2.4), (-1.45, -0.25, 2.2), //
  (0.7, 1.12, 2.8), (1.45, 0.05, 3), (-0.8, 1.05, 2.4),
];
const double _starLife = 0.5;
const double _starTurn = 20;

void _drawStars(Canvas canvas, double progress, Room r, double high) =>
    drawPieces(
      canvas,
      _stars.length,
      progress,
      life: _starLife,
      at: (i, _) {
        final (x, y, _) = _stars[i];
        return stand + Offset(x * r.wide, -r.face - y * (high - r.face));
      },
      draw: (i, t) {
        canvas.rotate(rad(_starTurn * (t - 0.5)));
        final star = glint(Offset.zero, _stars[i].$3 * design, 1);
        tone(canvas, star, _gold, shade: crescent(star, 3));
        rim(canvas, star, scale: 0.7);
      },
    );

const double _glowUp = 0.5;
const double _glowWide = 205;
const double _glowEdge = 0.18;
const double _glowTurn = 40;
const int _rays = 12;
const Color _glowIn = Color(0xE6FFE98F);
const Color _rayIn = Color(0xFFFFCF3D);

/// The soft gold light of [progress] behind a character of [high].
void drawGlow(Canvas canvas, double progress, double high) {
  if (progress <= 0 || progress >= 1) return;
  final amount = math.min<double>(
    math.min(progress, 1 - progress) / _glowEdge,
    1,
  );
  final box = Rect.fromCircle(center: Offset.zero, radius: _glowWide);
  Paint light(Color c) => Paint()
    ..shader = Gradient.radial(
      Offset.zero,
      _glowWide,
      [c.withValues(alpha: c.a * amount), c.withValues(alpha: 0)],
      const [0.3, 1],
    );
  final rays = Path();
  for (var i = 0; i < _rays; i++) {
    rays
      ..moveTo(0, 0)
      ..arcTo(box, i * 2 * math.pi / _rays, math.pi / _rays, false)
      ..close();
  }
  canvas
    ..save()
    ..translate(stand.dx, stand.dy - high * _glowUp)
    ..scale(0.7 + 0.3 * amount)
    ..rotate(rad(_glowTurn * progress))
    ..drawOval(box, light(_glowIn))
    ..drawPath(rays, light(_rayIn))
    ..restore();
}

/// The pieces of [p] in the air round a character of [high], in its own ink.
void drawAir(Canvas canvas, Pose p, Room r, double high) {
  beginBody(canvas, 1, ink, const Pose());
  if (p.snooze > 0 && p.snoozeOut < 1) {
    final left = Color.fromRGBO(0, 0, 0, 1 - p.snoozeOut);
    canvas.saveLayer(null, Paint()..color = left);
    _drawSnooze(canvas, p.snooze, r);
    canvas.restore();
  }
  _drawTune(canvas, p.tune, r);
  _drawStars(canvas, p.stars, r, high);
  canvas.restore();
}

/// The colours of the egg, from the app.
const Color _eggLine = Color(0xFF3A1408);
const Color _shell = Color(0xFFFFF4DC);
const Color _shellShade = Color(0xFFEBD8B0);
const Color _speck = Color(0xFFE8C98C);
const Color _gloss = Color(0x99FFFFFF);

// The cell units for one unit of the egg of the app, and its lowest point.
const double _eggSize = 2.05;
const Offset _eggFoot = Offset(50, 94);

Offset _egg(double x, double y) => stand + (Offset(x, y) - _eggFoot) * _eggSize;

const List<(double, double, double)> _specks = [
  (38, 30, 4), (63, 38, 3), (30, 70, 5), (66, 76, 4), (53, 64, 3), //
];

/// The zigzag round the egg, from its left to its right, and the crack that
/// goes down from its middle.
final List<Offset> _crack = [
  _egg(8, 54), _egg(19, 48), _egg(29, 56), _egg(40, 47), _egg(50, 56), //
  _egg(60, 47), _egg(71, 56), _egg(81, 48), _egg(92, 54),
];
final List<Offset> _split = [
  _egg(50, 56), _egg(46, 67), _egg(53, 79), _egg(49, 100), //
];

final Path _eggPath = () {
  final path = Path()..moveTo(_egg(50, 10).dx, _egg(50, 10).dy);
  void to(double a, double b, double c, double d, double x, double y) {
    final p = _egg(a, b);
    final q = _egg(c, d);
    final r = _egg(x, y);
    path.cubicTo(p.dx, p.dy, q.dx, q.dy, r.dx, r.dy);
  }

  to(72, 10, 84, 44, 84, 62);
  to(84, 82, 69, 94, 50, 94);
  to(31, 94, 16, 82, 16, 62);
  to(16, 44, 28, 10, 50, 10);
  return path..close();
}();

Path _cut(Path of, List<Offset> area) =>
    Path.combine(PathOperation.intersect, of, Path()..addPolygon(area, true));

final Path _shellTop = _cut(_eggPath, [..._crack, _egg(100, 0), _egg(0, 0)]);
final Path _shellLow = minus(_eggPath, _shellTop);
final List<Path> _shellHalves = [
  _cut(_shellLow, [..._split, _egg(0, 100), _egg(0, 40), _egg(50, 40)]),
  _cut(_shellLow, [..._split, _egg(100, 100), _egg(100, 40), _egg(50, 40)]),
];

void _drawShell(Canvas canvas, Path part) {
  tone(
    canvas,
    part,
    _shell,
    shade: Path.combine(PathOperation.intersect, part, crescent(_eggPath, 22)),
    shadeColor: _shellShade,
    marks: () {
      for (final (x, y, r) in _specks) {
        canvas.drawCircle(_egg(x, y), r * _eggSize, Paint()..color = _speck);
      }
      final shine = _egg(35, 28);
      canvas
        ..save()
        ..translate(shine.dx, shine.dy)
        ..rotate(0.6)
        ..drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: 7 * _eggSize,
            height: 13 * _eggSize,
          ),
          Paint()..color = _gloss,
        )
        ..restore();
    },
  );
  rim(canvas, part);
}

/// Seconds: the egg is whole, then its shells go away.
const double eggSeconds = 1.4;
const double _shellSeconds = 0.8;
const double _burst = 0.45;
const double _shake = 0.3;
const double _crackFrom = 0.3;
// The first shake in radians, and how much stronger each next one is.
const double _wobble = 0.07;
const double _wobbleUp = 0.04;
// The way of each chip: its point of the crack, then its speed.
const List<(int, Offset)> _chips = [
  (1, Offset(-30, -24)), (3, Offset(-12, -34)), //
  (5, Offset(14, -32)), (7, Offset(30, -22)),
];
final Path _chip = Path()
  ..addPolygon([
    for (final q in const [
      Offset(-4.5, -3),
      Offset(4.5, -4.5),
      Offset(1.5, 4.5),
    ])
      q * _eggSize,
  ], true);

/// Runs [draw] with the shell moved, turned by [turn] radians round [pivot] and
/// faded.
void _loose(
  Canvas canvas,
  Offset pivot,
  Offset by,
  double turn,
  double alpha,
  void Function() draw,
) {
  if (alpha <= 0) return;
  canvas
    ..saveLayer(null, Paint()..color = ink.withValues(alpha: alpha))
    ..translate(pivot.dx + by.dx, pivot.dy + by.dy)
    ..rotate(turn)
    ..translate(-pivot.dx, -pivot.dy);
  draw();
  canvas.restore();
}

/// The egg [t] seconds after the start. Its upper shell is behind the child and
/// the rest is in [front] of it.
void drawEgg(Canvas canvas, double t, {required bool front}) {
  final u = (t - eggSeconds) / _shellSeconds;
  if (t < 0 || u >= 1) return;
  beginBody(canvas, 1, _eggLine, const Pose());
  if (u < 0) {
    if (front) _drawWhole(canvas, t);
  } else if (!front) {
    _loose(
      canvas,
      _egg(50, 40),
      Offset(14, -50) * (u * _eggSize),
      0.9 * u,
      1 - u,
      () => _drawShell(canvas, _shellTop),
    );
  } else {
    final fall = ((u - 0.15) / 0.85).clamp(0.0, 1.0);
    final fade = ((u - 0.5) / 0.4).clamp(0.0, 1.0);
    for (final (i, half) in _shellHalves.indexed) {
      final side = i * 2 - 1.0;
      _loose(
        canvas,
        _egg(50 + side * 17, 80),
        Offset(side * 22 * fall, 20 * fall * fall) * _eggSize,
        side * 0.7 * fall,
        1 - fade,
        () => _drawShell(canvas, half),
      );
    }
    for (final (i, speed) in _chips) {
      final at = _crack[i] + (speed * u + Offset(0, 60 * u * u)) * _eggSize;
      _loose(canvas, Offset.zero, at, speed.dx.sign * 3 * u, 1 - u, () {
        tone(canvas, _chip, _shell);
        rim(canvas, _chip, scale: 0.7);
      });
    }
  }
  canvas.restore();
}

void _drawWhole(Canvas canvas, double t) {
  final burst = (t / _burst).floor();
  final s = t - burst * _burst;
  final amount = s < _shake
      ? (_wobble + _wobbleUp * burst) * math.sin(math.pi * s / _shake)
      : 0.0;
  _loose(
    canvas,
    _egg(50, 94),
    Offset.zero,
    amount * math.sin(4 * math.pi * s / _shake),
    1,
    () {
      _drawShell(canvas, _eggPath);
      final cracks = t < _crackFrom
          ? 0
          : math.min(3, (t - _crackFrom) ~/ _burst + 1);
      final reach = cracks * 4 ~/ 3;
      if (reach == 0) return;
      canvas
        ..save()
        ..clipPath(_eggPath)
        ..drawPath(
          Path()..addPolygon(_crack.sublist(4 - reach, 5 + reach), false),
          _brush(ink, 3),
        )
        ..restore();
    },
  );
}

// The smoke of the app: each puff with its place and size in a box of 100.
const List<(double, double, double)> _puffs = [
  (50, 86, 15), (30, 86, 15), (70, 86, 15), (12, 86, 13), (88, 86, 13), //
  (50, 56, 26), (22, 64, 17), (78, 64, 17), (12, 42, 15), (88, 42, 15),
  (32, 36, 18), (68, 36, 18), (13, 16, 17), (87, 16, 17), (50, 16, 17),
  (32, 10, 13), (68, 10, 13),
];
const Offset _smokeMid = Offset(50, 56);
// A lit middle closes the gaps between the puffs. It grows with this puff.
const int _heartOf = 11;
const double _smokeHeart = 1.75;
const Color _smokeLine = Color(0xFF5E5873);
const Color _smokeShade = Color(0xFFD9D4E8);
const Color _smoke = Color(0xFFF7F5FC);

/// Seconds: the smoke starts, a puff grows, the stage changes behind the smoke,
/// and the smoke clears.
const double _smokeAt = 0.55;
const double _puffLate = 0.02;
const double _puffLong = 0.35;
const double swapSeconds = 1.25;
const double _smokeHold = 0.1;
const double _clearLong = 1;

double easeOutBack(double u) {
  const back = 1.70158;
  return 1 + (back + 1) * math.pow(u - 1, 3) + back * math.pow(u - 1, 2);
}

/// The smoke [t] seconds after the start, on the ground point zero. [unit] is
/// the canvas length of one unit of its box.
void drawSmoke(Canvas canvas, double t, double unit) {
  final clear = ((t - swapSeconds - _smokeHold) / _clearLong).clamp(0.0, 1.0);
  if (t <= _smokeAt || clear >= 1) return;
  final puffs = [
    for (final (i, (x, y, r)) in _puffs.indexed)
      if ((t - _smokeAt - i * _puffLate) / _puffLong case final u when u > 0)
        () {
          final at = Offset(x, y);
          final way = at - _smokeMid;
          final out = way.distance == 0
              ? Offset.zero
              : way / way.distance * 14 * clear;
          final size =
              easeOutBack(math.min(u, 1)) *
              (1 + 0.05 * math.sin(9 * t + i)) *
              (1 + 0.35 * clear);
          return (
            (at + out - Offset(50, 94 + 8 * clear)) * unit,
            r * size * unit,
          );
        }(),
  ];
  void layer(Color c, double shift, double Function(double r) size) {
    for (final (at, r) in puffs) {
      canvas.drawCircle(
        at + toLight * (shift * r),
        size(r),
        Paint()..color = c,
      );
    }
  }

  final alpha = math.pow(1 - clear, 2) * 1.0;
  canvas.saveLayer(null, Paint()..color = _smokeLine.withValues(alpha: alpha));
  layer(_smokeLine, 0, (r) => r + math.min(r, 2.6));
  layer(_smokeShade, 0, (r) => r);
  layer(_smoke, 0.2, (r) => r * 0.8);
  if (puffs.length > _heartOf) {
    final size = puffs[_heartOf].$2 * _smokeHeart;
    canvas.drawCircle(
      (_smokeMid - _eggFoot) * unit,
      size,
      Paint()..color = _smoke,
    );
  }
  canvas.restore();
}
