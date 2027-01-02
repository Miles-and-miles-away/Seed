import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/sdg/data/sdg_data.dart';
import 'package:seed_app/features/sdg/data/sdg_targets.dart';
import 'package:seed_app/features/sdg/presentation/providers/sdg_providers.dart';
import 'package:seed_app/features/sdg/presentation/widgets/sdg_section_header.dart';
import 'package:seed_app/features/sdg/presentation/widgets/sdg_targets_section.dart';

import '../../../../helpers/test_helpers.dart';

void main() {
  const testGoal = SdgGoal(
    number: 13,
    titleEn: 'Climate Action',
    shortTitleEn: 'Climate Action',
    descriptionEn:
        'Take urgent action to combat climate '
        'change and its impacts.',
    color: Color(0xFF407F46),
  );

  late Map<int, List<SdgTarget>> allTargets;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final jsonString = await rootBundle.loadString('data/app/sdg_targets.json');
    final json = jsonDecode(jsonString) as Map<String, dynamic>;
    allTargets = {};
    for (final entry in json.entries) {
      final goalNumber = int.parse(entry.key);
      final targets = (entry.value as List<dynamic>)
          .map((e) => SdgTarget.fromJson(e as Map<String, dynamic>))
          .toList();
      allTargets[goalNumber] = targets;
    }
  });

  Widget buildTestWidget({SdgGoal goal = testGoal}) {
    return createTestWidget(
      scaffold: true,
      overrides: [
        sdgTargetsDataProvider.overrideWith((ref) async => allTargets),
      ],
      child: SingleChildScrollView(
        child: SdgTargetsSection(goal: goal, locale: 'en'),
      ),
    );
  }

  group('SdgTargetsSection', () {
    testWidgets('links a goal with a key figure to its sources entry', (
      tester,
    ) async {
      final launched = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/url_launcher'),
        (call) async {
          launched.add((call.arguments as Map)['url']);
          return true;
        },
      );
      const goal = SdgGoal(
        number: 1,
        titleEn: 'No Poverty',
        shortTitleEn: 'No Poverty',
        descriptionEn: 'End poverty.',
        color: Color(0xFFE5243B),
        keyFigureEn: '800 million',
      );
      await tester.pumpWidget(buildTestWidget(goal: goal));
      await tester.pump();
      await tester.tap(
        find.textContaining('See quote and source on our website'),
      );
      await tester.pump();
      expect(
        launched,
        contains('https://seedahabit.com/sources?lang=en#sdg-1'),
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pump();
      expect(
        find.textContaining('See quote and source on our website'),
        findsNothing,
      );
    });

    testWidgets('displays "About this Goal" header', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pump();

      expect(find.text('About this Goal'), findsOneWidget);
    });

    testWidgets('displays the article icon, not the info glyph', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pump();

      expect(find.byIcon(Icons.article_outlined), findsOneWidget);
      expect(find.byIcon(Icons.info_outline), findsNothing);
    });

    testWidgets('displays goal description', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pump();

      expect(find.text(testGoal.description('en')), findsOneWidget);
    });

    testWidgets('displays expand_more chevron icon', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pump();

      expect(find.byIcon(Icons.expand_more), findsOneWidget);
    });

    testWidgets('targets section is collapsed by default', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pump();

      final crossFade = tester.widget<AnimatedCrossFade>(
        find.byType(AnimatedCrossFade),
      );
      expect(crossFade.crossFadeState, CrossFadeState.showFirst);
    });

    testWidgets('tapping header expands targets section', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pump();

      await tester.tap(find.text('About this Goal'));
      await tester.pumpAndSettle();

      expect(find.text('UN TARGETS'), findsOneWidget);
    });

    testWidgets('shows correct target count for goal 13', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pump();

      await tester.tap(find.text('About this Goal'));
      await tester.pumpAndSettle();

      final targets = allTargets[13]!;
      for (final target in targets) {
        expect(find.text(target.code), findsOneWidget);
      }
    });

    testWidgets('shows correct target count for goal 1', (tester) async {
      const goal1 = SdgGoal(
        number: 1,
        titleEn: 'No Poverty',
        shortTitleEn: 'No Poverty',
        descriptionEn: 'End poverty in all its forms.',
        color: Color(0xFFE5233D),
      );
      await tester.pumpWidget(buildTestWidget(goal: goal1));
      await tester.pump();

      await tester.tap(find.text('About this Goal'));
      await tester.pumpAndSettle();

      final targets = allTargets[1]!;
      expect(targets.length, 7);
      expect(find.text('1.1'), findsOneWidget);
      expect(find.text('1.b'), findsOneWidget);
    });

    testWidgets('tapping header twice collapses targets', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pump();

      await tester.tap(find.text('About this Goal'));
      await tester.pumpAndSettle();
      final expanded = tester.widget<AnimatedCrossFade>(
        find.byType(AnimatedCrossFade),
      );
      expect(expanded.crossFadeState, CrossFadeState.showSecond);

      await tester.tap(find.text('About this Goal'));
      await tester.pumpAndSettle();
      final collapsed = tester.widget<AnimatedCrossFade>(
        find.byType(AnimatedCrossFade),
      );
      expect(collapsed.crossFadeState, CrossFadeState.showFirst);
    });

    testWidgets('expanding flips the cross-fade and turns the chevron', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pump();

      AnimatedCrossFade fade() =>
          tester.widget<AnimatedCrossFade>(find.byType(AnimatedCrossFade));
      AnimatedRotation chevron() =>
          tester.widget<AnimatedRotation>(find.byType(AnimatedRotation));
      expect(fade().crossFadeState, CrossFadeState.showFirst);
      expect(chevron().turns, 0);

      await tester.tap(find.text('About this Goal'));
      await tester.pumpAndSettle();

      expect(fade().crossFadeState, CrossFadeState.showSecond);
      expect(chevron().turns, 0.5);
    });

    testWidgets('handles goal with many targets (goal 17)', (tester) async {
      const goal17 = SdgGoal(
        number: 17,
        titleEn: 'Partnerships for the Goals',
        shortTitleEn: 'Partnerships',
        descriptionEn: 'Strengthen partnerships.',
        color: Color(0xFF13496B),
      );
      await tester.pumpWidget(buildTestWidget(goal: goal17));
      await tester.pump();

      await tester.tap(find.text('About this Goal'));
      await tester.pumpAndSettle();

      expect(find.text('UN TARGETS'), findsOneWidget);
      expect(find.text('17.1'), findsOneWidget);
    });

    testWidgets('wraps in styled Container with border', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pump();

      final container = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(SdgTargetsSection),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(container.decoration, isNotNull);
    });
  });

  testWidgets('the header is a button that says whether it is open', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();
    final header = find.byType(SdgSectionHeader);

    expect(
      tester.getSemantics(header),
      isSemantics(isButton: true, hasExpandedState: true, isExpanded: false),
    );
    await tester.tap(header);
    await tester.pumpAndSettle();
    expect(tester.getSemantics(header), isSemantics(isExpanded: true));

    final scheme = Theme.of(tester.element(header)).colorScheme;
    expect(
      tester.widget<Text>(find.text('13.1')).style?.color,
      scheme.onSurface,
    );
    semantics.dispose();
  });
}
