import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/shared/providers/analytics_providers.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';

import '../providers/walkthrough_providers.dart';
import '../walkthrough_items.dart';
import 'walkthrough_overlay.dart';

/// Shows the tour, or a feature the user has not met yet, over Home.
class WalkthroughTrigger extends ConsumerStatefulWidget {
  const WalkthroughTrigger({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<WalkthroughTrigger> createState() => _WalkthroughTriggerState();
}

class _WalkthroughTriggerState extends ConsumerState<WalkthroughTrigger> {
  bool _busy = false;
  bool _onScreen = false;

  /// Shown already, while its save is on the way.
  WalkthroughItem? _shown;

  /// The server refused its save, so it would come back without end.
  WalkthroughItem? _refused;

  /// One new feature for each start of the app: the next would cover the page
  /// that this one opens.
  bool _newsShown = false;
  Animation<double>? _transition;

  @override
  void dispose() {
    _transition?.removeStatusListener(_onTransition);
    super.dispose();
  }

  Future<void> _show() async {
    if (!mounted) return;
    // The user can leave Home while an earlier celebration shows.
    await celebrationsDone(context);
    if (!mounted) return;
    final item = _onScreen ? ref.read(nextWalkthroughItemProvider) : null;
    if (item == null) {
      _busy = false;
      return;
    }
    bool? closed;
    await showCelebrationOverlay(
      context,
      (onDismiss) => WalkthroughOverlay(
        item: item,
        onClose: ({required completed}) {
          closed = completed;
          onDismiss();
        },
      ),
      haptic: false,
    );
    if (!mounted) return;
    final done = closed;
    // A sign-out took the card away: the user neither took nor skipped it.
    if (done == null) return setState(() => _busy = false);
    _shown = item;
    _newsShown |= item != WalkthroughItem.tour;
    unawaited(_save(item, done: done));
    // Not awaited: a tab or a link out of the feature never completes it.
    if (done && item.route != null) unawaited(context.push(item.route!));
    setState(() => _busy = false);
  }

  Future<void> _save(WalkthroughItem item, {required bool done}) async {
    if (item == WalkthroughItem.tour && !done) {
      await skipWalkthrough(ref);
    } else {
      final id = item == WalkthroughItem.tour ? walkthroughWelcomed : item.name;
      unawaited(
        ref
            .read(analyticsServiceProvider)
            .logWalkthroughItemFound(
              item: done ? id : '${id}_$walkthroughSkipped',
            ),
      );
      await ref.read(settingsProvider.notifier).markWalkthroughFound([id]);
    }
    if (mounted && ref.read(settingsProvider).hasError) _refused = item;
  }

  void _onTransition(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _transition?.removeStatusListener(_onTransition);
    _transition = null;
    unawaited(_show());
  }

  @override
  Widget build(BuildContext context) {
    final next = ref.watch(nextWalkthroughItemProvider);
    if (next != _shown) _shown = null;
    _onScreen = TickerMode.valuesOf(context).enabled;
    if (next != null &&
        next != _refused &&
        !(_newsShown && next != WalkthroughItem.tour) &&
        _shown == null &&
        !_busy &&
        _onScreen) {
      _busy = true;
      // A route still sliding in would hand the spotlight a moving rect.
      final transition = ModalRoute.of(context)?.animation;
      if (transition != null && transition.status == AnimationStatus.forward) {
        _transition = transition..addStatusListener(_onTransition);
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) => _show());
      }
    }
    return widget.child;
  }
}
