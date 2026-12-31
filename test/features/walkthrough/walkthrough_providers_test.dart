import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/features/challenge/presentation/providers/challenge_providers.dart';
import 'package:seed_app/features/settings/data/models/user_settings_model.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';

import '../../helpers/test_helpers.dart';
import 'walkthrough_test_support.dart';

void main() {
  group('walkthroughFoundProvider', () {
    test('is null while signed out even when settings exist', () async {
      final c = await pumpedContainer(
        walkthroughOverrides(
          settings: Stream.value(settingsWith([WalkthroughItem.tour])),
          signedIn: false,
        ),
        warm: walkthroughFoundProvider,
      );

      expect(c.read(walkthroughFoundProvider), isNull);
    });

    test('is the found set once loaded', () async {
      final c = await pumpedContainer(
        walkthroughOverrides(
          settings: Stream.value(settingsWith([WalkthroughItem.tour])),
        ),
        warm: walkthroughFoundProvider,
      );

      expect(c.read(walkthroughFoundProvider), {'tour'});
    });
  });

  group('walkthroughHuntProvider', () {
    Future<List<WalkthroughItem>?> hunt({
      bool hasMascot = true,
      AsyncValue<ChallengeAction?> challenge = const AsyncLoading(),
    }) async {
      final c = await pumpedContainer(
        walkthroughOverrides(
          settings: Stream.value(
            const UserSettingsModel(walkthroughFound: [walkthroughWelcomed]),
          ),
          hasMascot: hasMascot,
          challenge: challenge,
        ),
        warm: walkthroughHuntProvider,
      );
      return c.read(walkthroughHuntProvider);
    }

    test('starts with all the finds', () async {
      expect(await hunt(), WalkthroughItem.finds);
    });

    test('leaves out the challenge on a day without one', () async {
      expect(await hunt(challenge: const AsyncData(null)), [
        WalkthroughItem.action,
        WalkthroughItem.explore,
        WalkthroughItem.garden,
      ]);
    });

    test('is nothing without a mascot', () async {
      expect(await hunt(hasMascot: false), isNull);
    });
  });

  group('nextWalkthroughItemProvider', () {
    Future<WalkthroughItem?> next({
      Stream<UserSettingsModel>? settings,
      bool hasMascot = true,
      bool hasNewEvolution = false,
      bool eggPending = false,
    }) async {
      final c = await pumpedContainer(
        walkthroughOverrides(
          settings: settings ?? Stream.value(const UserSettingsModel()),
          hasMascot: hasMascot,
          hasNewEvolution: hasNewEvolution,
          eggPending: eggPending,
        ),
        warm: nextWalkthroughItemProvider,
      );
      return c.read(nextWalkthroughItemProvider);
    }

    test('is the tour for a new user', () async {
      expect(await next(), WalkthroughItem.tour);
    });

    test('is nothing until settings load', () async {
      final loading = StreamController<UserSettingsModel>();
      addTearDown(loading.close);
      expect(await next(settings: loading.stream), isNull);
    });

    test('is nothing without a mascot or during a celebration', () async {
      expect(await next(hasMascot: false), isNull);
      expect(await next(hasNewEvolution: true), isNull);
      expect(await next(eggPending: true), isNull);
    });
  });
}
