import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/shared/widgets/widgets.dart';

import '../../helpers/test_helpers.dart';

void main() {
  testWidgets('EmptyState shows its icon and message', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: EmptyState(icon: Icons.history, message: 'Nothing yet'),
        ),
      ),
    );

    expect(find.byIcon(Icons.history), findsOneWidget);
    await expectCentred(tester, find.text('Nothing yet'));
  });

  testWidgets('EmptyState scrolls when the parent is short', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 100,
            child: EmptyState(icon: Icons.history, message: 'Nothing yet'),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
