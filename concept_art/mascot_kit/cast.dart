// The cast by stage. In stage 2 each drawing of a film shows for 12 frames.
import 'dart:ui';

import 'coral.dart';
import 'fungi.dart';
import 'harness.dart';
import 'kit.dart';
import 'seed.dart';
import 'xsheet.dart';

// 5 walk drawings inside the cell, then the turn, the wave and the rest.
const List<String> _walk = ['c1', 'p1', 'c2', 'p2', 'c1'];
const List<String> _stand = [
  't1', 't2', 'front', 'waveA', 'waveB', 'waveA', 'front', 'blink', 'rest', //
];
// Film pixels for each cell unit.
const double _film = 1.6;
// The walk ends here, so that the start and the raised arm fit the cell.
const int _stop = 442;

List<X> _rows(Skel k) {
  final step = strideOf(k) * sinD(walkYaw) * k.size * _film;
  return [
    for (final (i, n) in _walk.indexed)
      X(n, 12, (_stop - step * (_walk.length - i)).round()),
    for (final n in _stand) X(n, 12, _stop),
  ];
}

final Sheet<Pose> seedSheet = Sheet(drawSeed, seedPoses, _rows(seedSkel));
final Sheet<Pose> coralSheet = Sheet(drawCoral, coralPoses, _rows(coralSkel));
final Sheet<Pose> fungiSheet = Sheet(drawFungi, fungiPoses, _rows(fungiSkel));

final Map<String, Sheet<Pose>> sheets = {
  'seed': seedSheet,
  'coral': coralSheet,
  'fungi': fungiSheet,
  'seed1': Sheet(drawSeed1, seed1Poses, const []),
  'coral1': Sheet(drawCoral1, coral1Poses, const []),
  'fungi1': Sheet(drawFungi1, fungi1Poses, const []),
  'seed3': Sheet(drawSeed3, seed3Poses, const []),
  'coral3': Sheet(drawCoral3, coral3Poses, const []),
  'fungi3': Sheet(drawFungi3, fungi3Poses, const []),
  'seed4': Sheet(drawSeed4, seed4Poses, const []),
  'coral4': Sheet(drawCoral4, coral4Poses, const []),
  'fungi4': Sheet(drawFungi4, fungi4Poses, const []),
};

/// The crowns that hang over the rim of the hammock. They come after its front.
const Map<String, void Function(Canvas, Pose)> crowns = {
  'fungi': drawFungiCrown,
  'fungi3': drawFungi3Crown,
  'seed4': drawSeed4Crown,
  'fungi4': drawFungi4Crown,
};

// The walk comes nearer to the viewer, so its ground place goes down.
void _paint(Sheet<Pose> sheet, Canvas canvas, double seconds) {
  final away = _stop - sheet.rowAt(seconds).x;
  final up = away * pitch * cosD(walkYaw) / sinD(walkYaw);
  canvas
    ..save()
    ..translate(0, -up.roundToDouble() / _film);
  sheet.paint(canvas, seconds);
  canvas.restore();
}

void paintSeed(Canvas canvas, double seconds) =>
    _paint(seedSheet, canvas, seconds);
void paintCoral(Canvas canvas, double seconds) =>
    _paint(coralSheet, canvas, seconds);
void paintFungi(Canvas canvas, double seconds) =>
    _paint(fungiSheet, canvas, seconds);

// The stills: seed and fungi in the front drawing, coral in the rest drawing.
const List<Panel> cast = [
  Panel('seed', paintSeed, still: 3.75),
  Panel('coral', paintCoral, still: 7.8),
  Panel('fungi', paintFungi, still: 3.75),
];

// The turn test: one slow turn, then one walk cycle.
const double _turnSeconds = 10;
const double turnFilm = _turnSeconds + 2.5;

Draw _turn(Sheet<Pose> sheet) => (canvas, seconds) {
  if (seconds >= _turnSeconds) {
    return _paint(sheet, canvas, seconds - _turnSeconds);
  }
  final yaw = Form.wrap(360 * seconds / _turnSeconds);
  sheet.draw(canvas, sheet.drawings['rest']!.at(yaw));
};

final List<Panel> turn = [
  Panel('seed', _turn(seedSheet), still: 1),
  Panel('coral', _turn(coralSheet), still: 1),
  Panel('fungi', _turn(fungiSheet), still: 1),
];
