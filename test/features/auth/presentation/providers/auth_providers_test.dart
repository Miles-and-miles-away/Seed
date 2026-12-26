import 'dart:collection';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/features/actions/presentation/providers/outbox_providers.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/data/repositories/auth_repository.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/shared/providers/app_language_provider.dart';

import '../../../../helpers/test_helpers.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

/// Lets the auth stream, the rebuild it triggers, and the user stream
/// all emit before reading.
Future<void> settle() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

class _CountingMap extends MapView<String, dynamic> {
  _CountingMap(super.map);

  int reads = 0;

  @override
  dynamic operator [](Object? key) {
    reads++;
    return super[key];
  }

  @override
  Iterable<MapEntry<String, dynamic>> get entries {
    reads++;
    return super.entries;
  }

  @override
  void forEach(void Function(String, dynamic) action) {
    reads++;
    super.forEach(action);
  }
}

void main() {
  group('currentUserProvider', () {
    test('streams the Firestore user once auth reports a user', () async {
      final repo = _MockAuthRepository();
      when(
        () => repo.authStateChanges,
      ).thenAnswer((_) => Stream.value(createMockUser(uid: 'abc')));
      when(
        repo.watchCurrentUserData,
      ).thenAnswer((_) => Stream.value({'email': 'e'}));
      final c = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(repo),
          ...outboxOverrides(),
        ],
      );
      addTearDown(c.dispose);

      c.listen(currentUserProvider, (_, _) {});
      await settle();

      expect(c.read(currentUserProvider).value?.uid, 'abc');
      expect(c.read(userIdProvider), 'abc');
    });

    test('lifts stored levels of an older curve, never lowers them', () async {
      final repo = _MockAuthRepository();
      when(
        () => repo.authStateChanges,
      ).thenAnswer((_) => Stream.value(createMockUser(uid: 'abc')));
      Map<String, Object> mascot(String id, int points, int level, bool done) =>
          {
            AppConstants.fieldId: id,
            'speciesId': 'seed',
            AppConstants.fieldMascotPoints: points,
            AppConstants.fieldMascotLevel: level,
            AppConstants.fieldIsFullyEvolved: done,
          };
      when(repo.watchCurrentUserData).thenAnswer(
        (_) => Stream.value({
          'email': 'e',
          AppConstants.fieldPoints: 210,
          AppConstants.fieldLevel: 3,
          AppConstants.fieldMascots: [
            mascot('growing', 210, 3, false),
            mascot('ahead', 0, 5, false),
            mascot('done', 20000, 50, true),
          ],
        }),
      );
      final c = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(repo),
          ...outboxOverrides(),
        ],
      );
      addTearDown(c.dispose);

      c.listen(currentUserProvider, (_, _) {});
      await settle();

      final user = c.read(currentUserProvider).value!;
      expect(user.level, 10);
      expect(user.mascots.map((m) => m.mascotLevel), [10, 5, 50]);
    });

    test('projects again only when the waiting logs change', () async {
      final repo = _MockAuthRepository();
      final data = _CountingMap({'email': 'e'});
      when(
        () => repo.authStateChanges,
      ).thenAnswer((_) => Stream.value(createMockUser(uid: 'abc')));
      when(repo.watchCurrentUserData).thenAnswer((_) => Stream.value(data));
      final c = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(repo),
          ...outboxOverrides(),
        ],
      );
      addTearDown(c.dispose);
      c.listen(currentUserProvider, (_, _) {});
      await settle();
      final before = data.reads;
      expect(before, greaterThan(0));

      final outbox = c.read(actionOutboxProvider.notifier);
      outbox.state = outbox.state.copyWith(syncing: true);
      await settle();
      expect(data.reads, before);

      outbox.state = outbox.state.copyWith(
        contents: outbox.state.contents.copyWith(pending: []),
      );
      await settle();
      expect(data.reads, greaterThan(before));
    });

    test('is null and never opens the user stream while signed out', () async {
      final repo = _MockAuthRepository();
      when(() => repo.authStateChanges).thenAnswer((_) => Stream.value(null));
      final c = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(repo),
          ...outboxOverrides(),
        ],
      );
      addTearDown(c.dispose);

      c.listen(currentUserProvider, (_, _) {});
      await settle();

      expect(c.read(currentUserProvider), isA<AsyncData<AppUserModel?>>());
      expect(c.read(currentUserProvider).value, isNull);
      expect(c.read(userIdProvider), isNull);
      verifyNever(repo.watchCurrentUserData);
    });

    test('is null when the auth stream errors', () async {
      final repo = _MockAuthRepository();
      when(
        () => repo.authStateChanges,
      ).thenAnswer((_) => Stream.error(Exception('auth down')));
      final c = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(repo),
          ...outboxOverrides(),
        ],
      );
      addTearDown(c.dispose);

      c.listen(currentUserProvider, (_, _) {});
      await settle();

      expect(c.read(currentUserProvider), isA<AsyncData<AppUserModel?>>());
      expect(c.read(currentUserProvider).value, isNull);
      verifyNever(repo.watchCurrentUserData);
    });

    test('end to end: Firebase auth user resolves to the user doc', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection(AppConstants.collectionUsers).doc('abc').set({
        'email': 'abc@example.com',
        AppConstants.fieldPoints: 42,
      });
      final auth = createMockFirebaseAuth(
        currentUser: createMockUser(uid: 'abc', email: 'abc@example.com'),
      );
      final c = ProviderContainer(
        overrides: [
          firebaseAuthProvider.overrideWithValue(auth),
          firestoreProvider.overrideWithValue(firestore),
          ...outboxOverrides(),
        ],
      );
      addTearDown(c.dispose);

      c.listen(currentUserProvider, (_, _) {});
      await settle();

      final user = c.read(currentUserProvider).value;
      expect(user?.uid, 'abc');
      expect(user?.points, 42);
    });

    test('recovers a signed-in user whose doc was never created', () async {
      final firestore = FakeFirebaseFirestore();
      final auth = createMockFirebaseAuth(
        currentUser: createMockUser(uid: 'abc', email: 'abc@example.com'),
      );
      final c = ProviderContainer(
        overrides: [
          firebaseAuthProvider.overrideWithValue(auth),
          firestoreProvider.overrideWithValue(firestore),
          languageStoreOverride(),
          osLocalesProvider.overrideWithBuild((_, _) => const [Locale('ja')]),
        ],
      );
      addTearDown(c.dispose);

      c.listen(currentUserProvider, (_, _) {});
      await settle();

      final user = c.read(currentUserProvider).value;
      expect(user?.uid, 'abc');
      expect(user?.email, 'abc@example.com');
      expect(user?.language, 'ja');
    });
  });
}
