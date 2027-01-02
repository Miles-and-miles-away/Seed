import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/app_theme.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/presentation/providers/outbox_providers.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/challenge/challenge.dart';
import 'package:seed_app/features/eco_dex/data/models/eco_dex_condition_model.dart';
import 'package:seed_app/features/eco_dex/domain/models/eco_dex_entry_state.dart';
import 'package:seed_app/features/eco_dex/presentation/providers/eco_dex_providers.dart';
import 'package:seed_app/features/eco_fact/presentation/widgets/mail_icon_button.dart';
import 'package:seed_app/features/garden/garden.dart';
import 'package:seed_app/features/home/presentation/providers/home_providers.dart';
import 'package:seed_app/features/home/presentation/screens/home_screen.dart';
import 'package:seed_app/features/home/presentation/widgets/mascot_sign.dart';
import 'package:seed_app/features/home/presentation/widgets/sync_icon_button.dart';
import 'package:seed_app/features/mascot/data/models/mascot_model.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_display.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_speech_bubble.dart';
import 'package:seed_app/features/sdg/presentation/widgets/sdg_carousel.dart';
import 'package:seed_app/features/settings/settings.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';
import 'package:seed_app/shared/providers/day_change_provider.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';
import 'package:seed_app/shared/widgets/level_progress_bar.dart';

import '../../../../helpers/test_helpers.dart';
import '../../../eco_dex/eco_dex_fixtures.dart';

/// Stubs the router-backed visit signal so the home screen can be pumped in
/// isolation without initializing Firebase (the real provider reads the
/// router, which requires a Firebase app).
const _mascotStub = 'mascot-stub';

class _Asleep extends MascotAsleep {
  _Asleep(this.first);

  final bool? first;

  @override
  bool? build() => first;

  @override
  void wake() => state = false;
}

class _RefusedOutbox extends ActionOutbox {
  static final _action = ActionModel(
    id: 'walk',
    nameEn: 'Walk ' * 100,
    nameEs: 'Caminar ' * 60,
    nameJa: '歩く' * 250,
    category: 'transport',
    points: 20,
    co2Grams: 500,
  );

  @override
  OutboxState build() => OutboxState(
    contents: OutboxContents(
      rejected: [
        for (final reason in ['expired', 'mismatch', 'other'])
          OutboxEntry(
            logId: reason,
            action: _action,
            languageCode: 'en',
            loggedAtMs: 0,
            utcOffsetMinutes: 0,
            reason: reason,
          ),
      ],
    ),
  );
}

class _StubHomeVisitSignal extends HomeVisitSignal {
  @override
  int build() => 0;
}

void main() {
  setUpAll(TestWidgetsFlutterBinding.ensureInitialized);

  group('HomeScreen', () {
    // Helper to pump widget and wait for initial frame
    // Note: We use pump() instead of pumpAndSettle() because the SDG carousel
    // and MascotAvatar contain infinite animations that never settle.
    Future<void> pumpHomeScreen(
      WidgetTester tester, {
      Locale? locale,
      TextScaler textScaler = TextScaler.noScaling,
      bool hasMascot = false,
      List<Override> overrides = const [],
    }) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            hasMascotProvider.overrideWithValue(hasMascot),
            allMascotsProvider.overrideWith(
              (_) => Stream.value(const <MascotModel>[]),
            ),
            homeVisitSignalProvider.overrideWith(_StubHomeVisitSignal.new),
            todayChallengeActionProvider.overrideWithValue(
              const AsyncData(null),
            ),
            ...overrides,
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: locale,
            theme: appTheme(Brightness.light),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: textScaler),
              child: child!,
            ),
            home: const HomeScreen(),
          ),
        ),
      );
      // Allow time for the initial frame to render
      await tester.pump();
    }

    // Dispose the widget tree and flush pending timers
    // flutter_animate creates zero-duration timers that need to be processed
    Future<void> disposeAndFlush(WidgetTester tester) async {
      // Replace widget tree to trigger dispose
      await tester.pumpWidget(const SizedBox.shrink());
      // Pump to process any zero-duration timers from flutter_animate
      // The animations schedule callbacks that need time to complete
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('holds the parts that the walkthrough lights up', (
      tester,
    ) async {
      sizeViewport(tester);
      await pumpHomeScreen(tester, hasMascot: true);

      Finder part(WalkthroughTarget target) => find.byKey(target.key);
      expect(find.byType(WalkthroughTrigger), findsOneWidget);
      expect(part(WalkthroughTarget.mascot), findsOneWidget);
      expect(
        tester.widget(part(WalkthroughTarget.challenge)),
        isA<DailyChallengeCard>(),
      );

      await disposeAndFlush(tester);
    });

    testWidgets('the walkthrough keeps clear of the mascot at large text', (
      tester,
    ) async {
      sizeViewport(tester, size: const Size(800, 568));
      await pumpHomeScreen(
        tester,
        hasMascot: true,
        textScaler: const TextScaler.linear(2),
        overrides: [
          nextWalkthroughItemProvider.overrideWithValue(WalkthroughItem.tour),
        ],
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final card = find.descendant(
        of: find.byType(WalkthroughOverlay),
        matching: find.byWidgetPredicate(
          (w) => w is Material && w.borderRadius == borderRadiusXl,
        ),
      );
      final mascot = tester.getRect(find.byKey(WalkthroughTarget.mascot.key));
      expect(mascot.top, greaterThan(0));
      expect(mascot.bottom, lessThan(tester.getRect(card).top));
      await disposeAndFlush(tester);
    });

    for (final item in [null, WalkthroughItem.tour]) {
      testWidgets('the mascot greets, or lives on under the walkthrough: '
          '${item?.name}', (tester) async {
        sizeViewport(tester);
        await pumpHomeScreen(
          tester,
          hasMascot: true,
          overrides: [nextWalkthroughItemProvider.overrideWithValue(item)],
        );
        await tester.pump();
        expect(
          find.byType(WalkthroughOverlay),
          item == null ? findsNothing : findsOneWidget,
        );
        final mascot = find.byType(MascotDisplay);
        expect(tester.widget<MascotDisplay>(mascot).greets, item == null);
        expect(TickerMode.valuesOf(tester.element(mascot)).enabled, isTrue);
        await disposeAndFlush(tester);
      });
    }

    testWidgets('the mascot gives a clue and no greeting in the hunt', (
      tester,
    ) async {
      sizeViewport(tester);
      await pumpHomeScreen(
        tester,
        hasMascot: true,
        overrides: [
          nextWalkthroughItemProvider.overrideWithValue(null),
          walkthroughHuntProvider.overrideWithValue([WalkthroughItem.garden]),
        ],
      );
      final mascot = find.byType(MascotDisplay);
      expect(tester.widget<MascotDisplay>(mascot).greets, isFalse);
      expect(find.textContaining('Our garden glows'), findsOneWidget);
      await disposeAndFlush(tester);
    });

    for (final (language, title, close) in const [
      ('en', '3 actions could not be synced.', 'Close'),
      ('es', 'No se han podido sincronizar 3 acciones.', 'Cerrar'),
      ('ja', 'アクション3件を同期できませんでした。', '閉じる'),
    ]) {
      testWidgets('refused actions stay in sight in $language', (tester) async {
        sizeViewport(tester, size: const Size(320, 568));
        await pumpHomeScreen(
          tester,
          locale: Locale(language),
          textScaler: const TextScaler.linear(2),
          overrides: [actionOutboxProvider.overrideWith(_RefusedOutbox.new)],
        );
        expect(find.text(title), findsOneWidget);

        await tester.dragFrom(const Offset(160, 540), const Offset(0, -500));
        await tester.pump();
        expect(tester.getTopLeft(find.text(title)).dy, inInclusiveRange(0, 60));
        expect(tester.getBottomLeft(find.text(close)).dy, lessThan(568));
        expect(tester.takeException(), isNull);
        await disposeAndFlush(tester);
      });
    }

    for (final (language, warning) in const [
      (
        'en',
        '1 plant in your garden is very dry. '
            'Water it soon to keep its growth.',
      ),
      (
        'es',
        '1 planta de tu jardín está muy seca. '
            'Riégala pronto para que no pierda crecimiento.',
      ),
      ('ja', 'ガーデンの植物1株がからからに乾いています。小さくなる前に、水をあげましょう。'),
    ]) {
      testWidgets('warns of a plant that loses growth soon in $language', (
        tester,
      ) async {
        sizeViewport(tester, size: const Size(320, 2000));
        await pumpHomeScreen(
          tester,
          locale: Locale(language),
          textScaler: const TextScaler.linear(2),
          overrides: [
            dayChangeProvider.overrideWithValue('2026-01-06'),
            gardenProvider.overrideWithValue(
              const AsyncData({
                (x: 1, y: 1): (
                  kind: PlantKind.gourd,
                  waterings: 6,
                  lastWatered: '2026-01-01',
                ),
                (x: 2, y: 1): (
                  kind: PlantKind.lantern,
                  waterings: 6,
                  lastWatered: '2026-01-02',
                ),
              }),
            ),
          ],
        );
        expect(find.text(warning), findsOneWidget);
        expect(tester.takeException(), isNull);
        await disposeAndFlush(tester);
      });
    }

    testWidgets('renders app title and logo', (tester) async {
      await pumpHomeScreen(tester);

      // Verify app bar elements - 'Seed' is the app title from l10n
      expect(find.text('Seed'), findsOneWidget);
      expect(find.byIcon(Icons.eco), findsAtLeast(1));

      await disposeAndFlush(tester);
    });

    group('a mascot in bed', () {
      Future<void> pumpAsleep(
        WidgetTester tester, {
        required bool? asleep,
        bool? back = false,
        bool hunts = false,
        TextScaler textScaler = TextScaler.noScaling,
        List<Override> overrides = const [],
      }) => pumpHomeScreen(
        tester,
        textScaler: textScaler,
        hasMascot: true,
        overrides: [
          activeMascotProvider.overrideWith(
            (_) => Stream.value(
              const MascotModel(id: 'm', speciesId: 'seed', name: 'Pip'),
            ),
          ),
          activeMascotAssetPathProvider.overrideWith((_) => _mascotStub),
          mascotAsleepProvider.overrideWith(() => _Asleep(asleep)),
          dailyGreetingDueProvider.overrideWithValue(true),
          if (back != null) returningAfterBreakProvider.overrideWithValue(back),
          walkthroughHuntProvider.overrideWithValue(
            hunts ? [WalkthroughItem.garden] : null,
          ),
          ...overrides,
        ],
      );

      for (final asleep in [true, false]) {
        testWidgets('its clue has a tail only awake: asleep $asleep', (
          tester,
        ) async {
          await pumpAsleep(tester, asleep: asleep, hunts: true);
          final bubble = tester.widget<SpeechBubble>(find.byType(SpeechBubble));
          expect(bubble.text, contains('Our garden glows'));
          expect(bubble.tail, asleep ? isNull : isNotNull);
          await disposeAndFlush(tester);
        });
      }

      testWidgets('leaves one sign, and is back once it wakes', (tester) async {
        await pumpAsleep(tester, asleep: true);

        expect(find.text('Asleep in the garden'), findsOneWidget);
        expect(find.text('Welcome back!'), findsNothing);
        expect(find.byType(MascotDisplay), findsNothing);

        ProviderScope.containerOf(
          tester.element(find.byType(HomeScreen)),
        ).read(mascotAsleepProvider.notifier).wake();
        await tester.pump();
        expect(find.byType(MascotSign), findsNothing);
        expect(find.byType(MascotDisplay), findsOneWidget);

        await disposeAndFlush(tester);
      });

      testWidgets('leaves two signs after a break', (tester) async {
        await pumpAsleep(
          tester,
          asleep: true,
          back: true,
          textScaler: const TextScaler.linear(2),
        );

        expect(find.text('Asleep in the garden'), findsOneWidget);
        expect(find.text('Welcome back!'), findsOneWidget);

        await disposeAndFlush(tester);
      });

      testWidgets('leaves the second sign when midnight makes it a break', (
        tester,
      ) async {
        var now = DateTime(2026, 6, 17, 23, 50);
        await pumpAsleep(
          tester,
          asleep: true,
          back: null,
          overrides: [
            clockProvider.overrideWithValue(() => now),
            userOverride(
              AppUserModel(
                uid: 'u',
                email: 'e',
                lastActionDate: DateTime(2026, 6, 15, 12),
              ),
            ),
          ],
        );
        await tester.pump();
        expect(find.byType(MascotSign), findsOneWidget);

        now = DateTime(2026, 6, 18, 0, 0, 2);
        ProviderScope.containerOf(
          tester.element(find.byType(HomeScreen)),
        ).read(dayChangeProvider.notifier).checkDayChanged();
        await tester.pump();
        expect(find.text('Welcome back!'), findsOneWidget);

        await disposeAndFlush(tester);
      });

      testWidgets('shows neither it nor a sign while loading', (tester) async {
        await pumpAsleep(tester, asleep: null, back: true);

        expect(find.byType(MascotSign), findsNothing);
        expect(find.byType(MascotDisplay), findsNothing);

        await disposeAndFlush(tester);
      });
    });

    testWidgets('the warning comes with the day and opens the garden', (
      tester,
    ) async {
      final router = GoRouter(
        initialLocation: appRoutes.home,
        routes: [
          GoRoute(
            path: appRoutes.home,
            builder: (_, _) => const Scaffold(body: DryPlantsCard()),
          ),
          GoRoute(
            path: appRoutes.garden,
            builder: (_, _) => const Text('the garden'),
          ),
        ],
      );
      addTearDown(router.dispose);
      Future<void> pumpOn(String day) => tester.pumpWidget(
        ProviderScope(
          overrides: [
            dayChangeProvider.overrideWithValue(day),
            gardenProvider.overrideWithValue(
              const AsyncData({
                (x: 1, y: 1): (
                  kind: PlantKind.gourd,
                  waterings: 6,
                  lastWatered: '2026-01-01',
                ),
              }),
            ),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await pumpOn('2026-01-05');
      expect(find.byType(Card), findsNothing);
      await pumpOn('2026-01-06');
      await tester.pump();
      await tester.tap(find.byType(DryPlantsCard));
      await tester.pumpAndSettle();
      expect(find.text('the garden'), findsOneWidget);
    });

    testWidgets('the mascot opens as a labelled button', (tester) async {
      final semantics = tester.ensureSemantics();
      final router = GoRouter(
        initialLocation: appRoutes.home,
        routes: [
          GoRoute(
            path: appRoutes.home,
            builder: (_, _) => const HomeScreen(),
            routes: [
              GoRoute(
                path: 'mascot',
                builder: (_, _) => const Scaffold(body: Text(_mascotStub)),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            languageStoreOverride(),
            homeVisitSignalProvider.overrideWith(_StubHomeVisitSignal.new),
            hasMascotProvider.overrideWithValue(true),
            mascotAsleepProvider.overrideWith(() => _Asleep(false)),
            activeMascotProvider.overrideWith(
              (_) => Stream.value(
                const MascotModel(id: 'm', speciesId: 'seed', name: 'Pip'),
              ),
            ),
            userOverride(const AppUserModel(uid: 'u', email: 'e')),
            activeMascotAssetPathProvider.overrideWith(
              (_) => 'assets/images/mascot/seed_stage1.svg',
            ),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: appTheme(Brightness.light),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      final button = find.bySemanticsLabel('Your mascot');
      expect(button, findsOneWidget);
      expect(tester.getSemantics(button).flagsCollection.isButton, isTrue);

      final mascot = tester.element(find.byType(MascotDisplay));
      expect(TickerMode.valuesOf(mascot).enabled, isTrue);
      unawaited(
        showCelebrationOverlay(
          mascot,
          (dismiss) => TextButton(onPressed: dismiss, child: const Text('ok')),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(TickerMode.valuesOf(mascot).enabled, isFalse);
      await tester.tap(find.text('ok'));
      await tester.pump();
      await tester.pump();
      expect(TickerMode.valuesOf(mascot).enabled, isTrue);

      await tester.tap(find.byType(MascotDisplay));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(_mascotStub), findsOneWidget);

      semantics.dispose();
      await disposeAndFlush(tester);
    });

    testWidgets('the streak drops to 0 when midnight breaks it', (
      tester,
    ) async {
      var now = DateTime(2026, 6, 17, 23, 50);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            languageStoreOverride(),
            clockProvider.overrideWithValue(() => now),
            homeVisitSignalProvider.overrideWith(_StubHomeVisitSignal.new),
            hasMascotProvider.overrideWithValue(true),
            activeMascotProvider.overrideWith(
              (_) => Stream.value(
                const MascotModel(id: 'm', speciesId: 'seed', name: 'Pip'),
              ),
            ),
            userOverride(
              AppUserModel(
                uid: 'u',
                email: 'e',
                currentStreak: 9,
                lastActionDate: DateTime(2026, 6, 16, 12),
              ),
            ),
            activeMascotAssetPathProvider.overrideWith(
              (_) => 'assets/images/mascot/seed_stage1.svg',
            ),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: appTheme(Brightness.light),
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      String? streak() => tester
          .widget<Text>(
            find
                .descendant(
                  of: find
                      .ancestor(
                        of: find.byIcon(Icons.local_fire_department),
                        matching: find.byType(Row),
                      )
                      .first,
                  matching: find.byType(Text),
                )
                .first,
          )
          .data;
      expect(streak(), '9');

      now = DateTime(2026, 6, 18, 0, 0, 2);
      ProviderScope.containerOf(
        tester.element(find.byType(HomeScreen)),
      ).read(dayChangeProvider.notifier).checkDayChanged();
      await tester.pump();

      expect(streak(), '0');
      await disposeAndFlush(tester);
    });

    testWidgets('shows the level and the nearest Eco-Dex entry', (
      tester,
    ) async {
      await pumpHomeScreen(
        tester,
        overrides: [
          userOverride(
            const AppUserModel(
              uid: 'u',
              email: 'e',
              level: 2,
              points: 32,
              totalActionsCount: 5,
            ),
          ),
          ecoDexEntriesProvider.overrideWith(
            (_) => [
              for (final (id, count) in [('far', 100), ('near', 10)])
                EcoDexEntryState(
                  entry: ecoDexEntry(
                    id,
                    hintEn: 'hint $id',
                    condition: EcoDexCondition.totalActions(count: count),
                  ),
                  isDiscovered: false,
                ),
            ],
          ),
        ],
      );
      await tester.pump();
      await tester.pump();

      final bar = tester.widget<LevelProgressBar>(
        find.byType(LevelProgressBar),
      );
      expect(bar.currentLevel, 2);
      expect(bar.progress, closeTo(0.5, 0.01));
      expect(find.text('hint near'), findsOneWidget);
      expect(find.text('hint far'), findsNothing);

      await disposeAndFlush(tester);
    });

    testWidgets('displays SDG section header', (tester) async {
      await pumpHomeScreen(tester);

      // Verify SDG section
      expect(find.text('Discover the SDGs'), findsOneWidget);
      expect(
        find.text('Tap to learn about the UN Sustainable Development Goals'),
        findsOneWidget,
      );

      await disposeAndFlush(tester);
    });

    testWidgets('displays SDG carousel', (tester) async {
      // Tall viewport: the carousel sits below the fold of a phone frame.
      sizeViewport(tester);
      await pumpHomeScreen(tester);

      // The SDG carousel should be present (contains SDG items)
      // Looking for SDG goal indicators - there should be 17 goals
      // At least some should be visible in the carousel
      expect(find.byType(SdgCarousel), findsOneWidget);

      await disposeAndFlush(tester);
    });

    testWidgets('app bar is floating', (tester) async {
      await pumpHomeScreen(tester);

      // Verify SliverAppBar exists
      expect(find.byType(SliverAppBar), findsOneWidget);

      // Verify it's configured as floating
      final sliverAppBar = tester.widget<SliverAppBar>(
        find.byType(SliverAppBar),
      );
      expect(sliverAppBar.floating, isTrue);

      await disposeAndFlush(tester);
    });

    testWidgets('scrolls content properly', (tester) async {
      await pumpHomeScreen(tester);

      // The SDG carousel is a horizontal CustomScrollView once it loads.
      final page = find.byWidgetPredicate(
        (widget) =>
            widget is CustomScrollView &&
            widget.scrollDirection == Axis.vertical,
      );
      expect(page, findsOneWidget);

      // Perform a scroll gesture
      await tester.drag(page, const Offset(0, -200));
      // Use pump instead of pumpAndSettle to avoid infinite animation timeout
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Content should still be visible after scrolling
      expect(find.text('Discover the SDGs'), findsOneWidget);

      await disposeAndFlush(tester);
    });

    testWidgets('uses SafeArea for proper padding', (tester) async {
      await pumpHomeScreen(tester);

      // Verify SafeArea is used (may be multiple in widget tree)
      expect(find.byType(SafeArea), findsAtLeast(1));

      await disposeAndFlush(tester);
    });

    testWidgets('app bar title is centered', (tester) async {
      await pumpHomeScreen(tester);

      final sliverAppBar = tester.widget<SliverAppBar>(
        find.byType(SliverAppBar),
      );
      expect(sliverAppBar.centerTitle, isTrue);

      await disposeAndFlush(tester);
    });

    testWidgets('app bar shows the settings gear after the mail icon', (
      tester,
    ) async {
      await pumpHomeScreen(tester);

      final actions = tester
          .widget<SliverAppBar>(find.byType(SliverAppBar))
          .actions!;
      expect(actions.map((a) => a.runtimeType), [
        SyncIconButton,
        MailIconButton,
        SettingsIconButton,
      ]);
      expect(find.byTooltip('Settings'), findsOneWidget);
      expect(
        tester.getCenter(find.byType(SettingsIconButton)).dx,
        greaterThan(tester.getCenter(find.byType(MailIconButton)).dx),
      );

      await disposeAndFlush(tester);
    });

    testWidgets('app bar actions meet the tap target guidelines', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpHomeScreen(tester);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      // The guideline skips controls on the screen edge, so measure the gear.
      expect(
        tester.getSize(find.byType(SettingsIconButton)),
        const Size.square(kMinInteractiveDimension),
      );

      semantics.dispose();
      await disposeAndFlush(tester);
    });

    group('the quick stats', () {
      setUpAll(loadTestFonts);

      for (final (language, width, scale) in [
        for (final language in ['en', 'ja', 'es']) ...[
          (language, 360.0, 2.0),
          (language, 360.0, 3.0),
          (language, 320.0, 3.0),
        ],
      ]) {
        testWidgets('fit text of ${scale}x at ${width}pt in $language', (
          tester,
        ) async {
          sizeViewport(tester, size: Size(width, 3000));
          await pumpHomeScreen(
            tester,
            hasMascot: true,
            locale: Locale(language),
            textScaler: TextScaler.linear(scale),
            overrides: [
              userOverride(
                const AppUserModel(uid: 'u', email: 'e', points: 1234567),
              ),
            ],
          );
          await tester.pump();
          final points = find.textContaining('567');
          final room = find
              .ancestor(of: points, matching: find.byType(Flexible))
              .first;
          expect(
            tester.getSize(room).width,
            greaterThanOrEqualTo(tester.getRect(points).width - 0.01),
          );
          expect(tester.takeException(), isNull);
          await disposeAndFlush(tester);
        });
      }
    });

    group('app bar title with two actions', () {
      setUpAll(loadTestFonts);

      const locales = [Locale('ja'), Locale('es')];
      const textScales = [1.0, 2.0];

      for (final width in testPhoneWidths) {
        for (final locale in locales) {
          for (final scale in textScales) {
            testWidgets('stays whole and centred at ${width}pt, '
                '${locale.languageCode}, text scale $scale', (tester) async {
              sizeViewport(tester, size: Size(width, 800));
              await pumpHomeScreen(
                tester,
                locale: locale,
                textScaler: TextScaler.linear(scale),
              );

              expect(tester.takeException(), isNull);
              final appBar = find.byType(SliverAppBar);
              final titleText = find.descendant(
                of: appBar,
                matching: find.text('Seed'),
              );
              final title = tester.renderObject<RenderParagraph>(titleText);
              expect(title.didExceedMaxLines, isFalse);
              expect(
                title.size.width,
                greaterThanOrEqualTo(
                  title.getMaxIntrinsicWidth(double.infinity) - 0.01,
                ),
              );
              final left = tester
                  .getRect(
                    find.descendant(
                      of: appBar,
                      matching: find.byIcon(Icons.eco),
                    ),
                  )
                  .left;
              final right = tester.getRect(titleText).right;
              expect((left + right) / 2, closeTo(width / 2, 0.5));

              await disposeAndFlush(tester);
            });
          }
        }
      }
    });
  });
}
