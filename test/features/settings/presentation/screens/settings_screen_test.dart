import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/settings/data/models/action_reminder_model.dart';
import 'package:seed_app/features/settings/data/models/user_settings_model.dart';
import 'package:seed_app/features/settings/data/repositories/settings_repository.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/features/settings/presentation/screens/settings_screen.dart';
import 'package:seed_app/features/settings/presentation/widgets/settings_section.dart';
import 'package:seed_app/features/settings/presentation/widgets/settings_tile.dart';
import 'package:seed_app/shared/providers/notification_providers.dart';

import '../../../../helpers/test_helpers.dart';
import '../../../walkthrough/walkthrough_test_support.dart';

void main() {
  Future<void> pumpScreen(
    WidgetTester tester, {
    UserSettingsModel settings = const UserSettingsModel(),
    Locale locale = const Locale('en'),
    Size size = const Size(1200, 2400),
    List<Override> overrides = const [],
  }) async {
    sizeViewport(tester, size: size);
    await tester.pumpWidget(
      createTestWidget(
        child: const SettingsScreen(),
        overrides: [
          userIdProvider.overrideWithValue('u'),
          userSettingsProvider.overrideWith((ref) => Stream.value(settings)),
          ...overrides,
        ],
        locale: locale,
      ),
    );
    await tester.pumpAndSettle();
  }

  group('SettingsScreen', () {
    testWidgets('renders app bar with settings title', (tester) async {
      await pumpScreen(tester);

      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
    });

    testWidgets('notifications are one fixed reminders tile and style', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        settings: const UserSettingsModel(
          actionRemindersEnabled: true,
          actionReminders: {
            'bag': ActionReminder(hour: 18, minute: 0, weekdays: [1, 3]),
          },
        ),
        overrides: [
          notificationPermissionStatusProvider.overrideWith((_) async => true),
        ],
      );

      expect(find.text('NOTIFICATIONS'), findsOneWidget);
      expect(find.text('Manage reminders'), findsOneWidget);
      expect(find.text('Daily challenge and action reminders'), findsOneWidget);
      expect(find.text('Notification style'), findsOneWidget);
      // The reminders themselves live on their own screen.
      expect(find.text('Daily challenge reminder'), findsNothing);
      expect(find.text('Reminder time'), findsNothing);
    });

    testWidgets('the reminders tile flags blocked notifications', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        overrides: [
          notificationPermissionStatusProvider.overrideWith((_) async => false),
        ],
      );

      expect(find.text('Notifications are blocked'), findsOneWidget);
      expect(find.text('Daily challenge and action reminders'), findsNothing);
    });

    testWidgets('no blocked flag before the OS has asked', (tester) async {
      await pumpScreen(
        tester,
        overrides: [
          notificationPermissionStatusProvider.overrideWith((_) async => null),
        ],
      );

      expect(find.text('Notifications are blocked'), findsNothing);
    });

    testWidgets('renders preferences section', (tester) async {
      await pumpScreen(tester);

      expect(find.text('PREFERENCES'), findsOneWidget);
    });

    testWidgets('renders account section', (tester) async {
      await pumpScreen(tester);

      expect(find.text('ACCOUNT'), findsOneWidget);
    });

    testWidgets('renders privacy section', (tester) async {
      await pumpScreen(tester);

      expect(find.text('PRIVACY'), findsOneWidget);
    });

    testWidgets('renders support section with feedback tile', (tester) async {
      await pumpScreen(tester);

      // Support section may require scrolling
      await tester.scrollUntilVisible(find.text('SUPPORT'), 100);
      expect(find.text('SUPPORT'), findsOneWidget);
      expect(find.text('Send Feedback'), findsOneWidget);
      expect(find.text('Report a bug or share your thoughts'), findsOneWidget);
      expect(find.byIcon(Icons.mail_outline), findsOneWidget);
    });

    testWidgets('renders about section', (tester) async {
      await pumpScreen(tester);

      // About section may require scrolling
      await tester.scrollUntilVisible(find.text('ABOUT'), 100);
      expect(find.text('ABOUT'), findsOneWidget);
    });

    testWidgets('shows language setting', (tester) async {
      await pumpScreen(tester);

      expect(find.text('Language'), findsOneWidget);
    });

    testWidgets(
      'theme selector fits a phone width and shows the current mode',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await pumpScreen(
          tester,
          settings: const UserSettingsModel(themeMode: 'dark'),
        );

        expect(find.text('Theme'), findsOneWidget);
        expect(find.byType(SegmentedButton<ThemeMode>), findsOneWidget);
        expect(
          tester
              .widget<SegmentedButton<ThemeMode>>(
                find.byType(SegmentedButton<ThemeMode>),
              )
              .selected,
          {ThemeMode.dark},
        );
      },
    );

    testWidgets('theme title stays on one line beside the selector at 320pt', (
      tester,
    ) async {
      await loadTestFonts();
      await pumpScreen(
        tester,
        locale: const Locale('es'),
        size: const Size(320, 800),
      );

      final title = tester.renderObject<RenderParagraph>(find.text('Tema'));
      final oneLine = title.text.style!.fontSize! * title.text.style!.height!;
      expect(title.size.height, lessThanOrEqualTo(oneLine + 0.5));
    });

    testWidgets('shows account setting', (tester) async {
      await pumpScreen(tester);

      // Account tile
      expect(find.text('Account'), findsWidgets);
    });

    testWidgets('shows about setting', (tester) async {
      await pumpScreen(tester);

      // Scroll to make the ABOUT section header visible
      await tester.scrollUntilVisible(find.text('ABOUT'), 100);
      expect(find.text('About'), findsWidgets);
    });

    testWidgets('shows correct language display for English', (tester) async {
      await pumpScreen(tester);

      expect(find.text('English'), findsOneWidget);
    });

    testWidgets('shows correct language display for Japanese', (tester) async {
      await pumpScreen(
        tester,
        settings: const UserSettingsModel(language: 'ja'),
      );

      expect(find.text('日本語'), findsOneWidget);
    });

    testWidgets('renders multiple SettingsSections', (tester) async {
      await pumpScreen(tester);

      expect(find.byType(SettingsSection), findsNWidgets(6));
    });

    testWidgets('renders language icon', (tester) async {
      await pumpScreen(tester);

      expect(find.byIcon(Icons.language_outlined), findsOneWidget);
    });

    testWidgets('renders person icon', (tester) async {
      await pumpScreen(tester);

      expect(find.byIcon(Icons.person_outline), findsOneWidget);
    });

    testWidgets('renders info icon', (tester) async {
      await pumpScreen(tester);

      await tester.scrollUntilVisible(find.byIcon(Icons.info_outline), 100);
      expect(find.byIcon(Icons.info_outline), findsOneWidget);
    });

    testWidgets('shows version in about tile', (tester) async {
      await pumpScreen(tester);

      await tester.scrollUntilVisible(find.textContaining('Version'), 100);
      expect(find.textContaining('Version'), findsOneWidget);
    });

    group('replay walkthrough', () {
      late FakeFirebaseFirestore firestore;
      late SettingsRepository repo;
      late RecordingWalkthroughAnalytics analytics;

      setUp(() async {
        firestore = FakeFirebaseFirestore();
        repo = SettingsRepository(firestore: firestore);
        analytics = RecordingWalkthroughAnalytics();
        await firestore.collection('users').doc(walkthroughTestUid).set({
          'uid': walkthroughTestUid,
        });
        await repo.markWalkthroughFound(walkthroughTestUid, 'intro');
        await repo.markWalkthroughFound(walkthroughTestUid, 'quiz');
      });

      Future<List<String>> found() =>
          foundInFirestore(firestore, walkthroughTestUid);

      Future<void> pumpAndOpenDialog(WidgetTester tester) async {
        sizeViewport(tester);
        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => const WarmUser(child: SettingsScreen()),
            ),
            GoRoute(
              path: '/home',
              builder: (_, _) => const Scaffold(body: Text('Home stub')),
            ),
          ],
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              languageStoreOverride(),
              ...walkthroughOverrides(
                settings: repo.watchSettings(walkthroughTestUid),
                firestore: firestore,
                analytics: analytics,
              ),
            ],
            child: MaterialApp.router(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('en'),
              routerConfig: router,
            ),
          ),
        );
        await pumpUntilFound(tester, find.text('Replay walkthrough'));
        await tester.tap(find.text('Replay walkthrough'));
        await pumpUntilFound(tester, find.byType(AlertDialog));
        expect(find.byType(AlertDialog), findsOneWidget);
      }

      testWidgets('cancel leaves the found list alone', (tester) async {
        await pumpAndOpenDialog(tester);
        await tester.tap(find.text('Cancel'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(find.byType(AlertDialog), findsNothing);
        expect(await found(), ['intro', 'quiz']);
        expect(analytics.events, isEmpty);
      });

      testWidgets('confirm empties the list, logs, and goes Home', (
        tester,
      ) async {
        await pumpAndOpenDialog(tester);
        await tester.tap(find.text('Replay'));
        await tester.pump();
        await settleWrites(tester);
        await pumpUntilFound(tester, find.text('Home stub'));

        expect(await found(), isEmpty);
        expect(analytics.events, ['reset']);
        expect(find.text('Home stub'), findsOneWidget);
      });

      testWidgets('the tile lives in the Support section', (tester) async {
        sizeViewport(tester);
        await tester.pumpWidget(
          createTestWidget(
            child: const SettingsScreen(),
            overrides: [
              userSettingsProvider.overrideWith(
                (_) => Stream.value(const UserSettingsModel()),
              ),
            ],
            locale: const Locale('en'),
          ),
        );
        await tester.pumpAndSettle();

        final support = find.ancestor(
          of: find.text('Replay walkthrough'),
          matching: find.byType(SettingsSection),
        );
        expect(tester.widget<SettingsSection>(support).title, 'Support');
      });
    });

    Switch hapticsSwitch(WidgetTester tester) => tester.widget<Switch>(
      find.descendant(
        of: find.widgetWithText(SettingsSwitchTile, 'Haptic feedback'),
        matching: find.byType(Switch),
      ),
    );

    testWidgets('the bed time row asks for both ends and stores them', (
      tester,
    ) async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('users').doc('u').set({'uid': 'u'});
      await pumpScreen(
        tester,
        overrides: [
          userOverride(const AppUserModel(uid: 'u', email: 'e')),
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepository(firestore: firestore),
          ),
        ],
      );
      ProviderScope.containerOf(
        tester.element(find.byType(SettingsScreen)),
      ).listen(currentUserProvider, (_, _) {});
      await tester.pump();
      expect(find.text('10:00 PM to 7:00 AM'), findsOneWidget);

      await tester.tap(find.text("Your mascot's bed time"));
      await tester.pumpAndSettle();
      expect(find.text('When your mascot goes to bed'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.textContaining('When your mascot gets up'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await settleWrites(tester);

      final doc = await firestore.collection('users').doc('u').get();
      expect(doc.data()!['settings'], {
        AppConstants.fieldBedTimeStart: 22 * 60,
        AppConstants.fieldBedTimeEnd: 7 * 60,
      });
    });

    testWidgets('equal ends of bed time say that it never sleeps', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        settings: const UserSettingsModel(bedTimeStart: 600, bedTimeEnd: 600),
      );
      expect(find.text('Your mascot never goes to bed'), findsOneWidget);
    });

    testWidgets('haptics switch is on by default', (tester) async {
      await pumpScreen(tester);

      expect(hapticsSwitch(tester).value, isTrue);
    });

    testWidgets('haptics switch reflects disabled state', (tester) async {
      await pumpScreen(
        tester,
        settings: const UserSettingsModel(hapticsEnabled: false),
      );

      expect(hapticsSwitch(tester).value, isFalse);
    });

    testWidgets('haptics switch stores the choice', (tester) async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('users').doc('u').set({'uid': 'u'});
      await pumpScreen(
        tester,
        overrides: [
          userOverride(const AppUserModel(uid: 'u', email: 'e')),
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepository(firestore: firestore),
          ),
        ],
      );

      ProviderScope.containerOf(
        tester.element(find.byType(SettingsScreen)),
      ).listen(currentUserProvider, (_, _) {});
      await tester.pump();

      await tester.tap(find.text('Haptic feedback'));
      await settleWrites(tester);

      final doc = await firestore.collection('users').doc('u').get();
      expect(doc.data()!['settings'], {'hapticsEnabled': false});
    });

    testWidgets('analytics switch reflects enabled state', (tester) async {
      await pumpScreen(tester);

      final switchWidget = tester.widget<Switch>(find.byType(Switch).last);
      expect(switchWidget.value, isTrue);
    });

    testWidgets('analytics switch reflects disabled state', (tester) async {
      await pumpScreen(
        tester,
        settings: const UserSettingsModel(analyticsEnabled: false),
      );

      final switchWidget = tester.widget<Switch>(find.byType(Switch).last);
      expect(switchWidget.value, isFalse);
    });
  });
}
