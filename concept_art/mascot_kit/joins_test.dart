// Checks the changes from one behaviour to the next: a tap while the mascot
// looks at a finger, a tap while the fish swim, and gestures from any turn.
//
// Run: flutter test --no-pub concept_art/mascot_kit/joins_test.dart
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'cast.dart';
import 'coral.dart';
import 'effects.dart';
import 'garden.dart';
import 'gestures.dart';
import 'kit.dart';
import 'lab.dart';
import 'seed.dart';
import 'smooth.dart';

const int _wide = cellWide ~/ 2;
const int _high = cellHigh ~/ 2;
const double _frame = 1 / 60;

// Moments of the idle loop: at home, on the way, on the other side.
const _moments = [1.0, 2.0, 3.5, 4.5, 5.5, 6.5, 9.0, 11.0];

Future<Walker> _still(String who) async =>
    Walker.still(who, await heightOf(who));

String _kindOf(String who) => who.replaceAll(RegExp(r'\d'), '');

Iterable<Gesture> _gesturesOf(Walker w) =>
    Gesture.values.where((g) => g.fits(_kindOf(w.who), w.stage));

Future<Uint8List> _film(void Function(Canvas) paint) async {
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawColor(const Color(0xFFFFFFFF), BlendMode.src)
    ..scale(0.5);
  paint(canvas);
  final image = await recorder.endRecording().toImage(_wide, _high);
  return (await image.toByteData())!.buffer.asUint8List();
}

Future<Uint8List> _shot(Walker w, Placed at) =>
    _film((c) => w.paintPose(c, at.$1, at.$2));

/// The pixels that differ clearly between [a] and [b].
Set<int> _changedAt(Uint8List a, Uint8List b) => {
  for (var i = 0; i < a.length; i += 4)
    if ([0, 1, 2].any((c) => (a[i + c] - b[i + c]).abs() > 48)) i,
};

int _changed(Uint8List a, Uint8List b) => _changedAt(a, b).length;

Look _lookAt(Offset to) => (eyes: to, body: to);

const _pointers = {
  'left': Offset(-1, 0),
  'right': Offset(1, 0),
  'up': Offset(0, -1),
  'down': Offset(0, 1),
};

/// The places of the companions of [w] in [p].
List<Offset> _companions(Walker w, Pose p) {
  if (p.free case final ways?) return [for (final f in ways) f.on(p.yaw)];
  if (w.who == 'seed4') {
    final s = seed4Form(p);
    return [bird4(s, p, canopy4Path(s, p))];
  }
  return [
    for (final (i, at) in shoals[w.who]!.indexed)
      stand + at + (p.drift?[i].by ?? Offset.zero),
  ];
}

void main() {
  test('a tap while the mascot looks at a finger has no jump', () async {
    for (final who in sheets.keys) {
      final w = await _still(who);
      for (final MapEntry(key: side, value: to) in _pointers.entries) {
        final before = await _shot(w, follow(w, 2, _lookAt(to)));
        final (over, by) = follow(w, 2 + _frame, _lookAt(to));
        for (final g in _gesturesOf(w)) {
          final (p, body) = playGesture(
            w,
            g,
            2 + _frame,
            _frame / g.seconds,
            over: over,
          );
          final after = await _shot(w, (p, (x: body.x + by.x, z: 0)));
          expect(
            _changed(before, after),
            lessThan(150),
            reason: '$who $side ${g.name}',
          );
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('nothing jumps when the companions are away', () async {
    for (final who in const ['seed4', 'coral3', 'coral4']) {
      final w = await _still(who);
      for (final t in _moments) {
        final next = t + _frame;
        final over = idle(w, next);
        final before = await _shot(w, (idle(w, t), (x: 0, z: 0)));
        final starts = {
          for (final g in _gesturesOf(w))
            g.name: playGesture(w, g, next, _frame / g.seconds, over: over),
          'follow': follow(w, next, _lookAt(const Offset(0.01, 0)), over: over),
          'sleep': playSleep(w, next, _frame, double.infinity, over: over),
        };
        for (final MapEntry(key: name, value: start) in starts.entries) {
          expect(
            _changed(before, await _shot(w, start)),
            lessThan(150),
            reason: '$who $t $name',
          );
        }
      }
    }
  });

  test('the companions go to each gesture and back with no jump', () async {
    for (final who in const ['seed4', 'coral3', 'coral4']) {
      final w = await _still(who);
      for (final g in _gesturesOf(w).where((g) => g.finish != null)) {
        for (final from in _moments) {
          List<Free>? last;
          double? yaw;
          for (var f = 1; f < g.seconds / _frame; f++) {
            final t = from + f * _frame;
            final p = playGesture(
              w,
              g,
              t,
              f * _frame / g.seconds,
              over: idle(w, t),
            ).$1;
            for (final (i, now) in (p.free ?? const <Free>[]).indexed) {
              final was = last?[i] ?? now;
              expect(
                (now.on(p.yaw) - was.on(p.yaw)).distance,
                lessThan(26),
                reason: '$who $from ${g.name} frame $f',
              );
              if (who == 'seed4') {
                // The bird has no front view.
                expect(cosD(now.turn).abs(), greaterThan(0.76));
                continue;
              }
              final spin = (now.turn - was.turn) % 360;
              expect(
                math.min(spin, 360 - spin),
                lessThan(15),
                reason: '$who $from ${g.name} turn at frame $f',
              );
              // A fish goes to the front or the back beside the crown.
              if (now.before(p.yaw) == was.before(yaw ?? p.yaw)) continue;
              expect(
                (now.on(p.yaw).dx - stand.dx).abs(),
                greaterThan(60),
                reason: '$who $from ${g.name} order at frame $f',
              );
            }
            last = p.free;
            yaw = p.yaw;
          }
        }
      }
    }
  });

  test('no arm changes its order in one frame, from any turn', () async {
    for (final who in sheets.keys) {
      final w = await _still(who);
      if (w.ball) continue;
      final starts = <String, Pose Function(double)>{
        for (var yaw = -60.0; yaw <= 60; yaw += 4)
          'yaw $yaw': (t) => w.at(t).$1.copy(yaw: yaw, groundYaw: yaw),
        for (final MapEntry(key: side, value: to) in _pointers.entries)
          side: (t) => follow(w, t, _lookAt(to)).$1,
      };
      for (final MapEntry(key: name, value: start) in starts.entries) {
        for (final g in _gesturesOf(w)) {
          List<double>? last;
          for (var f = 0; f <= g.seconds / _frame; f++) {
            final t = 2 + f * _frame;
            final p = playGesture(
              w,
              g,
              t,
              f * _frame / g.seconds,
              over: start(t),
            ).$1;
            final now = [armOut(p, 0), armOut(p, 1)];
            for (final (i, out) in now.indexed) {
              expect(
                out,
                closeTo(last?[i] ?? out, 0.2),
                reason: '$who $name ${g.name} frame $f',
              );
            }
            last = now;
          }
        }
      }
    }
  });

  test('the companions make way for a walk and for garden work', () async {
    for (final who in const ['seed4', 'coral3', 'coral4']) {
      final w = await _still(who);
      final walk = Walker(who, await heightOf(who), trip: true);
      final moves = <String, (double, Pose Function(double, double))>{
        'walk': (
          walk.tripEnd,
          (t, s) => makeWay(w, idle(w, t), walk.at(s).$1, s, walk.tripEnd),
        ),
        for (final act in GardenAct.values)
          act.name: (
            act.seconds,
            (t, s) => work(
              w,
              act,
              act.tool ?? Tool.can,
              t,
              s / act.seconds,
              over: idle(w, t),
            ).$1,
          ),
      };
      for (final MapEntry(key: name, value: (long, at)) in moves.entries) {
        for (var from = 0.25; from < idleLoop; from += 0.25) {
          Pose? last;
          for (var f = 0; f * _frame <= long; f++) {
            final s = f * _frame;
            final p = at(from + s, s);
            final why = '$who $from $name at $s';
            final now = _companions(w, p);
            final was = _companions(w, last ?? idle(w, from - _frame));
            for (var i = 0; i < now.length; i++) {
              expect((now[i] - was[i]).distance, lessThan(12), reason: why);
            }
            for (final free in p.free ?? const <Free>[]) {
              expect(free.before(p.yaw), isFalse, reason: why);
            }
            if (s > 0.5 && s < long - 0.5) expect(p.free, isNull, reason: why);
            last = p;
          }
          final rest = idle(w, from + long);
          if (rest.free == null) continue;
          final end = _companions(w, rest);
          for (final (i, now) in _companions(
            w,
            at(from + long, long),
          ).indexed) {
            expect((now - end[i]).distance, lessThan(1), reason: '$who $name');
          }
        }
      }
    }
  });

  test('the bird beats its wings on its way home', () async {
    final w = await _still('seed4');
    final rest = w.at(2).$1;
    for (final from in _moments) {
      final over = idle(w, from);
      if (over.free == null) continue;
      final wings = [
        for (var since = 0.0; since < 0.49; since += _frame)
          makeWay(w, over, rest, since, 10).free!.single.wing,
      ];
      final beat = wings.reduce(math.max) - wings.reduce(math.min);
      // With no beat it only opens, by 70 degrees at most.
      expect(beat, greaterThan(75), reason: '$from');
    }
  });

  test('the biggest coral is no wider in the hammock than stage 3', () async {
    Future<int> wide(String who) async {
      final w = await _still(who);
      final sleeper = playSleep(w, 3, 3, double.infinity).$1;
      final bed = inHammock(sleeper, 1);
      final shot = await _film((c) => sheets[who]!.draw(c, bed));
      final white = Uint8List(shot.length)..fillRange(0, shot.length, 255);
      final xs = [for (final i in _changedAt(shot, white)) i ~/ 4 % _wide];
      return xs.reduce(math.max) - xs.reduce(math.min);
    }

    expect(await wide('coral4'), lessThanOrEqualTo(await wide('coral3')));
  });

  test('the lab plays the moves on the spot with no jump', () async {
    await loadHeights();
    for (final who in sheets.keys) {
      final w = await _still(who);
      final clips = clipsOf(_kindOf(who), w.stage);
      void Function(Canvas) at(String name, double t, double now) =>
          (c) => clips[name]!.paint(c, t, now, noLook);
      for (final name in const ['wave', 'jump', 'dance']) {
        final long = clips[name]!.seconds;
        // The companions are at home at both ends.
        final now = idleLoop - long + 1;
        final start = _changed(
          await _film(at('idle', 0, now)),
          await _film(at(name, _frame, now + _frame)),
        );
        final end = _changed(
          await _film(at(name, long - _frame, now + long - _frame)),
          await _film(at('idle', 0, now + long)),
        );
        expect(start, lessThan(450), reason: '$who $name');
        expect(end, lessThan(450), reason: '$who $name');
      }
    }
  });

  test('the parts on the ground stay up for garden work', () async {
    for (final who in const ['coral4', 'fungi4']) {
      final w = await _still(who);
      for (final act in GardenAct.values) {
        for (var s = 0.0; s <= act.seconds; s += _frame) {
          final tool = act.tool ?? Tool.can;
          final p = work(w, act, tool, s, s / act.seconds, over: idle(w, s)).$1;
          expect(p.ground, everyElement(1), reason: '$who ${act.name} $s');
        }
      }
    }
  });

  test('a tool covers the parts on the ground', () async {
    const home = (x: 0.0, z: 0.0);
    for (final who in const ['coral4', 'fungi4']) {
      final w = Walker(who, await heightOf(who), trip: true);
      final none = List<double>.filled(w.parts, 0);
      final t = w.growAt + 1;
      for (final yaw in const <double>[-120, -30, 0, 10]) {
        final p = carry(w, t, Tool.can).$1.at(yaw);
        final free = w.at(t).$1.at(yaw).copy(armL: p.armL, armR: p.armR);
        final up = await _shot(w, (p, home));
        final down = await _shot(w, (p.copy(ground: none), home));
        final bare = await _shot(w, (free.copy(ground: none), home));
        final can = _changedAt(down, bare);
        expect(can.length, greaterThan(100), reason: '$who $yaw');
        // The soft edge of the can mixes with what is behind it.
        final hidden = can.intersection(_changedAt(up, down));
        expect(hidden.length, lessThan(20), reason: '$who $yaw');
      }
    }
  });

  test('in a large turn the parts on the ground cover the body', () async {
    const home = (x: 0.0, z: 0.0);
    final blank = await _film((_) {});
    for (final who in const ['coral4', 'fungi4']) {
      final w = await _still(who);
      final none = List<double>.filled(w.parts, 0);
      for (final yaw in const <double>[-90, -50, 90]) {
        final p = w.at(2).$1.at(yaw);
        final up = await _shot(w, (p, home));
        final bare = await _shot(w, (p.copy(ground: none), home));
        final body = _changedAt(blank, bare);
        final covered = body.intersection(_changedAt(up, bare));
        expect(covered.length, greaterThan(40), reason: '$who $yaw');
      }
    }
  });

  test('a walk goes on with the breath and the blinks of the rest', () async {
    const clocks = [0.6, 1.3, 2.7, 3.5, 14.5, 20.2];
    for (final who in sheets.keys) {
      final w = await _still(who);
      final high = await heightOf(who);
      final trip = Walker(who, high, trip: true);
      final all = Walker(who, high, acts: true);
      const home = (x: 0.0, z: 0.0);
      for (final clock in clocks) {
        final rest = w.at(clock).$1;
        final still = await _shot(w, (rest, home));
        for (final walk in [trip, all]) {
          final start = walk.at(0, clock: clock).$1;
          expect(
            _changed(still, await _shot(w, (start, home))),
            0,
            reason: '$who $clock',
          );
        }
        final end = trip.at(trip.tripEnd, clock: clock).$1;
        expect(end.stretch, closeTo(rest.stretch, 0.001), reason: who);
        expect(end.blink, rest.blink, reason: who);
      }
    }
  });

  test('it yawns its way into the hammock and out with no jump', () async {
    const home = (x: 0.0, z: 0.0);
    for (final who in sheets.keys) {
      final w = await _still(who);
      Placed way(double at) {
        final asleep = playSleep(w, 2 + at, at - bedSleepAt, double.infinity);
        final (p, share) = toBed(w, asleep.$1, at);
        expect(share, inInclusiveRange(0, 1));
        return (p, asleep.$2);
      }

      // On the grass it is at rest, and in the cloth it is the sleeper.
      expect(
        _changed(await _shot(w, way(0)), await _shot(w, (w.at(2).$1, home))),
        0,
        reason: who,
      );
      final end = playSleep(
        w,
        2 + bedSeconds,
        bedSeconds - bedSleepAt,
        double.infinity,
      );
      expect(
        _changed(
          await _shot(w, way(bedSeconds)),
          await _shot(w, (inHammock(end.$1, 1), end.$2)),
        ),
        0,
        reason: who,
      );
      if (w.ball) continue;
      List<Offset> hands(double at) {
        final p = way(at).$1;
        final b = solve(w.k, p);
        return [for (final v in b.wrist) project(v, p.yaw, Offset.zero).$1];
      }

      for (var at = 0.0; at < bedSeconds; at += _frame) {
        final now = hands(at);
        final next = hands(at + _frame);
        for (final i in const [0, 1]) {
          expect(
            (next[i] - now[i]).distance,
            lessThan(8),
            reason: '$who hand $i at $at',
          );
        }
      }
      // The hands fold in before they go down, clear of the posts.
      double reach(double at) =>
          hands(at).map((h) => h.dx.abs()).reduce(math.max);
      for (var at = 1.4; at < bedSeconds; at += _frame) {
        expect(reach(at), lessThan(reach(0.8)), reason: '$who at $at');
      }
      // The arms show in the hop. In the cloth none is left at the sides.
      Pose bare(Pose p) => p.copy(armR: const ArmPose(), armL: const ArmPose());
      Future<int> seen(double at) async {
        final p = way(at).$1;
        return _changed(
          await _shot(w, (p, home)),
          await _shot(w, (bare(p), home)),
        );
      }

      expect(await seen(1.17), greaterThan(30), reason: who);
      for (var at = 1.4; at < bedSeconds; at += _frame) {
        expect(await seen(at), 0, reason: '$who at $at');
      }
    }
  });

  test('the hand that points comes with no jump', () async {
    for (final who in sheets.keys) {
      final w = await _still(who);
      if (w.stage < 3) continue;
      final rest = w.at(2).$1;
      Future<Uint8List> hand(double point) => _shot(w, (
        rest.copy(ahead: Ahead(-1, 1, point: point)),
        (x: 0, z: 0),
      ));
      final none = await hand(0);
      expect(_changed(none, await hand(0.01)), lessThan(12), reason: who);
      expect(_changed(none, await hand(1)), greaterThan(12), reason: who);
    }
  });

  test('a mascot at rest stays at rest for years', () async {
    for (final who in sheets.keys) {
      final w = await _still(who);
      for (final t in const [2e6, 1.8e9]) {
        final (p, body) = w.at(t);
        expect(p.yaw, w.at(0).$1.yaw, reason: '$who $t');
        expect(body, w.at(0).$2, reason: '$who $t');
      }
    }
  });

  test('the eyes go to a finger before the body', () {
    final look = chase(noLook, const Offset(1, 0), 0.1);
    expect(look.eyes.dx, greaterThan(look.body.dx));
    expect(look.body.dx, greaterThan(0));
  });

  test('the glow of a new stage stays soft', () async {
    for (final (from, to) in const [
      ('seed1', 'seed'),
      ('coral', 'coral3'),
      ('fungi3', 'fungi4'),
    ]) {
      final old = await _still(from);
      final now = evolving(to, await heightOf(to), 1);
      var glow = 0.0;
      for (var t = 0.0; t < evolvedAt(now); t += _frame) {
        glow = math.max(glow, playEvolve(old, now, t).$2.$1.glow);
      }
      expect(glow, inExclusiveRange(0, 0.12), reason: to);
    }
  });

  test('the hatch shows the egg and then the child', () async {
    final blank = await _film((_) {});
    for (final who in const ['seed1', 'coral1', 'fungi1']) {
      final w = hatching(who, await heightOf(who));
      Future<int> seen(double t) async =>
          _changed(blank, await _film((c) => paintHatch(c, w, t)));
      expect(await seen(eggSeconds / 2), greaterThan(1000), reason: who);
      expect(await seen(eggSeconds + 0.4), greaterThan(1000), reason: who);
      expect(await seen(w.danceEnd), greaterThan(1000), reason: who);
      // The lower shell is still in front of the child.
      final both = await _film((c) => paintHatch(c, w, eggSeconds + 0.2));
      final child = await _film((c) {
        final (p, body) = playHatch(w, eggSeconds + 0.2);
        w.paintPose(c, p, body);
      });
      expect(_changed(both, child), greaterThan(300), reason: who);
    }
  });

  test('the bird flies over the canopy on its way home', () async {
    final w = await _still('seed4');
    final rest = w.at(2).$1;
    for (final from in _moments) {
      final over = idle(w, from);
      if (over.free == null) continue;
      Offset bird(double since) =>
          _companions(w, makeWay(w, over, rest, since, 10)).single;
      final (start, mid, end) = (bird(0), bird(0.25), bird(0.5));
      final straight = Offset.lerp(start, end, 0.5)!;
      final high = math.min((end - start).distance * 0.2, 20);
      expect(mid.dy, lessThan(straight.dy - high), reason: '$from');
    }
  });

  test('the bird stays with the canopy when the body moves', () async {
    final w = await _still('seed4');
    Offset bird(Pose p) {
      final s = seed4Form(p);
      return p.free?.first.on(p.yaw) ?? bird4(s, p, canopy4Path(s, p));
    }

    final moves = <String, (double, Pose Function(double, double))>{
      for (final g in _gesturesOf(w))
        g.name: (
          g.seconds,
          (t, s) => playGesture(w, g, t, s / g.seconds, over: idle(w, t)).$1,
        ),
      'sleep': (
        sleepSeconds(1),
        (t, s) => playSleep(w, t, s, 1, over: idle(w, t)).$1,
      ),
      for (final MapEntry(key: side, value: to) in _pointers.entries)
        side: (3, (t, s) => follow(w, t, _lookAt(to), over: idle(w, t)).$1),
    };
    for (final MapEntry(key: name, value: (long, at)) in moves.entries) {
      for (var from = 0.0; from < idleLoop; from += 0.6) {
        Offset? last;
        for (var s = 0.0; s < long; s += _frame) {
          final now = bird(at(from + s, s));
          expect(
            (now - (last ?? now)).distance,
            lessThan(7),
            reason: '$name from $from at $s',
          );
          last = now;
        }
      }
    }
  });

  test('a look has no jump at the start of a move or in it', () async {
    for (final who in sheets.keys) {
      final w = await _still(who);
      final moves = <String, (double, Pose Function(double, double, Pose))>{
        for (final g in _gesturesOf(w))
          g.name: (
            g.seconds,
            (t, s, over) => playGesture(w, g, t, s / g.seconds, over: over).$1,
          ),
        'sleep': (3, (t, s, over) => playSleep(w, t, s, 9, over: over).$1),
      };
      for (final MapEntry(key: side, value: to) in _pointers.entries) {
        for (final MapEntry(key: name, value: (long, at)) in moves.entries) {
          for (final lifted in const [0.0, 0.4]) {
            var look = _lookAt(to);
            Pose? last;
            for (var s = 0.0; s < long; s += _frame) {
              if (s > lifted) look = chase(look, Offset.zero, _frame);
              final p = at(2 + s, s, follow(w, 2 + s, look).$1);
              final was = last ?? follow(w, 2 - _frame, look).$1;
              final why = '$who $side $name lifted at $lifted, at $s';
              double feet(Pose p) => p.groundYaw ?? p.yaw;
              expect((p.gaze - was.gaze).distance, lessThan(0.4), reason: why);
              expect(p.yaw, closeTo(was.yaw, 5), reason: why);
              expect(feet(p), closeTo(feet(was), 5), reason: why);
              last = p;
            }
          }
        }
      }
    }
  });
}
