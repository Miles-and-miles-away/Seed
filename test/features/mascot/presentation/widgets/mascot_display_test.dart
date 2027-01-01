import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/mascot/data/models/egg_model.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_gesture.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_display.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_image.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_speech_bubble.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';

import '../../../../helpers/test_helpers.dart';

const _svg = 'assets/images/mascot/seed_stage1.svg';
const _greeter = MascotDisplay(size: 100, showGlow: false, greets: true);
const _recall = 'I remember your goal: “Save the world”';
const _streak = '6-day streak! Log an action to keep it.';

// Home mutes its hero while a celebration is showing or queued.
class _HomeHero extends StatelessWidget {
  const _HomeHero();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: celebrationsPending(context),
    builder: (context, pending, child) =>
        TickerMode(enabled: pending == 0, child: child!),
    child: _greeter,
  );
}

Widget _wrap(
  Widget child, {
  String? assetPath,
  List<Override> overrides = const [],
}) => createTestWidget(
  overrides: [
    activeMascotAssetPathProvider.overrideWith((_) => assetPath),
    ...overrides,
  ],
  scaffold: true,
  child: Center(child: child),
);

DocumentReference<Map<String, dynamic>> _userDoc(FirebaseFirestore firestore) =>
    firestore.collection(AppConstants.collectionUsers).doc('u');

void main() {
  group('MascotDisplay', () {
    testWidgets('shows a loading spinner while asset path is null', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const MascotDisplay(size: 100)));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    // Drops the looping glow and float, then flushes their timers.
    Future<void> tearDownTree(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox.shrink());
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    MascotPose drawnPose(WidgetTester tester) {
      final paint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(DrawnMascot),
          matching: find.byType(CustomPaint),
        ),
      );
      return (paint.painter! as DrawnMascotPainter).pose;
    }

    testWidgets('a young hero is smaller and still near the centre', (
      tester,
    ) async {
      for (final id in drawnMascotCentres.keys) {
        await tester.pumpWidget(
          _wrap(
            const MascotDisplay(size: 100),
            assetPath: drawnMascotPath(id, 1),
            overrides: [activeMascotGrowthProvider.overrideWithValue(0.7)],
          ),
        );
        await tester.pump(durationSlow);
        final figure = find.byType(DrawnMascot);
        final top = tester.getTopLeft(figure);
        final bottom = tester.getBottomRight(figure);
        expect(bottom.dy - top.dy, closeTo(96 * 0.7, 0.01));
        final centre =
            top.dy + (bottom.dy - top.dy) * drawnMascotCentres[id]!.first;
        final box = tester.getCenter(find.byType(MascotDisplay)).dy;
        expect(centre - box, closeTo(100 * mascotMaxCentreDrop, 1), reason: id);
        await tearDownTree(tester);
      }
    });

    for (final (still, size) in [(true, 80.0), (false, 70.0)]) {
      testWidgets('a new size ${still ? 'shows at once' : 'grows in'} with '
          'reduced motion $still', (tester) async {
        Widget hero(double growth) => MediaQuery(
          data: MediaQueryData(disableAnimations: still),
          child: _wrap(
            const MascotDisplay(key: ValueKey('hero'), size: 100),
            assetPath: drawnMascotPath('seed', 1),
            overrides: [activeMascotGrowthProvider.overrideWithValue(growth)],
          ),
        );
        double width() {
          final figure = find.byType(DrawnMascot);
          return (tester.getBottomRight(figure).dx -
                  tester.getTopLeft(figure).dx) /
              0.96;
        }

        await tester.pumpWidget(hero(0.7));
        await tester.pump(durationSlow);
        expect(width(), closeTo(70, 0.01));
        await tester.pumpWidget(hero(0.8));
        await tester.pump();
        expect(width(), closeTo(size, 0.01));
        await tester.pump(durationSlow);
        expect(width(), closeTo(80, 0.01));
        await tearDownTree(tester);
      });
    }

    testWidgets('a code-drawn hero animates without the float and waves on '
        'its own tap', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const MascotDisplay(size: 100, showGlow: false, wavesOnTap: true),
          assetPath: drawnMascotPath('seed', 2),
        ),
      );
      expect(
        tester.widget<DrawnMascot>(find.byType(DrawnMascot)).animate,
        isTrue,
      );
      expect(find.byType(Animate), findsNothing);

      await tester.tap(find.byType(DrawnMascot));
      for (var i = 0; i < 50; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(drawnPose(tester).armR, greaterThan(1));
      await tearDownTree(tester);
    });

    testWidgets('a code-drawn hero that does not wave leaves the tap to '
        'an ancestor', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          GestureDetector(
            onTap: () => taps++,
            child: const MascotDisplay(size: 100, showGlow: false),
          ),
          assetPath: drawnMascotPath('seed', 2),
        ),
      );
      await tester.tap(find.byType(DrawnMascot));
      for (var i = 0; i < 50; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(taps, 1);
      expect(drawnPose(tester).armR, lessThan(0.2));
      await tearDownTree(tester);
    });

    testWidgets('a code-drawn hero hops on load and reports the jump', (
      tester,
    ) async {
      var jumps = 0;
      await tester.pumpWidget(
        _wrap(
          MascotDisplay(
            size: 100,
            showGlow: false,
            jumpOnLoad: true,
            onJump: () => jumps++,
          ),
          assetPath: drawnMascotPath('seed', 2),
        ),
      );
      await tester.pump();
      expect(jumps, 1);
      for (var i = 0; i < 14; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(drawnPose(tester).squash, lessThan(-0.1));
      expect(jumps, 1);
      await tearDownTree(tester);
    });

    testWidgets('a code-drawn hero under reduced motion smiles in place of '
        'the hop', (tester) async {
      var jumped = false;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: _wrap(
            MascotDisplay(
              size: 100,
              showGlow: false,
              jumpOnLoad: true,
              onJump: () => jumped = true,
            ),
            assetPath: drawnMascotPath('seed', 2),
          ),
        ),
      );
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(jumped, isFalse);
      expect(drawnPose(tester).squash, 0);
      expect(drawnPose(tester).smile, greaterThan(0.8));
      // Local, so that the other visible mascots do not smile too.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(MascotDisplay)),
      );
      expect(container.read(mascotSmileTriggerProvider), isFalse);
      await tester.pump(durationCelebration);
      await tearDownTree(tester);
    });

    group('daily greeting', () {
      final now = DateTime(2026, 3, 10, 9);
      late FakeFirebaseFirestore firestore;
      setUp(() async {
        firestore = FakeFirebaseFirestore();
        await _userDoc(firestore).set({'uid': 'u', 'email': 'e'});
      });
      List<Override> greetingOverrides(
        DateTime now,
        DateTime lastLog, {
        String? goal,
      }) => [
        firestoreProvider.overrideWith((_) => firestore),
        userOverride(
          AppUserModel(
            uid: 'u',
            email: 'e',
            currentStreak: 6,
            lastActionDate: lastLog,
            personalGoal: goal,
          ),
        ),
        clockProvider.overrideWithValue(() => now),
      ];

      Widget display({
        bool tickerOn = true,
        bool reduce = false,
        Widget hero = _greeter,
        List<Override>? overrides,
      }) => MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: TickerMode(
          enabled: tickerOn,
          child: _wrap(
            Column(
              children: [
                hero,
                const MascotGreetingBubble(
                  size: 160,
                  details: Text('details'),
                  child: Text('name'),
                ),
              ],
            ),
            assetPath: drawnMascotPath('seed', 2),
            overrides:
                overrides ?? greetingOverrides(now, DateTime(2026, 3, 9)),
          ),
        ),
      );

      bool greeted(WidgetTester tester) =>
          ProviderScope.containerOf(
            tester.element(find.byType(MascotDisplay)),
          ).read(dailyGreetedProvider) !=
          null;

      Future<void> frames(WidgetTester tester, int count) async {
        for (var i = 0; i < count; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
      }

      Future<String?> storedDay() async => AppUserModel.fromJson(
        (await _userDoc(firestore).get()).data()!,
      ).greetedDate;

      testWidgets('the bubble follows the size of the mascot', (tester) async {
        await tester.pumpWidget(
          display(
            overrides: [
              ...greetingOverrides(now, DateTime(2026, 3, 9)),
              activeMascotGrowthProvider.overrideWithValue(0.7),
            ],
          ),
        );
        await tester.pump();
        final MascotWithBubble(:growth, :lift) = tester.widget(
          find.byType(MascotWithBubble),
        );
        expect(growth, 0.7);
        expect(lift, mascotCentreLift(drawnMascotPath('seed', 2), growth: 0.7));
        await tearDownTree(tester);
      });

      testWidgets('the hero waves, says the streak, and records it', (
        tester,
      ) async {
        await tester.pumpWidget(display());
        await frames(tester, 30);
        expect(greeted(tester), isTrue);
        expect(drawnPose(tester).armR, greaterThan(1));
        expect(find.text('Welcome back!'), findsOneWidget);
        expect(
          find.text('6-day streak! Log an action to keep it.'),
          findsOneWidget,
        );
        expect(await tester.runAsync(storedDay), isNull);

        await tester.pump(const Duration(seconds: 5));
        await tester.pump(durationMedium);
        await tester.pump(durationMedium);
        expect(find.text('Welcome back!'), findsNothing);
        expect(await tester.runAsync(storedDay), '2026-03-10');
        await tearDownTree(tester);
      });

      for (final (name, now, lastLog, gestures) in [
        (
          'before 09:00 it yawns first',
          DateTime(2026, 3, 10, 7),
          DateTime(2026, 3, 9),
          [MascotGesture.yawn, MascotGesture.wave],
        ),
        (
          'after a break it nuzzles last',
          DateTime(2026, 3, 10, 9),
          DateTime(2026, 3, 7),
          [MascotGesture.wave, MascotGesture.nuzzle],
        ),
        (
          'two days away is no break',
          DateTime(2026, 3, 10, 9),
          DateTime(2026, 3, 8),
          [MascotGesture.wave],
        ),
      ]) {
        testWidgets(name, (tester) async {
          await tester.pumpWidget(
            _wrap(
              _greeter,
              assetPath: drawnMascotPath('seed', 2),
              overrides: greetingOverrides(now, lastLog),
            ),
          );
          await frames(tester, 5);
          expect(
            tester.widget<DrawnMascot>(find.byType(DrawnMascot)).play,
            gestures,
          );
          await tester.pump(const Duration(seconds: 5));
          await tearDownTree(tester);
        });
      }

      for (final (name, roll, lastLog, goal, words) in [
        ('recalls the goal', 0, DateTime(2026, 3, 9), 'save_world', _recall),
        (
          'recalls a custom goal',
          0,
          DateTime(2026, 3, 9),
          'custom:Save the world',
          _recall,
        ),
        ('keeps the streak', 1, DateTime(2026, 3, 9), 'save_world', _streak),
        ('has no goal', 0, DateTime(2026, 3, 9), null, _streak),
        (
          'is back after a break',
          0,
          DateTime(2026, 3, 7),
          'save_world',
          "I'm glad you're here.",
        ),
      ]) {
        testWidgets('the greeting $name', (tester) async {
          await tester.pumpWidget(
            _wrap(
              Column(
                children: [
                  _greeter,
                  MascotGreetingBubble(
                    size: 160,
                    random: FixedRandom(roll),
                    child: const Text('name'),
                  ),
                ],
              ),
              assetPath: drawnMascotPath('seed', 2),
              overrides: greetingOverrides(now, lastLog, goal: goal),
            ),
          );
          await frames(tester, 30);
          expect(find.text(words), findsOneWidget);
          await tester.pump(const Duration(seconds: 7));
          await tester.pump(durationMedium);
          await tester.pump(durationMedium);
          expect(find.text(words), findsNothing);
          await tearDownTree(tester);
        });
      }

      testWidgets('the message follows the streak and the egg', (tester) async {
        const noStreak = 'Log an action to start a new streak.';
        const broken = "Don't worry! Start a new streak today.";
        const kept = '6-day streak! Log an action to keep it.';
        final yesterday = DateTime(2026, 3, 9);
        final twoDaysAgo = DateTime(2026, 3, 8);
        EggModel egg(int days, [DateTime? last]) => EggModel(
          receivedAt: yesterday,
          hatchingStreakDays: days,
          lastHatchingActivityDate: last ?? yesterday,
        );
        final cases = <(int, DateTime?, EggModel?, String)>[
          (1, twoDaysAgo, null, noStreak),
          (6, twoDaysAgo, null, broken),
          (6, yesterday, egg(4), '$kept\nYour egg hatches in 3 more days.'),
          (6, yesterday, egg(6), '$kept\nYour egg hatches in 1 more day.'),
          (
            6,
            twoDaysAgo,
            egg(4, twoDaysAgo),
            '$broken\nYour egg hatches in 7 more days.',
          ),
        ];
        for (final (streak, last, egg, message) in cases) {
          final user = AppUserModel(
            uid: 'u',
            email: 'e',
            currentStreak: streak,
            lastActionDate: last,
            egg: egg,
          );
          await tester.pumpWidget(
            display(
              overrides: [
                firestoreProvider.overrideWith((_) => firestore),
                userOverride(user),
                clockProvider.overrideWithValue(() => now),
              ],
            ),
          );
          await frames(tester, 30);
          expect(find.text(message), findsOneWidget, reason: message);
          await tearDownTree(tester);
        }
      });

      testWidgets('waits while a celebration is showing or queued', (
        tester,
      ) async {
        await tester.pumpWidget(display(tickerOn: false));
        await tester.pump();
        unawaited(
          showCelebrationOverlay(
            tester.element(find.byType(MascotDisplay)),
            (_) => const SizedBox.shrink(),
          ),
        );
        await tester.pumpWidget(display());
        await frames(tester, 5);
        expect(greeted(tester), isFalse);
        await tearDownTree(tester);
      });

      testWidgets('a celebration that covers it plays it again afterwards', (
        tester,
      ) async {
        await tester.pumpWidget(display(hero: const _HomeHero()));
        await frames(tester, 30);
        expect(find.text('Welcome back!'), findsOneWidget);

        late VoidCallback dismiss;
        unawaited(
          showCelebrationOverlay(tester.element(find.byType(MascotDisplay)), (
            onDismiss,
          ) {
            dismiss = onDismiss;
            return const SizedBox.shrink();
          }),
        );
        await frames(tester, 5);
        expect(greeted(tester), isFalse);
        await tester.pump(const Duration(seconds: 5));
        expect(find.text('Welcome back!'), findsNothing);
        expect(await tester.runAsync(storedDay), isNull);

        dismiss();
        await frames(tester, 30);
        expect(greeted(tester), isTrue);
        expect(find.text('Welcome back!'), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
        expect(await tester.runAsync(storedDay), '2026-03-10');
        await tearDownTree(tester);
      });

      testWidgets('the mascot hops to the bottom left while it speaks', (
        tester,
      ) async {
        double detailsOpacity() => tester
            .widget<AnimatedOpacity>(
              find.ancestor(
                of: find.text('details'),
                matching: find.byType(AnimatedOpacity),
              ),
            )
            .opacity;

        await tester.pumpWidget(display());
        final name = find.text('name');
        final home = tester.getCenter(name);
        expect(detailsOpacity(), 1);
        await frames(tester, 40);
        final spot = tester.getCenter(name);
        final bubble = tester.getRect(find.byType(SpeechBubble));
        expect(spot.dx, lessThan(bubble.left));
        expect(spot.dy, greaterThan(home.dy));
        expect(detailsOpacity(), 0);

        await tester.pump(const Duration(seconds: 5));
        await frames(tester, 40);
        expect(tester.getCenter(name), home);
        expect(detailsOpacity(), 1);
        await tearDownTree(tester);
      });

      testWidgets('under reduce motion it smiles in place of the wave', (
        tester,
      ) async {
        await tester.pumpWidget(display(reduce: true));
        await frames(tester, 30);
        expect(greeted(tester), isTrue);
        expect(drawnPose(tester).armR, lessThan(0.5));
        expect(drawnPose(tester).smile, greaterThan(0.8));
        expect(find.text('Welcome back!'), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
        await tearDownTree(tester);
      });

      testWidgets('waits until its ticker is on', (tester) async {
        await tester.pumpWidget(display(tickerOn: false));
        await tester.pump();
        expect(greeted(tester), isFalse);

        await tester.pumpWidget(display());
        await tester.pump();
        expect(greeted(tester), isTrue);
        await tester.pump(const Duration(seconds: 5));
        await tearDownTree(tester);
      });
    });

    testWidgets('the glow loop does not repaint the blur', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const MascotDisplay(size: 100),
          assetPath: drawnMascotPath('seed', 2),
        ),
      );
      final blurred = find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration! as BoxDecoration).boxShadow != null,
      );
      expect(
        find.ancestor(
          of: blurred,
          matching: find.descendant(
            of: find.byType(Animate),
            matching: find.byType(RepaintBoundary),
          ),
        ),
        findsOneWidget,
      );
      await tearDownTree(tester);
    });

    testWidgets('reduced motion drops the glow and float loops', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(const MascotDisplay(size: 100), assetPath: _svg),
      );
      await tester.pump();
      expect(find.byType(Animate), findsNWidgets(2));

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: _wrap(const MascotDisplay(size: 100), assetPath: _svg),
        ),
      );
      await tester.pump();
      expect(find.byType(Animate), findsNothing);
      expect(find.byType(MascotImage), findsOneWidget);
      await tearDownTree(tester);
    });
  });
}
