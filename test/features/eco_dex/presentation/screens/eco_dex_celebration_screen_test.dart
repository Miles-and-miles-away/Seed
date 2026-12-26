import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/eco_dex/data/models/eco_dex_entry_model.dart';
import 'package:seed_app/features/eco_dex/presentation/providers/eco_dex_providers.dart';
import 'package:seed_app/features/eco_dex/presentation/screens/eco_dex_celebration_screen.dart';
import 'package:seed_app/features/mascot/mascot.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';

import '../../../../helpers/test_helpers.dart';
import '../../eco_dex_fixtures.dart';

class _CelebrationLauncher extends StatelessWidget {
  const _CelebrationLauncher({required this.entries});

  final List<EcoDexEntry> entries;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () => showEcoDexCelebrations(context, entries: entries),
          child: const Text('launch'),
        ),
      ),
    );
  }
}

Widget _wrap(Widget home, {String? mascotAsset}) => createTestWidget(
  overrides: [
    activeMascotAssetPathProvider.overrideWith((_) => mascotAsset),
    ecoDexAvailableIconsProvider.overrideWith((_) async => <String>{}),
  ],
  locale: const Locale('en'),
  child: home,
);

void main() {
  group('EcoDexCelebrationScreen (widget render)', () {
    testWidgets('renders title, name, fact, and button', (tester) async {
      var dismissed = false;
      await tester.pumpWidget(
        _wrap(
          EcoDexCelebrationScreen(
            entry: ecoDexEntry(
              'e1',
              nameEn: 'Habit Loop',
              factEn: 'After 7 days a behavior starts wiring itself in.',
              hintEn: 'Keep a 7-day streak',
            ),
            onDismiss: () => dismissed = true,
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));

      expect(find.text('Achievement unlocked!'), findsOneWidget);
      expect(find.text('Eco-Dex: Habit Loop'), findsOneWidget);
      // The unlock condition is spelled out under the title.
      expect(find.text('Keep a 7-day streak'), findsOneWidget);
      expect(
        find.text('After 7 days a behavior starts wiring itself in.'),
        findsOneWidget,
      );
      expect(find.text('Awesome!'), findsOneWidget);
      // Queue indicator hidden when nothing else is queued.
      expect(find.textContaining('more queued'), findsNothing);
      expect(dismissed, isFalse);
    });

    testWidgets('the mascot shares the discovery on a small phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _wrap(
          EcoDexCelebrationScreen(entry: ecoDexEntry('e1'), onDismiss: () {}),
          mascotAsset: drawnMascotPath('coral', 1),
        ),
      );
      await tester.pump(const Duration(seconds: 2));

      expect(tester.takeException(), isNull);
      expect(tester.widget<DrawnMascot>(find.byType(DrawnMascot)).play, [
        MascotGesture.sparkle,
      ]);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('shows "+N more queued" when more follow', (tester) async {
      await tester.pumpWidget(
        _wrap(
          EcoDexCelebrationScreen(
            entry: ecoDexEntry('e1'),
            onDismiss: () {},
            remainingInQueue: 2,
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));

      expect(find.text('+2 more queued'), findsOneWidget);
    });

    testWidgets('acknowledge button fires onDismiss', (tester) async {
      var dismissed = 0;
      await tester.pumpWidget(
        _wrap(
          EcoDexCelebrationScreen(
            entry: ecoDexEntry('e1'),
            onDismiss: () => dismissed++,
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));

      await tester.tap(find.text('Awesome!'));
      expect(dismissed, 1);
    });

    testWidgets('tapping outside the button does not dismiss', (tester) async {
      var dismissed = 0;
      await tester.pumpWidget(
        _wrap(
          EcoDexCelebrationScreen(
            entry: ecoDexEntry('e1'),
            onDismiss: () => dismissed++,
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));

      await tester.tapAt(const Offset(20, 20));
      expect(dismissed, 0);
    });

    testWidgets('long fact scrolls instead of overflowing at 320pt', (
      tester,
    ) async {
      sizeViewport(tester, size: const Size(320, 640));
      await tester.pumpWidget(
        _wrap(
          EcoDexCelebrationScreen(
            entry: ecoDexEntry(
              'e1',
              factEn: List.filled(
                12,
                'one eco action tends to invite the next one',
              ).join(', '),
            ),
            onDismiss: () {},
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));

      expect(tester.takeException(), isNull);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
    });

    testWidgets('confetti stops repainting after fade-out completes', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          EcoDexCelebrationScreen(entry: ecoDexEntry('e1'), onDismiss: () {}),
        ),
      );

      // Run past the confetti window (4s) plus the fade (600ms); the
      // screen should then be fully idle (no looping animations).
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      expect(find.text('Achievement unlocked!'), findsOneWidget);
    });
  });

  group('showEcoDexCelebrations (queue)', () {
    testWidgets('walks through every entry in order', (tester) async {
      final entries = [
        ecoDexEntry('first', nameEn: 'First Up'),
        ecoDexEntry('second', nameEn: 'Second Up'),
        ecoDexEntry('third', nameEn: 'Third Up'),
      ];

      await tester.pumpWidget(_wrap(_CelebrationLauncher(entries: entries)));
      await tester.tap(find.text('launch'));
      await tester.pump(const Duration(seconds: 2));

      expect(find.text('Eco-Dex: First Up'), findsOneWidget);
      expect(find.text('+2 more queued'), findsOneWidget);

      await tester.tap(find.text('Awesome!'));
      await tester.pump(const Duration(seconds: 2));

      expect(find.text('Eco-Dex: Second Up'), findsOneWidget);
      expect(find.text('+1 more queued'), findsOneWidget);

      await tester.tap(find.text('Awesome!'));
      await tester.pump(const Duration(seconds: 2));

      expect(find.text('Eco-Dex: Third Up'), findsOneWidget);
      expect(find.textContaining('more queued'), findsNothing);
      expect(find.text('Open the Eco-Dex'), findsNothing);

      await tester.tap(find.text('Awesome!'));
      await tester.pump(const Duration(seconds: 2));

      expect(find.text('Eco-Dex: Third Up'), findsNothing);
      expect(find.text('Achievement unlocked!'), findsNothing);
    });

    Future<void> pumpRouterApp(WidgetTester tester) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: _CelebrationLauncher(
                entries: [ecoDexEntry('a'), ecoDexEntry('b'), ecoDexEntry('c')],
              ),
            ),
          ),
          GoRoute(
            path: '/progress',
            builder: (_, state) =>
                Scaffold(body: Text('tab ${state.uri.queryParameters['tab']}')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ecoDexAvailableIconsProvider.overrideWith((_) async => <String>{}),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.tap(find.text('launch'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
    }

    testWidgets('the Eco-Dex button leaves the queue', (tester) async {
      await pumpRouterApp(tester);
      await tester.tap(find.text('Open the Eco-Dex'));
      await tester.pumpAndSettle();

      expect(find.text('tab ecodex'), findsOneWidget);
      expect(find.byType(EcoDexCelebrationScreen), findsNothing);
    });

    testWidgets('the Eco-Dex button waits for a celebration behind it', (
      tester,
    ) async {
      await pumpRouterApp(tester);
      unawaited(
        showCelebrationOverlay(
          tester.element(find.byType(_CelebrationLauncher)),
          (onDismiss) =>
              TextButton(onPressed: onDismiss, child: const Text('evolution')),
        ),
      );
      await tester.tap(find.text('Open the Eco-Dex'));
      await tester.pumpAndSettle();

      expect(find.text('evolution'), findsOneWidget);
      expect(find.text('tab ecodex'), findsNothing);

      await tester.tap(find.text('evolution'));
      await tester.pumpAndSettle();

      expect(find.text('tab ecodex'), findsOneWidget);
    });

    testWidgets('empty list is a no-op (no dialog opens)', (tester) async {
      await tester.pumpWidget(_wrap(const _CelebrationLauncher(entries: [])));
      await tester.tap(find.text('launch'));
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Achievement unlocked!'), findsNothing);
    });
  });
}
