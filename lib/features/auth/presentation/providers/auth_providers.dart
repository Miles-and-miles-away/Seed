import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:seed_app/core/utils/app_logger.dart';
import 'package:seed_app/core/utils/helpers.dart';
import 'package:seed_app/features/actions/presentation/providers/actions_providers.dart'
    show actionLogRepositoryProvider;
import 'package:seed_app/features/actions/presentation/providers/outbox_providers.dart';
import 'package:seed_app/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:seed_app/features/auth/data/datasources/user_remote_datasource.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/data/repositories/auth_repository.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/shared/providers/analytics_providers.dart';
import 'package:seed_app/shared/providers/notification_providers.dart';

part 'auth_providers.g.dart';

const _fcmCleanupTimeout = Duration(seconds: 2);

// =============================================================================
// Firebase Instance Providers
// =============================================================================

@riverpod
FirebaseAuth firebaseAuth(Ref ref) => FirebaseAuth.instance;

@riverpod
FirebaseFirestore firestore(Ref ref) => FirebaseFirestore.instance;

// =============================================================================
// Data Source Providers
// =============================================================================

@riverpod
AuthRemoteDataSource authRemoteDataSource(Ref ref) {
  return AuthRemoteDataSource(firebaseAuth: ref.watch(firebaseAuthProvider));
}

@riverpod
UserRemoteDataSource userRemoteDataSource(Ref ref) {
  return UserRemoteDataSource(firestore: ref.watch(firestoreProvider));
}

// =============================================================================
// Repository Provider
// =============================================================================

@riverpod
AuthRepository authRepository(Ref ref) {
  return AuthRepository(
    authDataSource: ref.watch(authRemoteDataSourceProvider),
    userDataSource: ref.watch(userRemoteDataSourceProvider),
  );
}

// =============================================================================
// Auth State Providers
// =============================================================================

/// Stream of Firebase auth state changes.
@riverpod
Stream<User?> authStateChanges(Ref ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
}

/// UID of the signed-in user, or null when signed out.
///
/// Providers that only need the identity must watch this instead of
/// [currentUserProvider]: the user document changes on every logged
/// action, so whole-doc watchers tear down and recreate their
/// Firestore listeners/queries each time.
@riverpod
String? userId(Ref ref) {
  return ref.watch(authStateChangesProvider.select((auth) => auth.value?.uid));
}

/// Creates the signed-in user's doc if the server reports it missing.
///
/// Keyed on [userIdProvider] so it runs once per sign-in, not on every
/// auth event. Sign-in creates the doc itself when online; this covers a
/// sign-in whose user read failed offline, which otherwise left a
/// signed-in account with no doc and no way to recover.
@riverpod
Future<void> userDocRecovery(Ref ref) async {
  if (ref.watch(userIdProvider) == null) return;
  await ref
      .read(authRepositoryProvider)
      .ensureUserDoc(language: ref.read(currentLanguageProvider));
}

/// The current user's raw document, without the logs that wait on this
/// device. Most readers want [currentUserProvider].
@riverpod
Stream<Map<String, dynamic>?> currentUserData(Ref ref) {
  if (ref.watch(userIdProvider) == null) return Stream.value(null);
  return ref.watch(authRepositoryProvider).watchCurrentUserData();
}

/// [user] with levels at least as high as the present curve gives. A log
/// writes them, so a document can hold the levels of an older curve.
AppUserModel? _atCurrentLevels(AppUserModel? user) => user?.copyWith(
  level: max(user.level, calculateLevel(user.points)),
  mascots: [
    for (final mascot in user.mascots)
      if (mascot.isFullyEvolved)
        mascot
      else
        mascot.copyWith(
          mascotLevel: max(
            mascot.mascotLevel,
            calculateLevel(mascot.mascotPoints),
          ),
        ),
  ],
);

/// Stream of the current app user from Firestore, with the actions that
/// wait on this device applied. Updates in real-time when user data or
/// the outbox changes.
@riverpod
Stream<AppUserModel?> currentUser(Ref ref) {
  ref.listen(userDocRecoveryProvider, (_, _) {});
  final userId = ref.watch(userIdProvider);
  if (userId == null) return Stream.value(null);

  final controller = StreamController<AppUserModel?>();
  void emit() {
    if (controller.isClosed) return;
    final data = ref.read(currentUserDataProvider);
    if (data case AsyncError(:final error, :final stackTrace)) {
      controller.addError(error, stackTrace);
      return;
    }
    if (!data.hasValue) return;
    try {
      controller.add(_atCurrentLevels(projectUser(ref, userId, data.value)));
    } on Object catch (error, stackTrace) {
      controller.addError(error, stackTrace);
      return;
    }
    if (projectionNeedsScorer(ref)) {
      unawaited(
        ref
            .read(actionLogRepositoryProvider.future)
            .then((_) => emit(), onError: (_) {}),
      );
    }
  }

  ref
    ..listen(currentUserDataProvider, (_, _) => emit())
    ..listen(
      actionOutboxProvider.select(
        (s) => (s.pending, s.inFlight, s.inFlightTarget),
      ),
      (_, _) => emit(),
    )
    ..onDispose(controller.close);
  emit();
  return controller.stream;
}

// =============================================================================
// Auth Notifier - Handles Auth Actions
// =============================================================================

/// Notifier that handles authentication actions.
/// Uses AsyncValue to track loading and error states.
///
/// Kept alive: it is the app-global auth controller, and its methods run
/// multi-step async work (sign-out clears FCM then signs out of Firebase).
/// As an autoDispose provider it was disposed mid-flight when the caller
/// only `read` it (e.g. the profile logout button), so `ref` reads after
/// the first await threw and the Firebase sign-out never ran.
@Riverpod(keepAlive: true)
class AuthNotifier extends _$AuthNotifier {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  /// The app language, which a newly created account starts in.
  String get _language => ref.read(currentLanguageProvider);

  /// Sets loading, runs [body], keeps its outcome unless disposed meanwhile.
  Future<void> _guarded(Future<void> Function() body) async {
    state = const AsyncValue.loading();
    final result = await AsyncValue.guard(body);
    if (!ref.mounted) return;
    state = result;
  }

  /// Signs in with email and password.
  Future<void> signInWithEmailAndPassword(String email, String password) =>
      _guarded(() async {
        await ref
            .read(authRepositoryProvider)
            .signInWithEmailAndPassword(email, password, language: _language);
        await ref.read(analyticsServiceProvider).logLogin(method: 'email');
      });

  /// Creates a new user with email and password.
  /// Sends a verification email after account creation.
  Future<void> createUserWithEmailAndPassword(String email, String password) =>
      _guarded(() async {
        await ref
            .read(authRepositoryProvider)
            .createUserWithEmailAndPassword(
              email,
              password,
              language: _language,
            );
        await ref.read(analyticsServiceProvider).logSignUp(method: 'email');
      });

  /// Signs in with Google.
  Future<void> signInWithGoogle() => _guarded(() async {
    await ref
        .read(authRepositoryProvider)
        .signInWithGoogle(language: _language);
    // Note: For social sign-in, we track as login since we can't easily
    // distinguish first-time from returning users without modifying the repo.
    await ref.read(analyticsServiceProvider).logLogin(method: 'google');
  });

  /// Signs in with Apple.
  Future<void> signInWithApple() => _guarded(() async {
    await ref.read(authRepositoryProvider).signInWithApple(language: _language);
    await ref.read(analyticsServiceProvider).logLogin(method: 'apple');
  });

  /// Sends a password reset email.
  Future<void> sendPasswordResetEmail(String email) => _guarded(
    () => ref.read(authRepositoryProvider).sendPasswordResetEmail(email),
  );

  /// Resends the verification email.
  Future<void> resendVerificationEmail() =>
      _guarded(() => ref.read(authRepositoryProvider).sendEmailVerification());

  /// Reloads the current user to check verification status.
  Future<void> reloadUser() =>
      _guarded(() => ref.read(authRepositoryProvider).reloadCurrentUser());

  /// Signs out the current user.
  Future<void> signOut() => _guarded(() async {
    // FCM cleanup is best-effort: it must never block sign-out. On iOS
    // deleteToken() throws when the APNS token hasn't arrived yet, and
    // offline both calls hang until the server answers.
    try {
      final fcm = ref.read(fcmServiceProvider);
      Future<void> clear() async {
        await fcm.removeStoredToken();
        await fcm.deleteToken();
      }

      await clear().timeout(_fcmCleanupTimeout);
    } on Object catch (e) {
      // Expected on iOS when the APNS token isn't set yet (e.g. simulator).
      appLogger.info('FCM cleanup skipped during sign-out: $e');
    }
    // Waiting logs stay in this user's file until they sign in again.
    try {
      await ref.read(actionOutboxProvider.notifier).flush();
    } on Object catch (e) {
      appLogger.info('Outbox flush skipped during sign-out: $e');
    }
    await ref.read(authRepositoryProvider).signOut();
    await ref.read(analyticsServiceProvider).logLogout();
    await ref.read(analyticsServiceProvider).setUserId(null);
  });

  /// Re-authenticates the user with email/password.
  /// Required before sensitive operations.
  Future<void> reauthenticateWithEmailPassword(String email, String password) =>
      _guarded(
        () => ref
            .read(authRepositoryProvider)
            .reauthenticateWithEmailPassword(email, password),
      );

  /// Updates the user's email address.
  /// Requires re-authentication first.
  Future<void> updateEmail(String newEmail) =>
      _guarded(() => ref.read(authRepositoryProvider).updateEmail(newEmail));

  /// Updates the user's password.
  /// Requires re-authentication first.
  Future<void> updatePassword(String newPassword) => _guarded(
    () => ref.read(authRepositoryProvider).updatePassword(newPassword),
  );

  /// Updates the user's display name.
  ///
  /// Optimistic: the Firestore write is applied to the local cache
  /// immediately, so [currentUserProvider] reflects the change without
  /// waiting for the server. Unlike the auth-lifecycle actions, this does
  /// not flip the global auth [state] to loading (a profile edit is not an
  /// auth transition, and doing so would gate any screen watching auth on a
  /// server round-trip). Rethrows so callers can surface failures.
  Future<void> updateDisplayName(String displayName) async {
    await ref.read(authRepositoryProvider).updateDisplayName(displayName);
  }

  /// Updates the user's personal sustainability goal.
  ///
  /// Optimistic and non-blocking for the same reasons as
  /// [updateDisplayName]. Rethrows so callers can surface failures.
  Future<void> updatePersonalGoal(String personalGoal) async {
    await ref.read(authRepositoryProvider).updatePersonalGoal(personalGoal);
  }

  /// Deletes the user's account and all data.
  /// Requires re-authentication first.
  Future<void> deleteAccount() => _guarded(() async {
    final userId = ref.read(userIdProvider);
    await ref.read(authRepositoryProvider).deleteAccount();
    if (userId == null) return;
    try {
      await ref.read(outboxStoreProvider)(userId).delete();
    } on Object catch (e) {
      appLogger.warning('Auth: outbox file not deleted: $e');
    }
  });
}
