import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/theme/app_theme.dart';
import 'package:seed_app/core/utils/helpers.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/mascot/data/mascot_species_loader.dart';
import 'package:seed_app/features/mascot/data/models/egg_model.dart';
import 'package:seed_app/features/mascot/data/models/mascot_model.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/reveal_effects.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/mascot/presentation/screens/mascot_screen.dart';
import 'package:seed_app/features/mascot/presentation/widgets/evolution_timeline.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_collection_section.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_display.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_stats_card.dart';
import 'package:seed_app/features/settings/settings.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';

import '../../../../helpers/test_helpers.dart';

final _testMascot = MascotModel(
  id: 'm1',
  speciesId: 'seed',
  name: 'Sprouty',
  mascotLevel: 5,
  co2SavedGrams: 1500,
  // Pinned to 2026-01-01 so DateFormat.yMMMd('en') yields "Jan 1, 2026";
  // the month/day literals are intentional even though they are the defaults.
  // ignore: avoid_redundant_argument_values
  createdAt: DateTime(2026, 1, 1),
);

const _testUser = AppUserModel(uid: 'u1', email: 'u@example.com');

void main() {
  // Warm the bundled species asset on the real event loop. rootBundle IO does
  // not run under the fake test clock, so without this the species future
  // resolves on the first test only and later tests stay on the loading
  // spinner. Warming inside runAsync populates rootBundle's cache so the
  // provider resolves on the next pump in every test.
  Future<void> warmSpeciesBundle(WidgetTester tester) async {
    await tester.runAsync(loadMascotSpecies);
  }

  Future<void> pumpMascotScreen(
    WidgetTester tester, {
    AppUserModel user = _testUser,
    List<MascotModel>? mascots,
    DateTime? now,
    UserSettingsModel? settings,
  }) async {
    final all = mascots ?? [_testMascot];
    sizeViewport(tester);
    await warmSpeciesBundle(tester);
    await tester.pumpWidget(
      createTestWidget(
        overrides: [
          userOverride(user),
          activeMascotProvider.overrideWith((_) => Stream.value(all.first)),
          allMascotsProvider.overrideWith((_) => Stream.value(all)),
          if (now != null) clockProvider.overrideWithValue(() => now),
          if (settings != null)
            userSettingsProvider.overrideWith((_) => Stream.value(settings)),
        ],
        child: const MascotScreen(),
      ),
    );
    // The "Our Journey" title only appears once the active mascot + species
    // have resolved.
    await pumpUntilFound(tester, find.text('Our Journey'));
  }

  Future<void> disposeAndFlush(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  group('MascotScreen', () {
    testWidgets('while loading, offers a titled app bar with back', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestWidget(
          overrides: [
            userOverride(_testUser),
            activeMascotProvider.overrideWith((_) => Stream.value(null)),
          ],
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const MascotScreen()),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      final appBar = find.byType(AppBar);
      expect(
        find.descendant(of: appBar, matching: find.text('Mascot')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: appBar, matching: find.byType(BackButton)),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(MascotScreen), findsNothing);
    });

    testWidgets('at full growth it points to a mascot that can still grow', (
      tester,
    ) async {
      const hint = 'Choose another one in My Mascots';
      const grown = MascotModel(
        id: 'grown',
        speciesId: 'seed',
        mascotLevel: 50,
        isFullyEvolved: true,
      );
      for (final (others, shows) in [
        (const <MascotModel>[], false),
        (const [MascotModel(id: 'small', speciesId: 'seed')], true),
        (
          const [MascotModel(id: 'lifted', speciesId: 'seed', mascotLevel: 50)],
          false,
        ),
      ]) {
        await pumpMascotScreen(tester, mascots: [grown, ...others]);
        await tester.scrollUntilVisible(
          find.text('Maximum Evolution!'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.textContaining(hint),
          shows ? findsOneWidget : findsNothing,
        );
        await disposeAndFlush(tester);
      }
    });

    testWidgets('at bed time the mascot is drowsy, but not for a new user', (
      tester,
    ) async {
      final toured = [WalkthroughItem.tour.name];
      for (final (found, hour, drowsy) in [
        (toured, 23, true),
        (toured, 12, false),
        (const <String>[], 23, false),
      ]) {
        await pumpMascotScreen(
          tester,
          now: DateTime(2026, 6, 17, hour),
          settings: UserSettingsModel(walkthroughFound: found),
        );
        await tester.pump();
        final hero = find.byType(MascotDisplay);
        expect(
          tester.widget<MascotDisplay>(hero).drowsy,
          drowsy,
          reason: '$hour',
        );
        await disposeAndFlush(tester);
      }
    });

    testWidgets('renders the Our Journey section and mascot name', (
      tester,
    ) async {
      await pumpMascotScreen(tester);

      expect(find.text('Our Journey'), findsOneWidget);
      expect(find.text('Sprouty'), findsNWidgets(2));

      await disposeAndFlush(tester);
    });

    testWidgets('shows formatted birthday, CO2 together and days label', (
      tester,
    ) async {
      await pumpMascotScreen(tester);

      // DateFormat.yMMMd('en') for DateTime(2026, 1, 1).
      expect(find.text('Jan 1, 2026'), findsOneWidget);
      // formatCO2Compact(1500) -> "1.5kg".
      expect(find.text('1.5${unitSpace}kg'), findsOneWidget);
      // Exact count depends on today's date; just assert the label exists.
      expect(find.text('Days together'), findsOneWidget);

      await disposeAndFlush(tester);
    });

    testWidgets('tapping the code-drawn mascot waves', (tester) async {
      await pumpMascotScreen(tester);

      final hero = find.descendant(
        of: find.byType(MascotDisplay),
        matching: find.byType(DrawnMascot),
      );

      await tester.tap(hero);
      for (var i = 0; i < 50; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }

      final paint = tester.widget<CustomPaint>(
        find.descendant(of: hero, matching: find.byType(CustomPaint)),
      );
      expect((paint.painter! as DrawnMascotPainter).pose.armR, greaterThan(1));
      await disposeAndFlush(tester);
    });

    testWidgets('one mascot and no egg: says how to earn an egg', (
      tester,
    ) async {
      await pumpMascotScreen(tester);

      expect(
        find.textContaining('reaches Level 25, you find an egg'),
        findsOneWidget,
      );
      await disposeAndFlush(tester);
    });

    testWidgets('while an earned egg waits, no hint on how to earn one', (
      tester,
    ) async {
      await pumpMascotScreen(
        tester,
        user: _testUser.copyWith(eggPendingDiscovery: true),
      );

      expect(find.textContaining('you find an egg'), findsNothing);
      await disposeAndFlush(tester);
    });

    testWidgets('an egg shows the days left and the reset rule', (
      tester,
    ) async {
      await pumpMascotScreen(
        tester,
        user: _testUser.copyWith(
          egg: EggModel(receivedAt: DateTime(2026), hatchingStreakDays: 3),
        ),
      );

      expect(find.byType(DrawnEgg), findsOneWidget);
      expect(
        find.text(
          'Log actions on 4 more days to hatch your egg. '
          'Miss a day and the count starts again.',
        ),
        findsOneWidget,
      );
      await disposeAndFlush(tester);
    });

    testWidgets('an egg with a missed day says the count started again', (
      tester,
    ) async {
      await pumpMascotScreen(
        tester,
        user: _testUser.copyWith(
          egg: EggModel(
            receivedAt: DateTime(2020),
            hatchingStreakDays: 3,
            lastHatchingActivityDate: DateTime(2020),
          ),
        ),
      );

      expect(
        find.text("You missed a day, so your egg's count started again."),
        findsOneWidget,
      );
      expect(find.text('Day 0/7'), findsOneWidget);
      await disposeAndFlush(tester);
    });

    testWidgets('tapping the rename icon reveals an editable field', (
      tester,
    ) async {
      await pumpMascotScreen(tester);

      expect(find.byType(TextField), findsNothing);

      await tester.tap(find.byIcon(Icons.edit));
      await tester.pump();

      expect(find.byType(TextField), findsOneWidget);

      await disposeAndFlush(tester);
    });

    testWidgets('a switch to another mascot closes the rename field', (
      tester,
    ) async {
      sizeViewport(tester, size: const Size(400, 2400));
      await warmSpeciesBundle(tester);
      final firestore = FakeFirebaseFirestore();
      final doc = firestore
          .collection(AppConstants.collectionUsers)
          .doc(_testUser.uid);
      await doc.set({
        ..._testUser.toJson(),
        AppConstants.fieldActiveMascotId: 'm1',
        AppConstants.fieldMascots: [
          for (final (id, name) in [('m1', 'Sprouty'), ('m2', 'Bud')])
            _testMascot.copyWith(id: id, name: name).toJson(),
        ],
      });
      await tester.pumpWidget(
        createTestWidget(
          firestore: firestore,
          overrides: [
            currentUserProvider.overrideWith(
              (_) =>
                  doc.snapshots().map((s) => AppUserModel.fromJson(s.data()!)),
            ),
          ],
          child: const MascotScreen(),
        ),
      );
      await pumpUntilFound(tester, find.text('Our Journey'));
      await tester.tap(find.byIcon(Icons.edit));
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'Rose');

      await tester.tap(find.text('Bud'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(FilledButton),
        ),
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect((await doc.get()).data()![AppConstants.fieldActiveMascotId], 'm2');
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Rose'), findsNothing);
      expect(find.text('Bud'), findsNWidgets(2));
      await disposeAndFlush(tester);
    });

    group('at a large text size', () {
      setUpAll(loadTestFonts);

      for (final locale in ['en', 'ja', 'es']) {
        for (final scale in [1.0, 1.5, 2.0, 3.0]) {
          testWidgets('fits in $locale at $scale', (tester) async {
            sizeViewport(tester, size: const Size(360, 8000));
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            await warmSpeciesBundle(tester);
            final mascot = _testMascot.copyWith(
              speciesId: 'coral',
              mascotLevel: 12,
            );
            await tester.pumpWidget(
              createTestWidget(
                locale: Locale(locale),
                theme: appTheme(Brightness.light),
                overrides: [
                  userOverride(_testUser),
                  activeMascotProvider.overrideWith(
                    (_) => Stream.value(mascot),
                  ),
                  allMascotsProvider.overrideWith(
                    (_) => Stream.value([
                      mascot,
                      mascot.copyWith(id: 'm2', mascotLevel: 100),
                    ]),
                  ),
                ],
                child: const MascotScreen(),
              ),
            );
            await pumpUntilFound(tester, find.byType(MascotStatsCard));
            expect(find.byType(EvolutionTimeline), findsOneWidget);
            expect(tester.takeException(), isNull);
            await disposeAndFlush(tester);
          });
        }
      }
    });
  });

  group('the collection', () {
    setUpAll(loadTestFonts);

    for (final MapEntry(key: name, value: scaler) in {
      '1.0': TextScaler.noScaling,
      '1.3': const TextScaler.linear(1.3),
      '2.0': const TextScaler.linear(2),
      'Android nonlinear 200%': const NonlinearScaler200(),
    }.entries) {
      testWidgets('its thumbnails and egg fit at $name', (tester) async {
        await warmSpeciesBundle(tester);
        await tester.pumpWidget(
          createTestWidget(
            scaffold: true,
            theme: appTheme(Brightness.light),
            overrides: [
              userOverride(
                _testUser.copyWith(
                  egg: EggModel(
                    receivedAt: DateTime(2026),
                    hatchingStreakDays: 2,
                  ),
                ),
              ),
            ],
            child: MediaQuery(
              data: MediaQueryData(textScaler: scaler),
              child: MascotCollectionSection(
                mascots: [
                  _testMascot,
                  _testMascot.copyWith(id: 'm2', name: 'Bud', mascotLevel: 100),
                ],
                activeMascotId: 'm1',
                hasEgg: true,
              ),
            ),
          ),
        );
        await pumpUntilFound(tester, find.text('Bud'));
        expect(tester.takeException(), isNull);
        await disposeAndFlush(tester);
      });
    }

    testWidgets('names the active one as selected, others as buttons', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await warmSpeciesBundle(tester);
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          overrides: [userOverride(_testUser)],
          child: MascotCollectionSection(
            mascots: [
              _testMascot,
              _testMascot.copyWith(id: 'm2', name: 'Bud'),
            ],
            activeMascotId: 'm1',
            hasEgg: false,
          ),
        ),
      );
      await pumpUntilFound(tester, find.text('Bud'));

      expect(
        tester.getSemantics(find.text('Sprouty')),
        isSemantics(isButton: false, isSelected: true),
      );
      expect(
        tester.getSemantics(find.text('Bud')),
        isSemantics(isButton: true, isSelected: false, hasTapAction: true),
      );
      await disposeAndFlush(tester);
      semantics.dispose();
    });
  });
}
