import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/app_theme.dart';
import 'package:seed_app/core/utils/ja_phrase.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/mascot/data/models/mascot_model.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/profile/presentation/screens/profile_screen.dart';
import 'package:seed_app/features/profile/presentation/widgets/my_goal_card.dart';
import 'package:seed_app/features/settings/settings.dart';
import 'package:seed_app/shared/widgets/widgets.dart';

import '../../../../helpers/test_helpers.dart';

const _settingsStub = 'settings-stub';
const _mascotStub = 'mascot-stub';
const _user = AppUserModel(uid: 'u', email: 'u@example.com');
const _mascot = MascotModel(id: 'm', speciesId: 'seed', name: 'Pip');

class _RecordingAuthNotifier extends AuthNotifier {
  int signOuts = 0;

  @override
  Future<void> signOut() async => signOuts++;
}

void main() {
  group('ProfileScreen', () {
    testWidgets('the settings gear is labelled and pushes Settings', (
      tester,
    ) async {
      final router = GoRouter(
        initialLocation: appRoutes.profile,
        routes: [
          GoRoute(
            path: appRoutes.profile,
            builder: (_, _) => const ProfileScreen(),
            routes: [
              GoRoute(
                path: 'settings',
                builder: (_, _) => const Text(_settingsStub),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [languageStoreOverride(), userOverride(null)],
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(SkeletonGrid), findsOneWidget);
      expect(find.byType(SettingsIconButton), findsOneWidget);
      expect(find.byTooltip('Settings'), findsOneWidget);

      await tester.tap(find.byType(SettingsIconButton));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text(_settingsStub), findsOneWidget);
    });

    for (final brightness in Brightness.values) {
      testWidgets('streak icons clear 3:1 on their card, ${brightness.name}', (
        tester,
      ) async {
        sizeViewport(tester);
        final theme = appTheme(brightness);
        await tester.pumpWidget(
          createTestWidget(
            theme: theme,
            overrides: [
              userOverride(_user),
              hasMascotProvider.overrideWithValue(false),
              activeMascotProvider.overrideWith((_) => Stream.value(null)),
            ],
            child: const ProfileScreen(),
          ),
        );
        await tester.pump();
        await tester.pump();

        for (final icon in [Icons.local_fire_department, Icons.emoji_events]) {
          final color = tester
              .widget<Icon>(
                find.descendant(
                  of: find.byType(StatCard),
                  matching: find.byIcon(icon),
                ),
              )
              .color!;
          expect(
            contrastRatio(color, theme.colorScheme.surfaceContainerLow),
            greaterThanOrEqualTo(3),
            reason: '$icon',
          );
        }
      });
    }

    testWidgets('logging out asks first, and Cancel keeps the session', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final auth = _RecordingAuthNotifier();
      await tester.pumpWidget(
        createTestWidget(
          overrides: [
            userOverride(_user),
            activeMascotProvider.overrideWith((_) => Stream.value(null)),
            authProvider.overrideWith(() => auth),
          ],
          child: const ProfileScreen(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      Future<void> openDialog() async {
        await tester.tap(find.widgetWithText(OutlinedButton, 'Log Out'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      await openDialog();
      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(seconds: 1));
      expect(auth.signOuts, 0);

      await openDialog();
      await tester.tap(find.widgetWithText(FilledButton, 'Log Out'));
      await tester.pump(const Duration(seconds: 1));
      expect(auth.signOuts, 1);
    });

    group('Your mascot row', () {
      Future<void> pumpProfile(
        WidgetTester tester, {
        required bool hasMascot,
        Locale? locale,
        ThemeData? theme,
      }) async {
        final router = GoRouter(
          initialLocation: appRoutes.profile,
          routes: [
            GoRoute(
              path: appRoutes.profile,
              builder: (_, _) => const ProfileScreen(),
            ),
            GoRoute(
              path: appRoutes.home,
              builder: (_, _) => const SizedBox.shrink(),
              routes: [
                GoRoute(
                  path: 'mascot',
                  builder: (_, _) => const Text(_mascotStub),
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
              userOverride(_user),
              hasMascotProvider.overrideWithValue(hasMascot),
              activeMascotProvider.overrideWith(
                (_) => Stream.value(hasMascot ? _mascot : null),
              ),
            ],
            child: MaterialApp.router(
              routerConfig: router,
              locale: locale,
              theme: theme,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
      }

      testWidgets('names the mascot and pushes the Mascot screen', (
        tester,
      ) async {
        sizeViewport(tester);
        await pumpProfile(tester, hasMascot: true);

        final row = find.widgetWithText(ListTile, 'Your mascot');
        expect(row, findsOneWidget);
        expect(
          find.descendant(of: row, matching: find.text(_mascot.name)),
          findsOneWidget,
        );

        await tester.tap(row);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.text(_mascotStub), findsOneWidget);
      });

      testWidgets('the goal card sits above it at the same width', (
        tester,
      ) async {
        sizeViewport(tester);
        await pumpProfile(tester, hasMascot: true);

        final goal = tester.getRect(
          find.descendant(
            of: find.byType(MyGoalCard),
            matching: find.byType(InkWell),
          ),
        );
        final row = tester.getRect(
          find.widgetWithText(ListTile, 'Your mascot'),
        );
        expect(goal.bottom, lessThan(row.top));
        expect(goal.width, row.width);
      });

      testWidgets('is hidden without a mascot', (tester) async {
        sizeViewport(tester);
        await pumpProfile(tester, hasMascot: false);

        expect(find.text('STATISTICS'), findsOneWidget);
        expect(find.text('Your mascot'), findsNothing);
      });

      group('fits at 320pt', () {
        setUpAll(loadTestFonts);

        for (final (locale, width, theme) in [
          (const Locale('ja'), 320.0, ThemeData(fontFamily: 'FlutterTest')),
          (const Locale('es'), 320.0, null),
        ]) {
          testWidgets(locale.languageCode, (tester) async {
            sizeViewport(tester, size: Size(width, 2400));
            await pumpProfile(
              tester,
              hasMascot: true,
              locale: locale,
              theme: theme,
            );

            expect(tester.takeException(), isNull);
            expect(find.byIcon(Icons.pets), findsOneWidget);
          });
        }

        testWidgets('Japanese title breaks between phrases at 1.3', (
          tester,
        ) async {
          sizeViewport(tester, size: const Size(320, 2400));
          tester.platformDispatcher.textScaleFactorTestValue = 1.3;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await pumpProfile(
            tester,
            hasMascot: true,
            locale: const Locale('ja'),
            theme: ThemeData(fontFamily: 'FlutterTest'),
          );

          final title = lookupAppLocalizations(
            const Locale('ja'),
          ).mascotLinkTitle;
          expect(renderedLines(tester, find.text(title)), jaPhrases(title));
        });
      });
    });
  });
}
