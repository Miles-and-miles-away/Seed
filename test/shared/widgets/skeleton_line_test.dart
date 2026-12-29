import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/shared/widgets/widgets.dart';

void main() {
  testWidgets('SkeletonGrid draws its blocks and says Loading', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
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
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
  });
}
