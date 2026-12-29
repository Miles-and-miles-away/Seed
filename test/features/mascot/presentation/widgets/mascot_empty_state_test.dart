import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/features/mascot/mascot.dart';

import '../../../../helpers/test_helpers.dart';

void main() {
  for (final asset in [null, drawnMascotPath('coral', 1)]) {
    testWidgets('mascot asset $asset decides between mascot and icon', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestWidget(
          overrides: [activeMascotAssetPathProvider.overrideWith((_) => asset)],
          child: const MascotEmptyState(icon: Icons.history, message: 'Empty'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Empty'), findsOneWidget);
      expect(
        find.byIcon(Icons.history),
        asset == null ? findsOneWidget : findsNothing,
      );
      expect(
        find.byType(MascotAvatar),
        asset == null ? findsNothing : findsOneWidget,
      );
    });
  }
}
