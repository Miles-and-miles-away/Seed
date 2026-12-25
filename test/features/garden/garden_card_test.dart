import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/garden/garden.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';

void main() {
  testWidgets('the garden card opens the garden', (tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: GardenCard()),
        ),
        GoRoute(
          path: appRoutes.garden,
          builder: (_, _) => const Text('the garden'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [gardenProvider.overrideWithValue(const AsyncData({}))],
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.byType(GardenCard));
    await tester.pumpAndSettle();
    expect(find.text('the garden'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
