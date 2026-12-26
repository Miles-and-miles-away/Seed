import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/shared/widgets/level_message.dart';

import '../../helpers/test_helpers.dart';

void main() {
  testWidgets('a level message shows after a queued one was cleared', (
    tester,
  ) async {
    await tester.pumpWidget(
      createTestWidget(
        locale: const Locale('en'),
        child: const Scaffold(body: Text('page')),
      ),
    );
    final context = tester.element(find.text('page'));
    final messenger = ScaffoldMessenger.of(context)
      ..showSnackBar(const SnackBar(content: Text('first')));
    showLevelReached(context, 4);
    await tester.pumpAndSettle();
    clearMessages(messenger);
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);

    showLevelReached(context, 5);
    await tester.pumpAndSettle();

    expect(find.text('You reached Level 5!'), findsOneWidget);
  });
}
