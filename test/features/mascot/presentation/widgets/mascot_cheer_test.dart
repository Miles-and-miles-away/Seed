import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gesture.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_cheer.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_display.dart';

import 'package:seed_app/features/mascot/presentation/widgets/mascot_image.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_speech_bubble.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';

import '../../../../helpers/test_helpers.dart';

const _svg = 'assets/images/mascot/seed_stage1.svg';

void main() {
  group('MascotCheer.show', () {
    Future<BuildContext> pumpHost(
      WidgetTester tester, {
      String? asset = _svg,
    }) async {
      await tester.pumpWidget(
        createTestWidget(
          overrides: [
            activeMascotAssetPathProvider.overrideWith((_) => asset),
            activeStageDataProvider.overrideWith((_) => null),
            mascotCelebrationPendingProvider.overrideWith((_) => false),
            activeMascotGrowthProvider.overrideWithValue(0.7),
          ],
          child: const SizedBox.shrink(),
        ),
      );
      return tester.element(find.byType(SizedBox));
    }

    // Rise, stay and sink, then the frame that removes the entry.
    Future<void> runOut(WidgetTester tester) async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
    }

    testWidgets('a second show while one plays is ignored', (tester) async {
      final context = await pumpHost(tester);

      unawaited(MascotCheer.show(context));
      unawaited(MascotCheer.show(context));
      await tester.pump();

      expect(find.byType(MascotCheer), findsOneWidget);
      await runOut(tester);
    });

    testWidgets('the entry goes once it has sunk, freeing the next show', (
      tester,
    ) async {
      final context = await pumpHost(tester);

      unawaited(MascotCheer.show(context));
      await tester.pump();
      await runOut(tester);
      expect(find.byType(MascotCheer), findsNothing);

      unawaited(MascotCheer.show(context));
      await tester.pump();
      expect(find.byType(MascotCheer), findsOneWidget);
      await runOut(tester);
    });

    testWidgets('an early teardown still frees the next show', (tester) async {
      unawaited(MascotCheer.show(await pumpHost(tester)));
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());

      unawaited(MascotCheer.show(await pumpHost(tester)));
      await tester.pump();
      expect(find.byType(MascotCheer), findsOneWidget);
      await runOut(tester);
    });

    testWidgets('stands aside for a celebration, before or after', (
      tester,
    ) async {
      final context = await pumpHost(tester);
      unawaited(MascotCheer.show(context));
      await tester.pump();
      expect(find.byType(MascotCheer), findsOneWidget);

      late VoidCallback dismiss;
      final closed = showCelebrationOverlay(context, (onDismiss) {
        dismiss = onDismiss;
        return const Placeholder();
      });
      await tester.pump();
      await tester.pump();
      expect(find.byType(Placeholder), findsOneWidget);
      expect(find.byType(MascotCheer), findsNothing);

      unawaited(MascotCheer.show(context));
      await tester.pump();
      expect(find.byType(MascotCheer), findsNothing);

      dismiss();
      await closed;
      await tester.pump();
      unawaited(MascotCheer.show(context));
      await tester.pump();
      expect(find.byType(MascotCheer), findsOneWidget);
      await runOut(tester);
    });

    testWidgets('with a streak it says the streak once it has risen', (
      tester,
    ) async {
      final context = await pumpHost(tester);
      unawaited(MascotCheer.show(context, streakDays: 1));
      await tester.pump();
      final words = find.text('Streak started!');
      expect(words, findsNothing);

      await tester.pump(const Duration(seconds: 1));
      expect(words, findsOneWidget);
      await runOut(tester);
    });

    double sizeOf(WidgetTester tester) => tester
        .widget<ScaleTransition>(
          find
              .ancestor(
                of: find.byType(MascotDisplay),
                matching: find.byType(ScaleTransition),
              )
              .first,
        )
        .scale
        .value;

    Future<void> showGrowth(WidgetTester tester) async {
      final context = await pumpHost(tester, asset: drawnMascotPath('seed', 1));
      unawaited(
        MascotCheer.show(
          context,
          gesture: MascotGesture.proud,
          text: 'Level 4',
          growFrom: 0.9,
        ),
      );
      await tester.pump();
    }

    testWidgets('grows from its old size, then speaks and is proud', (
      tester,
    ) async {
      await showGrowth(tester);
      expect(sizeOf(tester), 0.9);
      await tester.pump(durationSlower + const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 400));
      expect(sizeOf(tester), 0.9);

      await tester.pump(const Duration(milliseconds: 200));
      expect(sizeOf(tester), 1);
      expect(find.text('Level 4'), findsNothing);
      expect(
        tester.widget<MascotWithBubble>(find.byType(MascotWithBubble)).growth,
        0.7,
      );

      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();
      expect(find.text('Level 4'), findsOneWidget);
      await tester.pump(MascotGesture.proud.duration);
      expect(find.text('Level 4'), findsOneWidget);
      await runOut(tester);
      expect(find.byType(MascotCheer), findsNothing);
    });

    testWidgets('reduced motion shows the new size and words at once', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await showGrowth(tester);
      expect(sizeOf(tester), 1);
      await tester.pump();
      await tester.pump();
      expect(sizeOf(tester), 1);
      expect(find.text('Level 4'), findsOneWidget);
      await runOut(tester);
    });

    testWidgets('shows nothing without a mascot asset', (tester) async {
      unawaited(MascotCheer.show(await pumpHost(tester, asset: null)));
      await tester.pump();

      expect(find.byType(MascotCheer), findsNothing);
    });
  });
}
