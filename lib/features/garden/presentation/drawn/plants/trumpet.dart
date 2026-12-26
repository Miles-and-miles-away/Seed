import 'dart:math' as math;
import 'dart:ui';

import 'package:seed_app/features/garden/presentation/drawn/plants/plant_brush.dart';

const Color _blade = Color(0xFF5E9E4E);
const Color _bladeLit = Color(0xFF84BF66);
const Color _petal = Color(0xFFFFF3B8);
const Color _petalTip = Color(0xFFFFCB2E);
const Color _petalBack = Color(0xFFFBDD78);
const Color _horn = Color(0xFFFF9A2E);
const Color _hornLit = Color(0xFFFFC46B);
const Color _throat = Color(0xFFC9601A);
const Color _sheath = Color(0xFFCBB27A);
const Color _note = Color(0xFF7A5BD0);

const Offset _head = Offset(0, -57);
const double _tootPeriod = 3.4;
const double _tootSeconds = 1.6;

/// A daffodil with a megaphone.
class Trumpet extends PlantArt {
  const Trumpet();

  @override
  List<double> get heights => const [18, 36, 58, 77];

  @override
  List<double> get reaches => const [12, 16, 21, 30];

  static final List<Path> _petals = [
    for (var i = 0; i < 6; i++) leafPath(Offset.zero, i * math.pi / 3, 20, 10),
  ];

  @override
  void paint(PlantBrush brush, int stage) {
    if (stage > 2) {
      brush.stem(stage == 3 ? const Offset(0, -42) : _head, 3.4);
    }
    for (final (angle, length) in switch (stage) {
      1 => const [(-0.45, 13.0), (0.5, 14.0), (0.0, 11.0)],
      2 => const [(-0.4, 27.0), (0.42, 29.0), (0.0, 35.0)],
      _ => const [(-0.55, 31.0), (0.55, 31.0), (-0.22, 38.0), (0.26, 36.0)],
    }) {
      brush.leaf(
        Offset(angle * 8, 0),
        angle,
        length,
        stage == 1 ? 3.6 : 4.6,
        angle < 0 ? _blade : _bladeLit,
        angle < 0 ? _bladeLit : _blade,
      );
    }
    if (stage < 3) {
      brush.inked(
        leafPath(Offset(0, stage == 1 ? -8 : -26), 0, 10, 6),
        _petalTip,
      );
    }
    if (stage == 3) {
      const base = Offset(0, -41);
      brush
        ..inked(leafPath(base, 0.55, 19, 9), _petalBack)
        ..inked(leafPath(base, 0.3, 19, 8), _petal)
        ..inked(leafPath(base, 0.1, 10, 7), _sheath);
    }
  }

  @override
  void paintFront(PlantBrush brush, PlantMoment moment) {
    final side = brush.fresh ? moment.mascotSide : 1.0;
    final turn = side.abs();
    final centre = _head - Offset(side * 5, 0);
    final toot = brush.fresh
        ? recurring(moment.time, _tootPeriod, _tootSeconds)
        : null;
    final blow = toot == null
        ? 0.0
        : math.sin(math.pi * math.min(1, toot * 2.5));
    brush.canvas
      ..save()
      ..translate(centre.dx, centre.dy)
      ..scale(1 - 0.3 * turn, 1);
    for (final (index, petal) in _petals.indexed) {
      if (index.isOdd) brush.inked(petal, _petalBack);
    }
    for (final (index, petal) in _petals.indexed) {
      if (index.isEven) brush.inked(petal, _petal);
    }
    brush.canvas.restore();
    final mouth = centre + Offset(side * (20 + 2 * blow), 1);
    final height = 23.0 + 3 * blow;
    final width = height * (1 - 0.5 * turn);
    brush
      ..inked(
        Path()
          ..moveTo(centre.dx, centre.dy - 6)
          ..quadraticBezierTo(
            centre.dx + side * 12,
            centre.dy - 5,
            mouth.dx,
            mouth.dy - height / 2,
          )
          ..lineTo(mouth.dx, mouth.dy + height / 2)
          ..quadraticBezierTo(
            centre.dx + side * 12,
            centre.dy + 6,
            centre.dx,
            centre.dy + 6,
          )
          ..close(),
        _horn,
      )
      ..inkedOval(mouth, width, height, _hornLit)
      ..oval(mouth, width * 0.62, height * 0.66, _throat);
    if (toot != null) {
      final rise = Offset(side * (9 + 12 * toot), -8 - 22 * toot);
      final size = math.min(1, math.min(toot, 1 - toot) * 5).toDouble();
      brush.at(
        mouth + rise,
        scale: size,
        angle: 0.25 * math.sin(toot * 9),
        () => _paintNote(brush),
      );
    }
  }

  static final Path _noteShape = Path()
    ..addOval(
      Rect.fromCenter(center: const Offset(-2, 5), width: 7, height: 5.4),
    )
    ..addRect(const Rect.fromLTRB(0, -7, 1.6, 5))
    ..addPath(leafPath(const Offset(0.6, -7), 2.2, 8, 3), Offset.zero);

  void _paintNote(PlantBrush brush) => brush
    ..stroke(_noteShape, blossomWhite, 3)
    ..fill(_noteShape, _note);
}
