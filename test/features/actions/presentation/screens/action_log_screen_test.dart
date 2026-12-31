import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/domain/enums/action_category.dart';
import 'package:seed_app/features/actions/presentation/providers/actions_providers.dart';
import 'package:seed_app/features/actions/presentation/screens/action_log_screen.dart';
import 'package:seed_app/features/actions/presentation/widgets/action_card.dart';
import 'package:seed_app/features/actions/presentation/widgets/action_category_tabs.dart';
import 'package:seed_app/features/actions/presentation/widgets/action_log_confirmation_dialog.dart';
import 'package:seed_app/features/actions/presentation/widgets/action_sort_dropdown.dart';
import 'package:seed_app/features/actions/presentation/widgets/sdg_filter_chips.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';
import 'package:seed_app/shared/widgets/widgets.dart';

import '../../../../helpers/test_helpers.dart';

void main() {
  group('ActionLogScreen', () {
    final testActions = [
      const ActionModel(
        id: 'action1',
        nameEn: 'Recycle Aluminium Can',
        nameJa: 'アルミ缶リサイクル',
        category: 'recycling',
        points: 5,
        iconName: 'recycling',
      ),
      const ActionModel(
        id: 'action2',
        nameEn: 'Bike to Work',
        nameJa: '自転車通勤',
        category: 'transport',
        points: 20,
        iconName: 'bike',
      ),
      const ActionModel(
        id: 'action3',
        nameEn: 'Meatless Meal',
        nameJa: '肉なしの食事',
        category: 'food',
        points: 15,
        iconName: 'restaurant',
      ),
      // The energy category needs a library action of its own: an empty
      // filter result shows the "no actions" state with no tiles at all.
      const ActionModel(
        id: 'action4',
        nameEn: 'Switch Off Standby',
        nameJa: '待機電力を切る',
        category: 'energy',
        points: 10,
        iconName: 'bolt',
      ),
    ];

    const testUser = AppUserModel(
      uid: 'test-uid',
      email: 'test@example.com',
      // ignore: avoid_redundant_argument_values
      language: 'en',
    );

    List<String> cardIds(WidgetTester tester) => [
      for (final card in tester.widgetList<ActionCard>(find.byType(ActionCard)))
        card.action.id,
    ];

    void useTallView(WidgetTester tester) {
      tester.view.physicalSize = const Size(400, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
    }

    Widget buildScreen({
      List<ActionModel>? actions,
      List<ActionModel> recent = const [],
      VoidCallback? onRecentRead,
      Completer<void>? recentGate,
      AppUserModel user = testUser,
      Stream<AppUserModel?>? userStream,
      String? initialCategory,
      int? initialSdg,
      bool isLoading = false,
      TextScaler scaler = TextScaler.noScaling,
      Locale? locale,
      ThemeData? theme,
    }) {
      return createTestWidget(
        locale: locale,
        theme: theme,
        overrides: [
          if (userStream == null)
            userOverride(user)
          else
            currentUserProvider.overrideWith((_) => userStream),
          userIdProvider.overrideWithValue(testUser.uid),
          actionLibraryProvider.overrideWith((ref) {
            if (isLoading) {
              // Never completes: keeps the provider in loading state.
              return Completer<List<ActionModel>>().future;
            }
            return Future.value(actions ?? testActions);
          }),
          recentActionsProvider.overrideWith((_) async {
            onRecentRead?.call();
            await recentGate?.future;
            return recent;
          }),
          filteredActionsProvider.overrideWith((ref) {
            if (isLoading) {
              return const AsyncValue<List<ActionModel>>.loading();
            }
            final selected = ref.watch(selectedCategoryProvider);
            final allActions = actions ?? testActions;
            if (selected == null) {
              return AsyncValue.data(allActions);
            }
            return AsyncValue.data(
              allActions.where((a) => a.category == selected.name).toList(),
            );
          }),
        ],
        child: MediaQuery(
          data: MediaQueryData(textScaler: scaler),
          child: ActionLogScreen(
            initialCategory: initialCategory,
            initialSdg: initialSdg,
          ),
        ),
      );
    }

    testWidgets('walkthrough trigger is off when opened with a category', (
      tester,
    ) async {
      await tester.pumpWidget(buildScreen(initialCategory: 'transport'));
      await tester.pumpAndSettle();
      var trigger = tester.widget<WalkthroughTrigger>(
        find.byType(WalkthroughTrigger),
      );
      expect(trigger.item, WalkthroughItem.logAction);
      expect(trigger.enabled, isFalse);

      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();
      trigger = tester.widget<WalkthroughTrigger>(
        find.byType(WalkthroughTrigger),
      );
      expect(trigger.enabled, isTrue);

      // The shared bottom nav's Progress, Action and Explore items.
      final shimmers = tester
          .widgetList<WalkthroughShimmer>(find.byType(WalkthroughShimmer))
          .map((s) => s.item);
      expect(shimmers, [
        WalkthroughItem.progress,
        WalkthroughItem.logAction,
        WalkthroughItem.calculators,
      ]);
    });

    testWidgets('displays app bar with title', (tester) async {
      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text('Log an Action'), findsOneWidget);
    });

    testWidgets('bottom nav tab leaves the action log for the shell route', (
      tester,
    ) async {
      final router = GoRouter(
        initialLocation: '/log-action',
        routes: [
          GoRoute(
            path: '/log-action',
            builder: (_, _) => const ActionLogScreen(),
          ),
          GoRoute(
            path: '/home',
            builder: (_, _) => const Scaffold(body: Text('Home Screen')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            languageStoreOverride(),
            userOverride(testUser),
            userIdProvider.overrideWithValue(testUser.uid),
            actionLibraryProvider.overrideWith((ref) async => testActions),
            filteredActionsProvider.overrideWith(
              (ref) => AsyncValue.data(testActions),
            ),
          ],
          child: MaterialApp.router(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();

      expect(find.text('Home Screen'), findsOneWidget);
      expect(find.byType(ActionLogScreen), findsNothing);
    });

    testWidgets('displays search text field', (tester) async {
      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsOneWidget);
      expect(find.byIcon(Icons.search), findsOneWidget);
    });

    testWidgets('pre-selects filter from initialCategory', (tester) async {
      await tester.pumpWidget(buildScreen(initialCategory: 'transport'));
      await tester.pumpAndSettle();

      expect(
        ProviderScope.containerOf(
          tester.element(find.byType(ActionCategoryTabs)),
        ).read(selectedCategoryProvider),
        ActionCategory.transport,
      );
      // Only the single transport action passes the filter.
      expect(find.byType(ActionCard), findsOneWidget);
    });

    testWidgets('pre-selects the SDG filter from initialSdg', (tester) async {
      await tester.pumpWidget(buildScreen(initialSdg: 13));
      await tester.pumpAndSettle();

      expect(
        ProviderScope.containerOf(
          tester.element(find.byType(ActionCategoryTabs)),
        ).read(selectedSdgFilterProvider),
        13,
      );
    });

    testWidgets('shows all actions when initialCategory is unknown', (
      tester,
    ) async {
      await tester.pumpWidget(buildScreen(initialCategory: 'not-a-category'));
      await tester.pumpAndSettle();

      expect(
        ProviderScope.containerOf(
          tester.element(find.byType(ActionCategoryTabs)),
        ).read(selectedCategoryProvider),
        isNull,
      );
      expect(find.byType(ActionCard), findsAtLeast(2));
    });

    // End-to-end through the REAL filter chain (no filteredActionsProvider
    // override) to prove initialCategory actually narrows the grid.
    testWidgets('initialCategory filters the real action grid', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          overrides: [
            userOverride(testUser),
            userIdProvider.overrideWithValue(testUser.uid),
            actionLibraryProvider.overrideWith((ref) async => testActions),
          ],
          child: const ActionLogScreen(initialCategory: 'transport'),
        ),
      );
      await tester.pumpAndSettle();

      // Only the single transport action survives the real filter.
      expect(find.byType(ActionCard), findsOneWidget);
      expect(find.text('Bike to Work'), findsOneWidget);
    });

    testWidgets('displays action cards when data is loaded', (tester) async {
      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      expect(find.byType(ActionCard), findsAtLeast(1));
    });

    testWidgets('displays loading indicator when loading', (tester) async {
      await tester.pumpWidget(buildScreen(isLoading: true));
      // Use pump instead of pumpAndSettle for loading states
      await tester.pump();

      expect(find.byType(SkeletonGrid), findsOneWidget);
    });

    testWidgets('displays empty state when no actions match filter', (
      tester,
    ) async {
      await tester.pumpWidget(buildScreen(actions: []));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.search_off), findsOneWidget);
    });

    testWidgets('search field has clear button when text entered', (
      tester,
    ) async {
      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      // Initially no clear button
      expect(find.byIcon(Icons.clear), findsNothing);

      // Enter text in search field
      await tester.enterText(find.byType(TextField), 'recycle');
      await tester.pump();

      // Clear button should appear
      expect(find.byIcon(Icons.clear), findsOneWidget);
    });

    testWidgets('clear button clears search text', (tester) async {
      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      // Enter text
      await tester.enterText(find.byType(TextField), 'test');
      await tester.pump();

      // Tap clear button
      await tester.tap(find.byIcon(Icons.clear));
      await tester.pump();

      // Text field should be empty
      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.controller?.text, isEmpty);
    });

    testWidgets('tiles are as tall as their content, not taller', (
      tester,
    ) async {
      // A 0.9 aspect ratio made a 179pt-wide cell 199pt tall while the
      // tallest tile drew 180, leaving dead space above and
      // below every card.
      tester.view.physicalSize = const Size(402, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      final tile = tester.getRect(find.byType(ActionTile).first);
      expect(tile.height, lessThan(185));
      expect(tile.height, greaterThan(170));
    });

    testWidgets('tiles still fit their content at larger text scales', (
      tester,
    ) async {
      // The trim must not come out of accessibility: the cell grows
      // with the text scale, because the text block is the only part
      // of a tile that does.
      final scalers = {
        '1.0': TextScaler.noScaling,
        '1.3': const TextScaler.linear(1.3),
        '2.0': const TextScaler.linear(2),
        'Android nonlinear 200%': const NonlinearScaler200(),
      };
      for (final MapEntry(key: name, value: scaler) in scalers.entries) {
        tester.view.physicalSize = const Size(402, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(buildScreen(scaler: scaler));
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'a tile overflowed at text scale $name',
        );
      }
    });

    testWidgets('grid has 2 columns', (tester) async {
      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      final gridView = tester.widget<GridView>(find.byType(GridView));
      final delegate =
          gridView.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      expect(delegate.crossAxisCount, 2);
    });

    testWidgets('displays correct number of action cards', (tester) async {
      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      // Should display action cards for test data (some may be off-screen in GridView)
      expect(find.byType(ActionCard), findsAtLeast(2));
    });

    testWidgets('displays SDG filter chips', (tester) async {
      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      expect(find.byType(SdgFilterChips), findsOneWidget);
    });

    final loggedUser = testUser.copyWith(totalActionsCount: 3);

    testWidgets('recent actions open and close above the list', (tester) async {
      useTallView(tester);
      var reads = 0;
      await tester.pumpWidget(
        buildScreen(
          user: loggedUser,
          recent: [testActions[2], testActions.first],
          onRecentRead: () => reads++,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('All actions'), findsOneWidget);
      expect(find.byType(ActionCard), findsNWidgets(4));
      expect(reads, 0, reason: 'a closed section costs no read');

      await tester.tap(find.text('Recent Actions'));
      await tester.pumpAndSettle();
      expect(cardIds(tester).take(2), ['action3', 'action1']);
      expect(find.byType(ActionCard), findsNWidgets(6));

      await tester.tap(find.text('Recent Actions'));
      await tester.pumpAndSettle();
      expect(find.byType(ActionCard), findsNWidgets(4));

      await tester.tap(find.text('Recent Actions'));
      await tester.pump();
      expect(find.byType(ActionCard), findsNWidgets(6));
      expect(reads, 1);
    });

    testWidgets('the recent actions title is a button that says its state', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        buildScreen(user: loggedUser, recent: [testActions.first]),
      );
      await tester.pumpAndSettle();
      final title = find.bySemanticsLabel('Recent Actions');
      expect(
        tester.getSemantics(title),
        isSemantics(
          isButton: true,
          isHeader: true,
          hasTapAction: true,
          hasExpandedState: true,
          isExpanded: false,
        ),
      );
      expect(tester.getSize(title).height, greaterThanOrEqualTo(48));

      await tester.tap(title);
      await tester.pumpAndSettle();
      expect(tester.getSemantics(title), isSemantics(isExpanded: true));
      semantics.dispose();
    });

    testWidgets('a filter hides the recents and brings them back unread', (
      tester,
    ) async {
      var reads = 0;
      await tester.pumpWidget(
        buildScreen(
          user: loggedUser,
          recent: [testActions.first],
          onRecentRead: () => reads++,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Recent Actions'));
      await tester.pumpAndSettle();
      final goal = ProviderScope.containerOf(
        tester.element(find.byType(ActionLogScreen)),
      ).read(selectedSdgFilterProvider.notifier)..select(11);
      await tester.pumpAndSettle();
      expect(find.text('Recent Actions'), findsNothing);

      goal.clear();
      await tester.pump();

      expect(find.text('Recent Actions'), findsOneWidget);
      expect(reads, 1);
    });

    testWidgets('open recents show blocks, then a retry after an error', (
      tester,
    ) async {
      useTallView(tester);
      final gate = Completer<void>();
      var reads = 0;
      await tester.pumpWidget(
        buildScreen(
          user: loggedUser,
          recentGate: gate,
          onRecentRead: () => reads++,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Recent Actions'));
      await tester.pump();
      expect(find.byType(SkeletonGrid), findsOneWidget);

      gate.completeError(StateError('offline'));
      await tester.pump();
      await tester.pump();
      expect(find.byType(ErrorDisplay), findsOneWidget);
      expect(reads, 1);

      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(reads, 2);
    });

    testWidgets('the retry of the recents reloads a failed library', (
      tester,
    ) async {
      useTallView(tester);
      var libraryReads = 0;
      await tester.pumpWidget(
        createTestWidget(
          overrides: [
            userOverride(loggedUser),
            userIdProvider.overrideWithValue(testUser.uid),
            actionLibraryProvider.overrideWith((_) async {
              if (++libraryReads == 1) throw StateError('offline');
              return testActions;
            }),
            recentActionsProvider.overrideWith(
              (ref) async => ref.watch(actionLibraryProvider.future),
            ),
          ],
          child: const ActionLogScreen(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Recent Actions'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorDisplay), findsNWidgets(2));

      await tester.tap(find.text('Retry').first);
      await tester.pumpAndSettle();

      expect(find.byType(ErrorDisplay), findsNothing);
      expect(find.byType(ActionCard), findsNWidgets(8));
      expect(libraryReads, 2);
    });

    testWidgets('a filtered route has its filter row from the first frame', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildScreen(user: loggedUser, initialCategory: 'transport'),
      );
      expect(find.text('Clear filters'), findsOneWidget);
      expect(find.text('Recent Actions'), findsNothing);

      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();
      expect(find.text('Clear filters'), findsNothing);
      expect(find.text('Recent Actions'), findsOneWidget);
    });

    testWidgets('a log leaves the open recents in place', (tester) async {
      useTallView(tester);
      final user = StreamController<AppUserModel?>();
      addTearDown(user.close);
      var reads = 0;
      await tester.pumpWidget(
        buildScreen(
          userStream: user.stream,
          recent: [testActions[2], testActions.first],
          onRecentRead: () => reads++,
        ),
      );
      user.add(loggedUser);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Recent Actions'));
      await tester.pumpAndSettle();
      List<Offset> places() => [
        for (final card in tester.elementList(find.byType(ActionCard)))
          tester.getTopLeft(find.byWidget(card.widget)),
      ];
      final before = places();

      user.add(loggedUser.copyWith(totalActionsCount: 4));
      await tester.pumpAndSettle();

      expect(places(), before);
      expect(cardIds(tester).take(2), ['action3', 'action1']);
      expect(reads, 1);
    });

    testWidgets('only custom logs: open recents say there are none', (
      tester,
    ) async {
      await tester.pumpWidget(buildScreen(user: loggedUser));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Recent Actions'));
      await tester.pumpAndSettle();

      expect(find.text('No actions found'), findsOneWidget);
    });

    testWidgets('no logs, no section titles', (tester) async {
      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      expect(find.text('Recent Actions'), findsNothing);
      expect(find.text('All actions'), findsNothing);
    });

    testWidgets('one tap clears category, goal and search', (tester) async {
      useTallView(tester);
      await tester.pumpWidget(
        buildScreen(initialCategory: 'transport', initialSdg: 11),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'bike');
      await tester.pump(const Duration(seconds: 1));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(ActionLogScreen)),
      );
      expect(container.read(actionSearchQueryProvider), 'bike');
      expect(container.read(selectedSdgFilterProvider), 11);

      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();

      expect(container.read(selectedCategoryProvider), isNull);
      expect(container.read(selectedSdgFilterProvider), isNull);
      expect(container.read(actionSearchQueryProvider), isEmpty);
      expect(find.text('bike'), findsNothing);
      expect(find.text('Clear filters'), findsNothing);
      expect(find.byType(ActionCard), findsNWidgets(4));
    });

    for (final locale in AppLocalizations.supportedLocales) {
      for (final width in testPhoneWidths) {
        testWidgets('recents and clear fit in $locale at $width pt', (
          tester,
        ) async {
          sizeViewport(tester, size: Size(width, 900));
          await tester.pumpWidget(
            buildScreen(
              locale: locale,
              user: loggedUser,
              recent: testActions,
              scaler: const TextScaler.linear(2),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byIcon(Icons.expand_more));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          ProviderScope.containerOf(
            tester.element(find.byType(ActionLogScreen)),
          ).read(selectedSdgFilterProvider.notifier).select(11);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('the goal chips scroll away, the search stays', (tester) async {
      await tester.pumpWidget(
        buildScreen(
          actions: [
            for (var i = 0; i < 30; i++)
              testActions.first.copyWith(id: 'many$i'),
          ],
        ),
      );
      await tester.pumpAndSettle();
      double visibleChips() =>
          tester
              .getRect(find.byType(SdgFilterChips, skipOffstage: false))
              .bottom -
          tester.getRect(find.byType(NestedScrollView)).top;
      expect(visibleChips(), isPositive);

      await tester.fling(
        find.byType(ActionCard).first,
        const Offset(0, -400),
        1500,
      );
      await tester.pumpAndSettle();

      expect(visibleChips(), isNonPositive);
      expect(find.byType(TextField).hitTestable(), findsOneWidget);
    });

    testWidgets('the sort control shares the search row', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      // It used to sit on a row of its own, right-aligned, with dead
      // space beside it. Same row now, and icon-only so the search
      // field keeps its width.
      expect(find.byIcon(Icons.sort), findsOneWidget);
      final search = tester.getRect(find.byType(TextField).first);
      final sort = tester.getRect(find.byType(ActionSortDropdown));
      expect(sort.center.dy, closeTo(search.center.dy, 1));
      expect(sort.left, greaterThan(search.right));
      // The labelled chip left the field 107px wide on a 360pt phone.
      expect(search.width, greaterThan(250));
    });

    testWidgets('SDG filter shows All chip', (tester) async {
      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      expect(find.text('All'), findsAtLeast(1));
    });

    // Only transport and food get a grid tile: both bank the choice
    // their calculator produces. Energy banks nothing (decision 8.18),
    // so a tile in a grid of loggable actions would promise a log it
    // cannot deliver -- its calculator and its two teaching surfaces
    // live on the Explore tab.
    //
    // The grid needs a tall viewport here: at the default 800x600 the
    // second row of tiles is never built, so a missing tile and an
    // off-screen one look the same.
    testWidgets('the energy category shows actions only, no calculator tile', (
      tester,
    ) async {
      useTallView(tester);
      await tester.pumpWidget(buildScreen(initialCategory: 'energy'));
      await tester.pumpAndSettle();

      expect(find.text('Compare home energy use'), findsNothing);
      expect(find.text('Where your energy goes'), findsNothing);
      // Just the one energy action, and its own tile is the only one.
      expect(find.byType(ActionCard), findsOneWidget);
      expect(find.text('Switch Off Standby'), findsOneWidget);
      expect(find.byType(ActionTile), findsNWidgets(1));
    });

    testWidgets('the transport category still shows exactly one tile', (
      tester,
    ) async {
      useTallView(tester);
      await tester.pumpWidget(buildScreen(initialCategory: 'transport'));
      await tester.pumpAndSettle();

      expect(find.text('Log a Custom Transport action'), findsOneWidget);
      expect(find.byType(ActionTile), findsNWidgets(2));
    });

    testWidgets('the food category still shows exactly one tile', (
      tester,
    ) async {
      useTallView(tester);
      await tester.pumpWidget(buildScreen(initialCategory: 'food'));
      await tester.pumpAndSettle();

      expect(find.text('Log a Custom Food action'), findsOneWidget);
      expect(find.byType(ActionTile), findsNWidgets(2));
    });

    testWidgets('an empty filter result still shows no tiles', (tester) async {
      // Shipped behavior: a search that matches nothing must not leave
      // the calculator tile orphaned above the empty state. Transport,
      // because that is a category that still has a tile to orphan.
      await tester.pumpWidget(
        buildScreen(actions: [], initialCategory: 'transport'),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.search_off), findsOneWidget);
      expect(find.byType(ActionTile), findsNothing);
    });

    testWidgets('the app bar has no actions', (tester) async {
      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      final actions = tester.widget<AppBar>(find.byType(AppBar)).actions;
      expect(actions ?? const <Widget>[], isEmpty);
    });

    List<String> shuffledIds(List<ActionModel> actions, int seed) =>
        [for (final a in actions) a.id]..shuffle(Random(seed));

    final startShuffled = selectedSortOptionProvider.overrideWithBuild(
      (_, _) => ActionSortOption.random,
    );

    testWidgets('one shuffle per mount, a chosen sort across mounts', (
      tester,
    ) async {
      useTallView(tester);
      var seedBuilds = 0;
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, _) => const Scaffold(body: Text('Home Screen')),
          ),
          GoRoute(
            path: '/log-action',
            builder: (_, _) => const ActionLogScreen(),
          ),
          GoRoute(
            path: '/quiz',
            builder: (_, _) => const Scaffold(body: Text('Quiz Screen')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            languageStoreOverride(),
            userOverride(testUser),
            userIdProvider.overrideWithValue(testUser.uid),
            actionLibraryProvider.overrideWith((ref) async => testActions),
            actionShuffleSeedProvider.overrideWith((ref) => ++seedBuilds),
            startShuffled,
          ],
          child: MaterialApp.router(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(seedBuilds, 0);

      unawaited(router.push('/log-action'));
      await tester.pumpAndSettle();
      expect(seedBuilds, 1);
      expect(cardIds(tester), shuffledIds(testActions, 1));

      unawaited(router.push('/quiz'));
      await tester.pumpAndSettle();
      router.pop();
      await tester.pumpAndSettle();
      expect(seedBuilds, 1);

      await tester.tap(find.byType(ActionSortDropdown));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Points (High to Low)'));
      await tester.pumpAndSettle();

      router.go('/home');
      await tester.pumpAndSettle();
      unawaited(router.push('/log-action'));
      await tester.pumpAndSettle();

      expect(seedBuilds, 2);
      expect(
        ProviderScope.containerOf(
          tester.element(find.byType(ActionSortDropdown)),
        ).read(selectedSortOptionProvider),
        ActionSortOption.pointsHighToLow,
      );
      expect(find.byIcon(Icons.sort), findsOneWidget);
    });

    testWidgets('picking Shuffle while active reshuffles the grid', (
      tester,
    ) async {
      useTallView(tester);
      var seedBuilds = 0;
      await tester.pumpWidget(
        createTestWidget(
          overrides: [
            userOverride(testUser),
            userIdProvider.overrideWithValue(testUser.uid),
            actionLibraryProvider.overrideWith((ref) async => testActions),
            actionShuffleSeedProvider.overrideWith((ref) => ++seedBuilds),
            startShuffled,
          ],
          child: const ActionLogScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(cardIds(tester), shuffledIds(testActions, 1));

      await tester.tap(find.byType(ActionSortDropdown));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Shuffle'));
      await tester.pumpAndSettle();

      expect(seedBuilds, 2);
      expect(cardIds(tester), shuffledIds(testActions, 2));
    });

    testWidgets('the custom-action tile stays first under Shuffle', (
      tester,
    ) async {
      useTallView(tester);
      const seed = 1;
      final actions = [
        ...testActions,
        const ActionModel(
          id: 'transport2',
          nameEn: 'Take the Train',
          nameJa: '電車に乗る',
          category: 'transport',
          points: 10,
        ),
        const ActionModel(
          id: 'transport3',
          nameEn: 'Car Share',
          nameJa: 'カーシェア',
          category: 'transport',
          points: 8,
        ),
      ];
      await tester.pumpWidget(
        createTestWidget(
          overrides: [
            userOverride(testUser),
            userIdProvider.overrideWithValue(testUser.uid),
            actionLibraryProvider.overrideWith((ref) async => actions),
            actionShuffleSeedProvider.overrideWith((ref) => seed),
            startShuffled,
          ],
          child: const ActionLogScreen(initialCategory: 'transport'),
        ),
      );
      await tester.pumpAndSettle();

      final tiles = tester.widgetList<ActionTile>(find.byType(ActionTile));
      expect(tiles.first.title, 'Log a Custom Transport action');
      final transportIds = {
        for (final a in actions)
          if (a.category == 'transport') a.id,
      };
      expect(cardIds(tester), [
        for (final id in shuffledIds(actions, seed))
          if (transportIds.contains(id)) id,
      ]);
    });

    group('a pinned challenge action', () {
      final actions = [
        ...testActions,
        const ActionModel(
          id: 'transport2',
          nameEn: 'Take the Train',
          nameJa: '電車に乗る',
          category: 'transport',
          points: 10,
        ),
        const ActionModel(
          id: 'transport3',
          nameEn: 'Car Share',
          nameJa: 'カーシェア',
          category: 'transport',
          points: 8,
        ),
      ];

      Future<void> open(
        WidgetTester tester, {
        String category = 'transport',
        String? action,
        bool log = false,
        Future<List<ActionModel>> Function()? library,
      }) async {
        useTallView(tester);
        await tester.pumpWidget(
          createTestWidget(
            overrides: [
              userOverride(testUser),
              userIdProvider.overrideWithValue(testUser.uid),
              actionLibraryProvider.overrideWith(
                (ref) => library?.call() ?? Future.value(actions),
              ),
              actionShuffleSeedProvider.overrideWith((ref) => 1),
            ],
            child: ActionLogScreen(
              initialCategory: category,
              initialActionId: action,
              logInitialAction: log,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      ShapeBorder? tileShape(WidgetTester tester, String title) => tester
          .widget<Card>(
            find.descendant(
              of: find.widgetWithText(ActionTile, title),
              matching: find.byType(Card),
            ),
          )
          .shape;

      testWidgets('counts as a filter that "Clear filters" removes', (
        tester,
      ) async {
        await open(tester, category: '', action: 'transport3');
        final container = ProviderScope.containerOf(
          tester.element(find.byType(ActionLogScreen)),
        );
        expect(container.read(selectedCategoryProvider), isNull);
        expect(container.read(pinnedActionIdProvider), 'transport3');

        await tester.tap(find.text('Clear filters'));
        await tester.pumpAndSettle();

        expect(container.read(pinnedActionIdProvider), isNull);
        expect(find.text('Clear filters'), findsNothing);
      });

      testWidgets('leads the grid, ahead of the calculator entry', (
        tester,
      ) async {
        await open(tester, action: 'transport3');

        final titles = [
          for (final tile in tester.widgetList<ActionTile>(
            find.byType(ActionTile),
          ))
            tile.title,
        ];
        expect(titles.take(2), ['Car Share', 'Log a Custom Transport action']);
        expect(titles, hasLength(4));
      });

      testWidgets('is ringed in tertiary and named for screen readers', (
        tester,
      ) async {
        await open(tester, action: 'transport3');

        final scheme = Theme.of(
          tester.element(find.byType(ActionLogScreen)),
        ).colorScheme;
        final shape = tileShape(tester, 'Car Share')! as RoundedRectangleBorder;
        expect(shape.side.color, scheme.tertiary);
        expect(shape.side.width, 2);
        expect(tileShape(tester, 'Take the Train'), isNull);
        final pinnedTile = find.widgetWithText(ActionTile, 'Car Share');
        final cardTop = tester
            .getTopLeft(
              find
                  .descendant(of: pinnedTile, matching: find.byType(Material))
                  .first,
            )
            .dy;
        final bar = find.descendant(
          of: pinnedTile,
          matching: find.byWidgetPredicate(
            (w) => w is Container && w.constraints?.maxHeight == 4,
          ),
        );
        expect(tester.getTopLeft(bar).dy - cardTop, ringWidth);
        expect(tester.getSize(bar).height, 4);
        expect(
          tester.getSemantics(find.text('Car Share')),
          isSemantics(
            label: 'Car Share\n8 points',
            hint: 'Daily action challenge',
            hasTapAction: true,
          ),
        );
        expect(
          tester.getSemantics(find.text('Take the Train')),
          isNot(isSemantics(hint: 'Daily action challenge')),
        );
      });

      testWidgets('leads a category without a calculator entry', (
        tester,
      ) async {
        await open(tester, category: 'energy', action: 'action4');

        expect(
          tester.widgetList<ActionTile>(find.byType(ActionTile)).first.title,
          'Switch Off Standby',
        );
        expect(tileShape(tester, 'Switch Off Standby'), isNotNull);
      });

      testWidgets('lasts one visit only', (tester) async {
        useTallView(tester);
        final router = GoRouter(
          initialLocation: '/home',
          routes: [
            GoRoute(
              path: '/home',
              builder: (_, _) => const Scaffold(body: Text('Home Screen')),
            ),
            GoRoute(
              path: '/log-action',
              builder: (_, state) => ActionLogScreen(
                initialCategory: state.uri.queryParameters['category'],
                initialActionId: state.uri.queryParameters['action'],
              ),
            ),
          ],
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              languageStoreOverride(),
              userOverride(testUser),
              userIdProvider.overrideWithValue(testUser.uid),
              actionLibraryProvider.overrideWith((ref) async => actions),
            ],
            child: MaterialApp.router(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();
        bool ringed() => tester
            .widgetList<ActionTile>(find.byType(ActionTile))
            .any((tile) => tile.highlighted);

        unawaited(router.push('/log-action?category=energy&action=action4'));
        await tester.pumpAndSettle();
        expect(ringed(), isTrue);

        router.pop();
        await tester.pumpAndSettle();
        unawaited(router.push('/log-action'));
        await tester.pumpAndSettle();
        expect(find.byType(ActionTile), findsWidgets);
        expect(ringed(), isFalse);
      });

      testWidgets('a reminder opens its log dialog, unringed', (tester) async {
        await open(tester, action: 'transport3', log: true);

        expect(find.byType(ActionLogConfirmationDialog), findsOneWidget);
        expect(
          tester
              .widgetList<ActionTile>(find.byType(ActionTile))
              .where((tile) => tile.highlighted),
          isEmpty,
        );
      });

      testWidgets('a reminder survives a library that fails', (tester) async {
        await open(
          tester,
          action: 'transport3',
          log: true,
          library: () => Future.error(Exception('offline')),
        );

        expect(tester.takeException(), isNull);
        expect(find.byType(ActionLogConfirmationDialog), findsNothing);
      });

      testWidgets('without one, no tile is ringed', (tester) async {
        await open(tester);

        for (final tile in tester.widgetList<ActionTile>(
          find.byType(ActionTile),
        )) {
          expect(tile.highlighted, isFalse, reason: tile.title);
        }
        expect(
          tester.widgetList<ActionTile>(find.byType(ActionTile)).first.title,
          'Log a Custom Transport action',
        );
      });
    });

    group('the title is not scaled down at 320pt', () {
      setUpAll(loadTestFonts);

      for (final (locale, title, width, theme) in [
        (
          const Locale('ja'),
          'アクションを記録',
          320.0,
          ThemeData(fontFamily: 'FlutterTest'),
        ),
        (const Locale('es'), 'Registrar acción', 320.0, null),
      ]) {
        testWidgets(locale.languageCode, (tester) async {
          tester.view.physicalSize = Size(width, 800);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(buildScreen(locale: locale, theme: theme));
          await tester.pumpAndSettle();

          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.byType(AppBar),
              matching: find.text(title),
            ),
          );
          final drawn = MatrixUtils.transformRect(
            paragraph.getTransformTo(null),
            Offset.zero & paragraph.size,
          );
          expect(drawn.width, closeTo(paragraph.size.width, 0.01));
        });
      }
    });
  });
}
