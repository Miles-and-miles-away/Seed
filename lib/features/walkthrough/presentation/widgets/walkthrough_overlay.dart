import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Durations;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/text_styles.dart';
import 'package:seed_app/core/utils/reduce_motion.dart';
import 'package:seed_app/features/eco_dex/presentation/providers/eco_dex_providers.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_display.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/shared/providers/analytics_providers.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';
import 'package:seed_app/shared/widgets/confetti_painter.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

import '../providers/walkthrough_providers.dart';
import '../walkthrough_items.dart';

/// Bubble text width at 320pt: bubble inset, card margin, card padding.
const _bubbleMinLineWidth =
    phraseNarrowestScreenWidth - 2 * (spacingXxl + cardMargin + spacingLg);

const _mascotSize = 120.0;
const _compactMascotSize = 80.0;
const _tightMascotSize = 40.0;

/// Compact bubble height that does not scale with text.
const _bubbleChrome =
    8 * spacingLg + _compactMascotSize + spacingSm + 2 * cardMargin;

/// Name, two lines of page text and the button label at text scale 1.
const _bubbleMinText = 92.0;

/// From this scale on, text scrolls so that the band keeps its spotlight.
const _maxBandTextScale = 1.5;

/// A band shorter than this gets the full scrim and a centred bubble.
double _minBandHeight(TextScaler scaler) =>
    _bubbleChrome +
    scaler.clamp(maxScaleFactor: _maxBandTextScale).scale(_bubbleMinText);

/// A band shorter than this puts the mascot beside its name.
double _roomyBandHeight(TextScaler scaler) =>
    _bubbleChrome + kMinInteractiveDimension + scaler.scale(2 * _bubbleMinText);

/// The Eco-Dex entry that a finished walkthrough unlocks.
const _completionEntry = 'bio_10';

/// Fraction of its height the bubble slides in by, from away from the rect.
const _slideOffset = 0.1;

/// The mascot explaining one walkthrough item over a dark scrim: short
/// pages tapped through in order. The intro ends on the checklist.
/// Finding the final checklist entry appends a confetti completion page.
class WalkthroughOverlay extends ConsumerStatefulWidget {
  const WalkthroughOverlay({
    required this.item,
    required this.onDismiss,
    this.spotlight,
    this.onPage,
    this.skipPages = const {},
    super.key,
  });

  final WalkthroughItem item;
  final VoidCallback onDismiss;

  /// Pages that say nothing new to this user. Never the last one.
  final Set<int> skipPages;

  /// A rect on the surface being explained, per page; null for a page
  /// with nothing to show. The scrim leaves it clear and the bubble sits
  /// in the taller free band beside it instead of centred.
  final Rect? Function(int page)? spotlight;

  /// Reports the page being shown, and null on dismiss, so the surface
  /// under a spotlight can highlight the part being explained.
  final ValueChanged<int?>? onPage;

  @override
  ConsumerState<WalkthroughOverlay> createState() => _WalkthroughOverlayState();
}

class _WalkthroughOverlayState extends ConsumerState<WalkthroughOverlay> {
  int _page = 0;
  bool _done = false;
  final _scroll = ScrollController();

  /// Frozen at open so the page count cannot change under the user.
  late final bool _completes;

  @override
  void initState() {
    super.initState();
    final found = {...?ref.read(walkthroughFoundProvider), widget.item.name};
    _completes =
        widget.item != WalkthroughItem.intro &&
        WalkthroughItem.checklist.every((i) => found.contains(i.name)) &&
        !_joinedLater;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onPage?.call(0);
    });
  }

  /// The garden joined the list after some users had finished it.
  bool get _joinedLater =>
      widget.item == WalkthroughItem.garden &&
      ref.read(ecoDexDiscoveredProvider).contains(_completionEntry);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final item = widget.item;
    final mascotName =
        ref.watch(activeMascotProvider.select((m) => m.value?.name)) ?? '';
    final assetPath = ref.watch(activeMascotAssetPathProvider);
    final pages = [
      ...item.pages(l10n, mascotName: mascotName),
      if (_completes) l10n.walkthroughComplete,
    ];
    final isLast = _page == pages.length - 1;
    final buttonLabel = !isLast
        ? l10n.walkthroughNext
        : item == WalkthroughItem.intro
        ? l10n.walkthroughStart
        : l10n.walkthroughGotIt;

    // Per overlay, not per page, so a fallback page keeps the same size.
    final compact = widget.spotlight != null;
    final mascotSize = compact ? _compactMascotSize : _mascotSize;
    final height = MediaQuery.sizeOf(context).height;
    final safe = MediaQuery.paddingOf(context);
    final rect = widget.spotlight?.call(_page);
    // The bubble takes the taller of the two bands beside the rect.
    final rectBelow = rect != null && rect.center.dy < height / 2;
    final band = switch (rect) {
      null => 0.0,
      _ when rectBelow => height - safe.bottom - rect.bottom,
      _ => rect.top - safe.top,
    };
    final scaler = MediaQuery.textScalerOf(context);
    final fits = band >= _minBandHeight(scaler);
    final tight = compact && (fits ? band : height) < _roomyBandHeight(scaler);
    final inset = tight
        ? spacingSm
        : compact
        ? spacingLg
        : spacingXxl;
    final spotlight = fits ? rect : null;
    final below = fits && rectBelow;
    final (bandTop, bandBottom) = switch (spotlight) {
      null => (0.0, 0.0),
      final clear when below => (clear.bottom, 0.0),
      final clear => (0.0, height - clear.top),
    };
    final still = reduceMotionOf(context);
    final slide = spotlight == null || still
        ? 0.0
        : below
        ? _slideOffset
        : -_slideOffset;

    final avatarSize = tight ? _tightMascotSize : mascotSize;
    // Still, since a second live mascot over Home stalls the UI thread.
    final avatar = assetPath == null
        ? SizedBox(height: avatarSize)
        : MascotAvatar(assetPath: assetPath, size: avatarSize, animate: false);
    final name = Text(
      mascotName,
      style: theme.textTheme.titleMedium?.copyWith(
        color: Colors.white,
        fontWeight: FontWeight.bold,
      ),
    );
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (tight)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              avatar,
              const SizedBox(width: spacingSm),
              Flexible(child: name),
            ],
          )
        else ...[
          avatar,
          const SizedBox(height: spacingSm),
          name,
        ],
        SizedBox(height: tight ? spacingXs : spacingLg),
        Card(
          child: Padding(
            padding: EdgeInsets.all(tight ? spacingMd : spacingLg),
            child: Semantics(
              liveRegion: true,
              child: PhraseText(
                pages[_page],
                minLineWidth: _bubbleMinLineWidth,
                style: theme.textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ).animate(key: ValueKey(_page)).fadeIn(duration: durationNormal),
        if (isLast && item == WalkthroughItem.intro) ...[
          const SizedBox(height: spacingXl),
          const _Checklist(),
        ],
      ],
    );

    return PopScope(
      canPop: false,
      child: CelebrationOverlay(
        clearRect: spotlight,
        clearRadius: item == WalkthroughItem.garden ? borderRadiusXxl : null,
        children: [
          if (_completes && isLast) const TimedConfettiLayer(),
          Positioned(
            left: 0,
            right: 0,
            top: bandTop,
            bottom: bandBottom,
            child: SafeArea(
              top: !below,
              bottom: spotlight == null || below,
              child: Align(
                alignment: spotlight == null
                    ? Alignment.center
                    : below
                    ? Alignment.topCenter
                    : Alignment.bottomCenter,
                child: Padding(
                  padding: EdgeInsets.all(inset),
                  // Outside the scroll view, so a short band never hides it.
                  child:
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: _FadingEnd(
                              controller: _scroll,
                              child: SingleChildScrollView(
                                controller: _scroll,
                                child: text,
                              ),
                            ),
                          ),
                          SizedBox(height: inset),
                          CelebrationButton(
                            label: buttonLabel,
                            onPressed: () => _advance(isLast: isLast),
                          ),
                          if (item == WalkthroughItem.garden && !isLast)
                            TextButton(
                              onPressed: () => _skipToEnd(pages.length - 1),
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                              ),
                              child: Text(l10n.buttonSkip),
                            )
                          else if (item != WalkthroughItem.garden &&
                              !_completes)
                            TextButton(
                              onPressed: _skip,
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                              ),
                              child: Text(l10n.walkthroughSkip),
                            ),
                        ],
                      ).animate().slideY(
                        begin: slide,
                        end: 0,
                        duration: durationNormal,
                      ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Goes to the end, but never past the words that close the whole list.
  void _skipToEnd(int last) =>
      _completes ? _show(last) : _advance(isLast: true);

  void _show(int page) {
    setState(() => _page = page);
    if (_scroll.hasClients) _scroll.jumpTo(0);
    widget.onPage?.call(page);
  }

  void _advance({required bool isLast}) {
    if (!isLast) {
      var next = _page + 1;
      while (widget.skipPages.contains(next)) {
        next++;
      }
      return _show(next);
    }
    if (_done) return;
    _done = true;
    widget.onPage?.call(null);
    final analytics = ref.read(analyticsServiceProvider);
    ref.read(settingsProvider.notifier).markWalkthroughFound(widget.item.name);
    analytics.logWalkthroughItemFound(item: widget.item.name);
    if (_completes) analytics.logWalkthroughCompleted();
    widget.onDismiss();
  }

  void _skip() {
    if (_done) return;
    _done = true;
    widget.onPage?.call(null);
    ref
        .read(settingsProvider.notifier)
        .markWalkthroughFound(walkthroughSkipped);
    widget.onDismiss();
  }
}

/// Fades the lower edge of a scroll view while there is more below it, with
/// an arrow that goes there.
class _FadingEnd extends StatefulWidget {
  const _FadingEnd({required this.controller, required this.child});

  final ScrollController controller;
  final Widget child;

  @override
  State<_FadingEnd> createState() => _FadingEndState();
}

class _FadingEndState extends State<_FadingEnd> {
  static const double _fade = 24;
  static const double _arrowSize = 32;

  /// The strip that a tap scrolls on. No words show under its arrow.
  static const double _strip = _fade + _arrowSize;

  bool _hasMore = false;

  bool _onMetrics(ScrollMetrics metrics) {
    final hasMore = metrics.extentAfter > 1;
    if (hasMore != _hasMore) setState(() => _hasMore = hasMore);
    return false;
  }

  void _goOn() {
    final position = widget.controller.position;
    final to = math.min(
      position.pixels + position.viewportDimension - _strip,
      position.maxScrollExtent,
    );
    if (reduceMotionOf(context)) return position.jumpTo(to);
    unawaited(
      position.animateTo(to, duration: durationNormal, curve: Curves.easeOut),
    );
  }

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.bottomCenter,
    children: [
      _fading(),
      if (_hasMore)
        SizedBox(
          width: double.infinity,
          height: _strip,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            excludeFromSemantics: true,
            onTap: _goOn,
            child: const IgnorePointer(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: _Arrow(size: _arrowSize),
              ),
            ),
          ),
        ),
    ],
  );

  Widget _fading() => NotificationListener<ScrollMetricsNotification>(
    onNotification: (it) => _onMetrics(it.metrics),
    child: NotificationListener<ScrollUpdateNotification>(
      onNotification: (it) => _onMetrics(it.metrics),
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [
            1 - math.min(1, _strip / bounds.height),
            1 - math.min(1, _arrowSize / bounds.height),
          ],
          colors: [
            Colors.white,
            if (_hasMore) Colors.transparent else Colors.white,
          ],
        ).createShader(bounds),
        child: widget.child,
      ),
    ),
  );
}

class _Arrow extends StatelessWidget {
  const _Arrow({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: colors.primary,
      child: Icon(
        Icons.arrow_downward,
        size: size - 2 * spacingXs,
        color: colors.onPrimary,
      ),
    );
  }
}

class _Checklist extends StatelessWidget {
  const _Checklist();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.walkthroughChecklistTitle.toUpperCase(),
          style: theme.overline?.copyWith(
            color: Colors.white.withValues(alpha: opacityStrong),
          ),
        ),
        const SizedBox(height: spacingSm),
        for (final item in WalkthroughItem.checklist)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: spacingXs),
            child: Row(
              children: [
                Icon(
                  Icons.radio_button_unchecked,
                  color: Colors.white.withValues(alpha: opacityMedium),
                  size: 20,
                ),
                const SizedBox(width: spacingSm),
                Expanded(
                  child: Text(
                    item.label(l10n),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Shows [item]'s explanation; resolves when dismissed. Callers check
/// [walkthroughPendingProvider] first, or use [WalkthroughTrigger].
Future<void> showWalkthroughItem(
  BuildContext context,
  WalkthroughItem item, {
  Rect? Function(int page)? spotlight,
  ValueChanged<int?>? onPage,
  Set<int> skipPages = const {},
}) {
  return showCelebrationOverlay(
    context,
    (onDismiss) => WalkthroughOverlay(
      item: item,
      onDismiss: onDismiss,
      spotlight: spotlight,
      onPage: onPage,
      skipPages: skipPages,
    ),
    haptic: false,
  );
}

/// Pops [item]'s explanation once, the first time this subtree is shown
/// while the item is still pending. Arms again after a Settings reset.
class WalkthroughTrigger extends ConsumerStatefulWidget {
  const WalkthroughTrigger({
    required this.item,
    required this.child,
    this.enabled = true,
    this.spotlight,
    this.onPage,
    this.skipPages = const {},
    super.key,
  });

  final WalkthroughItem item;
  final Widget child;

  /// See [WalkthroughOverlay.skipPages]. Read when the overlay opens.
  final Set<int> skipPages;
  final bool enabled;

  /// See [WalkthroughOverlay.spotlight] and [WalkthroughOverlay.onPage].
  final Rect? Function(int page)? spotlight;
  final ValueChanged<int?>? onPage;

  @override
  ConsumerState<WalkthroughTrigger> createState() => _WalkthroughTriggerState();
}

class _WalkthroughTriggerState extends ConsumerState<WalkthroughTrigger> {
  bool _shown = false;
  Animation<double>? _transition;

  @override
  void dispose() {
    _transition?.removeStatusListener(_onTransition);
    super.dispose();
  }

  void _show() {
    if (!mounted) return;
    showWalkthroughItem(
      context,
      widget.item,
      spotlight: widget.spotlight,
      onPage: widget.onPage,
      skipPages: widget.skipPages,
    );
  }

  void _onTransition(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _transition?.removeStatusListener(_onTransition);
    _transition = null;
    _show();
  }

  @override
  Widget build(BuildContext context) {
    final pending = ref.watch(walkthroughPendingProvider(widget.item));
    if (!pending) {
      _shown = false;
    } else if (widget.enabled &&
        !_shown &&
        TickerMode.valuesOf(context).enabled) {
      _shown = true;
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
