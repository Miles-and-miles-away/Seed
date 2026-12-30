import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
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
