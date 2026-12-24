import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/shared/widgets/widgets.dart';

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
    expect(find.text('Nothing yet'), findsOneWidget);
  });

  testWidgets('SkeletonGrid draws one block for each item', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SkeletonGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisExtent: 40,
            ),
            itemCount: 6,
          ),
        ),
      ),
    );

    expect(find.byType(SkeletonLine), findsNWidgets(6));
  });
}
