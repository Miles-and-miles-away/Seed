import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/mascot/data/models/egg_model.dart';
import 'package:seed_app/features/mascot/presentation/drawn/reveal_effects.dart';
import 'package:seed_app/features/mascot/presentation/widgets/egg_progress_widget.dart';

import '../../../../helpers/test_helpers.dart';

Widget _wrap(AppUserModel? user) => createTestWidget(
  overrides: [userOverride(user)],
  scaffold: true,
  child: const Center(
    child: SizedBox(
      width: 120,
      height: 140,
      child: EggProgressWidget(size: 100),
    ),
  ),
);

void main() {
  testWidgets('renders nothing when there is no egg', (tester) async {
    await tester.pumpWidget(_wrap(const AppUserModel(uid: 'u', email: 'e')));
    await tester.pump();

    // SizedBox.shrink has a fixed layout; no circular progress should render.
    expect(find.byType(DrawnEgg), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('renders egg icon and progress ring when egg present', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        AppUserModel(
          uid: 'u',
          email: 'e',
          egg: EggModel(receivedAt: DateTime.utc(2026), hatchingStreakDays: 3),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(DrawnEgg), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('the wobble near hatching ends', (tester) async {
    await tester.pumpWidget(
      _wrap(
        AppUserModel(
          uid: 'u',
          email: 'e',
          egg: EggModel(receivedAt: DateTime.utc(2026), hatchingStreakDays: 29),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isTrue);

    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(seconds: 6));
    }
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('progress ring value reflects the streak days', (tester) async {
    await tester.pumpWidget(
      _wrap(
        AppUserModel(
          uid: 'u',
          email: 'e',
          egg: EggModel(receivedAt: DateTime.utc(2026), hatchingStreakDays: 3),
        ),
      ),
    );
    await tester.pump();

    final progress = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    expect(progress.value, closeTo(3 / 7, 0.001));
  });
}
