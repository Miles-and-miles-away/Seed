import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/actions/actions.dart';
import 'package:seed_app/features/actions/presentation/utils/handle_action_tap.dart';
import 'package:seed_app/features/eco_dex/eco_dex.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/features/settings/presentation/widgets/streak_milestone_dialog.dart';

import '../core/constants/ui_constants.dart';
import '../features/garden/garden.dart';
import '../features/mascot/mascot.dart';
import '../shared/providers/analytics_providers.dart';
import '../shared/providers/day_change_provider.dart';
import '../shared/providers/notification_providers.dart';
import '../shared/widgets/celebration_overlay.dart';
import 'app_bottom_nav.dart';
import 'router.dart';

/// Main shell widget that provides bottom navigation.
///
/// Queues celebrations in this order: Streak Milestone, Evolution,
/// Egg Discovery, Egg Hatching. Eco-Dex discoveries follow once loaded.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  // Shell tabs where the mascot is visible (0 Home).
  static const _mascotTabs = {0};
  static const _tabRouteNames = ['home', 'progress', 'explore', 'profile'];

  bool _hasShownEggDiscovery = false;
  bool _actionPushPending = false;
  late final _tappedRoute = ref.read(notificationServiceProvider).tappedRoute;
  bool _celebrationsScheduled = false;
  final _shownMilestoneWeeks = <int>{};
  final _shownEvolutions = <String>{};
  final _shownHatchIds = <String>{};

  /// Ends the wait for the account of a new user, who may be offline.
  static const _patience = Duration(seconds: 5);
  bool _waits = true;
  late final Timer _wait;

  @override
  void initState() {
    super.initState();
    _wait = Timer(_patience, () => setState(() => _waits = false));
    // The shell only shows once signed in, so a tap from a cold start
    // waits here for the auth redirects to settle.
    _tappedRoute.addListener(_openTappedRoute);
    WidgetsBinding.instance.addPostFrameCallback((_) => _openTappedRoute());

    ref
      // Bootstrap day-change tracking (keepAlive, so one read suffices
      // to keep the midnight/resume refresh running for the app lifetime)
      ..read(dayChangeProvider)
      // It counts the touches on every page.
      ..read(mascotAsleepProvider)
      // Warm the action library so the first Add-action tap does not
      // pay a cold server-first fetch inside the transition
      // Again on each new day and sign-in, as sign-out clears its cache
      ..listenManual(
        dayChangeProvider,
        (_, _) => ref
          ..invalidate(actionLibraryProvider)
          ..read(actionLibraryProvider),
        fireImmediately: true,
      )
      ..listenManual(
        pendingStreakMilestoneProvider,
        (_, _) => _scheduleCelebrations(),
        fireImmediately: true,
      )
      ..listenManual(
        hasNewEvolutionProvider,
        (_, _) => _scheduleCelebrations(),
        fireImmediately: true,
      )
      ..listenManual(
        shouldShowEggDiscoveryProvider,
        (_, _) => _scheduleCelebrations(),
        fireImmediately: true,
      )
      ..listenManual(
        allMascotsProvider.select(
          (a) => a.value?.where((m) => m.name.isEmpty).firstOrNull,
        ),
        (_, _) => _scheduleCelebrations(),
        fireImmediately: true,
      )
      // Derived from the user doc, so unlocks from any log path show here.
      ..listenManual(
        ecoDexNewUnlocksProvider,
        (_, _) => _scheduleCelebrations(),
        fireImmediately: true,
      )
      // One listener covers every screen that logs an action
      ..listenManual(eggStreakResetSignalProvider, (_, _) {
        showEggResetMessage(
          ScaffoldMessenger.of(context),
          AppLocalizations.of(context),
        );
      });
  }

  // One pass per frame, so changes that land together queue in a fixed order.
  void _scheduleCelebrations() {
    if (_celebrationsScheduled) return;
    _celebrationsScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _celebrationsScheduled = false;
      if (mounted) _queueCelebrations();
    });
  }

  void _queueCelebrations() {
    final milestone = ref.read(pendingStreakMilestoneProvider);
    if (milestone != null && _shownMilestoneWeeks.add(milestone.week)) {
      unawaited(
        showStreakMilestoneCelebration(
          context,
          ref,
          weekNumber: milestone.week,
          totalDays: milestone.days,
        ),
      );
    }
    if (ref.read(hasNewEvolutionProvider)) {
      final mascotId = ref.read(activeMascotProvider).value?.id;
      final stage = ref.read(activeMascotStageProvider);
      if (_shownEvolutions.add('$mascotId:$stage')) {
        unawaited(showEvolutionCelebration(context, ref));
      }
    }
    if (!ref.read(shouldShowEggDiscoveryProvider)) {
      _hasShownEggDiscovery = false;
    } else if (!_hasShownEggDiscovery) {
      _hasShownEggDiscovery = true;
      unawaited(showEggDiscoveryCelebration(context, ref));
    }
    final hatched = ref
        .read(allMascotsProvider)
        .value
        ?.where((m) => m.name.isEmpty)
        .firstOrNull;
    if (hatched != null && _shownHatchIds.add(hatched.id)) {
      unawaited(showEggHatchingCelebration(context, hatched));
    }
    if (ref.read(ecoDexNewUnlocksProvider).value?.isNotEmpty ?? false) {
      unawaited(discoverAndCelebrateEcoDex(context, ref));
    }
  }

  @override
  void dispose() {
    _wait.cancel();
    _tappedRoute.removeListener(_openTappedRoute);
    super.dispose();
  }

  Future<void> _openTappedRoute() async {
    final route = _tappedRoute.value;
    if (route == null || !mounted) return;
    _tappedRoute.value = null;
    // A page that opens now would lie under the celebration, or trap it.
    await celebrationsDone(context);
    if (!mounted) return;
    final router = GoRouter.of(context);
    // Replace an open action log rather than stack a second one.
    if (router.state.uri.path == appRoutes.actionLog &&
        route != appRoutes.dailyFact) {
      unawaited(router.pushReplacement(route));
    } else if (route == appRoutes.dailyFact) {
      // Pushing a Home-branch page from a root route duplicates the shell.
      router.go(route);
    } else {
      unawaited(router.push(route));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cover = switch (ref.watch(allMascotsProvider)) {
      AsyncValue(value: final mascots?) =>
        mascots.isEmpty ? const MascotSelectionScreen() : null,
      AsyncValue(hasError: true) => null,
      _ => _waits ? const SplashScreen() : null,
    };
    return Stack(
      children: [
        // Covered, not replaced: the router asks its navigators about back.
        Visibility(
          visible: cover == null,
          maintainState: true,
          child: Scaffold(
            body: widget.navigationShell,
            bottomNavigationBar: AppBottomNav(
              currentIndex: widget.navigationShell.currentIndex,
              onTabSelected: _onItemTapped,
              onActionPressed: _onActionPressed,
              onActionHover: _onActionHover,
            ),
          ),
        ),
        ?cover,
      ],
    );
  }

  void _onActionPressed() {
    // Touch never hovers, so let the mascot smile before the action log
    // opens; the push lands while the 0.5s smile timeline is still on
    // the happy mouth.
    if (_mascotTabs.contains(widget.navigationShell.currentIndex)) {
      // The delayed push would otherwise stack one Log Action per tap.
      if (_actionPushPending) return;
      _actionPushPending = true;
      ref
          .read(mascotSmileTriggerProvider.notifier)
          .triggerSmile(hold: durationMedium - durationInstant);
      Future.delayed(durationMedium, () {
        _actionPushPending = false;
        if (mounted) context.push(appRoutes.actionLog);
      });
    } else {
      context.push(appRoutes.actionLog);
    }
  }

  // Mouse-only counterpart: smile while the pointer rests on the button.
  void _onActionHover(bool hovering) {
    if (hovering && _mascotTabs.contains(widget.navigationShell.currentIndex)) {
      ref.read(mascotSmileTriggerProvider.notifier).triggerSmile();
    }
  }

  void _onItemTapped(int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
    // Tab switches swap an IndexedStack, so the navigator observer that
    // records the route key for Crashlytics never sees them.
    unawaited(
      ref
          .read(crashlyticsProvider)
          .setCustomKey('route', _tabRouteNames[index]),
    );
  }
}
