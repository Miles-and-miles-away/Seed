import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/mascot/data/mascot_species_loader.dart';
import 'package:seed_app/features/mascot/data/repositories/mascot_repository.dart';
import 'package:seed_app/features/mascot/presentation/drawn/reveal_effects.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/mascot/presentation/screens/mascot_selection_screen.dart';
import 'package:seed_app/features/mascot/presentation/widgets/egg_hatching_celebration.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_image.dart';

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

  final egg = find.byType(DrawnEgg);

  /// The mascot moves on after it hatched, so nothing ever settles.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Taps an egg and waits until it asks for a name.
  Future<void> hatch(WidgetTester tester, {int at = 0}) async {
    await tester.tap(egg.at(at));
    await tester.pump();
    await tester.pump(eggHatchingPromptDelay);
    await settle(tester);
  }

  Future<void> pumpEggs(
    WidgetTester tester, {
    Size size = const Size(800, 1200),
    double textScale = 1,
    bool still = false,
    Locale locale = const Locale('en'),
  }) async {
    sizeViewport(tester, size: size);
    tester.platformDispatcher
      ..textScaleFactorTestValue = textScale
      ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
        disableAnimations: still,
      );
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await warmSpeciesBundle(tester);
    await tester.pumpWidget(
      createTestWidget(
        locale: locale,
        overrides: [userOverride(null)],
        child: const MascotSelectionScreen(),
      ),
    );
    await pumpUntilFound(tester, egg);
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
    await pumpUntilFound(tester, egg);
    await hatch(tester);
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
      await pumpUntilFound(tester, egg);
      await hatch(tester);

      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Choose another egg'));
      await settle(tester);
      expect(find.text('Choose another egg').hitTestable(), findsOneWidget);

      await disposeAndFlush(tester);
    });

    testWidgets('starts with three plain eggs and no choice made', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpEggs(tester);

      expect(find.text('Choose an egg'), findsOneWidget);
      expect(egg, findsNWidgets(3));
      expect(
        tester.widgetList<DrawnEgg>(egg).map((egg) => egg.tint).toSet(),
        hasLength(3),
      );
      for (final word in ['Tree', 'Coral', 'Fungi']) {
        expect(find.bySemanticsLabel(word), findsOneWidget);
      }
      expect(find.byType(TextFormField), findsNothing);
      expect(find.byType(FilledButton), findsNothing);

      await disposeAndFlush(tester);
      semantics.dispose();
    });

    testWidgets('asks for a name only once the egg has hatched', (
      tester,
    ) async {
      await pumpEggs(tester);
      await tester.tap(egg.first);
      await tester.pump();
      await tester.pump(durationNormal);
      final confirm = find.text("Let's Grow Together!");
      expect(confirm.hitTestable(), findsNothing);

      await tester.pump(eggHatchingPromptDelay);
      await settle(tester);
      expect(find.text('Give your new companion a name'), findsOneWidget);
      expect(confirm.hitTestable(), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField))
            .controller!
            .text,
        isEmpty,
      );

      await disposeAndFlush(tester);
    });

    testWidgets('another egg is one tap or one back away', (tester) async {
      await pumpEggs(tester);
      final assets = <String>{};
      String shown() =>
          tester.widget<MascotImage>(find.byType(MascotImage)).assetPath;

      await hatch(tester);
      assets.add(shown());
      await tester.enterText(find.byType(TextFormField), 'Bud');
      await tester.tap(find.text('Choose another egg'));
      await settle(tester);
      expect(egg, findsNWidgets(3));

      await hatch(tester, at: 1);
      assets.add(shown());
      expect(find.text('Bud'), findsNothing);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(egg, findsNWidgets(3));

      await hatch(tester, at: 2);
      assets.add(shown());
      expect(assets, hasLength(3));

      await disposeAndFlush(tester);
    });

    testWidgets('a quick change of mind breaks nothing', (tester) async {
      await pumpEggs(tester);
      for (var i = 0; i < 3; i++) {
        // Two taps at once open one egg.
        await tester.tap(egg.at(i));
        await tester.tap(egg.at((i + 1) % 3));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.binding.handlePopRoute();
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull);
        await tester.pump(durationNormal);
      }
      await settle(tester);
      expect(egg, findsNWidgets(3));
      expect(find.byType(TextFormField), findsNothing);

      await disposeAndFlush(tester);
    });

    testWidgets('without motion the companion is there at once', (
      tester,
    ) async {
      await pumpEggs(tester, still: true);
      await tester.tap(egg.first);
      await tester.pump();
      await tester.pump();
      expect(find.text('Give your new companion a name'), findsOneWidget);
      expect(find.text("Let's Grow Together!").hitTestable(), findsOneWidget);

      await disposeAndFlush(tester);
    });

    for (final locale in AppLocalizations.supportedLocales) {
      for (final scale in const [1.0, 2.0, 3.0]) {
        testWidgets('fits a small phone in $locale at text scale $scale', (
          tester,
        ) async {
          await pumpEggs(
            tester,
            size: const Size(320, 568),
            textScale: scale,
            locale: locale,
          );
          expect(tester.takeException(), isNull);
          await tester.ensureVisible(egg.last);
          await settle(tester);
          await hatch(tester, at: 2);
          await tester.ensureVisible(find.byType(TextButton));
          await settle(tester);
          expect(find.byType(TextButton).hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);

          await disposeAndFlush(tester);
        });
      }
    }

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
      await pumpUntilFound(tester, egg);
      await hatch(tester);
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

    testWidgets('a refused save leaves the button ready for another try', (
      tester,
    ) async {
      final repo = _MockMascotRepository();
      when(
        () => repo.selectMascot(
          userId: any(named: 'userId'),
          speciesId: any(named: 'speciesId'),
          name: any(named: 'name'),
        ),
      ).thenAnswer((_) => Future.error(Exception('refused')));
      sizeViewport(tester);
      await warmSpeciesBundle(tester);
      // As in the shell, where Home lies under this same screen.
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, _) => const MascotSelectionScreen(),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        createTestWidget(
          router: router,
          overrides: [
            userOverride(const AppUserModel(uid: 'u', email: 'e')),
            userIdProvider.overrideWith((_) => 'u'),
            mascotRepositoryProvider.overrideWithValue(repo),
          ],
          child: const SizedBox.shrink(),
        ),
      );
      await pumpUntilFound(tester, egg);
      await hatch(tester);
      await tester.enterText(find.byType(TextFormField), 'Bud');
      await tester.tap(find.byType(FilledButton));
      await settle(tester);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull,
      );
      expect(find.text('Bud'), findsOneWidget);

      await disposeAndFlush(tester);
    });
  });
}
