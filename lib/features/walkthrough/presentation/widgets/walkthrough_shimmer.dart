import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/core/utils/reduce_motion.dart';

import '../providers/walkthrough_providers.dart';
import '../walkthrough_items.dart';

/// The pace of the gold sweep, also for a sweep that a painter draws.
const shimmerSweepGap = Duration(seconds: 1);
const shimmerSweepDuration = Duration(seconds: 1);
const _sweepLimit = 10;

/// Sweeps gold over [child] until [item] and all [orItems] are found, then
/// returns [child] untouched. The controller only runs during a sweep and
/// sits idle for the gap, so no frames are requested in between. It rests
/// after [_sweepLimit] sweeps, until the anchor's page is shown again or
/// [atHome] turns true.
class WalkthroughShimmer extends ConsumerWidget {
  const WalkthroughShimmer({
    required this.item,
    required this.child,
    this.orItems = const [],
    this.atHome = false,
    this.borderRadius,
    super.key,
  });

  final WalkthroughItem item;
  final Widget child;

  /// More items that keep the sweep running while any is pending.
  final List<WalkthroughItem> orItems;

  /// Whether Home is the current tab, for an anchor that every tab shows.
  final bool atHome;

  /// Corners of the reduced-motion border, to match [child]'s shape.
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = [
      item,
      ...orItems,
    ].any((item) => ref.watch(walkthroughPendingProvider(item)));
    if (!pending) return child;

    if (reduceMotionOf(context)) {
      return DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: _border,
          borderRadius: borderRadius ?? borderRadiusMd,
        ),
        child: child,
      );
    }

    return _Sweep(atHome: atHome, child: child);
  }
}

final _border = Border.all(color: AppColors.gold, width: 2);

class _Sweep extends StatefulWidget {
  const _Sweep({required this.atHome, required this.child});

  final bool atHome;
  final Widget child;

  @override
  State<_Sweep> createState() => _SweepState();
}

class _SweepState extends State<_Sweep> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _rest;
  int _sweeps = 0;
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: shimmerSweepDuration)
          ..addStatusListener((status) {
            if (status != AnimationStatus.completed) return;
            if (++_sweeps >= _sweepLimit) return;
            _rest = Timer(shimmerSweepGap, () {
              if (mounted) _controller.forward(from: 0);
            });
          })
          ..forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible && !_visible) _restart();
    _visible = visible;
  }

  @override
  void didUpdateWidget(_Sweep oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.atHome && !oldWidget.atHome) _restart();
  }

  void _restart() {
    _sweeps = 0;
    if (_controller.isAnimating) return;
    _rest?.cancel();
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _rest?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: widget.child
          .animate(controller: _controller, autoPlay: false)
          .shimmer(
            duration: shimmerSweepDuration,
            color: AppColors.gold.withValues(alpha: opacityModerate),
          ),
    );
  }
}
