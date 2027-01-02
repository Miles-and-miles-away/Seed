import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/features/food/data/models/food_item_model.dart';
import 'package:seed_app/features/food/presentation/widgets/food_science_sheet.dart';

import '../../../helpers/test_helpers.dart';

const _okra = FoodItem(
  id: 'okra',
  group: 'vegetables',
  nameEn: 'Okra',
  nameJa: 'オクラ',
  nameEs: 'Okra',
  kgCo2ePerKg: 1,
  about: 'Okra is a seed pod.',
  aboutJa: 'オクラは種のさやです。',
);

void main() {
  for (final (language, note) in [
    ('en', 'Okra is a seed pod.'),
    ('ja', 'オクラは種のさやです。'),
  ]) {
    testWidgets('the sheet introduces the food in $language', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          scaffold: true,
          locale: Locale(language),
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => showFoodScienceSheet(
                context,
                item: _okra,
                languageCode: language,
              ),
              child: const Text('info'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('info'));
      await tester.pumpAndSettle();

      expect(find.textContaining(note), findsOneWidget);
    });
  }
}
