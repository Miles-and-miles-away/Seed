import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_performance/firebase_performance.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/startup_error_app.dart';
import 'core/constants/app_constants.dart';
import 'core/utils/app_logger.dart';
import 'firebase_options.dart';
import 'shared/data/language_store.dart';
import 'shared/providers/app_language_provider.dart';
import 'shared/services/services.dart';

// ignore: do_not_use_environment
const _useEmulator = bool.fromEnvironment('USE_EMULATOR');

// One token registered in the console covers every dev device; unset
// falls back to a per-device token. Never commit its value.
// ignore: do_not_use_environment
const _appCheckDebugToken = String.fromEnvironment('APP_CHECK_DEBUG_TOKEN');

var _started = false;
late final Zone _bindingZone;

void main() async {
  await runZonedGuarded(
    () async {
      _bindingZone = Zone.current;
      WidgetsFlutterBinding.ensureInitialized();
      registerBundledLicences();
      final orientation = SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);

      // Read during Firebase init so the first frame is in the right language.
      final languageStore = FileLanguageStore();
      await _timed(
        'Firebase.initializeApp',
        Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform),
      );
      await _timed(
        'FileLanguageStore wait after Firebase',
        languageStore.load(),
      );
      await orientation;

      // Initialize App Check before other Firebase services. Profile builds
      // are sideloaded too, so only store builds can attest.
      final debugToken = _appCheckDebugToken.isEmpty
          ? null
          : _appCheckDebugToken;
      await FirebaseAppCheck.instance.activate(
        providerAndroid: kReleaseMode
            ? const AndroidPlayIntegrityProvider()
            : AndroidDebugProvider(debugToken: debugToken),
        providerApple: kReleaseMode
            ? const AppleDeviceCheckProvider()
            : AppleDebugProvider(debugToken: debugToken),
      );

      // Release keeps the persisted value, so an analytics opt-out holds.
      if (kDebugMode) {
        await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
          false,
        );
      }

      // Pass all uncaught Flutter errors to Crashlytics
      FlutterError.onError = (errorDetails) {
        FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
      };

      // Pass all uncaught asynchronous errors to Crashlytics
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };

      if (kDebugMode) {
        await FirebasePerformance.instance.setPerformanceCollectionEnabled(
          false,
        );
      }

      // Connect to Firebase Emulator Suite in debug mode
      if (_useEmulator) {
        // Android emulators reach the host machine via 10.0.2.2.
        final emulatorHost = defaultTargetPlatform == TargetPlatform.android
            ? '10.0.2.2'
            : 'localhost';
        FirebaseFirestore.instance.useFirestoreEmulator(emulatorHost, 8080);
        await FirebaseAuth.instance.useAuthEmulator(emulatorHost, 9099);
        FirebaseFunctions.instanceFor(
          region: AppConstants.functionsRegion,
        ).useFunctionsEmulator(emulatorHost, 5001);
        appLogger.debug('Connected to Firebase Emulator Suite');
      }

      // Configure Firestore offline persistence
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
      );

      // Register background message handler for FCM
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      _started = true;
      runApp(
        ProviderScope(
          overrides: [languageStoreProvider.overrideWithValue(languageStore)],
          child: const SeedApp(),
        ),
      );

      // Notification setup makes platform and network calls (FCM token);
      // defer it past the first visible frame so it can never block startup.
      unawaited(
        WidgetsBinding.instance.waitUntilFirstFrameRasterized.then(
          (_) => _initializeNotificationServices(),
        ),
      );
    },
    (error, stack) {
      // Catch any errors that weren't caught by the Flutter framework
      try {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      } on Object {
        // No Firebase app exists when the init itself failed.
      }
      // This handler runs in the parent zone, so return to the binding's.
      if (!_started) _bindingZone.run(() => runApp(const StartupErrorApp()));
    },
  );
}

/// Logs how long [future] takes in profile builds, for startup checks.
Future<T> _timed<T>(String label, Future<T> future) async {
  if (!kProfileMode) return future;
  final stopwatch = Stopwatch()..start();
  final result = await future;
  debugPrint('[STARTUP] $label: ${stopwatch.elapsedMilliseconds} ms');
  return result;
}

/// Initialize local notification and FCM services after the first
/// frame. Each failure is logged independently and never rethrown:
/// notifications are an optional capability and must not crash
/// startup or be reported as fatal to Crashlytics.
Future<void> _initializeNotificationServices() async {
  try {
    await NotificationService.instance.initialize();
  } on Object catch (e, stack) {
    appLogger.error(
      'NotificationService initialization failed',
      error: e,
      stackTrace: stack,
    );
  }

  try {
    await FCMService.instance.initialize(
      onForeground: _handleForegroundMessage,
      onTap: _handleFCMMessageTap,
    );
  } on Object catch (e, stack) {
    appLogger.error(
      'FCMService initialization failed',
      error: e,
      stackTrace: stack,
    );
  }
}

/// Handle FCM foreground message.
void _handleForegroundMessage(RemoteMessage message) {
  appLogger.debug('FCM foreground: ${message.notification?.title}');
  // Show in-app notification or update UI
}

/// Handle FCM message tap (from background/terminated).
void _handleFCMMessageTap(RemoteMessage message) {
  appLogger.debug('FCM tapped: ${message.notification?.title}');
  // Navigation will be handled via router based on message data
}
