import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/helpers.dart';
import 'package:seed_app/features/actions/data/models/action_log_model.dart';
import 'package:seed_app/features/actions/presentation/providers/actions_providers.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/settings/data/models/user_settings_model.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/features/transport/transport.dart';
import 'package:seed_app/shared/domain/carbon_comparison.dart';
import 'package:seed_app/shared/providers/notification_providers.dart';
import 'package:seed_app/shared/services/fcm_service.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';
import 'package:seed_app/shared/widgets/comparison_widgets.dart';

import '../../../../helpers/test_helpers.dart';

const _testCar = TransportMode(
  id: 'test_car',
  group: 'car',
  nameEn: 'Test Car',
  nameJa: '',
  nameEs: '',
  gCo2ePerKm: 160,
  perVehicle: true,
  maxOccupants: 4,
);

const _testRail = TransportMode(
  id: 'test_rail',
  group: 'rail',
  nameEn: 'Test Rail',
  nameJa: '',
  nameEs: '',
  gCo2ePerKm: 35,
);

const _testModes = [_testCar, _testRail];

const _estimateNote =
    'Estimate derived from city locations. Edit it to match your route.';

// One degree of longitude at the equator is ~111.2 km straight-line.
const _cityA = City(name: 'Alphaville', cc: 'AA', lat: 0, lon: 0, mass: 'T');
const _cityB = City(name: 'Betatown', cc: 'BB', lat: 0, lon: 1, mass: 'T');
const _cityC = City(name: 'Gammaburg', cc: 'CC', lat: 0, lon: 0.5, mass: 'T');

final _bankedResult = ActionLogResult(
  actionLog: ActionLogModel(
    id: 'log',
    actionId: 'choice',
    actionName: 'Choice',
    category: 'transport',
    points: 1,
    co2Grams: 1,
    loggedAt: DateTime(2026),
  ),
  newLevel: 3,
  newStreakDays: 1,
  challengeCompleted: true,
);

class _BankedLog extends ActionLogNotifier {
  @override
  AsyncValue<ActionLogResult?> build() => AsyncValue.data(_bankedResult);
}

class _FakeChoiceLogger extends TransportChoiceLogger {
  @override
  Future<AsyncValue<void>?> logChoice({
    required String name,
    required int co2Grams,
    required Iterable<String> chosenIds,
    required Iterable<String> baselineIds,
  }) async => const AsyncValue.data(null);
}

class _MockFcmService extends Mock implements FCMService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final fcm = _MockFcmService();
  when(
    fcm.permissionStatus,
  ).thenAnswer((_) async => AuthorizationStatus.notDetermined);
  when(
    fcm.requestPermissions,
  ).thenAnswer((_) async => AuthorizationStatus.authorized);

  // Cities default to empty so the sheet holds exactly one TextField
  // (the distance); the prefill tests opt into a city list.
  Widget buildApp({
    List<City> cities = const [],
    Set<String> waterBlocked = const {},
    Locale? locale,
    ThemeData? theme,
    bool banked = false,
    GoRouter? router,
  }) => createTestWidget(
    router: router,
    locale: locale,
    theme: theme,
    overrides: [
      if (banked) ...[
        fcmServiceProvider.overrideWithValue(fcm),
        mascotCelebrationPendingProvider.overrideWithValue(false),
        userSettingsProvider.overrideWith(
          (_) => Stream.value(const UserSettingsModel()),
        ),
        actionLogProvider.overrideWith(_BankedLog.new),
        transportChoiceLoggerProvider.overrideWith(_FakeChoiceLogger.new),
      ],
      transportModesProvider.overrideWith((_) async => _testModes),
      transportCitiesProvider.overrideWith((_) async => cities),
      transportCityLinksProvider.overrideWith((_) async => const <CityLink>[]),
      transportWaterBlockedPairsProvider.overrideWith(
        (_) async => waterBlocked,
      ),
    ],
    child: const TransportCalculatorScreen(),
  );

  /// Opens the leg editor through the shipped path: the per-column
  /// "Add leg" button opens the mode picker, which opens the editor.
  Future<void> openSheet(
    WidgetTester tester,
    String modeName, {
    int column = 0,
  }) async {
    await tester.tap(find.text('Add leg').at(column));
    await tester.pumpAndSettle();
    await tester.tap(find.text(modeName).last);
    await tester.pumpAndSettle();
  }

  Future<void> addLeg(
    WidgetTester tester, {
    required String modeName,
    required String distance,
    int column = 0,
  }) async {
    await openSheet(tester, modeName, column: column);
    await tester.enterText(find.byType(TextField).last, distance);
    await tester.pumpAndSettle();
    // The column is known from the button, so the editor confirms
    // with a single Save.
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
  }

  group('TransportCalculatorScreen', () {
    testWidgets('starts with two empty columns and no verdict', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Option A'), findsOneWidget);
      expect(find.text('Option B'), findsOneWidget);
      expect(find.text('Tap Add leg to start this journey'), findsNWidgets(2));
      expect(find.text('Build both options to compare them'), findsOneWidget);
      expect(find.byType(OptionEntryCard), findsNothing);
    });

    testWidgets('the Add leg button adds a leg to its own column', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await addLeg(tester, modeName: 'Test Rail', distance: '100');

      expect(find.byType(OptionEntryCard), findsOneWidget);
      expect(find.text('100${unitSpace}km'), findsOneWidget);
      // Column A holds it, so B is still showing its hint.
      expect(find.text('Tap Add leg to start this journey'), findsOneWidget);

      final expected = TransportCalculator.journeyCo2eGrams(
        TransportCalculator.byId(_testModes),
        const [JourneyLeg(modeId: 'test_rail', distanceKm: 100)],
      );
      expect(
        find.textContaining(formatCO2Compact(expected.round(), 'en')),
        findsWidgets,
      );
    });

    testWidgets('per-vehicle modes get an occupancy stepper that divides', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await openSheet(tester, 'Test Car');
      await tester.enterText(find.byType(TextField).last, '100');
      await tester.pumpAndSettle();

      // 160 g/vehicle-km x 100 km = 16kg alone, halved by a second
      // passenger. The per-vehicle factor line never moves, so this
      // preview is the only place occupancy is visible.
      expect(find.text('This adds 16.0${unitSpace}kg CO2e'), findsOneWidget);
      await tester.tap(find.byTooltip('Add a person'));
      await tester.pumpAndSettle();
      expect(find.text('This adds 8.0${unitSpace}kg CO2e'), findsOneWidget);
    });

    testWidgets('per-passenger modes get no occupancy stepper', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await openSheet(tester, 'Test Rail');

      expect(find.byTooltip('Add a person'), findsNothing);
    });

    testWidgets('rejects negative and NaN distances', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await openSheet(tester, 'Test Rail');

      await tester.enterText(find.byType(TextField).last, 'NaN');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Enter a distance of more than 0 km'), findsOneWidget);
      expect(find.byType(OptionEntryCard), findsNothing);
    });

    testWidgets('rejects a distance of 0 km', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await addLeg(tester, modeName: 'Test Rail', distance: '0');

      expect(find.text('Enter a distance of more than 0 km'), findsOneWidget);
      expect(find.byType(OptionEntryCard), findsNothing);
    });

    testWidgets('editing a leg updates it in place', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await addLeg(tester, modeName: 'Test Rail', distance: '100');

      await tester.tap(find.byType(OptionEntryCard));
      await tester.pumpAndSettle();
      // Seeded with the stored value, then edited.
      expect(
        tester.widget<TextField>(find.byType(TextField).last).controller!.text,
        '100',
      );
      await tester.enterText(find.byType(TextField).last, '250');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.byType(OptionEntryCard), findsOneWidget);
      expect(find.text('250${unitSpace}km'), findsOneWidget);
    });

    testWidgets('removing a leg empties the column again', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await addLeg(tester, modeName: 'Test Rail', distance: '100');

      await tester.tap(find.byTooltip('Remove'));
      await tester.pumpAndSettle();

      expect(find.byType(OptionEntryCard), findsNothing);
      expect(find.text('Tap Add leg to start this journey'), findsNWidgets(2));
    });

    testWidgets('a journey can stack multiple legs in one column', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await addLeg(tester, modeName: 'Test Rail', distance: '400');
      await addLeg(tester, modeName: 'Test Rail', distance: '30');

      // Tokyo -> Osaka -> Kobe shape: two legs, one column.
      expect(find.byType(OptionEntryCard), findsNWidgets(2));
      final expected = TransportCalculator.journeyCo2eGrams(
        TransportCalculator.byId(_testModes),
        const [
          JourneyLeg(modeId: 'test_rail', distanceKm: 400),
          JourneyLeg(modeId: 'test_rail', distanceKm: 30),
        ],
      );
      expect(
        find.textContaining(formatCO2Compact(expected.round(), 'en')),
        findsWidgets,
      );
    });

    testWidgets('a banked saving says its points, the level and the fact', (
      tester,
    ) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const TransportCalculatorScreen(),
          ),
          GoRoute(
            path: appRoutes.dailyFact,
            builder: (_, _) => const Scaffold(body: Text('inbox')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(buildApp(banked: true, router: router));
      await tester.pumpAndSettle();
      // SeedApp keeps these settings alive.
      ProviderScope.containerOf(
        tester.element(find.byType(Scaffold).first),
      ).listen(userSettingsProvider, (_, _) {});
      await addLeg(tester, modeName: 'Test Rail', distance: '100');
      await addLeg(tester, modeName: 'Test Car', distance: '100', column: 1);

      const delta = 12500;
      final log = find.text(
        'Log Option A (Test Rail) as a choice I took today',
      );
      await tester.ensureVisible(log);
      await tester.tap(log);
      late VoidCallback closeCelebration;
      unawaited(
        showCelebrationOverlay(tester.element(log), (close) {
          closeCelebration = close;
          return const SizedBox.shrink();
        }),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(
        find.text(
          'Logged. You banked ${formatCO2Compact(delta, 'en')} CO2e and '
          'earned ${choicePoints(delta)} points.',
        ),
        findsOneWidget,
      );
      final reached = find.text('You reached Level 3!');
      await tester.pump(const Duration(seconds: 6));
      expect(reached, findsNothing);
      verifyNever(fcm.requestPermissions);
      closeCelebration();
      for (var i = 0; i < 20 && reached.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(reached, findsOneWidget);
      verify(fcm.requestPermissions).called(1);
      final seeFact = find.text("See today's eco-fact");
      for (var i = 0; i < 20 && seeFact.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      await tester.pumpAndSettle();
      await tester.tap(seeFact);
      await tester.pumpAndSettle();
      expect(find.text('inbox'), findsOneWidget);
    });

    testWidgets('both columns built shows the delta and the bank action', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await addLeg(tester, modeName: 'Test Rail', distance: '100');
      await addLeg(tester, modeName: 'Test Car', distance: '100', column: 1);

      // Rail 3.5kg vs car 16kg -> rail emits 12.5kg less (78% lower).
      expect(find.text('Build both options to compare them'), findsNothing);
      expect(find.textContaining('emits'), findsOneWidget);
      expect(
        find.textContaining('less than Option B (Test Car)'),
        findsOneWidget,
      );
      expect(
        find.text('Log Option A (Test Rail) as a choice I took today'),
        findsOneWidget,
      );
      expect(find.textContaining('less than Test Car'), findsNothing);
    });

    testWidgets('equal journeys show no saving and no bank action', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await addLeg(tester, modeName: 'Test Rail', distance: '100');
      await addLeg(tester, modeName: 'Test Rail', distance: '100', column: 1);

      expect(find.textContaining('same emissions'), findsOneWidget);
      expect(find.textContaining('as a choice I took today'), findsNothing);
    });

    testWidgets('a small gap between two modes gets no winner', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      // 160 g x 10 km = 1600 g against 35 g x 50 km = 1750 g: 8.6% apart.
      await addLeg(tester, modeName: 'Test Car', distance: '10');
      await addLeg(tester, modeName: 'Test Rail', distance: '50', column: 1);

      expect(find.byType(NoVerdictPanel), findsOneWidget);
      expect(
        tester
            .widget<ComparisonScaffold>(find.byType(ComparisonScaffold))
            .bestIndex,
        isNull,
      );
      expect(
        find.text(
          lookupAppLocalizations(
            const Locale('en'),
          ).transportDifferentLengthsNote,
        ),
        findsOneWidget,
      );
      expect(find.textContaining('less than'), findsNothing);
      expect(find.textContaining('as a choice I took today'), findsNothing);
    });

    testWidgets('two identical journeys get no crown', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await addLeg(tester, modeName: 'Test Rail', distance: '100');
      await addLeg(tester, modeName: 'Test Rail', distance: '100', column: 1);

      expect(
        tester
            .widget<ComparisonScaffold>(find.byType(ComparisonScaffold))
            .bestIndex,
        isNull,
      );
    });

    testWidgets('a small gap on one mode still names the winner', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await addLeg(tester, modeName: 'Test Rail', distance: '100');
      await addLeg(tester, modeName: 'Test Rail', distance: '110', column: 1);

      expect(find.byType(NoVerdictPanel), findsNothing);
      expect(
        find.text('Log Option A (Test Rail) as a choice I took today'),
        findsOneWidget,
      );
    });

    testWidgets('journeys of very different length get a note', (tester) async {
      final note = lookupAppLocalizations(
        const Locale('en'),
      ).transportDifferentLengthsNote;
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await addLeg(tester, modeName: 'Test Rail', distance: '10');
      await addLeg(tester, modeName: 'Test Car', distance: '20', column: 1);
      expect(find.text(note), findsNothing);

      await tester.tap(find.byType(OptionEntryCard).last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, '30');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text(note), findsOneWidget);
    });

    testWidgets('a CO2e total links to a definition of the unit', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(Co2eAmount).first,
          matching: find.byType(Text),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('What is CO2e?'), findsOneWidget);
      expect(
        find.textContaining('counts methane and other greenhouse gases'),
        findsOneWidget,
      );
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.text('What is CO2e?'), findsNothing);
    });

    testWidgets('a per-leg city pair prefills an editable estimate', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp(cities: const [_cityA, _cityB]));
      await tester.pumpAndSettle();
      await openSheet(tester, 'Test Rail');

      // The sheet carries the only From/To now -- the screen-level
      // pair is gone -- so each leg is estimated from its own
      // endpoints. Fields in the sheet: From, To, then distance.
      await tester.enterText(find.byType(TextField).at(0), 'Alpha');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alphaville, AA').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(1), 'Beta');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Betatown, BB').last);
      await tester.pumpAndSettle();

      expect(find.text(_estimateNote), findsOneWidget);
      final text = tester
          .widget<TextField>(find.byType(TextField).last)
          .controller!
          .text;
      expect(double.parse(text), closeTo(111.2 * 1.3, 3));

      // Clearing the field to type must not bring the estimate back.
      await tester.enterText(find.byType(TextField).last, '');
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).last).controller!.text,
        isEmpty,
      );
    });

    testWidgets('a built column seeds the other, chaining to its destination', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp(cities: const [_cityA, _cityB, _cityC]));
      await tester.pumpAndSettle();

      // Column A: Alphaville -> Betatown, distance from the estimate.
      await openSheet(tester, 'Test Rail');
      await tester.enterText(find.byType(TextField).at(0), 'Alpha');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alphaville, AA').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(1), 'Beta');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Betatown, BB').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      // Column B opens pre-seeded with A's whole trip, estimate and all.
      await openSheet(tester, 'Test Rail', column: 1);
      expect(find.text('Alphaville, AA'), findsOneWidget);
      expect(find.text('Betatown, BB'), findsOneWidget);
      expect(find.text(_estimateNote), findsOneWidget);

      // B detours to Gammaburg instead.
      await tester.enterText(find.byType(TextField).at(1), 'Gamma');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gammaburg, CC').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      // The next leg in B continues from the detour toward A's end.
      await openSheet(tester, 'Test Rail', column: 1);
      expect(find.text('Gammaburg, CC'), findsOneWidget);
      expect(find.text('Betatown, BB'), findsOneWidget);
    });

    testWidgets('a completed journey stops suggesting its own destination', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp(cities: const [_cityA, _cityB]));
      await tester.pumpAndSettle();

      // Column A: Alphaville -> Betatown.
      await openSheet(tester, 'Test Rail');
      await tester.enterText(find.byType(TextField).at(0), 'Alpha');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alphaville, AA').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(1), 'Beta');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Betatown, BB').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      // Column B accepts the seeded trip as-is, reaching A's end.
      await openSheet(tester, 'Test Rail', column: 1);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      // B's next leg starts at Betatown, but the To seed is suppressed:
      // a Betatown -> Betatown suggestion would be vacuous. One match
      // means the From field only; a second would be the regression.
      await openSheet(tester, 'Test Rail', column: 1);
      expect(find.text('Betatown, BB'), findsOneWidget);
      expect(find.text('Alphaville, AA'), findsNothing);
    });

    testWidgets('the reference journey is never pulled toward a detour', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp(cities: const [_cityA, _cityB, _cityC]));
      await tester.pumpAndSettle();

      // Column A defines the trip: Alphaville -> Betatown.
      await openSheet(tester, 'Test Rail');
      await tester.enterText(find.byType(TextField).at(0), 'Alpha');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alphaville, AA').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(1), 'Beta');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Betatown, BB').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      // Column B detours: Alphaville -> Gammaburg.
      await openSheet(tester, 'Test Rail', column: 1);
      await tester.enterText(find.byType(TextField).at(1), 'Gamma');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gammaburg, CC').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      // Adding another leg to A (the reference) chains from its own
      // end but gets NO destination seed: Gammaburg is B's stop, not a
      // destination, and A's end is the trip's destination already.
      await openSheet(tester, 'Test Rail');
      expect(find.text('Betatown, BB'), findsOneWidget);
      expect(find.text('Gammaburg, CC'), findsNothing);
      expect(find.text('Alphaville, AA'), findsNothing);
    });

    /// The seeding state is a shadow of the journey's endpoints that
    /// the legs themselves cannot carry (JourneyLeg holds no cities),
    /// so remove and edit have to maintain it. Before they did, a
    /// deleted journey went on seeding whole trips into a column the
    /// user could see was empty.
    Future<void> buildLeg(
      WidgetTester tester, {
      required String from,
      required String to,
      int column = 0,
    }) async {
      await openSheet(tester, 'Test Rail', column: column);
      await tester.enterText(find.byType(TextField).at(0), from.split(',')[0]);
      await tester.pumpAndSettle();
      await tester.tap(find.text(from).last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(1), to.split(',')[0]);
      await tester.pumpAndSettle();
      await tester.tap(find.text(to).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
    }

    List<String> seededFields(WidgetTester tester) => tester
        .widgetList<EditableText>(find.byType(EditableText))
        .map((w) => w.controller.text)
        .toList();

    testWidgets('deleting the reference journey stops it seeding the other', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp(cities: const [_cityA, _cityB, _cityC]));
      await tester.pumpAndSettle();
      await buildLeg(tester, from: 'Alphaville, AA', to: 'Betatown, BB');

      await tester.tap(find.byTooltip('Remove').first);
      await tester.pumpAndSettle();
      expect(find.byType(OptionEntryCard), findsNothing);

      // The screen shows two empty columns, so the editor must not
      // offer the deleted trip back, distance estimate and all.
      await openSheet(tester, 'Test Rail', column: 1);
      expect(seededFields(tester), ['', '', '']);
    });

    testWidgets('deleting a journey clears its own column seed too', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp(cities: const [_cityA, _cityB]));
      await tester.pumpAndSettle();
      await buildLeg(tester, from: 'Alphaville, AA', to: 'Betatown, BB');

      await tester.tap(find.byTooltip('Remove').first);
      await tester.pumpAndSettle();

      // A fresh journey must not start at the destination of a leg
      // the user deleted.
      await openSheet(tester, 'Test Rail');
      expect(seededFields(tester), ['', '', '']);
    });

    testWidgets('deleting only the last leg keeps the origin seed', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp(cities: const [_cityA, _cityB, _cityC]));
      await tester.pumpAndSettle();
      await buildLeg(tester, from: 'Alphaville, AA', to: 'Gammaburg, CC');
      await buildLeg(tester, from: 'Gammaburg, CC', to: 'Betatown, BB');

      // Drop the second leg: the journey still starts at Alphaville,
      // so B keeps that origin seed and loses only the destination.
      await tester.tap(find.byTooltip('Remove').last);
      await tester.pumpAndSettle();
      await openSheet(tester, 'Test Rail', column: 1);
      expect(seededFields(tester).first, 'Alphaville, AA');
      expect(seededFields(tester)[1], 'Gammaburg, CC');
    });

    testWidgets('opening the editor keeps the leg it is editing intact', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp(cities: const [_cityA, _cityB]));
      await tester.pumpAndSettle();
      await buildLeg(tester, from: 'Alphaville, AA', to: 'Betatown, BB');

      // Seeding the column's last stop here rewrote the origin of the
      // very leg being edited: it opened on Betatown -> Betatown.
      await tester.tap(find.text('Test Rail').first);
      await tester.pumpAndSettle();
      expect(seededFields(tester).first, 'Alphaville, AA');
      expect(seededFields(tester)[1], 'Betatown, BB');
    });

    testWidgets('editing a destination moves the seed with it', (tester) async {
      await tester.pumpWidget(buildApp(cities: const [_cityA, _cityB, _cityC]));
      await tester.pumpAndSettle();
      await buildLeg(tester, from: 'Alphaville, AA', to: 'Betatown, BB');

      // Re-aim the leg at Gammaburg.
      await tester.tap(find.text('Test Rail').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(1), 'Gamma');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gammaburg, CC').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      // B chases the edited end, not the one it used to have.
      await openSheet(tester, 'Test Rail', column: 1);
      expect(seededFields(tester)[1], 'Gammaburg, CC');
    });

    testWidgets('a journey that outlived the screen is still editable', (
      tester,
    ) async {
      // journeyOptionsProvider is keepAlive and the screen's state is
      // not, so returning finds legs whose cities were never recorded.
      // Indexing them threw RangeError on the first tap to edit.
      final container = ProviderContainer(
        overrides: [
          transportModesProvider.overrideWith((_) async => _testModes),
          transportCitiesProvider.overrideWith(
            (_) async => const [_cityA, _cityB],
          ),
          transportCityLinksProvider.overrideWith(
            (_) async => const <CityLink>[],
          ),
          transportWaterBlockedPairsProvider.overrideWith(
            (_) async => const <String>{},
          ),
        ],
      );
      addTearDown(container.dispose);

      Widget host(Widget child) => UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: child,
        ),
      );

      await tester.pumpWidget(host(const TransportCalculatorScreen()));
      await tester.pumpAndSettle();
      await buildLeg(tester, from: 'Alphaville, AA', to: 'Betatown, BB');

      await tester.pumpWidget(host(const Scaffold(body: Text('elsewhere'))));
      await tester.pumpAndSettle();
      await tester.pumpWidget(host(const TransportCalculatorScreen()));
      await tester.pumpAndSettle();
      expect(find.byType(OptionEntryCard), findsOneWidget);

      await tester.tap(find.text('Test Rail').first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // The cities are gone with the old state, so the sheet seeds
      // nothing rather than guessing.
      expect(seededFields(tester).first, isEmpty);
    });

    testWidgets('a pair with no estimate reads Unknown until tapped', (
      tester,
    ) async {
      // Water-blocked, so the ground kind is withheld (the
      // Helsinki-Tallinn case): the field must say so rather than sit
      // blank and indistinguishable from no pair at all.
      await tester.pumpWidget(
        buildApp(
          cities: const [_cityA, _cityB],
          waterBlocked: {cityPairKey(_cityA, _cityB)},
        ),
      );
      await tester.pumpAndSettle();
      await openSheet(tester, 'Test Rail');

      await tester.enterText(find.byType(TextField).at(0), 'Alpha');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alphaville, AA').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(1), 'Beta');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Betatown, BB').last);
      await tester.pumpAndSettle();

      expect(find.text('Unknown'), findsOneWidget);
      expect(find.text(_estimateNote), findsNothing);
      expect(
        tester.widget<TextField>(find.byType(TextField).last).controller!.text,
        isEmpty,
      );

      await tester.tap(find.byType(TextField).last);
      await tester.pumpAndSettle();
      expect(find.text('Unknown'), findsNothing);
    });
  });

  stressWidthLayoutTests(
    (locale, theme) => buildApp(locale: locale, theme: theme),
  );
}
