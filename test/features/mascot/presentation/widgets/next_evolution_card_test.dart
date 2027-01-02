import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/core/utils/helpers.dart';
import 'package:seed_app/features/mascot/data/models/evolution_stage_model.dart';
import 'package:seed_app/features/mascot/presentation/widgets/next_evolution_card.dart';

import '../../../../helpers/test_helpers.dart';

void main() {
  testWidgets('the bar follows the points, not the level number', (
    tester,
  ) async {
    await tester.pumpWidget(
      createTestWidget(
        scaffold: true,
        child: NextEvolutionCard(
          nextStage: const EvolutionStageModel(
            level: 10,
            assetPath: '',
            nameEn: 'Tree',
            nameJa: '',
          ),
          mascotLevel: 5,
          mascotPoints: calculatePointsForLevel(5),
        ),
      ),
    );

    final bar = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(bar.value, calculatePointsForLevel(5) / calculatePointsForLevel(10));
    expect(bar.value, isNot(0.5));
  });
}
