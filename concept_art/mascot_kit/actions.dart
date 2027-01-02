// The actions of the cast: each gives one pose for each film frame.
import 'dart:math' as math;

import 'cast.dart';
import 'harness.dart';
import 'kit.dart';

/// One film frame: the name of the drawing and its pose.
typedef Frame = (String, Pose);

/// Makes the frames of an action from the named drawings of a character.
typedef Action = List<Frame> Function(Map<String, Pose> drawings);

/// The actions in film order: for a body that hops, and for one with limbs.
const Map<String, (Action, Action)> actions = {
  'walk 360': (_hopRound, _walkRound),
  'wave': (_greet, _wave),
  'jump': (_spring, _jump),
  'dance': (_dance, _dance),
};

const List<String> species = ['seed', 'coral', 'fungi'];
const int stages = 4;

/// The key of a character in [sheets]. The keys of stage 2 carry no number.
String keyOf(String who, int stage) => stage == 2 ? who : '$who$stage';

List<Frame> framesOf(String key, String action) {
  final (hop, walk) = actions[action]!;
  final drawings = sheets[key]!.drawings;
  return (drawings.containsKey('waveA') ? walk : hop)(drawings);
}

/// All the actions of a character, one after the other.
List<(String, Frame)> reelOf(String key) => [
  for (final action in actions.keys)
    for (final frame in framesOf(key, action)) (action, frame),
];

// The bird needs more room above the cell box.
const double _down = 12;

List<Panel> stagePanels(int stage) => [
  for (final who in species) _panel(who, keyOf(who, stage)),
];

double stageSeconds(int stage) =>
    reelOf(keyOf(species.first, stage)).length / fps;

Panel _panel(String who, String key) {
  final reel = reelOf(key);
  final sheet = sheets[key]!;
  return Panel(who, (canvas, seconds) {
    final at = (seconds * fps).round().clamp(0, reel.length - 1);
    final (action, (_, pose)) = reel[at];
    if (who == species.first) canvas.drawParagraph(label(action), labelAt);
    canvas.translate(0, _down);
    sheet.draw(canvas, pose);
  });
}

List<Frame> _hold(String name, Pose pose, int frames) =>
    List.filled(frames, (name, pose));

const int _pause = 12;
const List<String> _steps = ['c1', 'p1', 'c2', 'p2'];
const int _stepFrames = 6;
const int _cycles = 7;

/// The frames of the full circle of a walk.
final int roundFrames = _stepFrames * _steps.length * _cycles;

// The yaw and the wing change on twos.
const int _twos = 2;
const int _flyFrames = 8;
const List<double> _wingBeat = [70, 25, -30];

Pose _bird(Pose p, int frame, double fly, [double to = 1]) => p.copy(
  fly: to * smoothstep(0, 1, fly),
  wing: fly > 0 ? _wingBeat[frame ~/ _twos % _wingBeat.length] : 0,
);

/// The bird rises before the turn and sits down after it, while the body rests.
List<Frame> _walkRound(Map<String, Pose> d) {
  final rest = d['rest']!;
  Frame bird(int f, int step) =>
      ('rest', _bird(rest, f, step * _twos / _flyFrames));
  return [
    ..._hold('rest', rest, _pause - _flyFrames),
    for (var f = 0; f < _flyFrames; f++) bird(f, f ~/ _twos + 1),
    for (var f = 0; f < roundFrames; f++)
      if (_steps[f ~/ _stepFrames % _steps.length] case final name)
        (
          name,
          _bird(
            d[name]!.at(
              Form.wrap(rest.yaw + 360 * (f - f % _twos) / roundFrames),
            ),
            f,
            1,
          ),
        ),
    for (var f = 0; f < _flyFrames; f++) bird(f, (_flyFrames - f - 1) ~/ _twos),
    ..._hold('rest', rest, _pause),
  ];
}

const int _hops = 8;

/// The body turns only in the air, so it does not twist on the ground.
List<Frame> _hopRound(Map<String, Pose> d) {
  final rest = d['rest']!;
  final rise = d['rise']!;
  final air = d['air']!;
  final land = d['land']!;
  final flight = <Frame>[
    ('rise', rise),
    ('up', rise.blend(air, 0.7)),
    ('air', air),
    ('down', air.blend(land, 0.3)),
    ('fall', air.blend(land, 0.65)),
  ];
  Pose turn(Pose p, double hops) =>
      p.at(Form.wrap(rest.yaw + 360 * hops / _hops));
  return [
    ..._hold('rest', rest, _pause),
    for (var h = 0; h < _hops; h++) ...[
      ..._hold('crouch', turn(d['crouch']!, h * 1.0), 4),
      for (final (i, (name, p)) in flight.indexed)
        ..._hold(name, turn(p, h + (i + 1) / (flight.length + 1)), _twos),
      ..._hold('land', turn(land, h + 1.0), 4),
      ..._hold('rest', turn(rest, h + 1.0), _twos),
    ],
    ..._hold('rest', rest, _pause),
  ];
}

/// [play] at the rest yaw, a turn to the front, and [play] again.
List<Frame> _twice(Map<String, Pose> d, List<Frame> Function(double) play) {
  final rest = d['rest']!;
  final front = d['front']!;
  return [
    ...play(rest.yaw),
    for (final t in const [0.25, 0.5, 0.75])
      ..._hold('turn', rest.blend(front, t), _twos),
    ...play(front.yaw),
  ];
}

const int _swings = 3;
const int _swingFrames = 4;

List<Frame> _wave(Map<String, Pose> d) => _twice(d, (yaw) {
  final [rest, a, b] = [
    for (final name in const ['rest', 'waveA', 'waveB']) d[name]!.at(yaw),
  ];
  final mid = _hold('mid', a.blend(b, 0.5), _twos);
  final low = _hold('lift1', rest.blend(a, 0.35), _twos);
  final high = _hold('lift2', rest.blend(a, 0.75), _twos);
  return [
    ..._hold('rest', rest, _pause),
    ...low,
    ...high,
    ..._hold('waveA', a, _swingFrames),
    for (var i = 0; i < _swings; i++) ...[
      ...mid,
      ..._hold('waveB', b, _swingFrames),
      ...mid,
      ..._hold('waveA', a, _swingFrames),
    ],
    ...high,
    ...low,
    ..._hold('rest', rest, _pause),
  ];
});

// The top part is still on its way when the body is in the middle.
const double _late = 7;

/// The greeting of a body with no arm: it bounces from side to side.
List<Frame> _greet(Map<String, Pose> d) => _twice(d, (yaw) {
  final [rest, dip, a, b] = [
    for (final name in const ['rest', 'dip', 'hiA', 'hiB']) d[name]!.at(yaw),
  ];
  List<Frame> side(String name, Pose to, double late) => [
    ..._hold('dip', dip.copy(flop: late), 4),
    ..._hold('lift', dip.blend(to, 0.6), _twos),
    ..._hold(name, to, 6),
  ];
  return [
    ..._hold('rest', rest, _pause),
    ...side('hiA', a, 0),
    ...side('hiB', b, -_late),
    ...side('hiA', a, _late),
    ...side('hiB', b, -_late),
    ..._hold('dip', dip.copy(flop: _late), 4),
    ..._hold('rest', rest, _pause),
  ];
});

/// The companions leave the body in the first rest and come back in the last.
List<Frame> _apart(List<Frame> frames) => [
  for (final (f, (name, p)) in frames.indexed)
    if (math.min(f, frames.length - 1 - f) case final edge)
      (name, _bird(p, f, (edge - edge % _twos) / (_pause - _twos), 2)),
];

/// One jump of the height [high] with [flight] drawings in the air. It starts
/// from the pose [start]. The yaw goes to [to] in the air only.
List<Frame> _leap(
  Map<String, Pose> d,
  double high,
  int flight,
  Pose start,
  double to,
) {
  final from = start.yaw;
  final [crouch, rise, air, land] = [
    for (final name in const ['crouch', 'rise', 'air', 'land'])
      d[name]!.copy(yaw: from, open: true),
  ];
  Pose fly(double t) =>
      (t < 0.5 ? rise.blend(air, t * 2) : air.blend(land, t * 2 - 1)).copy(
        yaw: mix(from, to, t),
        up: high * 4 * t * (1 - t),
        shut: true,
      );
  return [
    ..._hold('sink', start.blend(crouch, 0.5), _twos),
    ..._hold('crouch', crouch, 6),
    ..._hold('rise', rise.copy(up: 0), _twos),
    for (var i = 1; i <= flight; i++)
      ..._hold('air $i', fly(i / (flight + 1)), _twos),
    ..._hold('land', land.at(to), 4),
  ];
}

const int _flight = 7;
const int _shortFlight = 5;

List<Frame> _jump(Map<String, Pose> d) => _jumps(d, d['air']!.up);

// A body with no legs jumps higher than its hop.
const double _spring1 = 1.5;
List<Frame> _spring(Map<String, Pose> d) => _jumps(d, d['air']!.up * _spring1);

List<Frame> _jumps(Map<String, Pose> d, double high) {
  final rest = d['rest']!;
  final first = _leap(d, high, _flight, rest, rest.yaw);
  final land = first.last.$2;
  return _apart([
    ..._hold('rest', rest, _pause),
    ...first,
    ..._leap(d, high, _flight, land, rest.yaw),
    ..._hold('settle', rest.blend(land, 0.5), _twos),
    ..._hold('rest', rest, _pause),
  ]);
}

// The yaw of each pair of beats. A beat has 12 frames.
const List<double> _views = [walkYaw, 0, -walkYaw];
const double _hopShare = 0.5;

/// Two beats in each view, then a small hop that turns back to the rest view.
List<Frame> _dance(Map<String, Pose> d) {
  final rest = d['rest']!;
  final dip = d['dip']!;
  List<Frame> beat(String name, double from, double to, double late) => [
    for (final t in const [1 / 3, 2 / 3])
      ..._hold('dip', dip.copy(yaw: mix(from, to, t), flop: late), _twos),
    ..._hold('lift', dip.blend(d[name]!, 0.6).at(to), _twos),
    ..._hold(name, d[name]!.at(to), 6),
  ];
  final hop = _leap(
    d,
    d['air']!.up * _hopShare,
    _shortFlight,
    d['grooveB']!.at(_views.last),
    rest.yaw,
  );
  return _apart([
    ..._hold('rest', rest, _pause),
    for (final (i, yaw) in _views.indexed) ...[
      ...beat('grooveA', i == 0 ? rest.yaw : _views[i - 1], yaw, _late),
      ...beat('grooveB', yaw, yaw, -_late),
    ],
    ...hop,
    ..._hold('settle', rest.blend(hop.last.$2, 0.5), _twos),
    ..._hold('rest', rest, _pause),
  ]);
}
