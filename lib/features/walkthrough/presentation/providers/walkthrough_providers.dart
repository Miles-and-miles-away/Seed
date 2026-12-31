import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:seed_app/features/challenge/presentation/providers/challenge_providers.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/shared/providers/analytics_providers.dart';
import '../walkthrough_items.dart';

part 'walkthrough_providers.g.dart';

/// The item Home shows next, or null. Nothing shows until the mascot exists
/// and its celebrations are done.
@riverpod
WalkthroughItem? nextWalkthroughItem(Ref ref) {
  if (!ref.watch(hasMascotProvider) ||
      ref.watch(hasNewEvolutionProvider) ||
      ref.watch(shouldShowEggDiscoveryProvider)) {
    return null;
  }
  final found = ref.watch(walkthroughFoundProvider);
  return found == null ? null : WalkthroughItem.next(found);
}

/// What a new user still has to find, or null while no hunt is on.
@riverpod
List<WalkthroughItem>? walkthroughHunt(Ref ref) {
  final found = ref.watch(walkthroughFoundProvider);
  if (found == null || !ref.watch(hasMascotProvider)) return null;
  final left = WalkthroughItem.hunt(found);
  // Home then has no challenge card to find.
  final noChallenge =
      left != null &&
      ref.watch(
        todayChallengeActionProvider.select(
          (today) => today.hasValue && today.value == null,
        ),
      );
  return noChallenge ? ([...left]..remove(WalkthroughItem.challenge)) : left;
}

/// Ends the walkthrough before the user has seen it all. The future completes
/// on server ack, so never while offline.
Future<void> skipWalkthrough(WidgetRef ref) {
  unawaited(
    ref
        .read(analyticsServiceProvider)
        .logWalkthroughItemFound(item: walkthroughSkipped),
  );
  return ref.read(settingsProvider.notifier).markWalkthroughFound([
    walkthroughSkipped,
    for (final item in WalkthroughItem.features) item.name,
  ]);
}
