import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';

/// How long the launch screen may wait for Home's data.
@visibleForTesting
const launchHoldLimit = Duration(seconds: 1);

/// Whether the first frame can show the user's mascot, colours and theme
/// mode, or has none to wait for.
final _homeReadyProvider = Provider.autoDispose<bool>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user.isLoading ||
      ref.watch(authStateChangesProvider.select((a) => a.isLoading)) ||
      ref.watch(userSettingsProvider.select((s) => s.isLoading))) {
    return false;
  }
  final hasMascot = user.value?.mascots.isNotEmpty ?? false;
  return !hasMascot || ref.watch(activeSpeciesProvider) != null;
});

/// Keeps the native launch screen up until Home is ready, for at most
/// [launchHoldLimit], so Home does not appear in parts.
class LaunchHold {
  LaunchHold(WidgetRef ref) {
    WidgetsBinding.instance.deferFirstFrame();
    _limit = Timer(launchHoldLimit, end);
    ref.listenManual(_homeReadyProvider, (_, ready) {
      if (!ready) return;
      WidgetsBinding.instance
        ..addPostFrameCallback((_) => end())
        ..ensureVisualUpdate();
    }, fireImmediately: true);
  }

  late final Timer _limit;
  bool _active = true;

  /// Whether the launch screen still covers the app.
  bool get active => _active;

  /// Shows the app; later calls do nothing.
  void end() {
    if (!_active) return;
    _active = false;
    _limit.cancel();
    // Inside a frame, allowFirstFrame alone does not schedule the next one.
    WidgetsBinding.instance
      ..allowFirstFrame()
      ..scheduleFrame();
  }
}
