import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:seed_app/features/actions/presentation/providers/actions_providers.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/features/settings/settings.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';

part 'mascot_sleep.g.dart';

/// Whether it is bed time on the clock of the device.
@riverpod
bool isBedTime(Ref ref) {
  final bedTime = ref.watch(bedTimeProvider);
  if (bedTime.isNever) return false;
  final now = ref.watch(clockProvider)();
  final timer = Timer(
    // A timer that fires a moment early would read the old minute.
    bedTime.nextEdge(now).difference(now) + const Duration(seconds: 1),
    ref.invalidateSelf,
  );
  final listener = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(() {
    timer.cancel();
    listener.dispose();
  });
  return bedTime.contains(now);
}

/// Whether the welcome tour or a birthday present keeps the mascot up, or
/// null while that is not known.
@riverpod
bool? mascotKeptUp(Ref ref) {
  final settings = ref.watch(userSettingsProvider);
  final account = ref.watch(gardenAccountProvider);
  if (settings.isLoading && !settings.hasValue) return null;
  if (account.isLoading && !account.hasValue) return null;
  final found = settings.value?.walkthroughFound ?? const [];
  final toured =
      found.contains(WalkthroughItem.intro.name) ||
      found.contains(walkthroughSkipped);
  return !toured || ref.watch(birthdaySeedsProvider) > 0;
}

/// Whether the mascot is in its hammock, or null while that is not known.
///
/// At bed time it stays up only while the user is active. This lives in
/// memory, so a cold start at bed time finds the mascot in bed.
@Riverpod(keepAlive: true)
class MascotAsleep extends _$MascotAsleep {
  static const _upFor = Duration(minutes: 2);

  /// The last use of the app while the mascot was up. Null when it is in bed.
  DateTime? _lastUse;
  bool _keptUp = false;
  String? _uid;
  Timer? _timer;

  DateTime get _now => ref.read(clockProvider)();

  @override
  bool? build() {
    _listen();
    final uid = ref.watch(userIdProvider);
    if (uid != _uid) {
      _uid = uid;
      _lastUse = null;
      _keptUp = false;
    }
    final loading = ref.watch(
      userSettingsProvider.select((it) => it.isLoading && !it.hasValue),
    );
    if (loading) return null;
    if (!ref.watch(isBedTimeProvider)) {
      _lastUse ??= _now;
      _keptUp = false;
      return false;
    }
    final keptUp = ref.watch(mascotKeptUpProvider);
    if (keptUp == null) return null;
    if (keptUp || _keptUp) _lastUse = _now;
    _keptUp = keptUp;
    return !keptUp && _goesToBed();
  }

  /// Gets the mascot up for as long as the user is active.
  void wake() {
    _lastUse = _now;
    if (state ?? false) state = _goesToBed();
  }

  void _use([Object? _]) {
    if (_lastUse != null) _lastUse = _now;
  }

  /// Whether the user has been away long enough, else checks again later.
  bool _goesToBed() {
    _timer?.cancel();
    final lastUse = _lastUse;
    if (lastUse == null) return true;
    final now = _now;
    final away = now.difference(lastUse);
    if (away >= _upFor) {
      _lastUse = null;
      return true;
    }
    // The user can set the clock back.
    if (away.isNegative) _lastUse = now;
    _timer = Timer(away.isNegative ? _upFor : _upFor - away, _check);
    return false;
  }

  void _check() {
    if ((state ?? true) || _keptUp || !ref.read(isBedTimeProvider)) return;
    state = _goesToBed();
  }

  void _listen() {
    ref.listen(actionLogProvider, (_, log) {
      if (!log.isLoading && log.value != null) wake();
    });
    bool onKey(KeyEvent _) {
      _use();
      return false;
    }

    // Screen readers and keyboards send no pointer events.
    final pointers = GestureBinding.instance.pointerRouter
      ..addGlobalRoute(_use);
    final semantics = SemanticsBinding.instance
      ..addSemanticsActionListener(_use);
    final keyboard = HardwareKeyboard.instance..addHandler(onKey);
    // Timers stop while the app is in the background.
    final lifecycle = AppLifecycleListener(onResume: _check);
    ref.onDispose(() {
      _timer?.cancel();
      pointers.removeGlobalRoute(_use);
      semantics.removeSemanticsActionListener(_use);
      keyboard.removeHandler(onKey);
      lifecycle.dispose();
    });
  }
}
