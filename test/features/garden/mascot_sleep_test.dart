import 'dart:ui' show SemanticsAction, SemanticsActionEvent;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/actions/actions.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/features/garden/presentation/providers/mascot_sleep.dart';
import 'package:seed_app/features/settings/settings.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';

final _uid = NotifierProvider<_Value<String?>, String?>(() => _Value('a'));
final _gift = NotifierProvider<_Value<int>, int>(() => _Value(0));

final _toured = UserSettingsModel(
  walkthroughFound: [WalkthroughItem.tour.name],
);

class _Value<T> extends Notifier<T> {
  _Value(this._first);

  final T _first;

  @override
  T build() => _first;

  // A test sets the value like the server does.
  // ignore: use_setters_to_change_properties
  void put(T value) => state = value;
}

class _Log extends ActionLogNotifier {
  // ignore: use_setters_to_change_properties
  void put(AsyncValue<ActionLogResult?> value) => state = value;
}

void main() {
  late ProviderContainer container;
  late DateTime Function() clock;

  /// Opens the app at [hour] and [minute], on a clock that moves with pumps.
  Future<void> openAt(WidgetTester tester, int hour, [int minute = 0]) async {
    final zero = tester.binding.clock.now();
    clock = () => DateTime(
      2026,
      1,
      2,
      hour,
      minute,
    ).add(tester.binding.clock.now().difference(zero));
    container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => clock()),
        userIdProvider.overrideWith((ref) => ref.watch(_uid)),
        userSettingsProvider.overrideWithValue(AsyncData(_toured)),
        gardenAccountProvider.overrideWithValue(const AsyncLoading()),
        birthdaySeedsProvider.overrideWith((ref) => ref.watch(_gift)),
        actionLogProvider.overrideWith(_Log.new),
      ],
    )..listen(mascotAsleepProvider, (_, _) {});
    await tester.pumpWidget(const SizedBox.expand());
  }

  bool? asleep() => container.read(mascotAsleepProvider);
  void wake() => container.read(mascotAsleepProvider.notifier).wake();

  void set(UserSettingsModel settings) => container.updateOverrides([
    clockProvider.overrideWithValue(() => clock()),
    userIdProvider.overrideWith((ref) => ref.watch(_uid)),
    userSettingsProvider.overrideWithValue(AsyncData(settings)),
    gardenAccountProvider.overrideWithValue(const AsyncLoading()),
    birthdaySeedsProvider.overrideWith((ref) => ref.watch(_gift)),
    actionLogProvider.overrideWith(_Log.new),
  ]);

  void sleepTest(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets(name, (tester) async {
        await body(tester);
        container.dispose();
      });

  sleepTest('a start at bed time finds it in bed, before the garden loads', (
    tester,
  ) async {
    await openAt(tester, 23);
    expect(asleep(), isTrue);
    await tester.tapAt(const Offset(9, 9));
    expect(asleep(), isTrue, reason: 'only a wake gets it up');
  });

  sleepTest('by day it is up', (tester) async {
    await openAt(tester, 12);
    await tester.pump(const Duration(minutes: 30));
    expect(asleep(), isFalse);
  });

  sleepTest('it goes back to bed 2 minutes after the last touch', (
    tester,
  ) async {
    await openAt(tester, 23);
    wake();
    expect(asleep(), isFalse);
    await tester.pump(const Duration(seconds: 100));
    await tester.tapAt(const Offset(9, 9));
    await tester.pump(const Duration(seconds: 100));
    expect(asleep(), isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump(const Duration(seconds: 119));
    expect(asleep(), isFalse, reason: 'a key counts as a touch');
    await tester.pump(const Duration(seconds: 1));
    expect(asleep(), isTrue);
  });

  sleepTest('a screen reader counts as a touch', (tester) async {
    await openAt(tester, 23);
    wake();
    await tester.pump(const Duration(seconds: 100));
    tester.platformDispatcher.onSemanticsActionEvent!(
      SemanticsActionEvent(
        type: SemanticsAction.tap,
        nodeId: 0,
        viewId: tester.view.viewId,
      ),
    );
    await tester.pump(const Duration(seconds: 100));
    expect(asleep(), isFalse);
  });

  sleepTest('a logged action gets it up, a log on its way does not', (
    tester,
  ) async {
    await openAt(tester, 23);
    final log = container.read(actionLogProvider.notifier) as _Log
      ..put(const AsyncLoading());
    expect(asleep(), isTrue);
    log.put(
      AsyncData(
        ActionLogResult(
          actionLog: ActionLogModel(
            id: 'log-1',
            actionId: 'walk',
            actionName: 'Walk',
            category: 'transport',
            points: 20,
            co2Grams: 500,
            loggedAt: DateTime(2026),
          ),
          newStreakDays: 1,
        ),
      ),
    );
    expect(asleep(), isFalse);
  });

  sleepTest('at the start of bed time it waits for the user', (tester) async {
    await openAt(tester, 21, 59);
    await tester.pump(const Duration(seconds: 50));
    await tester.tapAt(const Offset(9, 9));
    await tester.pump(const Duration(seconds: 60));
    expect(asleep(), isFalse);
    await tester.pump(const Duration(seconds: 60));
    expect(asleep(), isTrue);
  });

  sleepTest('at the end of bed time it gets up', (tester) async {
    await openAt(tester, 6, 59);
    expect(asleep(), isTrue);
    await tester.pump(const Duration(seconds: 61));
    expect(asleep(), isFalse);
  });

  sleepTest('time in the background counts', (tester) async {
    await openAt(tester, 23);
    wake();
    clock = () => DateTime(2026, 1, 3, 0, 30);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(asleep(), isTrue);
  });

  sleepTest('a day away does not leave it up at bed time', (tester) async {
    await openAt(tester, 12);
    expect(asleep(), isFalse);
    clock = () => DateTime(2026, 1, 2, 23);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(asleep(), isTrue);
  });

  sleepTest('a clock set back does not keep it up for hours', (tester) async {
    await openAt(tester, 23, 30);
    wake();
    final late = clock;
    clock = () => late().subtract(const Duration(hours: 1));
    await tester.pump(const Duration(minutes: 2));
    await tester.pump(const Duration(minutes: 2));
    expect(asleep(), isTrue);
  });

  sleepTest('a birthday present keeps it up, then 2 minutes more', (
    tester,
  ) async {
    await openAt(tester, 23);
    container.read(_gift.notifier).put(1);
    expect(asleep(), isFalse);
    await tester.pump(const Duration(minutes: 5));
    expect(asleep(), isFalse);
    container.read(_gift.notifier).put(0);
    await tester.pump(const Duration(seconds: 119));
    expect(asleep(), isFalse);
    await tester.pump(const Duration(seconds: 1));
    expect(asleep(), isTrue);
  });

  for (final done in [walkthroughWelcomed, walkthroughSkipped]) {
    sleepTest('the hello keeps it up, then 2 minutes more: $done', (
      tester,
    ) async {
      await openAt(tester, 23);
      set(const UserSettingsModel());
      await tester.pump(const Duration(minutes: 5));
      expect(asleep(), isFalse);
      set(UserSettingsModel(walkthroughFound: [done]));
      expect(asleep(), isFalse);
      await tester.pump(const Duration(minutes: 2));
      expect(asleep(), isTrue);
    });
  }

  sleepTest('a new bed time counts at once', (tester) async {
    await openAt(tester, 23);
    set(_toured.copyWith(bedTimeStart: 60, bedTimeEnd: 60));
    expect(asleep(), isFalse);
  });

  sleepTest('another account finds it in bed', (tester) async {
    await openAt(tester, 23);
    wake();
    expect(asleep(), isFalse);
    container.read(_uid.notifier).put('b');
    expect(asleep(), isTrue);
  });
}
