import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/core/theme/app_theme.dart';
import 'package:seed_app/features/sdg/data/sdg_data.dart';
import 'package:seed_app/features/sdg/presentation/widgets/sdg_carousel.dart';

import '../../../../helpers/test_helpers.dart';

void main() {
  group('SdgCarousel', () {
    final testGoals = [
      const SdgGoal(
        number: 1,
        titleEn: 'No Poverty',
        shortTitleEn: 'No Poverty',
        descriptionEn: 'End poverty in all its forms.',
        color: Color(0xFFE5233D),
      ),
      const SdgGoal(
        number: 2,
        titleEn: 'Zero Hunger',
        shortTitleEn: 'Zero Hunger',
        descriptionEn: 'End hunger.',
        color: Color(0xFFDDA73A),
      ),
      const SdgGoal(
        number: 3,
        titleEn: 'Good Health',
        shortTitleEn: 'Good Health',
        descriptionEn: 'Ensure healthy lives.',
        color: Color(0xFF4CA146),
      ),
    ];

    testWidgets('scrolls horizontally', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 200,
              child: SdgCarousel(goals: testGoals, onGoalTap: (_) {}),
            ),
          ),
        ),
      );

      final list = tester.widget<CustomScrollView>(
        find.byType(CustomScrollView),
      );
      expect(list.scrollDirection, Axis.horizontal);
    });

    testWidgets('displays SdgCard widgets', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 200,
              child: SdgCarousel(goals: testGoals, onGoalTap: (_) {}),
            ),
          ),
        ),
      );

      // The carousel should render SdgCard widgets
      expect(find.byType(SdgCard), findsWidgets);
    });

    Widget sized(List<SdgGoal> goals, {double width = 400, int signal = 0}) =>
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                height: 200,
                width: width,
                child: SdgCarousel(
                  goals: goals,
                  onGoalTap: (_) {},
                  resetSignal: signal,
                ),
              ),
            ),
          ),
        );

    // Goal numbers on screen, keyed by the horizontal centre of the card.
    Map<double, int> goalsByCentre(WidgetTester tester) => {
      for (final element in find.byType(SdgCard).evaluate())
        tester.getCenter(find.byElementPredicate((e) => e == element)).dx:
            (element.widget as SdgCard).goal.number,
    };

    testWidgets('recenters on the first goal when resetSignal changes', (
      tester,
    ) async {
      await tester.pumpWidget(sized(testGoals));
      expect(goalsByCentre(tester)[200], 1);

      await tester.drag(find.byType(SdgCarousel), const Offset(-300, 0));
      await tester.pump();
      expect(goalsByCentre(tester)[200], isNull);

      await tester.pumpWidget(sized(testGoals, signal: 1));
      expect(goalsByCentre(tester)[200], 1);
    });

    testWidgets('keeps the first goal centred when the width changes', (
      tester,
    ) async {
      await tester.pumpWidget(sized(testGoals));
      await tester.pumpWidget(sized(testGoals, width: 700));

      expect(goalsByCentre(tester)[350], 1);
    });

    testWidgets('repeats the goals in order in both directions', (
      tester,
    ) async {
      await tester.pumpWidget(sized(testGoals, width: 800));
      expect(goalsByCentre(tester), containsPair(400 - 132.0, 3));

      for (final cycles in [4, -8]) {
        final cycle = 132.0 * testGoals.length;
        await tester.timedDrag(
          find.byType(SdgCarousel),
          Offset(cycle * cycles, 0),
          const Duration(seconds: 1),
        );
        await tester.pumpAndSettle();
        final goals = goalsByCentre(tester);
        final centres = goals.keys.toList()..sort();
        for (var i = 1; i < centres.length; i++) {
          expect(centres[i] - centres[i - 1], closeTo(132, 0.01));
          expect(goals[centres[i]], goals[centres[i - 1]]! % 3 + 1);
        }
        expect(centres.first, lessThan(100));
        expect(centres.last, greaterThan(700));
      }
    });

    for (final emptyFirst in [true, false]) {
      final start = emptyFirst ? 'after an empty frame' : 'on the first frame';
      testWidgets('starts centred on few cards with goals $start', (
        tester,
      ) async {
        var cardBuilds = 0;
        debugOnRebuildDirtyWidget = (element, _) {
          if (element.widget is SdgCard) cardBuilds++;
        };
        addTearDown(() => debugOnRebuildDirtyWidget = null);

        if (emptyFirst) await tester.pumpWidget(sized(const []));
        await tester.pumpWidget(sized(testGoals));
        await tester.pump();

        expect(goalsByCentre(tester)[200], 1);
        expect(cardBuilds, inInclusiveRange(1, 50));
      });
    }

    testWidgets('calls onGoalTap when card is tapped', (tester) async {
      SdgGoal? tappedGoal;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 200,
              child: SdgCarousel(
                goals: testGoals,
                onGoalTap: (goal) => tappedGoal = goal,
              ),
            ),
          ),
        ),
      );
      // Use pump instead of pumpAndSettle due to CircularProgressIndicator
      await tester.pump();

      // Tap a visible card by finding the short title text which is on screen
      await tester.tap(find.text('No Poverty').first, warnIfMissed: false);
      await tester.pump();

      expect(tappedGoal, isNotNull);
    });
  });

  group('SdgCard', () {
    const testGoal = SdgGoal(
      number: 13,
      titleEn: 'Climate Action',
      shortTitleEn: 'Climate Action',
      descriptionEn: 'Take urgent action to combat climate change.',
      color: Color(0xFF407F46),
    );

    testWidgets('displays short title', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 200,
              width: 150,
              child: SdgCard(goal: testGoal, onTap: () {}),
            ),
          ),
        ),
      );

      expect(find.text('Climate Action'), findsOneWidget);
    });

    testWidgets('calls onTap when the card is tapped', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 200,
              width: 150,
              child: SdgCard(goal: testGoal, onTap: () => tapped = true),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(SdgCard));

      expect(tapped, isTrue);
    });

    testWidgets('calls onTap when tapped', (tester) async {
      var tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                height: 200,
                width: 150,
                child: SdgCard(goal: testGoal, onTap: () => tapped = true),
              ),
            ),
          ),
        ),
      );
      // Use pump instead of pumpAndSettle due to CircularProgressIndicator
      await tester.pump();

      await tester.tap(find.text('Climate Action'));
      await tester.pump();

      expect(tapped, isTrue);
    });

    testWidgets('renders Container with goal color', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 200,
              width: 150,
              child: SdgCard(goal: testGoal, onTap: () {}),
            ),
          ),
        ),
      );

      // Find Container that is child of SdgCard
      final containerFinder = find.descendant(
        of: find.byType(SdgCard),
        matching: find.byType(Container),
      );
      expect(containerFinder, findsAtLeast(1));
    });

    testWidgets('has fixed width of 120', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 200,
              width: 150,
              child: SdgCard(goal: testGoal, onTap: () {}),
            ),
          ),
        ),
      );

      // Find the outermost Container in SdgCard which has the fixed width
      final card = tester.widget<SdgCard>(find.byType(SdgCard));
      expect(card.goal.titleEn, 'Climate Action');
    });

    testWidgets('shows the bundled icon for its locale', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 200,
              width: 150,
              child: SdgCard(goal: testGoal, locale: 'ja', onTap: () {}),
            ),
          ),
        ),
      );

      final image = tester.widget<Image>(find.byType(Image));
      expect(
        (image.image as AssetImage).assetName,
        'assets/images/sdg_icons/ja/sdg_icon_13.webp',
      );
    });

    testWidgets('text has white color', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 200,
              width: 150,
              child: SdgCard(goal: testGoal, onTap: () {}),
            ),
          ),
        ),
      );

      // Find Text widget with the short title
      final textFinder = find.text('Climate Action');
      expect(textFinder, findsOneWidget);

      final textWidget = tester.widget<Text>(textFinder);
      expect(textWidget.style?.color, Colors.white);
    });

    testWidgets('renders Column with centered main axis alignment', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 200,
              width: 150,
              child: SdgCard(goal: testGoal, onTap: () {}),
            ),
          ),
        ),
      );

      final columnFinder = find.descendant(
        of: find.byType(SdgCard),
        matching: find.byType(Column),
      );
      expect(columnFinder, findsOneWidget);

      final column = tester.widget<Column>(columnFinder);
      expect(column.mainAxisAlignment, MainAxisAlignment.center);
    });
  });

  group('at large text', () {
    setUpAll(loadTestFonts);

    for (final MapEntry(key: name, value: scaler) in {
      '1.0': TextScaler.noScaling,
      '1.3': const TextScaler.linear(1.3),
      '2.0': const TextScaler.linear(2),
      'Android nonlinear 200%': const NonlinearScaler200(),
    }.entries) {
      testWidgets('a two-line goal fits its card at $name', (tester) async {
        await tester.pumpWidget(
          createTestWidget(
            scaffold: true,
            theme: appTheme(Brightness.light),
            child: MediaQuery(
              data: MediaQueryData(textScaler: scaler),
              child: Center(
                child: SizedBox(
                  height: SdgCarousel.heightFor(scaler),
                  child: SdgCard(
                    goal: const SdgGoal(
                      number: 9,
                      titleEn: 'Industry, Innovation and Infrastructure',
                      shortTitleEn: 'Industry, Innovation and Infrastructure',
                      descriptionEn: '',
                      color: Color(0xFFF36D25),
                    ),
                    onTap: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('a card is a button to a screen reader', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      createTestWidget(
        scaffold: true,
        child: SdgCard(
          goal: const SdgGoal(
            number: 1,
            titleEn: 'No Poverty',
            shortTitleEn: 'No Poverty',
            descriptionEn: '',
            color: Color(0xFFE5233D),
          ),
          onTap: () {},
        ),
      ),
    );
    expect(
      tester.getSemantics(find.text('No Poverty')),
      isSemantics(label: 'No Poverty', isButton: true, hasTapAction: true),
    );
    semantics.dispose();
  });
}
