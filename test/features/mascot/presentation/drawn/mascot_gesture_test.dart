import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gesture.dart';

const _weights = {
  MascotGesture.nod: 60,
  MascotGesture.giggle: 18,
  MascotGesture.fishDart: 10,
  MascotGesture.wink: 5,
};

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
