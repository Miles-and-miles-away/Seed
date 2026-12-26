import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/utils/auth_error_mapper.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/data/repositories/auth_repository.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/settings/data/repositories/settings_repository.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/features/settings/presentation/screens/account_settings_screen.dart';
import 'package:seed_app/features/settings/presentation/widgets/settings_section.dart';
import 'package:seed_app/features/settings/presentation/widgets/settings_tile.dart';
import 'package:seed_app/shared/widgets/widgets.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';

import '../../../../helpers/test_helpers.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockSettingsRepository extends Mock implements SettingsRepository {}

class _FakeSharePlatform extends SharePlatform {
  final shared = <ShareParams>[];

  @override
  Future<ShareResult> share(ShareParams params) async {
    shared.add(params);
    return const ShareResult('', ShareResultStatus.success);
  }
}

void main() {
  late MockFirebaseAuth mockFirebaseAuth;
  late MockUser mockUser;
  late MockUserInfo mockUserInfo;

  final sharePlatform = _FakeSharePlatform();
  setUpAll(() => SharePlatform.instance = sharePlatform);

  setUp(() {
    mockFirebaseAuth = MockFirebaseAuth();
    mockUser = MockUser();
    mockUserInfo = MockUserInfo();
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    AppUserModel? currentUser,
    bool isEmailPasswordUser = true,
    AuthRepository? repository,
    List<Override> extraOverrides = const [],
  }) async {
    sizeViewport(tester);
    when(
      () => mockUserInfo.providerId,
    ).thenReturn(isEmailPasswordUser ? 'password' : 'google.com');
    when(() => mockUser.providerData).thenReturn([mockUserInfo]);
    when(() => mockUser.email).thenReturn('test@example.com');
    when(() => mockFirebaseAuth.currentUser).thenReturn(mockUser);

    await tester.pumpWidget(
      createTestWidget(
        child: const AccountSettingsScreen(),
        firebaseAuth: mockFirebaseAuth,
        overrides: [
          userOverride(currentUser),
          if (repository != null)
            authRepositoryProvider.overrideWithValue(repository),
          ...extraOverrides,
        ],
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
  }

  final testUser = AppUserModel(
    uid: 'test-uid',
    email: 'user@example.com',
    displayName: 'Test User',
    createdAt: DateTime.now(),
  );

  group('AccountSettingsScreen', () {
    testWidgets('renders app bar with title', (tester) async {
      await pumpScreen(tester, currentUser: testUser);

      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text('Account'), findsOneWidget);
    });

    testWidgets('display name dialog rejects an empty name with a message', (
      tester,
    ) async {
      await pumpScreen(tester, currentUser: testUser);

      // Open the Display Name dialog.
      await tester.tap(find.widgetWithText(SettingsTile, 'Display Name'));
      await tester.pumpAndSettle();

      // Clear the prefilled name (whitespace only) and try to save.
      await tester.enterText(find.byType(TextFormField), '   ');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      // A real validation message shows (not the field label) and the
      // dialog stays open.
      expect(find.text('Please enter a name'), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('renders email section', (tester) async {
      await pumpScreen(tester, currentUser: testUser);

      expect(find.text('EMAIL ADDRESS'), findsOneWidget);
    });

    testWidgets('shows current email label', (tester) async {
      await pumpScreen(tester, currentUser: testUser);

      expect(find.text('Current email'), findsOneWidget);
    });

    testWidgets('displays user email', (tester) async {
      await pumpScreen(tester, currentUser: testUser);

      expect(find.text('user@example.com'), findsOneWidget);
    });

    testWidgets('shows change email option for email/password users', (
      tester,
    ) async {
      await pumpScreen(tester, currentUser: testUser);

      expect(find.text('Change Email'), findsOneWidget);
    });

    testWidgets('shows change password option for email/password users', (
      tester,
    ) async {
      await pumpScreen(tester, currentUser: testUser);

      expect(find.text('Change Password'), findsOneWidget);
    });

    testWidgets('hides email/password options for OAuth users', (tester) async {
      await pumpScreen(
        tester,
        currentUser: testUser,
        isEmailPasswordUser: false,
      );

      expect(find.text('Change Email'), findsNothing);
      expect(find.text('Change Password'), findsNothing);
    });

    testWidgets('shows delete account option', (tester) async {
      await pumpScreen(tester, currentUser: testUser);

      expect(find.text('Delete Account'), findsOneWidget);
    });

    testWidgets('shows delete account warning text', (tester) async {
      await pumpScreen(tester, currentUser: testUser);

      // The profile section pushes the warning below the test viewport
      await tester.scrollUntilVisible(
        find.textContaining('permanently delete'),
        100,
      );

      expect(find.textContaining('permanently delete'), findsOneWidget);
    });

    testWidgets('shows email icon', (tester) async {
      await pumpScreen(tester, currentUser: testUser);

      expect(find.byIcon(Icons.email_outlined), findsOneWidget);
    });

    testWidgets('shows lock icon', (tester) async {
      await pumpScreen(tester, currentUser: testUser);

      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    });

    testWidgets('shows delete forever icon', (tester) async {
      await pumpScreen(tester, currentUser: testUser);

      expect(find.byIcon(Icons.delete_forever), findsOneWidget);
    });

    testWidgets('delete account tile is marked as dangerous', (tester) async {
      await pumpScreen(tester, currentUser: testUser);

      // Find the SettingsTile for delete
      final deleteIcon = find.byIcon(Icons.delete_forever);
      expect(deleteIcon, findsOneWidget);
    });

    testWidgets('renders multiple SettingsSections', (tester) async {
      await pumpScreen(tester, currentUser: testUser);

      // Profile, Email, Account, Your Data, Danger zone sections
      expect(find.byType(SettingsSection), findsNWidgets(5));
    });

    testWidgets('renders SettingsTile widgets', (tester) async {
      await pumpScreen(tester, currentUser: testUser);

      // Display Name, My Goal, Change Email, Change Password, Download My
      // Data, Delete Account
      expect(find.byType(SettingsTile), findsNWidgets(6));
    });

    testWidgets('tapping change email shows dialog', (tester) async {
      await pumpScreen(tester, currentUser: testUser);

      await tester.tap(find.text('Change Email'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Change Email'), findsNWidgets(2)); // Title + button
    });

    testWidgets('tapping change password shows dialog', (tester) async {
      await pumpScreen(tester, currentUser: testUser);

      await tester.tap(find.text('Change Password'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Change Password'), findsNWidgets(2)); // Title + button
    });

    testWidgets('tapping delete account shows confirmation dialog', (
      tester,
    ) async {
      await pumpScreen(tester, currentUser: testUser);

      await tester.tap(find.text('Delete Account'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Delete Account?'), findsOneWidget);
    });

    testWidgets('change email dialog has required fields', (tester) async {
      await pumpScreen(tester, currentUser: testUser);

      await tester.tap(find.text('Change Email'));
      await tester.pumpAndSettle();

      // Current email appears twice (main screen + dialog)
      expect(find.text('Current email'), findsWidgets);
      expect(find.text('Current password'), findsOneWidget);
      expect(find.text('New email'), findsOneWidget);
    });

    testWidgets('change password dialog has required fields', (tester) async {
      await pumpScreen(tester, currentUser: testUser);

      await tester.tap(find.text('Change Password'));
      await tester.pumpAndSettle();

      // Current email appears twice (main screen + dialog)
      expect(find.text('Current email'), findsWidgets);
      expect(find.text('Current password'), findsOneWidget);
      expect(find.text('New password'), findsOneWidget);
      expect(find.text('Confirm new password'), findsOneWidget);
    });

    testWidgets('dialogs have cancel and save buttons', (tester) async {
      await pumpScreen(tester, currentUser: testUser);

      await tester.tap(find.text('Change Email'));
      await tester.pumpAndSettle();

      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
    });

    testWidgets('delete dialog has cancel and delete buttons', (tester) async {
      await pumpScreen(tester, currentUser: testUser);

      await tester.tap(find.text('Delete Account'));
      await tester.pumpAndSettle();

      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Delete My Account'), findsOneWidget);
    });

    testWidgets('cancel button closes dialog', (tester) async {
      await pumpScreen(tester, currentUser: testUser);

      await tester.tap(find.text('Change Email'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('shows account section for email/password users', (
      tester,
    ) async {
      await pumpScreen(tester, currentUser: testUser);

      expect(find.text('ACCOUNT'), findsOneWidget);
    });

    testWidgets('renders profile section with display name and goal', (
      tester,
    ) async {
      await pumpScreen(tester, currentUser: testUser);

      expect(find.text('PROFILE'), findsOneWidget);
      expect(find.text('Display Name'), findsOneWidget);
      expect(find.text('Test User'), findsOneWidget);
      expect(find.text('My Goal'), findsOneWidget);
      expect(find.text('Not set'), findsOneWidget);
    });

    testWidgets('shows localized preset text for stored goal ID', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        currentUser: testUser.copyWith(personalGoal: 'save_world'),
      );

      expect(find.text('Save the world'), findsOneWidget);
    });

    testWidgets('tapping display name shows prefilled dialog', (tester) async {
      await pumpScreen(tester, currentUser: testUser);

      await tester.tap(find.text('Display Name'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Test User'), findsOneWidget);
    });

    testWidgets('tapping my goal opens goal picker sheet', (tester) async {
      await pumpScreen(tester, currentUser: testUser);

      await tester.tap(find.text('My Goal'));
      await tester.pumpAndSettle();

      expect(find.byType(GoalPickerSheet), findsOneWidget);
      expect(find.text('Save the world'), findsOneWidget);
      expect(find.text('Write your own'), findsOneWidget);
    });
  });

  group('deleting the account', () {
    late _MockAuthRepository repository;

    setUp(() => repository = _MockAuthRepository());

    Future<void> confirmDelete(WidgetTester tester) async {
      await tester.tap(find.text('Delete Account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete My Account'));
      await tester.pumpAndSettle();
    }

    testWidgets('a cancelled Apple prompt returns to the screen quietly', (
      tester,
    ) async {
      when(
        () => repository.deleteAccount(),
      ).thenThrow(AuthException(code: 'sign-in-cancelled'));
      await pumpScreen(
        tester,
        currentUser: testUser,
        isEmailPasswordUser: false,
        repository: repository,
      );

      await confirmDelete(tester);

      verify(() => repository.deleteAccount()).called(1);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('a failed re-auth re-opens the dialog and keeps the email', (
      tester,
    ) async {
      when(
        () => repository.reauthenticateWithEmailPassword(any(), any()),
      ).thenThrow(FirebaseAuthException(code: 'wrong-password'));
      await pumpScreen(tester, currentUser: testUser, repository: repository);

      await tester.tap(find.text('Delete Account'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, 'user@example.com');
      await tester.enterText(fields.last, 'wrong');
      await tester.tap(find.text('Delete My Account'));
      await tester.pumpAndSettle();

      verifyNever(() => repository.deleteAccount());
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.widgetWithText(TextFormField, 'user@example.com'),
        findsOneWidget,
      );
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('leaving during a failing re-auth never deletes the account', (
      tester,
    ) async {
      final reauth = Completer<void>();
      when(
        () => repository.reauthenticateWithEmailPassword(any(), any()),
      ).thenAnswer((_) => reauth.future);
      await pumpScreen(tester, currentUser: testUser, repository: repository);

      await tester.tap(find.text('Delete Account'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, 'user@example.com');
      await tester.enterText(fields.last, 'wrong');
      await tester.tap(find.text('Delete My Account'));
      await tester.pump();

      unawaited(
        tester
            .state<NavigatorState>(find.byType(Navigator))
            .pushReplacement(
              MaterialPageRoute<void>(builder: (_) => const SizedBox()),
            ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AccountSettingsScreen), findsNothing);

      reauth.completeError(FirebaseAuthException(code: 'wrong-password'));
      await tester.pumpAndSettle();

      verifyNever(() => repository.deleteAccount());
    });
    group('data export', () {
      List<Override> exportOverrides(SettingsRepository repository) => [
        userIdProvider.overrideWith((_) => 'test-uid'),
        settingsRepositoryProvider.overrideWithValue(repository),
      ];

      testWidgets('shares the export as a JSON file', (tester) async {
        final firestore = FakeFirebaseFirestore();
        await firestore
            .collection(AppConstants.collectionUsers)
            .doc('test-uid')
            .set({'displayName': 'Test User'});
        await pumpScreen(
          tester,
          currentUser: testUser,
          extraOverrides: exportOverrides(
            SettingsRepository(firestore: firestore),
          ),
        );
        sharePlatform.shared.clear();

        await tester.tap(find.text('Download My Data'));
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pumpAndSettle();

        final params = sharePlatform.shared.single;
        expect(params.fileNameOverrides, ['seed-data-export.json']);
        final json = await tester.runAsync(
          () => params.files!.single.readAsString(),
        );
        expect(json, contains('"displayName": "Test User"'));
      });

      testWidgets('shows an error when the export fails', (tester) async {
        final repository = _MockSettingsRepository();
        when(
          () => repository.exportUserData(
            any(),
            waitingLogs: any(named: 'waitingLogs'),
          ),
        ).thenThrow(Exception('offline'));
        await pumpScreen(
          tester,
          currentUser: testUser,
          extraOverrides: exportOverrides(repository),
        );
        sharePlatform.shared.clear();

        await tester.tap(find.text('Download My Data'));
        await tester.pumpAndSettle();

        expect(sharePlatform.shared, isEmpty);
        expect(
          find.text('Something went wrong. Please try again.'),
          findsOneWidget,
        );
      });
    });
  });

  testWidgets('an email change says a link was sent, not that it changed', (
    tester,
  ) async {
    final repository = _MockAuthRepository();
    when(
      () => repository.reauthenticateWithEmailPassword(any(), any()),
    ).thenAnswer((_) async {});
    when(() => repository.updateEmail(any())).thenAnswer((_) async {});
    await pumpScreen(tester, currentUser: testUser, repository: repository);

    await tester.tap(find.text('Change Email'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'user@example.com');
    await tester.enterText(fields.at(1), 'secret-pass');
    await tester.enterText(fields.at(2), 'new@example.com');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    verify(() => repository.updateEmail('new@example.com')).called(1);
    expect(find.text('Email updated successfully'), findsNothing);
    expect(find.textContaining('sent a link'), findsOneWidget);
  });
}
