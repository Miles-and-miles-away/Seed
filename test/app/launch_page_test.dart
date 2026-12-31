import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:seed_app/app/launch_hold.dart';
import 'package:seed_app/app/main_shell.dart';
import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/auth/presentation/screens/email_verification_screen.dart';
import 'package:seed_app/features/auth/presentation/screens/login_screen.dart';
import 'package:seed_app/features/mascot/mascot.dart';
import 'package:seed_app/features/settings/settings.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';
import 'package:seed_app/shared/providers/analytics_providers.dart';

import '../features/walkthrough/walkthrough_test_support.dart';
import '../helpers/test_helpers.dart';

class _FakeCrashlytics extends Fake implements FirebaseCrashlytics {
  final keys = <Object>[];

  @override
  Future<void> setCustomKey(String key, Object value) async => keys.add(value);
}

class _App extends ConsumerStatefulWidget {
  const _App();

  @override
  ConsumerState<_App> createState() => _AppState();
}

class _AppState extends ConsumerState<_App> {
  late final LaunchHold hold;

  @override
  void initState() {
    super.initState();
    hold = LaunchHold(ref);
  }

  @override
  void dispose() {
    hold.end();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    routerConfig: ref.watch(routerProvider),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
  );
}

final _splash = find.byWidgetPredicate(
  (w) => '${w.runtimeType}' == '_SplashScreen',
);

/// The test binding never reports a rasterized frame by itself.
class _Binding extends AutomatedTestWidgetsFlutterBinding {
  bool rasterized = false;

  @override
  bool get firstFrameRasterized => rasterized;
}

void main() {
  final binding = _Binding();

  const user = AppUserModel(
    uid: 'test-uid',
    email: 'a@b.c',
    mascots: [MascotModel(id: 'm1', speciesId: 'coral', name: 'Pip')],
    activeMascotId: 'm1',
  );
  const docDelay = Duration(milliseconds: 100);
  late List<MascotSpeciesModel> species;
  late StreamController<User?> auth;
  late _FakeCrashlytics crashlytics;

  setUpAll(() async {
    species = await loadMascotSpecies();
  });

  Stream<T> later<T>(T value) =>
      Stream.fromFuture(Future.delayed(docDelay, () => value));

  Future<void> pumpApp(WidgetTester tester) async {
    auth = StreamController.broadcast();
    addTearDown(() => unawaited(auth.close()));
    crashlytics = _FakeCrashlytics();
    final firebaseAuth = MockFirebaseAuth();
    when(() => firebaseAuth.currentUser).thenReturn(null);
    when(firebaseAuth.userChanges).thenAnswer((_) => auth.stream);
    binding
      ..rasterized = false
      ..resetFirstFrameSent();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          languageStoreOverride(),
          ...outboxOverrides(),
          crashlyticsProvider.overrideWithValue(crashlytics),
          firebaseAuthProvider.overrideWithValue(firebaseAuth),
          firestoreProvider.overrideWithValue(FakeFirebaseFirestore()),
          mascotSpeciesDataProvider.overrideWith((_) async => species),
          hasNewEvolutionProvider.overrideWithValue(false),
          shouldShowEggDiscoveryProvider.overrideWithValue(false),
          currentUserProvider.overrideWith(
            (ref) => ref.watch(userIdProvider) == null
                ? Stream.value(null)
                : later(user),
          ),
          userSettingsProvider.overrideWith(
            (ref) => ref.watch(userIdProvider) == null
                ? Stream.value(const UserSettingsModel())
                : later(settingsWith(WalkthroughItem.values)),
          ),
        ],
        child: const _App(),
      ),
    );
  }

  bool held(WidgetTester tester) =>
      tester.state<_AppState>(find.byType(_App)).hold.active;

  /// The transition of the route in the root navigator that holds [page].
  double progress(WidgetTester tester, Type page) =>
      ModalRoute.of(tester.element(find.byType(page)))!.animation!.value;

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  for (final (name, signedIn, page, routeName) in [
    ('Home', createMockUser(), MainShell, 'home'),
    ('the login page', null, LoginScreen, 'login'),
    (
      'the email check',
      createMockUser(emailVerified: false),
      EmailVerificationScreen,
      'verify-email',
    ),
  ]) {
    testWidgets(
      'the first visible frame shows $name in full',
      (tester) async {
        await pumpApp(tester);
        auth.add(signedIn);
        for (var i = 0; i < 30 && held(tester); i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        await tester.pump(const Duration(milliseconds: 16));

        expect(held(tester), isFalse);
        expect(progress(tester, page), 1);
        expect(_splash, findsNothing);
        expect(crashlytics.keys, contains(routeName));
        await close(tester);
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.iOS,
        TargetPlatform.android,
      }),
    );
  }

  testWidgets('a later sign-in still has its transition', (tester) async {
    await pumpApp(tester);
    auth.add(null);
    await tester.pump(launchHoldLimit);
    await tester.pump();
    binding.rasterized = true;

    auth.add(createMockUser());
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(progress(tester, MainShell), inExclusiveRange(0, 1));
    await close(tester);
  });
}
