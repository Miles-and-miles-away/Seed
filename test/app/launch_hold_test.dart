import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/app/launch_hold.dart';
import 'package:seed_app/features/auth/data/models/app_user_model.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/mascot/data/mascot_species_loader.dart';
import 'package:seed_app/features/mascot/data/models/mascot_model.dart';
import 'package:seed_app/features/mascot/data/models/mascot_species_model.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/settings/data/models/user_settings_model.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';

import '../helpers/test_helpers.dart';

class _Host extends ConsumerStatefulWidget {
  const _Host();

  @override
  ConsumerState<_Host> createState() => _HostState();
}

class _HostState extends ConsumerState<_Host> {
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
  Widget build(BuildContext context) => const SizedBox();
}

void main() {
  const user = AppUserModel(
    uid: 'u1',
    email: 'a@b.c',
    mascots: [MascotModel(id: 'm1', speciesId: 'coral')],
    activeMascotId: 'm1',
  );
  late StreamController<User?> auth;
  late StreamController<AppUserModel?> users;
  late StreamController<UserSettingsModel> settings;
  late List<MascotSpeciesModel> species;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    species = await loadMascotSpecies();
  });

  Future<bool Function()> pumpHost(
    WidgetTester tester, {
    bool userFails = false,
    Future<List<MascotSpeciesModel>>? speciesData,
  }) async {
    auth = StreamController();
    users = StreamController();
    settings = StreamController();
    // Not awaited: closing a stream that nobody listened to never completes.
    addTearDown(() => unawaited(auth.close()));
    addTearDown(() => unawaited(users.close()));
    addTearDown(() => unawaited(settings.close()));
    tester.binding.resetFirstFrameSent();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateChangesProvider.overrideWith((_) => auth.stream),
          currentUserProvider.overrideWith(
            (_) => userFails ? Stream.error(Exception()) : users.stream,
          ),
          userSettingsProvider.overrideWith((_) => settings.stream),
          mascotSpeciesDataProvider.overrideWith((_) => speciesData ?? species),
        ],
        child: const _Host(),
      ),
    );
    final state = tester.state<_HostState>(find.byType(_Host));
    return () => state.hold.active;
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump();
    }
  }

  /// `pump` draws only a scheduled frame, so this fails when the release does
  /// not ask for one and a still screen would keep the launch screen.
  Future<void> expectFirstFrame(WidgetTester tester) async {
    await tester.pump();
    // Once a frame is sent, deferring no longer holds frames back.
    tester.binding.deferFirstFrame();
    expect(tester.binding.sendFramesToEngine, isTrue);
    tester.binding.allowFirstFrame();
  }

  /// Pumps only until the hold ends, so no later frame can hide a release
  /// that drew nothing.
  Future<void> pumpUntilReleased(
    WidgetTester tester,
    bool Function() held,
  ) async {
    for (var i = 0; i < 6 && held(); i++) {
      await tester.pump();
    }
  }

  testWidgets('shows Home once mascot and settings are known', (tester) async {
    final held = await pumpHost(tester);
    expect(tester.binding.sendFramesToEngine, isFalse);

    auth.add(MockUser());
    await settle(tester);
    expect(held(), isTrue);

    users.add(user);
    await settle(tester);
    expect(held(), isTrue);

    settings.add(const UserSettingsModel());
    await pumpUntilReleased(tester, held);
    expect(held(), isFalse);
    await expectFirstFrame(tester);
  });

  testWidgets('waits for the mascot species data', (tester) async {
    final data = Completer<List<MascotSpeciesModel>>();
    final held = await pumpHost(tester, speciesData: data.future);
    auth.add(MockUser());
    users.add(user);
    settings.add(const UserSettingsModel());
    await settle(tester);
    expect(held(), isTrue);

    data.complete(species);
    await pumpUntilReleased(tester, held);
    expect(held(), isFalse);
    await expectFirstFrame(tester);
  });

  testWidgets('waits for the user document', (tester) async {
    final held = await pumpHost(tester);
    auth.add(MockUser());
    settings.add(const UserSettingsModel());
    await settle(tester);
    expect(held(), isTrue);
  });

  testWidgets('waits for the sign-in state', (tester) async {
    final held = await pumpHost(tester);
    users.add(null);
    settings.add(const UserSettingsModel());
    await settle(tester);
    expect(held(), isTrue);
    expect(tester.binding.sendFramesToEngine, isFalse);
  });

  for (final (name, value) in [
    ('a signed-out user', null),
    ('a user without a mascot', user.copyWith(mascots: [])),
  ]) {
    testWidgets('does not wait for $name', (tester) async {
      final held = await pumpHost(tester);
      auth.add(value == null ? null : MockUser());
      users.add(value);
      settings.add(const UserSettingsModel());
      await pumpUntilReleased(tester, held);
      expect(held(), isFalse);
      await expectFirstFrame(tester);
    });
  }

  for (final (name, fails) in [('fails', true), ('never comes', false)]) {
    testWidgets('shows the app at the limit when the user document $name', (
      tester,
    ) async {
      final held = await pumpHost(tester, userFails: fails);
      auth.add(MockUser());
      settings.add(const UserSettingsModel());
      await tester.pump(const Duration(milliseconds: 999));
      expect(held(), isTrue);
      await tester.pump(const Duration(milliseconds: 1));
      expect(held(), isFalse);
      await expectFirstFrame(tester);
    });
  }

  testWidgets('late data after the limit does not release twice', (
    tester,
  ) async {
    final held = await pumpHost(tester);
    await tester.pump(launchHoldLimit);
    expect(held(), isFalse);

    auth.add(MockUser());
    users.add(user);
    settings.add(const UserSettingsModel());
    await settle(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('releases the frame when disposed early', (tester) async {
    await pumpHost(tester);
    await tester.pumpWidget(const SizedBox());
    expect(tester.binding.sendFramesToEngine, isTrue);
  });
}
