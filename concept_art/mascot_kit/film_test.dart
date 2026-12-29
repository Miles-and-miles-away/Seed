// Run from the repo root:
// flutter test --no-pub concept_art/mascot_kit/film_test.dart
// Add --plain-name film, turn or 'stage 1' to 'stage 4' for one of the films.
import 'package:flutter_test/flutter_test.dart';

import 'actions.dart';
import 'cast.dart';
import 'harness.dart';

const _folder = 'concept_art/mascot_kit';

void main() {
  setUpAll(loadLabelFont);
  for (var stage = 1; stage <= stages; stage++) {
    test('stage $stage', () async {
      await renderFilm(
        '$_folder/stage$stage',
        stagePanels(stage),
        seconds: stageSeconds(stage),
        film: '$_folder/film_stage$stage.mp4',
      );
    }, timeout: const Timeout(Duration(minutes: 15)));
  }
  test('film', () async {
    await renderFilm(_folder, cast);
  }, timeout: const Timeout(Duration(minutes: 15)));
  test('turn', () async {
    await renderFilm('$_folder/turn', turn, seconds: turnFilm);
  }, timeout: const Timeout(Duration(minutes: 15)));
}
