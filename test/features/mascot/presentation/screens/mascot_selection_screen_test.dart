import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/mascot/data/mascot_species_loader.dart';
import 'package:seed_app/features/mascot/data/repositories/mascot_repository.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/mascot/presentation/screens/mascot_selection_screen.dart';

import '../../../../helpers/test_helpers.dart';

class _MockMascotRepository extends Mock implements MascotRepository {}

void main() {
  // The real mascotSpeciesDataProvider loads bundled SVG assets, so the
  // MascotAvatar can render. The validation-only tests force
  // currentUserProvider to null so selectMascot never reaches Firestore;
  // the navigation test supplies a real user instead. A fresh override is
  // built per pump so closures are not shared across the independent
  // ProviderScopes each test creates.

  // Warm the bundled species asset on the real event loop. rootBundle IO does
  // not run under the fake test clock, so without this the species future
  // resolves on the first test only and later tests stay on the loading
  // spinner. Warming inside runAsync populates rootBundle's cache so the
  // provider resolves on the next pump in every test.
  Future<void> warmSpeciesBundle(WidgetTester tester) async {
    await tester.runAsync(loadMascotSpecies);
  }

  Future<void> pumpSelectionScreen(WidgetTester tester) async {
    sizeViewport(tester);
    await warmSpeciesBundle(tester);
    await tester.pumpWidget(
      createTestWidget(
        overrides: [userOverride(null)],
        child: const MascotSelectionScreen(),
      ),
    );
    await pumpUntilFound(tester, find.byType(TextFormField));
  }

  // Dispose the tree and flush pending zero-duration animation timers.
  Future<void> disposeAndFlush(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  group('MascotSelectionScreen', () {
    testWidgets('scrolls instead of overflowing when the keyboard opens', (
      tester,
    ) async {
      await warmSpeciesBundle(tester);
      tester.view.physicalSize = const Size(411, 800);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 330);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        createTestWidget(
          overrides: [userOverride(null)],
          child: const MascotSelectionScreen(),
        ),
      );
      await pumpUntilFound(tester, find.byType(TextFormField));

      expect(tester.takeException(), isNull);
      expect(find.byType(SingleChildScrollView), findsWidgets);
      expect(
        tester.getBottomLeft(find.textContaining('Help it grow')).dy,
        lessThan(tester.getTopLeft(find.byType(TextFormField)).dy - 16),
      );

      await disposeAndFlush(tester);
    });

    testWidgets('renders title, name field and confirm button', (tester) async {
      await pumpSelectionScreen(tester);

      expect(find.text('Choose Your Companion'), findsOneWidget);
      expect(find.text('Give your companion a name'), findsOneWidget);
      expect(find.text("Let's Grow Together!"), findsOneWidget);

      await disposeAndFlush(tester);
    });

    testWidgets('screen readers hear which species is selected', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpSelectionScreen(tester);

      final species = find.byWidgetPredicate(
        (w) => w is Semantics && (w.properties.button ?? false),
      );
      final selected = tester
          .widgetList<Semantics>(species)
          .where((w) => w.properties.selected ?? false);
      expect(selected, hasLength(1));

      await disposeAndFlush(tester);
      semantics.dispose();
    });

    testWidgets('empty name shows the required-name error', (tester) async {
      await pumpSelectionScreen(tester);

      await tester.enterText(find.byType(TextFormField), '');
      await tester.tap(find.text("Let's Grow Together!"));
      await tester.pump();

      expect(find.text('Please enter a name'), findsOneWidget);

      await disposeAndFlush(tester);
    });

    testWidgets('21-character name shows the too-long error', (tester) async {
      await pumpSelectionScreen(tester);

      await tester.enterText(find.byType(TextFormField), 'A' * 21);
      await tester.tap(find.text("Let's Grow Together!"));
      await tester.pump();

      expect(find.text('Name must be 20 characters or less'), findsOneWidget);

      await disposeAndFlush(tester);
    });

    /// The selection screen behind a router with a Home stub, so a
    /// navigation can be asserted. A real user is supplied, so the
    /// submit reaches the mascot repository.
    Future<void> pumpRouted(
      WidgetTester tester, {
      List<Override> overrides = const [],
    }) async {
      sizeViewport(tester);
      await warmSpeciesBundle(tester);
      final router = GoRouter(
        initialLocation: '/mascot-selection',
        routes: [
          GoRoute(
            path: '/mascot-selection',
            builder: (_, _) => const MascotSelectionScreen(),
          ),
          GoRoute(
            path: '/home',
            builder: (_, _) => const Scaffold(body: Text('HOME-OK')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userOverride(const AppUserModel(uid: 'u', email: 'e')),
            ...overrides,
          ],
          // app.dart keeps currentUserProvider alive through the theme
          // seed; with no watcher it is autoDispose and each read of it
          // is a fresh loading state with a null user.
          child: Consumer(
            builder: (_, ref, _) {
              ref.watch(currentUserProvider);
              return MaterialApp.router(
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                routerConfig: router,
              );
            },
          ),
        ),
      );
      await pumpUntilFound(tester, find.byType(TextFormField));
    }

    testWidgets('single-character name is valid and navigates home', (
      tester,
    ) async {
      // A real Firestore: navigating home has to follow an actual write.
      final firestore = FakeFirebaseFirestore();
      await firestore
          .collection(AppConstants.collectionUsers)
          .doc('u')
          .set(<String, dynamic>{});
      await pumpRouted(
        tester,
        overrides: [firestoreProvider.overrideWithValue(firestore)],
      );

      await tester.enterText(find.byType(TextFormField), 'A');
      await tester.tap(find.text("Let's Grow Together!"));
      await pumpUntilFound(tester, find.text('HOME-OK'));

      // Navigation to /home means the validator passed (1 char is valid).
      expect(find.text('HOME-OK'), findsOneWidget);
      expect(find.text('Please enter a name'), findsNothing);
      expect(find.text('Name must be 20 characters or less'), findsNothing);
      final doc = await firestore
          .collection(AppConstants.collectionUsers)
          .doc('u')
          .get();
      expect(doc.data()![AppConstants.fieldActiveMascotId], isNotNull);

      await disposeAndFlush(tester);
    });

    testWidgets('navigates home while the write is still pending', (
      tester,
    ) async {
      // Offline, the write only completes on server ack.
      final repo = _MockMascotRepository();
      when(
        () => repo.selectMascot(
          userId: any(named: 'userId'),
          speciesId: any(named: 'speciesId'),
          name: any(named: 'name'),
        ),
      ).thenAnswer((_) => Completer<void>().future);
      await pumpRouted(
        tester,
        overrides: [mascotRepositoryProvider.overrideWithValue(repo)],
      );

      await tester.enterText(find.byType(TextFormField), 'Bud');
      await tester.tap(find.text("Let's Grow Together!"));
      await pumpUntilFound(tester, find.text('HOME-OK'));

      expect(find.text('HOME-OK'), findsOneWidget);
      verify(
        () => repo.selectMascot(
          userId: 'u',
          speciesId: any(named: 'speciesId'),
          name: 'Bud',
        ),
      ).called(1);

      await disposeAndFlush(tester);
    });
  });
}
