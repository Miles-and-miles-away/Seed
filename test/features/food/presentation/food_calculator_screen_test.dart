import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/core/utils/helpers.dart';
import 'package:seed_app/features/food/food.dart';
import 'package:seed_app/shared/widgets/comparison_widgets.dart';

import '../../../helpers/test_helpers.dart';

const _beef = FoodItem(
  id: 'beef',
  group: 'meat',
  nameEn: 'Beef',
  nameJa: '',
  nameEs: '',
  kgCo2ePerKg: 99.48,
);

const _beans = FoodItem(
  id: 'beans',
  group: 'plant_protein',
  nameEn: 'Beans',
  nameJa: '',
  nameEs: '',
  kgCo2ePerKg: 1.79,
);

const _tierTwoBeef = FoodItem(
  id: 'tier_two_beef',
  group: 'meat',
  nameEn: 'Farm beef',
  nameJa: '',
  nameEs: '',
  kgCo2ePerKg: 60,
  sourceTier: 2,
);

const _milkChocolate = FoodItem(
  id: 'milk_chocolate',
  group: 'treats',
  nameEn: 'Milk chocolate',
  nameJa: '',
  nameEs: '',
  kgCo2ePerKg: 19.35,
);

const _darkChocolate = FoodItem(
  id: 'dark_chocolate',
  group: 'treats',
  nameEn: 'Dark chocolate',
  nameJa: '',
  nameEs: '',
  kgCo2ePerKg: 46.65,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget buildApp({Locale? locale, ThemeData? theme}) => createTestWidget(
    locale: locale,
    theme: theme,
    overrides: [
      foodItemsProvider.overrideWith(
        (_) async => const [
          _beef,
          _beans,
          _tierTwoBeef,
          _milkChocolate,
          _darkChocolate,
        ],
      ),
    ],
    child: const FoodCalculatorScreen(),
  );

  /// Adds an ingredient through the shipped path: the per-column
  /// "Add ingredient" button opens the picker, and because the column
  /// is already known the editor confirms with a single Save.
  Future<void> addIngredient(
    WidgetTester tester, {
    required String itemName,
    required String grams,
    int column = 0,
    bool search = false,
  }) async {
    await tester.tap(find.text('Add ingredient').at(column));
    await tester.pumpAndSettle();
    if (search) {
      await tester.enterText(find.byType(TextField).last, itemName);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text(itemName).last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, grams);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
  }

  group('FoodCalculatorScreen', () {
    testWidgets('starts with two empty columns and no verdict', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Option A'), findsOneWidget);
      expect(find.text('Option B'), findsOneWidget);
      expect(find.text('Build both options to compare them'), findsOneWidget);
      expect(find.byType(OptionEntryCard), findsNothing);
    });

    testWidgets('builds a multi-ingredient meal in one column', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await addIngredient(tester, itemName: 'Beans', grams: '150');
      await addIngredient(tester, itemName: 'Beef', grams: '50');

      expect(find.byType(OptionEntryCard), findsNWidgets(2));
      expect(find.text('150${unitSpace}g'), findsOneWidget);
      expect(find.text('50${unitSpace}g'), findsOneWidget);
    });

    testWidgets('both columns built shows the delta and the bank action', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await addIngredient(tester, itemName: 'Beans', grams: '200');
      await addIngredient(tester, itemName: 'Beef', grams: '200', column: 1);

      // The summary names the columns, not one ingredient from inside
      // them -- naming the dominant item read as an arbitrary pick.
      expect(find.text('Build both options to compare them'), findsNothing);
      expect(find.textContaining('less than Option B'), findsOneWidget);
      expect(
        find.text('Log Option A as a choice I took today'),
        findsOneWidget,
      );
      expect(find.textContaining('less than Beef'), findsNothing);
    });

    testWidgets('a meal of only 0 g ingredients is not built', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await addIngredient(tester, itemName: 'Beans', grams: '0');
      await addIngredient(tester, itemName: 'Beef', grams: '200', column: 1);

      expect(find.text('Build both options to compare them'), findsOneWidget);
      expect(find.textContaining('as a choice I took today'), findsNothing);
    });

    testWidgets('a sub-20% gap gets no verdict and no bank action', (
      tester,
    ) async {
      // Same item both sides, 200 g vs 220 g: a real 9.1% delta that
      // the gate must refuse to call (the comparative-copy rule,
      // PDR_FOOD_CALCULATOR.md
      // rule 4). Before the gate this shipped a verdict and a reward.
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await addIngredient(tester, itemName: 'Beans', grams: '200');
      await addIngredient(tester, itemName: 'Beans', grams: '220', column: 1);

      expect(find.textContaining('too close to call'), findsOneWidget);
      expect(find.textContaining('less than'), findsNothing);
      expect(find.text('Log Option A as a choice I took today'), findsNothing);
    });

    testWidgets('identical meals say too close, not build both', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await addIngredient(tester, itemName: 'Beans', grams: '200');
      await addIngredient(tester, itemName: 'Beans', grams: '200', column: 1);

      expect(find.text('Build both options to compare them'), findsNothing);
      expect(find.textContaining('too close to call'), findsOneWidget);
    });

    testWidgets('a cross-source block does not cite the 20% bar', (
      tester,
    ) async {
      // 6 g against 10 g: a 40% gap under the 50% cross-source floor.
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await addIngredient(tester, itemName: 'Farm beef', grams: '0.1');
      await addIngredient(tester, itemName: 'Beef', grams: '0.1', column: 1);

      expect(find.textContaining('20%'), findsNothing);
      expect(find.text('Not a big enough difference to log'), findsOneWidget);
    });

    testWidgets('the chocolate pair explains itself, not a small gap', (
      tester,
    ) async {
      // 100 g dark against 2 g milk is a 99% gap, so the too-close
      // copy would be false here.
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await addIngredient(
        tester,
        itemName: 'Milk chocolate',
        grams: '2',
        search: true,
      );
      await addIngredient(
        tester,
        itemName: 'Dark chocolate',
        grams: '100',
        column: 1,
        search: true,
      );

      expect(find.text('Not a big enough difference to log'), findsNothing);
      expect(
        find.text('No winner between these two chocolates'),
        findsOneWidget,
      );
      await tester.tap(find.text('Why is there no result?'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('two to three times about cocoa itself'),
        findsOneWidget,
      );
      expect(find.textContaining('within'), findsNothing);
    });

    testWidgets('removing an ingredient empties the column again', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await addIngredient(tester, itemName: 'Beans', grams: '150');

      await tester.tap(find.byTooltip('Remove'));
      await tester.pumpAndSettle();
      expect(find.byType(OptionEntryCard), findsNothing);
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
    });
  });

  stressWidthLayoutTests(
    (locale, theme) => buildApp(locale: locale, theme: theme),
  );
}
