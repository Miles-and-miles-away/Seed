import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/core/theme/app_theme.dart';
import 'package:seed_app/core/utils/ja_phrase.dart';
import 'package:seed_app/features/actions/domain/enums/action_category.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/eco_dex/presentation/providers/eco_dex_providers.dart';
import 'package:seed_app/features/explore/explore.dart';
import 'package:seed_app/features/fact_games/fact_games.dart';

import '../../../../helpers/test_helpers.dart';
import '../../../eco_dex/eco_dex_fixtures.dart';
import '../../../fact_games/fact_games_fixtures.dart';

const _titles = [
  'Transport',
  'Food',
  'Home energy',
  'Where your energy goes',
  'Higher or lower?',
  'Fact pairs',
  'Fact recall',
];

const _factGames = {
  'Fact pairs': 'Match each fact to its number',
  'Fact recall': 'Fill in the number in each fact',
};

/// Eco-Dex discoveries: enough to open both fact games unless given.
Override _discovered([int count = factRecallMinEcoDex]) =>
    discoveredEntries(count);

void main() {
  // The app font for every case, so a run of one group lays out like the file.
  setUpAll(loadTestFonts);

  Widget buildScreen({
    Locale locale = const Locale('en'),
    ThemeData? theme,
    TextScaler textScaler = TextScaler.noScaling,
    int discovered = factRecallMinEcoDex,
  }) => createTestWidget(
    locale: locale,
    theme: theme,
    overrides: [_discovered(discovered)],
    child: MediaQuery(
      data: MediaQueryData(textScaler: textScaler),
      child: const ExploreScreen(),
    ),
  );

  /// Whether each break in [lines] falls between two of [phrases].
  bool breaksBetweenPhrases(List<String> lines, List<String> phrases) {
    String bare(String text) => text.replaceAll(' ', '');
    final boundaries = {0};
    var offset = 0;
    for (final phrase in phrases) {
      boundaries.add(offset += bare(phrase).length);
    }
    offset = 0;
    return lines.every(
      (line) => boundaries.contains(offset += bare(line).length),
    );
  }

  group('ExploreScreen', () {
    testWidgets('lists seven tiles in two sections, in order', (tester) async {
      sizeViewport(tester);
      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      expect(find.byType(ExploreTile), findsNWidgets(_titles.length));
      final order = [
        'CALCULATORS',
        ..._titles.take(3),
        'LEARN AND PLAY',
        ..._titles.skip(3),
      ];
      final tops = [for (final t in order) tester.getTopLeft(find.text(t)).dy];
      expect(tops, [...tops]..sort());
      expect(find.text('Two routes, any mix of modes'), findsOneWidget);
      expect(find.text('Which produces more carbon?'), findsOneWidget);
      for (final subtitle in _factGames.values) {
        expect(find.text(subtitle), findsOneWidget);
      }
    });

    testWidgets('both fact games lock with progress and a lock', (
      tester,
    ) async {
      sizeViewport(tester);
      await tester.pumpWidget(buildScreen(discovered: 4));
      await tester.pumpAndSettle();

      for (final (title, needed) in [('Fact pairs', 5), ('Fact recall', 10)]) {
        final tile = find.widgetWithText(ExploreTile, title);
        expect(
          find.descendant(
            of: tile,
            matching: find.text('4 of $needed Eco-Dex entries discovered'),
          ),
          findsOneWidget,
          reason: title,
        );
        expect(
          find.descendant(of: tile, matching: find.byIcon(Icons.lock_outline)),
          findsOneWidget,
          reason: title,
        );
        expect(
          find.descendant(of: tile, matching: find.byIcon(Icons.chevron_right)),
          findsNothing,
          reason: title,
        );
      }
    });

    testWidgets('each fact game opens at its own count as the user doc '
        'changes', (tester) async {
      sizeViewport(tester);
      final users = StreamController<AppUserModel?>();
      addTearDown(users.close);
      AppUserModel user(int entries) => AppUserModel(
        uid: 'u',
        email: 'e',
        ecodexDiscovered: [for (var i = 0; i < entries; i++) 'entry_$i'],
      );
      bool locked(String title) => find
          .descendant(
            of: find.widgetWithText(ExploreTile, title),
            matching: find.byIcon(Icons.lock_outline),
          )
          .evaluate()
          .isNotEmpty;
      await tester.pumpWidget(
        createTestWidget(
          overrides: [
            currentUserProvider.overrideWith((_) => users.stream),
            ecoDexDataProvider.overrideWith(
              (_) async => ecoDexDataFor([
                for (var i = 0; i < 10; i++) ecoDexEntry('entry_$i'),
              ]),
            ),
          ],
          child: const ExploreScreen(),
        ),
      );
      users.add(user(4));
      await tester.pumpAndSettle();
      expect((locked('Fact pairs'), locked('Fact recall')), (true, true));

      users.add(user(5));
      await tester.pumpAndSettle();
      expect((locked('Fact pairs'), locked('Fact recall')), (false, true));
      expect(find.text('5 of 10 Eco-Dex entries discovered'), findsOneWidget);

      users.add(user(10));
      await tester.pumpAndSettle();
      expect((locked('Fact pairs'), locked('Fact recall')), (false, false));
      for (final MapEntry(key: title, value: subtitle) in _factGames.entries) {
        expect(
          find.descendant(
            of: find.widgetWithText(ExploreTile, title),
            matching: find.text(subtitle),
          ),
          findsOneWidget,
          reason: title,
        );
      }
    });

    testWidgets('no progress or lock while the user doc loads', (tester) async {
      sizeViewport(tester);
      final users = StreamController<AppUserModel?>();
      addTearDown(users.close);
      Finder lock(String title) => find.descendant(
        of: find.widgetWithText(ExploreTile, title),
        matching: find.byIcon(Icons.lock_outline),
      );
      await tester.pumpWidget(
        createTestWidget(
          overrides: [currentUserProvider.overrideWith((_) => users.stream)],
          child: const ExploreScreen(),
        ),
      );
      await tester.pump();
      for (final title in _factGames.keys) {
        expect(lock(title), findsNothing, reason: title);
      }
      expect(find.textContaining('Eco-Dex entries discovered'), findsNothing);

      users.add(const AppUserModel(uid: 'u', email: 'e'));
      await tester.pumpAndSettle();
      for (final title in _factGames.keys) {
        expect(lock(title), findsOneWidget, reason: title);
      }
      expect(find.text('0 of 5 Eco-Dex entries discovered'), findsOneWidget);
      expect(find.text('0 of 10 Eco-Dex entries discovered'), findsOneWidget);
    });

    testWidgets('unlocked fact games show their subtitles and chevrons', (
      tester,
    ) async {
      sizeViewport(tester);
      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      for (final MapEntry(key: title, value: subtitle) in _factGames.entries) {
        final tile = find.widgetWithText(ExploreTile, title);
        expect(
          find.descendant(of: tile, matching: find.text(subtitle)),
          findsOneWidget,
          reason: title,
        );
        expect(
          find.descendant(of: tile, matching: find.byIcon(Icons.chevron_right)),
          findsOneWidget,
          reason: title,
        );
        expect(
          find.descendant(of: tile, matching: find.byIcon(Icons.lock_outline)),
          findsNothing,
          reason: title,
        );
      }
    });

    testWidgets('each tile wears its own category colour', (tester) async {
      // All three used to be the same primaryContainer blue, which said
      // nothing about which domain each one leads to.
      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      Color avatarColour(String label) => tester
          .widget<CircleAvatar>(
            find.descendant(
              of: find.widgetWithText(ExploreTile, label),
              matching: find.byType(CircleAvatar),
            ),
          )
          .backgroundColor!;

      for (final (label, category) in const [
        ('Transport', ActionCategory.transport),
        ('Food', ActionCategory.food),
        ('Home energy', ActionCategory.energy),
      ]) {
        expect(
          avatarColour(label),
          category.color.withValues(alpha: opacityLight),
          reason: '$label tile should carry its category colour',
        );
      }
      // ...and three distinct colours, not one repeated.
      expect({
        for (final l in const ['Transport', 'Food', 'Home energy'])
          avatarColour(l),
      }, hasLength(3));
    });

    for (final brightness in Brightness.values) {
      testWidgets('icons take the readable tone, ${brightness.name}', (
        tester,
      ) async {
        sizeViewport(tester);
        final theme = appTheme(brightness);
        await tester.pumpWidget(buildScreen(theme: theme));
        await tester.pumpAndSettle();

        final expected = {
          'Transport': AppColors.categoryTransport,
          'Food': AppColors.categoryFood,
          'Home energy': AppColors.categoryEnergy,
          'Where your energy goes': AppColors.categoryEnergy,
          'Higher or lower?': theme.colorScheme.primary,
          'Fact pairs': AppColors.categoryLearning,
          'Fact recall': AppColors.categoryAdvocacy,
        };
        for (final MapEntry(key: title, value: colour) in expected.entries) {
          final icon = tester.widget<Icon>(
            find.descendant(
              of: find.descendant(
                of: find.widgetWithText(ExploreTile, title),
                matching: find.byType(CircleAvatar),
              ),
              matching: find.byType(Icon),
            ),
          );
          expect(
            icon.color,
            readableTextColor(colour, brightness),
            reason: title,
          );
        }
      });
    }

    testWidgets('each tile pushes its route', (tester) async {
      sizeViewport(tester);
      final routes = {
        'Transport': appRoutes.transportCalculator,
        'Food': appRoutes.foodCalculator,
        'Home energy': appRoutes.energyCalculator,
        'Where your energy goes': appRoutes.energyExplore,
        'Higher or lower?': appRoutes.quiz,
        'Fact pairs': appRoutes.factPairs,
        'Fact recall': appRoutes.factRecall,
      };
      final router = GoRouter(
        initialLocation: appRoutes.explore,
        routes: [
          GoRoute(
            path: appRoutes.explore,
            builder: (_, _) => const ExploreScreen(),
          ),
          for (final path in routes.values)
            GoRoute(
              path: path,
              builder: (_, _) => Scaffold(body: Text('stub $path')),
            ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [languageStoreOverride(), _discovered()],
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final MapEntry(key: title, value: path) in routes.entries) {
        await tester.tap(find.text(title));
        await tester.pumpAndSettle();
        expect(find.text('stub $path'), findsOneWidget, reason: title);
        router.pop();
        await tester.pumpAndSettle();
        expect(find.byType(ExploreScreen), findsOneWidget);
      }
    });

    testWidgets('tiles meet the tap target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      sizeViewport(tester);
      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });

    group('fits', () {
      final japanese = ThemeData(fontFamily: 'FlutterTest');

      for (final width in testPhoneWidths) {
        for (final scale in [1.0, 2.0]) {
          testWidgets('Japanese at ${width}pt, text scale $scale', (
            tester,
          ) async {
            sizeViewport(tester, size: Size(width, 800));
            await tester.pumpWidget(
              buildScreen(
                locale: const Locale('ja'),
                theme: japanese,
                textScaler: TextScaler.linear(scale),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          });

          testWidgets('Spanish at ${width}pt, text scale $scale', (
            tester,
          ) async {
            sizeViewport(tester, size: Size(width, 800));
            await tester.pumpWidget(
              buildScreen(
                locale: const Locale('es'),
                textScaler: TextScaler.linear(scale),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          });
        }
      }

      for (final scale in [1.3, 2.0]) {
        testWidgets('Japanese titles wrap between phrases at 320pt, $scale', (
          tester,
        ) async {
          sizeViewport(tester, size: const Size(320, 2400));
          await tester.pumpWidget(
            buildScreen(
              locale: const Locale('ja'),
              theme: japanese,
              textScaler: TextScaler.linear(scale),
            ),
          );
          await tester.pumpAndSettle();

          final l10n = lookupAppLocalizations(const Locale('ja'));
          for (final entry in [
            ...calculatorEntries,
            energyRankedEntry,
            quizEntry,
            factPairsEntry,
            factRecallEntry,
          ]) {
            final title = entry.title(l10n);
            final lines = renderedLines(
              tester,
              find.descendant(
                of: find.byType(ExploreTile),
                matching: find.text(title),
              ),
            );
            for (final line in lines.skip(1)) {
              expect(
                jaNoLineStart,
                isNot(contains(line.characters.first)),
                reason: '$lines',
              );
            }
            // At 2.0 a line holds four glyphs, shorter than エネルギー.
            if (scale < 2) {
              expect(
                breaksBetweenPhrases(lines, jaPhrases(title)),
                isTrue,
                reason: '$lines',
              );
            }
          }
        });
      }
    });
  });
}
