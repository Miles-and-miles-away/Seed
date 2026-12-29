import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/features/auth/presentation/screens/login_screen.dart';

import '../../../../helpers/test_helpers.dart';

void main() {
  late MockFirebaseAuth mockFirebaseAuth;
  late FakeFirebaseFirestore fakeFirestore;

  setUp(() {
    mockFirebaseAuth = createMockFirebaseAuth();
    fakeFirestore = FakeFirebaseFirestore();

    // Setup default mock behavior
    when(
      () => mockFirebaseAuth.signInWithEmailAndPassword(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => MockUserCredential());
  });

  Future<void> pumpLogin(WidgetTester tester) => tester.pumpWidget(
    createTestWidget(
      child: const LoginScreen(),
      firebaseAuth: mockFirebaseAuth,
      firestore: fakeFirestore,
    ),
  );

  group('LoginScreen', () {
    testWidgets('renders all expected UI elements', (tester) async {
      await pumpLogin(tester);

      // Verify key UI elements are present
      expect(find.text('Welcome Back'), findsOneWidget);
      expect(
        find.text('Sign in to continue your sustainability journey'),
        findsOneWidget,
      );
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Forgot Password?'), findsOneWidget);
      expect(find.text('or continue with'), findsOneWidget);
      expect(find.text("Don't have an account?"), findsOneWidget);
      expect(find.text('Sign Up'), findsOneWidget);
    });

    testWidgets('shows validation error for empty email', (tester) async {
      await pumpLogin(tester);

      // Tap sign in without entering anything
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      // Verify validation errors appear
      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);
    });

    testWidgets('shows validation error for invalid email format', (
      tester,
    ) async {
      await pumpLogin(tester);

      // Enter invalid email
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'invalid-email',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );

      // Tap sign in
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      // Verify email validation error
      expect(find.text('Please enter a valid email'), findsOneWidget);
    });

    testWidgets('shows validation error for short password', (tester) async {
      await pumpLogin(tester);

      // Enter valid email but short password
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'test@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        '12345',
      );

      // Tap sign in
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      // Verify password validation error
      expect(
        find.text('Password must be at least 6 characters'),
        findsOneWidget,
      );
    });

    testWidgets('toggles password visibility', (tester) async {
      await pumpLogin(tester);

      // Initially should show visibility icon (password is hidden)
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
      expect(find.byIcon(Icons.visibility_off_outlined), findsNothing);

      // Tap visibility toggle
      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pumpAndSettle();

      // Icon should change to visibility_off (password is now visible)
      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
      expect(find.byIcon(Icons.visibility_outlined), findsNothing);

      // Tap again to hide password
      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pumpAndSettle();

      // Should be back to original state
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    });

    testWidgets('calls signInWithEmailAndPassword on valid form submission', (
      tester,
    ) async {
      await pumpLogin(tester);

      // Enter valid credentials
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'test@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );

      // Tap sign in
      await tester.tap(find.text('Sign In'));
      await tester.pump();

      // Verify sign in was called
      verify(
        () => mockFirebaseAuth.signInWithEmailAndPassword(
          email: 'test@example.com',
          password: 'password123',
        ),
      ).called(1);
    });

    testWidgets('a failed sign-in blocks the button for a short time', (
      tester,
    ) async {
      when(
        () => mockFirebaseAuth.signInWithEmailAndPassword(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenThrow(FirebaseAuthException(code: 'wrong-password'));
      await pumpLogin(tester);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'test@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      VoidCallback? onPressed() => tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Sign In'))
          .onPressed;

      await tester.tap(find.text('Sign In'));
      await tester.pump();
      await tester.pump();
      expect(onPressed(), isNull);

      await tester.pump(
        const Duration(seconds: AppConstants.authCooldownSeconds),
      );
      expect(onPressed(), isNotNull);
    });

    testWidgets('shows forgot password dialog', (tester) async {
      await pumpLogin(tester);

      // Tap forgot password
      await tester.tap(find.text('Forgot Password?'));
      await tester.pumpAndSettle();

      // Verify dialog appears
      expect(find.text('Reset Password'), findsOneWidget);
      expect(find.text('Enter your email address'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Send'), findsOneWidget);
    });

    testWidgets('the reset dialog survives being dismissed and reopened', (
      tester,
    ) async {
      // Its controller used to be disposed right after `await
      // showDialog`, and the departing dialog then rebuilt against it.
      await pumpLogin(tester);

      for (var attempt = 0; attempt < 2; attempt++) {
        await tester.tap(find.text('Forgot Password?'));
        await tester.pumpAndSettle();
        expect(find.text('Reset Password'), findsOneWidget);

        await tester.enterText(find.byType(TextField).last, 'a@b.com');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        expect(find.text('Reset Password'), findsNothing);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('shows Google sign-in button', (tester) async {
      await pumpLogin(tester);

      // Google sign-in should be visible on all platforms
      expect(find.text('Google'), findsOneWidget);
    });

    testWidgets('sign in button exists and can be tapped', (tester) async {
      await pumpLogin(tester);

      // Enter valid credentials
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'test@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );

      // Verify sign in button exists
      expect(find.text('Sign In'), findsOneWidget);

      // Verify FilledButton exists for sign in
      expect(find.byType(FilledButton), findsAtLeast(1));
    });

    testWidgets('displays eco icon in header', (tester) async {
      await pumpLogin(tester);

      // Verify eco icon is displayed
      expect(find.byIcon(Icons.eco), findsOneWidget);
    });

    testWidgets('email field has email icon prefix', (tester) async {
      await pumpLogin(tester);

      // Verify email field has the correct prefix icon
      expect(find.byIcon(Icons.email_outlined), findsOneWidget);
      // Verify lock icon for password field
      expect(find.byIcon(Icons.lock_outlined), findsOneWidget);
    });
  });
  for (final width in testPhoneWidths) {
    testWidgets('the Japanese account row fits at ${width}pt', (tester) async {
      sizeViewport(tester, size: Size(width, 1600));
      await tester.pumpWidget(
        createTestWidget(
          child: const LoginScreen(),
          firebaseAuth: mockFirebaseAuth,
          firestore: fakeFirestore,
          locale: const Locale('ja'),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('初めての方は'), findsOneWidget);
    });
  }

  testWidgets('the Japanese account row wraps where a Row would overflow', (
    tester,
  ) async {
    sizeViewport(tester, size: const Size(320, 1600));
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      createTestWidget(
        child: const LoginScreen(),
        firebaseAuth: mockFirebaseAuth,
        firestore: fakeFirestore,
        locale: const Locale('ja'),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final prompt = tester.getRect(find.text('初めての方は'));
    final link = tester.getRect(find.widgetWithText(TextButton, '新規登録'));
    expect(link.top, greaterThanOrEqualTo(prompt.bottom));
  });

  testWidgets('offers the saved email and password together', (tester) async {
    await pumpLogin(tester);

    expect(find.byType(AutofillGroup), findsOneWidget);
    final hints = tester
        .widgetList<EditableText>(find.byType(EditableText))
        .map((field) => field.autofillHints);
    expect(hints, [
      [AutofillHints.username, AutofillHints.email],
      [AutofillHints.password],
    ]);
    // Only sign-up explains the rule: a sign-in password already exists.
    expect(find.text('Password must be at least 6 characters'), findsNothing);
  });
}
