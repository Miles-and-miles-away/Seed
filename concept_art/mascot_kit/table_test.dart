// ignore_for_file: do_not_use_environment, avoid_redundant_argument_values
// The light table: named drawings in a grid, or on one cell with ONION.
// flutter test --no-pub --dart-define=SHOW=dot:small,big@110 \
//   concept_art/mascot_kit/table_test.dart
// It writes table.png. A name can carry a place in film pixels: big@110.
import 'package:flutter_test/flutter_test.dart';

import 'cast.dart';

const _show = String.fromEnvironment('SHOW');
const _onion = bool.fromEnvironment('ONION');
const _cell = int.fromEnvironment('CELL', defaultValue: 600);
const _cols = int.fromEnvironment('COLS', defaultValue: 4);

void main() {
  test('table', () async {
    final who = _show.split(':');
    await sheets[who.first]!.table(
      'concept_art/mascot_kit/table.png',
      who.last.split(','),
      cell: _cell,
      cols: _cols,
      onion: _onion,
    );
  });
}
