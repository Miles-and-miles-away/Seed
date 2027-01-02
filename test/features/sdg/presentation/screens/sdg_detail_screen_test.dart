import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/core/theme/app_theme.dart';
import 'package:seed_app/features/sdg/data/sdg_goals_loader.dart';
import 'package:seed_app/features/sdg/presentation/providers/sdg_providers.dart';
import 'package:seed_app/features/sdg/presentation/screens/sdg_detail_screen.dart';
import 'package:seed_app/features/sdg/presentation/widgets/sdg_impact_card.dart';
import 'package:seed_app/features/sdg/presentation/widgets/sdg_progress_chart_viewer.dart';
import 'package:seed_app/features/sdg/presentation/widgets/sdg_targets_section.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';

import '../../../../helpers/test_helpers.dart';

void main() {
  group('SdgDetailScreen', () {
    late MockFirebaseAuth mockFirebaseAuth;
    late FakeFirebaseFirestore fakeFirestore;
    late SdgGoalsData sdgData;

    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      sdgData = await loadSdgGoals();
    });

    setUp(() {
      mockFirebaseAuth = createMockFirebaseAuth();
      fakeFirestore = FakeFirebaseFirestore();
    });

    void setLargeScreenSize(WidgetTester tester) {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());
    }

    Widget buildTestWidget(int goalNumber, {String language = 'en'}) {
      return createTestWidget(
        firebaseAuth: mockFirebaseAuth,
        firestore: fakeFirestore,
        overrides: [
          sdgGoalsDataProvider.overrideWith((ref) async => sdgData),
          currentLanguageProvider.overrideWith((ref) => language),
        ],
        child: SdgDetailScreen(goalNumber: goalNumber),
      );
    }

    testWidgets('displays goal 1 correctly', (tester) async {
      setLargeScreenSize(tester);
      await tester.pumpWidget(buildTestWidget(1));
      await tester.pump();

      expect(find.text('No Poverty'), findsOneWidget);
      expect(find.text('Goal 1'), findsOneWidget);
      expect(find.text('UN SDG'), findsOneWidget);
    });

    testWidgets('displays goal 13 Climate Action correctly', (tester) async {
      setLargeScreenSize(tester);
      await tester.pumpWidget(buildTestWidget(13));
      await tester.pump();

      expect(find.text('Climate Action'), findsOneWidget);
      expect(find.text('Goal 13'), findsOneWidget);
    });

    testWidgets('displays About this Goal section', (tester) async {
      setLargeScreenSize(tester);
      await tester.pumpWidget(buildTestWidget(13));
      await tester.pump();

      expect(find.text('About this Goal'), findsOneWidget);
      expect(find.byIcon(Icons.article_outlined), findsOneWidget);
    });

    testWidgets('orders About, Global progress, then Your Impact', (
      tester,
    ) async {
      // Tall enough that every section builds, so the comparison sees
      // all three rather than only what fits above the fold.
      tester.view.physicalSize = const Size(800, 6000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(buildTestWidget(13));
      await tester.pump();

      // World state before personal state: the goal's own progress
      // frames what a user's contribution is measured against.
      final about = tester.getTopLeft(find.byType(SdgTargetsSection)).dy;
      final global = tester.getTopLeft(find.byType(SdgProgressChartViewer)).dy;
      final impact = tester.getTopLeft(find.byType(SdgImpactCard)).dy;
      expect(about, lessThan(global));
      expect(global, lessThan(impact));
    });

    testWidgets('displays expand chevron in targets section', (tester) async {
      setLargeScreenSize(tester);
      await tester.pumpWidget(buildTestWidget(1));
      await tester.pump();

      expect(find.byIcon(Icons.expand_more), findsOneWidget);
    });

    testWidgets('renders Hero widget for animation', (tester) async {
      setLargeScreenSize(tester);
      await tester.pumpWidget(buildTestWidget(1));
      await tester.pump();

      expect(find.byType(Hero), findsAtLeast(1));
    });

    testWidgets('renders goal badge container', (tester) async {
      setLargeScreenSize(tester);
      await tester.pumpWidget(buildTestWidget(5));
      await tester.pump();

      expect(find.text('Goal 5'), findsOneWidget);
      expect(find.text('Gender Equality'), findsOneWidget);
    });

    testWidgets('defaults to first goal if invalid number', (tester) async {
      setLargeScreenSize(tester);
      await tester.pumpWidget(buildTestWidget(99));
      await tester.pump();

      expect(find.text('No Poverty'), findsOneWidget);
    });

    testWidgets('displays goal 17 correctly', (tester) async {
      setLargeScreenSize(tester);
      await tester.pumpWidget(buildTestWidget(17));
      await tester.pump();

      expect(find.text('Partnerships for the Goals'), findsOneWidget);
      expect(find.text('Goal 17'), findsOneWidget);
    });

    testWidgets('app bar is pinned', (tester) async {
      setLargeScreenSize(tester);
      await tester.pumpWidget(buildTestWidget(1));
      await tester.pump();

      final sliverAppBar = tester.widget<SliverAppBar>(
        find.byType(SliverAppBar),
      );
      expect(sliverAppBar.pinned, isTrue);
    });

    testWidgets('app bar has correct expanded height', (tester) async {
      setLargeScreenSize(tester);
      await tester.pumpWidget(buildTestWidget(1));
      await tester.pump();

      final sliverAppBar = tester.widget<SliverAppBar>(
        find.byType(SliverAppBar),
      );
      expect(sliverAppBar.expandedHeight, 200);
    });

    testWidgets('shows the goal icon for the app language', (tester) async {
      setLargeScreenSize(tester);
      await tester.pumpWidget(buildTestWidget(1, language: 'es'));
      await tester.pump();

      expect(
        find.image(
          const AssetImage('assets/images/sdg_icons/es/sdg_icon_01.webp'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('description is contained in styled container', (tester) async {
      setLargeScreenSize(tester);
      await tester.pumpWidget(buildTestWidget(1));
      await tester.pump();

      expect(find.byType(Container), findsWidgets);
    });

    testWidgets('learn-only goal shows explanation text', (tester) async {
      // Tall enough that the banner under the chart builds.
      sizeViewport(tester, size: const Size(800, 6000));
      await tester.pumpWidget(buildTestWidget(4));
      await tester.pump();

      // The banner is not tappable, so it carries the learn-only glyph.
      final banner = find.ancestor(
        of: find.textContaining('This goal addresses systemic issues'),
        matching: find.byType(Row),
      );
      expect(
        find.descendant(of: banner, matching: find.byIcon(Icons.menu_book)),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.info_outline), findsNothing);
    });
  });

  testWidgets('the goal links read on the page and name their goal', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final data = await tester.runAsync(loadSdgGoals);
    await tester.pumpWidget(
      createTestWidget(
        firebaseAuth: createMockFirebaseAuth(),
        firestore: FakeFirebaseFirestore(),
        theme: appTheme(Brightness.light),
        overrides: [
          sdgGoalsDataProvider.overrideWith((ref) async => data!),
          currentLanguageProvider.overrideWith((ref) => 'en'),
        ],
        child: const SdgDetailScreen(goalNumber: 6),
      ),
    );
    await tester.pump();

    final link = find.bySemanticsLabel(
      'Goal 7: ${data!.goals[6].shortTitle('en')}',
    );
    await tester.scrollUntilVisible(
      link,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    final onSurface = appTheme(Brightness.light).colorScheme.onSurface;
    expect(link, findsOneWidget);
    expect(tester.widget<Text>(find.text('7')).style?.color, onSurface);
    expect(
      tester.widget<Icon>(find.byIcon(Icons.arrow_circle_right_rounded)).color,
      onSurface,
    );
    semantics.dispose();
  });
}
