import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/core/utils/date_helpers.dart';
import 'package:seed_app/core/utils/helpers.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/features/mascot/data/mascot_species_loader.dart';
import 'package:seed_app/features/mascot/data/models/egg_model.dart';
import 'package:seed_app/features/mascot/data/models/mascot_model.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot_painter.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/mascot/presentation/screens/mascot_screen.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_display.dart';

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
  // The real mascotSpeciesDataProvider loads bundled assets so the species
  // ("seed") resolves and the screen renders past its loading spinner.
  final mascotOverrides = [
    activeMascotProvider.overrideWith((_) => Stream.value(_testMascot)),
    allMascotsProvider.overrideWith((_) => Stream.value([_testMascot])),
  ];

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
    Garden garden = const {},
  }) async {
    sizeViewport(tester);
    await warmSpeciesBundle(tester);
    await tester.pumpWidget(
      createTestWidget(
        overrides: [
          userOverride(user),
          gardenProvider.overrideWithValue(AsyncData(garden)),
          ...mascotOverrides,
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

    testWidgets('renders the Our Journey section and mascot name', (
      tester,
    ) async {
      await pumpMascotScreen(tester);

      expect(find.text('Our Journey'), findsOneWidget);
      expect(find.text('Sprouty'), findsNWidgets(2));

      await disposeAndFlush(tester);
    });

    testWidgets('the garden card counts the plants that can get water', (
      tester,
    ) async {
      const GardenPlant thirsty = (
        kind: PlantKind.lavender,
        waterings: 1,
        lastWatered: '2020-01-01',
      );
      await pumpMascotScreen(
        tester,
        garden: {
          (x: 1, y: 1): thirsty,
          (x: 3, y: 1): thirsty,
          (x: 5, y: 1): (
            kind: PlantKind.sunflower,
            waterings: 1,
            lastWatered: formatDateKey(DateTime.now()),
          ),
        },
      );
      expect(find.text('Garden'), findsOneWidget);
      expect(find.text('2 plants are ready for water'), findsOneWidget);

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

    testWidgets('an egg shows the days left and the reset rule', (
      tester,
    ) async {
      await pumpMascotScreen(
        tester,
        user: _testUser.copyWith(
          egg: EggModel(receivedAt: DateTime(2026), hatchingStreakDays: 12),
        ),
      );

      expect(find.byIcon(Icons.egg_outlined), findsOneWidget);
      expect(
        find.text(
          'Log actions on 18 more days to hatch your egg. '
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
            hatchingStreakDays: 12,
            lastHatchingActivityDate: DateTime(2020),
          ),
        ),
      );

      expect(
        find.text("You missed a day, so your egg's count started again."),
        findsOneWidget,
      );
      expect(find.text('Day 0/30'), findsOneWidget);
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
  });
}
