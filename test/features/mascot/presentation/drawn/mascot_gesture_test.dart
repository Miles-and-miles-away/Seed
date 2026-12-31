import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/features/mascot/presentation/drawn/coral_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gesture.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gestures.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart';

const double _side = 200;
const int _birdBlue = 0x8CC6EEFF;
const int _fishYellow = 0xFFD166FF;
const int _heartRed = 0xF2687AFF;

const _weights = {
  MascotGesture.nod: 60,
  MascotGesture.giggle: 18,
  MascotGesture.fishDart: 10,
  MascotGesture.wink: 5,
};

/// The pixels of a painter as RGBA values.
Future<List<int>> _pixels(DrawnMascotPainter painter) async {
  final recorder = PictureRecorder();
  painter.paint(Canvas(recorder), const Size.square(_side));
  final image = await recorder.endRecording().toImage(
    _side.toInt(),
    _side.toInt(),
  );
  final bytes = (await image.toByteData())!;
  image.dispose();
  return [
    for (var at = 0; at < bytes.lengthInBytes; at += 4) bytes.getUint32(at),
  ];
}

int _count(List<int> pixels, int rgba) =>
    pixels.where((pixel) => pixel == rgba).length;

void main() {
  Set<MascotGesture> drawn(String speciesId, int stage) {
    final random = Random(1);
    return {
      for (var i = 0; i < 500; i++)
        pickGesture(
          _weights,
          speciesId: speciesId,
          stage: stage,
          random: random,
        ),
    };
  }

  group('the return gestures and pointWink', () {
    test('belong to their species and stages', () {
      List<String> who(MascotGesture gesture) => [
        for (final id in drawnSpeciesIds)
          for (var stage = 1; stage <= 4; stage++)
            if (gesture.fits(id, stage)) '$id$stage',
      ];
      expect(who(MascotGesture.perch), ['seed4']);
      expect(who(MascotGesture.kiss), ['coral3', 'coral4']);
      expect(who(MascotGesture.hatTip), ['fungi2', 'fungi3', 'fungi4']);
      expect(who(MascotGesture.pointWink), hasLength(6));
    });

    test('begin and end at rest', () {
      for (final gesture in const [
        MascotGesture.pointWink,
        MascotGesture.perch,
        MascotGesture.kiss,
        MascotGesture.hatTip,
      ]) {
        const rest = MascotPose();
        for (final progress in const [0.0, 1.0]) {
          final pose = gesture.move(rest, progress);
          final reason = '${gesture.name} at $progress';
          expect(pose.armL, closeTo(rest.armL, 1e-9), reason: reason);
          expect(pose.armR, closeTo(rest.armR, 1e-9), reason: reason);
          expect(pose.squash, closeTo(rest.squash, 1e-9), reason: reason);
          expect(pose.eyeOpen, closeTo(rest.eyeOpen, 1e-9), reason: reason);
          expect(pose.point, closeTo(0, 1e-9), reason: reason);
          expect(pose.tip, closeTo(0, 1e-9), reason: reason);
        }
      }
    });

    test('pointWink brings the hand across from the wink over the body', () {
      final pose = pointWink(const MascotPose(), 0.5);
      expect(pose.wink, 1);
      expect(pose.point, 1);
      for (final id in drawnSpeciesIds) {
        final rest = drawnMascotPainter(id, 3).joints;
        final pointing = drawnMascotPainter(id, 3, pose).joints;
        expect(pointing.handL.dx, greaterThan(rest.handL.dx), reason: id);
        expect(pointing.handR.dx, closeTo(rest.handR.dx, 1), reason: id);
      }
    });

    test('perch holds the arm level under the bird', () {
      final pose = perch(const MascotPose(), 2.4 / perchSeconds);
      final painter = drawnMascotPainter('seed', 4, pose);
      final shoulder = painter.rig.shoulder.dy;
      expect(painter.joints.handR.dy, closeTo(shoulder, 3));
    });

    test('a kiss reddens only the cheek that gets it', () {
      DrawnMascotPainter at(int stage, double seconds) => CoralPainter(
        stage: stage,
        pose: kiss(const MascotPose(), seconds / kissSeconds),
      );
      expect(at(3, 2).blushOn(-1), 1);
      expect(at(3, 2).blushOn(1), 0);
      expect(at(4, 1.6).blushOn(-1), 0);
      expect(at(4, 1.6).blushOn(1), 1);
      expect(at(4, 2.5).blushOn(-1), 1);
      expect(at(4, 0).blushOn(1), isNull);
    });

    test('one bird shows on the arm in a perch', () async {
      for (final seconds in const [1.6, 2.4]) {
        final pose = perch(const MascotPose(), seconds / perchSeconds);
        final pixels = await _pixels(drawnMascotPainter('seed', 4, pose));
        expect(
          _count(pixels, _birdBlue),
          inInclusiveRange(12, 34),
          reason: '$seconds s',
        );
      }
    });

    test('the fish shows during its kiss and leaves a heart', () async {
      final pose = kiss(const MascotPose(), 1.5 / kissSeconds);
      final pixels = await _pixels(drawnMascotPainter('coral', 3, pose));
      expect(_count(pixels, _fishYellow), inInclusiveRange(90, 200));
      expect(_count(pixels, _heartRed), greaterThan(20));
    });

    test('the cap comes down in a hat tip', () async {
      final rest = await _pixels(drawnMascotPainter('fungi', 3));
      final tipped = await _pixels(
        drawnMascotPainter('fungi', 3, const MascotPose(tip: 1)),
      );
      final changed = [
        for (final (i, pixel) in rest.indexed)
          if (pixel != tipped[i]) i,
      ];
      expect(changed.length, greaterThan(3000));
    });

    test('pointWink shows the hand in front of the body', () async {
      final pose = pointWink(const MascotPose(), 0.5);
      for (final id in drawnSpeciesIds) {
        final painter = drawnMascotPainter(id, 3, pose);
        final pixels = await _pixels(painter);
        final hand =
            painter.joints.handL * _side / DrawnMascotPainter.designSize;
        final at = hand.dy.round() * _side.toInt() + hand.dx.round();
        final limb = painter.limb.toARGB32();
        expect(pixels[at], (limb & 0xFFFFFF) << 8 | 0xFF, reason: id);
      }
    });
  });

  test('sleepy eyes stay half closed while they blink', () {
    for (var i = 20; i <= 80; i++) {
      final pose = sleepyEyes(const MascotPose(), i / 100);
      expect(pose.eyeOpen, lessThan(0.5), reason: '$i%');
    }
  });

  group('pickGesture', () {
    test('keeps to what the species can do at its stage', () {
      expect(drawn('coral', 1), {MascotGesture.nod});
      expect(drawn('coral', 2), {MascotGesture.nod, MascotGesture.giggle});
      expect(drawn('coral', 3), _weights.keys.toSet());
      expect(drawn('seed', 3), isNot(contains(MascotGesture.fishDart)));
    });

    test('only the everyday gesture follows itself', () {
      final random = Random(1);
      var nodsInARow = 0;
      MascotGesture? last;
      for (var i = 0; i < 1000; i++) {
        final next = pickGesture(
          _weights,
          speciesId: 'coral',
          stage: 4,
          random: random,
          last: last,
        );
        if (next == last) {
          expect(next, MascotGesture.nod);
          nodsInARow++;
        }
        last = next;
      }
      expect(nodsInARow, greaterThan(0));
    });
  });
}
