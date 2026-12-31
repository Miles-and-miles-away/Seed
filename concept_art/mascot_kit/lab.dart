// A lab for the kit characters: pick one and a gesture, or play them all.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'actions.dart' show keyOf, species;
import 'cast.dart' show sheets;
import 'garden.dart';
import 'gestures.dart';
import 'kit.dart';
import 'smooth.dart';

/// The seconds of a clip, and its drawing at a clip time, a lab time and a look.
typedef Clip = ({
  double seconds,
  void Function(Canvas canvas, double t, double now, Look look) paint,
});

const double _gap = 1.2;
const double _asleep = 12;
const double _idleSeconds = 6;
const double _followSeconds = 8;
const double _inBed = 1.5;
const double _thumb = 72;
const int _cell = 400;
const int _stages = 4;
const _still = (x: 0.0, z: 0.0);

late final Map<String, double> _heights;

Future<double> _heightOf(String who) async {
  final recorder = ui.PictureRecorder();
  sheets[who]!.draw(Canvas(recorder), sheets[who]!.drawings['rest']!);
  final image = await recorder.endRecording().toImage(_cell, _cell);
  final data = (await image.toByteData())!;
  for (var i = 3; i < data.lengthInBytes; i += 4) {
    if (data.getUint8(i) > 128) return stand.dy - i ~/ (4 * _cell);
  }
  throw StateError(who);
}

Future<void> loadHeights() async {
  _heights = {
    for (final kind in species)
      for (var n = 1; n <= _stages; n++)
        keyOf(kind, n): await _heightOf(keyOf(kind, n)),
  };
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadHeights();
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF4CAF50),
        scaffoldBackgroundColor: const Color(0xFFFFFFFF),
      ),
      home: const KitLab(),
    ),
  );
}

Map<String, Clip> clipsOf(String kind, int stage) {
  final who = keyOf(kind, stage);
  final high = _heights[who]!;
  final w = Walker.still(who, high);
  final all = Walker(who, high, acts: true);
  final skip = Walker(who, high, trip: true, skips: true);
  final egg = stage == 1 ? hatching(who, high) : null;
  final oldWho = keyOf(kind, stage == 1 ? 1 : stage - 1);
  final old = Walker.still(oldWho, _heights[oldWho]!);
  final now = evolving(who, high, 1);
  final comes = const {'seed4', 'coral3', 'coral4'}.contains(who);
  // A clip over the pose that shows now, moved with the body of the look.
  void over(
    Canvas c,
    double now,
    Look look,
    (Pose, ({double x, double z})) Function(Pose rest) play,
  ) {
    final (rest, by) = follow(w, now, look, over: idle(w, now));
    final (p, body) = play(rest);
    w.paintPose(c, p, (x: body.x + by.x, z: body.z + by.z));
  }

  Clip part(Walker walk, double from, double to) {
    final at = walk.at(from).$2;
    return (
      seconds: to - from,
      paint: (c, t, now, _) {
        final (pose, body) = walk.at(from + t, clock: now);
        final p = makeWay(w, idle(w, now), pose, t, to - from);
        walk.paintPose(c, p, (x: body.x - at.x, z: body.z - at.z));
      },
    );
  }

  return {
    'idle': (
      seconds: comes ? idleLoop : _idleSeconds,
      paint: (c, t, now, look) => over(c, now, look, (rest) => (rest, _still)),
    ),
    for (final g in Gesture.values)
      if (g.fits(kind, stage))
        g.name: (
          seconds: g.seconds,
          paint: (c, t, now, look) => over(
            c,
            now,
            look,
            (rest) => playGesture(w, g, now, t / g.seconds, over: rest),
          ),
        ),
    'sleep': (
      seconds: sleepSeconds(_asleep),
      paint: (c, t, now, look) => over(
        c,
        now,
        look,
        (rest) => playSleep(w, now, t, _asleep, over: rest),
      ),
    ),
    // With no cloth. The way out is the way in, played back.
    'bed': (
      seconds: bedSeconds * 2 + _inBed,
      paint: (c, t, now, look) => over(c, now, look, (rest) {
        final at = math.min(
          math.min(t, bedSeconds),
          bedSeconds * 2 + _inBed - t,
        );
        final since = at - bedSleepAt;
        final (p, body) = playSleep(w, now, since, double.infinity, over: rest);
        return (toBed(w, p, at).$1, body);
      }),
    ),
    'walk': part(all, 0, all.waveAt),
    'wave': part(all, all.waveAt, all.waveEnd),
    'jump': part(all, all.jumpAt, all.landing + all.gait.settle),
    'dance': part(all, all.danceAt, all.danceEnd),
    if (stage > 1) 'skip': part(skip, 0, skip.tripEnd),
    for (final act in GardenAct.values)
      act.name: (
        seconds: act.seconds,
        paint: (c, t, now, _) {
          final tool = act.tool ?? Tool.can;
          final (p, body) = work(
            w,
            act,
            tool,
            now,
            t / act.seconds,
            over: idle(w, now),
          );
          final from = w.at(now).$2;
          w.paintPose(c, p, (x: body.x - from.x, z: body.z - from.z));
        },
      ),
    if (egg != null)
      'hatch': (
        seconds: egg.danceEnd,
        paint: (c, t, _, _) => paintHatch(c, egg, t),
      ),
    if (stage > 1)
      'evolve': (
        seconds: evolvedAt(now),
        paint: (c, t, _, _) => paintEvolve(c, old, now, t),
      ),
  };
}

class KitLab extends StatefulWidget {
  const KitLab({super.key});

  @override
  State<KitLab> createState() => _KitLabState();
}

class _KitLabState extends State<KitLab> with SingleTickerProviderStateMixin {
  static const String _follow = 'follow finger';

  late final Ticker _ticker;
  final _frame = ValueNotifier<double>(0);
  String _kind = species.first;
  int _stage = _stages;
  late Map<String, Clip> _clips = clipsOf(_kind, _stage);
  late Walker _rest = _walker();
  String _name = 'idle';
  bool _all = false;
  double _from = 0;
  Offset? _finger;
  Look _look = noLook;

  Walker _walker() {
    final who = keyOf(_kind, _stage);
    return Walker.still(who, _heights[who]!);
  }

  List<String> get _names => [..._clips.keys, _follow];
  double get _long => _clips[_name]?.seconds ?? _followSeconds;

  void _tick(Duration elapsed) {
    final now = elapsed.inMicroseconds / 1e6;
    final to = _finger == null ? Offset.zero : lookTo(_rest, _finger!);
    _look = chase(_look, to, now - _frame.value);
    _frame.value = now;
    if (now - _from < _long + (_name == 'idle' ? 0 : _gap)) return;
    if (!_all) {
      _from = now;
      return;
    }
    final next = _names.indexOf(_name) + 1;
    setState(() => _all = next < _names.length);
    _play(_all ? _names[next] : 'idle');
  }

  void _play(String name) => setState(() {
    _name = name;
    _from = _frame.value;
  });

  void _select(String kind, int stage) => setState(() {
    _kind = kind;
    _stage = stage;
    _clips = clipsOf(kind, stage);
    _rest = _walker();
    if (_all || !_names.contains(_name)) _name = 'idle';
    _from = _frame.value;
  });

  void _paint(Canvas canvas) {
    final now = _frame.value;
    final t = now - _from;
    final clip = _clips[_name];
    if (clip != null && t < clip.seconds) {
      clip.paint(canvas, t, now, _look);
    } else {
      final (p, body) = follow(_rest, now, _look, over: idle(_rest, now));
      _rest.paintPose(canvas, p, body);
    }
  }

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width;
    void point(Offset at) => _finger = at * (cellWide / wide);
    return Scaffold(
      appBar: AppBar(
        title: Text('$_kind $_stage: $_name'),
        actions: [
          TextButton(
            onPressed: () {
              _all = !_all;
              _play(_names.first);
            },
            child: Text(_all ? 'Stop' : 'Play all'),
          ),
        ],
      ),
      body: Column(
        children: [
          GestureDetector(
            onPanDown: (d) => point(d.localPosition),
            onPanUpdate: (d) => point(d.localPosition),
            onPanEnd: (_) => _finger = null,
            onPanCancel: () => _finger = null,
            child: ClipRect(
              child: CustomPaint(
                size: Size(wide, wide * cellHigh / cellWide),
                painter: _Cell(_paint, _frame),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    children: [
                      for (final name in _names)
                        ChoiceChip(
                          label: Text(name),
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          selected: name == _name,
                          onSelected: (_) {
                            _all = false;
                            _play(name);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  for (final kind in species)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var n = 1; n <= _stages; n++)
                          Semantics(
                            label: '$kind $n',
                            button: true,
                            child: InkWell(
                              onTap: () => _select(kind, n),
                              child: CustomPaint(
                                size: const Size.square(_thumb),
                                painter: _Thumb(keyOf(kind, n)),
                              ),
                            ),
                          ),
                      ],
                    ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Cell extends CustomPainter {
  _Cell(this.draw, Listenable frame) : super(repaint: frame);
  final void Function(Canvas) draw;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / cellWide);
    draw(canvas);
  }

  @override
  bool shouldRepaint(_Cell old) => true;
}

class _Thumb extends CustomPainter {
  const _Thumb(this.who);
  final String who;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / _cell);
    sheets[who]!.draw(canvas, sheets[who]!.drawings['rest']!);
  }

  @override
  bool shouldRepaint(_Thumb old) => old.who != who;
}
