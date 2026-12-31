import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/actions/presentation/screens/action_log_screen.dart';
import 'package:seed_app/features/actions/presentation/widgets/action_card.dart';
import 'package:seed_app/features/actions/presentation/widgets/sdg_badge.dart';

import '../../../../helpers/test_helpers.dart';

/// Spare height the cell must keep: device fonts set lines taller than
/// the test font.
const _slack = 4.0;

/// Small text has small lines, so a phone's smallest setting needs less.
const _smallTextSlack = 1.0;

/// A tile in the box the grid gives it less the slack, at the width of one
/// cell on a 402pt phone.
Widget _cell(double scale, {bool highlighted = false}) {
  final scaler = TextScaler.linear(scale);
  return createTestWidget(
    child: MediaQuery(
      data: MediaQueryData(textScaler: scaler),
      child: Scaffold(
        body: Center(
          child: SizedBox(
            width: 179,
            height:
                ActionLogScreen.tileHeightFor(scaler) -
                (scale < 1 ? _smallTextSlack : _slack),
            child: ActionTile(
              accentColor: Colors.amber,
              contentColor: Colors.amber,
              icon: Icons.bolt,
              // The tallest a tile gets: a title that wraps to the
              // two-line cap, plus the SDG badge row.
              title: 'Attend Eco Group Meeting About Something',
              badgeLabel: '21 points',
              footer: const SdgNumberBadge('13', Colors.green),
              onTap: () {},
              highlighted: highlighted,
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('action tile height', () {
    for (final scale in [0.8, 1.0, 1.3, 2.0]) {
      for (final highlighted in [false, true]) {
        testWidgets('the tallest tile fits its cell at text scale $scale'
            '${highlighted ? ', ringed' : ''}', (tester) async {
          await tester.pumpWidget(_cell(scale, highlighted: highlighted));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }

    test('the cell grows only by the text it holds', () {
      final single = ActionLogScreen.tileHeightFor(TextScaler.noScaling);
      final double_ = ActionLogScreen.tileHeightFor(TextScaler.linear(2));
      // The chrome -- accent bar, padding, icon, gaps -- does not
      // scale, so doubling the text must not double the cell.
      expect(double_, lessThan(single * 2));
      expect(double_, greaterThan(single));
    });
  });
}
