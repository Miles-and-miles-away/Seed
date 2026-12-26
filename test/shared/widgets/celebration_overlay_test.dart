import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/core/utils/haptics.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';

import '../../helpers/test_helpers.dart';

void main() {
  for (final (scale, shown) in const [(1.0, 1.0), (1.4, 1.4), (2.0, 1.4)]) {
    testWidgets('a title at text scale $scale shows at $shown', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: const CelebrationTitle('Hooray'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final title = tester.widget<RichText>(find.byType(RichText));
      expect(title.textScaler.scale(10), closeTo(10 * shown, 0.01));
    });
  }

  testWidgets('two celebrations requested together show one at a time', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );

    final dismissers = <String, VoidCallback>{};
    Widget body(String label, VoidCallback onDismiss) {
      dismissers[label] = onDismiss;
      return Text(label);
    }

    var firstClosed = false;
    unawaited(
      showCelebrationOverlay(
        context,
        (d) => body('first', d),
      ).then((_) => firstClosed = true),
    );
    unawaited(showCelebrationOverlay(context, (d) => body('second', d)));
    await tester.pump();

    expect(find.text('first'), findsOneWidget);
    expect(find.text('second'), findsNothing);

    dismissers['first']!();
    await tester.pump();
    await tester.pump();

    expect(firstClosed, isTrue);
    expect(find.text('first'), findsNothing);
    expect(find.text('second'), findsOneWidget);

    dismissers['second']!();
    await tester.pump();
    expect(find.text('second'), findsNothing);
  });

  testWidgets('a celebration opens with a medium haptic unless turned off', (
    tester,
  ) async {
    final haptics = recordHaptics(tester);
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    final context = tester.element(find.byType(SizedBox));

    late VoidCallback dismiss;
    Widget body(VoidCallback onDismiss) {
      dismiss = onDismiss;
      return const Text('open');
    }

    unawaited(showCelebrationOverlay(context, body, haptic: false));
    await tester.pump();
    expect(find.text('open'), findsOneWidget);
    expect(haptics, isEmpty);
    dismiss();
    await tester.pump();

    unawaited(showCelebrationOverlay(context, body));
    await tester.pump();
    expect(haptics, ['HapticFeedbackType.mediumImpact']);
    dismiss();
    await tester.pump();

    hapticsEnabled = false;
    addTearDown(() => hapticsEnabled = true);
    unawaited(showCelebrationOverlay(context, body));
    await tester.pump();
    expect(haptics, hasLength(1));
    dismiss();
    await tester.pump();
  });
}
