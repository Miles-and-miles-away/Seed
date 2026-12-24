import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/shared/services/fcm_service.dart';

import '../../helpers/test_helpers.dart';

class MockFirebaseMessaging extends Mock implements FirebaseMessaging {}

class _MockNotificationSettings extends Mock implements NotificationSettings {}

void main() {
  const userId = 'user-1';

  late MockFirebaseMessaging messaging;
  late MockFirebaseAuth auth;
  late FakeFirebaseFirestore firestore;
  late FCMService service;

  setUp(() {
    messaging = MockFirebaseMessaging();
    auth = MockFirebaseAuth();
    firestore = FakeFirebaseFirestore();
    service = FCMService.withDependencies(
      messaging: messaging,
      firestore: firestore,
      auth: auth,
    );

    when(() => auth.currentUser).thenReturn(null);
    when(messaging.getInitialMessage).thenAnswer((_) async => null);
  });

  Future<void> signIn() async {
    final user = MockUser();
    when(() => user.uid).thenReturn(userId);
    when(() => auth.currentUser).thenReturn(user);
    await firestore
        .collection(AppConstants.collectionUsers)
        .doc(userId)
        .set(<String, dynamic>{});
  }

  Future<String?> storedToken() async {
    final doc = await firestore
        .collection(AppConstants.collectionUsers)
        .doc(userId)
        .get();
    return doc.data()?['fcmToken'] as String?;
  }

  test('permissionStatus reads the status without asking', () async {
    final settings = _MockNotificationSettings();
    when(
      () => settings.authorizationStatus,
    ).thenReturn(AuthorizationStatus.notDetermined);
    when(messaging.getNotificationSettings).thenAnswer((_) async => settings);
    when(messaging.requestPermission).thenAnswer((_) async => settings);

    expect(await service.permissionStatus(), AuthorizationStatus.notDetermined);
    verifyNever(messaging.requestPermission);
  });

  group('FCMService.initialize', () {
    test('never requests notification permission', () async {
      await service.initialize();

      verifyNever(messaging.requestPermission);
    });

    test('stores no token for a signed-in user', () async {
      await signIn();
      await service.initialize();

      verifyNever(
        () => messaging.register(
          vapidKey: any(named: 'vapidKey'),
          serviceWorkerScriptPath: any(named: 'serviceWorkerScriptPath'),
        ),
      );
      expect(await storedToken(), isNull);
    });

    test('delivers initial message to onTap callback', () async {
      const message = RemoteMessage(messageId: 'msg-1');
      when(messaging.getInitialMessage).thenAnswer((_) async => message);

      RemoteMessage? tapped;
      await service.initialize(onTap: (m) => tapped = m);

      expect(tapped, same(message));
    });

    test('is a no-op when called twice', () async {
      await service.initialize();
      await service.initialize();

      verify(messaging.getInitialMessage).called(1);
    });
  });
}
