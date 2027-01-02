import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart' hide Durations;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/app/app_bottom_nav.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/core/utils/reduce_motion.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

import '../walkthrough_items.dart';

const _maxCardWidth = 480.0;
const _dotSize = 8.0;

/// What the card leaves free above it: the mascot of Home and a gap round it.
const _litRoom = 160 + 2 * spacingLg;

/// The buttons and some text, on a screen too short for [_litRoom].
const _cardMinHeight = 200.0;

/// The step text may grow further. It scrolls, and the buttons do not.
const _maxButtonTextScale = 2.0;

/// Card text width at 320pt: card inset and card padding.
const _textMinLineWidth =
    phraseNarrowestScreenWidth - 2 * (spacingLg + spacingXl);

/// One card over the page that steps through [item] and lights up its target.
/// The card keeps its place and size.
class WalkthroughOverlay extends ConsumerStatefulWidget {
  const WalkthroughOverlay({
    required this.item,
    required this.onClose,
    super.key,
  });

  final WalkthroughItem item;

  /// Called once, after the fade out. Not completed means skipped.
  final void Function({required bool completed}) onClose;

  @override
  ConsumerState<WalkthroughOverlay> createState() => _WalkthroughOverlayState();
}

class _WalkthroughOverlayState extends ConsumerState<WalkthroughOverlay>
    with TickerProviderStateMixin {
  late final _fade = AnimationController(vsync: this, duration: durationNormal);
  late final _move = AnimationController(
    vsync: this,
    duration: durationMedium,
    value: 1,
    animationBehavior: AnimationBehavior.preserve,
  );
  final _text = ScrollController();
  final _cardKey = GlobalKey();
  int _page = 0;
  int _previous = 0;

  WalkthroughTarget get _target => widget.item.target;

  /// Where [_target] was at the last paint.
  Rect? _lit;

  /// Size of [_target] when the page last scrolled to it.
  Size? _revealed;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((time) {
      _reveal();
      _follow(time);
    });
  }

  /// Keeps the light on a target that scrolls, loads or grows. Asks for no
  /// frame.
  void _follow(Duration _) {
    if (!mounted) return;
    if (_light() != _lit) setState(() {});
    if (!_closing &&
        !_move.isAnimating &&
        _boxOf(_target.key)?.size != _revealed) {
      _reveal();
    }
    WidgetsBinding.instance.addPostFrameCallback(_follow);
  }

  Duration _paced(Duration duration) =>
      reduceMotionOf(context) ? Duration.zero : duration;

  /// [_move] runs without motion too, so a fast second tap skips no step.
  double get _progress => reduceMotionOf(context) ? 1 : _move.value;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _fade.duration = _paced(durationNormal);
    if (!_closing) unawaited(_fade.forward());
  }

  @override
  void dispose() {
    _fade.dispose();
    _move.dispose();
    _text.dispose();
    super.dispose();
  }

  void _goOn(List<WalkthroughStep> steps) {
    if (_move.isAnimating || _closing) return;
    if (_page == steps.length - 1) {
      unawaited(_close(completed: true));
      return;
    }
    setState(() {
      _previous = _page;
      _page += 1;
    });
    if (_text.hasClients) _text.jumpTo(0);
    unawaited(_move.forward(from: 0));
  }

  Future<void> _close({required bool completed}) async {
    if (_closing) return;
    _closing = true;
    _scrollToTop();
    await _fade.reverse();
    if (mounted) widget.onClose(completed: completed);
  }

  /// Scrolls the page just enough to lift [_target] clear of the card, or back
  /// to its top for a part of the bottom bar.
  void _reveal() {
    final part = _boxOf(_target.key);
    final card = _boxOf(_cardKey);
    _revealed = part?.size;
    final page = _rectOf(_scroll?.context);
    if (_target.isInBar || part == null || card == null || page == null) {
      return _scrollToTop();
    }
    final covered = part.bottom + spacingLg - card.top;
    final room = part.top - page.top - spacingLg;
    _scrollBy(min(covered, room));
  }

  /// The page that [_target] scrolls with, or Home for a part of the bar.
  ScrollableState? get _scroll {
    final part = _target == WalkthroughTarget.garden
        ? _target
        : WalkthroughTarget.challenge;
    final context = part.key.currentContext;
    return context == null ? null : Scrollable.maybeOf(context);
  }

  void _scrollToTop() => _scrollBy(double.negativeInfinity);

  void _scrollBy(double delta) {
    final page = _scroll?.position;
    if (page == null) return;
    final to = (page.pixels + delta).clamp(0.0, page.maxScrollExtent);
    if (to == page.pixels) return;
    final duration = _paced(durationMedium);
    if (duration == Duration.zero) return page.jumpTo(to);
    unawaited(
      page.animateTo(to, duration: duration, curve: Curves.easeInOutCubic),
    );
  }

  Rect? _boxOf(GlobalKey key) => _rectOf(key.currentContext);

  Rect? _rectOf(BuildContext? context) {
    final box = context?.findRenderObject();
    if (box is! RenderBox || !box.hasSize || box.size.isEmpty) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  /// What the page shows of [_target].
  Rect? _light() => _boxOf(_target.key)?.intersect(
    (_target.isInBar ? null : _rectOf(_scroll?.context)) ??
        Offset.zero & MediaQuery.sizeOf(context),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final mascotName = ref.watch(
      activeMascotProvider.select((m) => m.value?.name ?? ''),
    );
    final steps = widget.item.steps(l10n, mascotName: mascotName);
    final bar =
        appBottomNavHeight(context) + MediaQuery.viewPaddingOf(context).bottom;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, _) => _close(completed: false),
      child: FadeTransition(
        opacity: _fade,
        child: Material(
          type: MaterialType.transparency,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _ScrimPainter(
                    () => _lit = _light(),
                    repaint: _scroll?.position,
                  ),
                ),
              ),
              Positioned.fill(
                bottom: bar,
                child: SafeArea(
                  bottom: false,
                  minimum: const EdgeInsets.all(spacingLg),
                  child: LayoutBuilder(
                    builder: (_, area) => Align(
                      alignment: Alignment.bottomCenter,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: _maxCardWidth,
                          maxHeight: _target.isInBar
                              ? double.infinity
                              : max(_cardMinHeight, area.maxHeight - _litRoom),
                        ),
                        child: _card(l10n, steps),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(AppLocalizations l10n, List<WalkthroughStep> steps) {
    final colors = Theme.of(context).colorScheme;
    final skipLabel = widget.item.skipLabel(l10n);
    final isLast = _page == steps.length - 1;
    return Material(
      key: _cardKey,
      color: colors.surface,
      borderRadius: borderRadiusXl,
      child: Padding(
        padding: const EdgeInsets.all(spacingXl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: Scrollbar(
                controller: _text,
                thumbVisibility: true,
                child: SingleChildScrollView(
                  controller: _text,
                  child: AnimatedBuilder(
                    animation: _move,
                    // Every step takes part in the layout, so the card is as
                    // tall as the longest and never changes size.
                    builder: (_, _) => Stack(
                      children: [
                        for (final (i, step) in steps.indexed)
                          ExcludeSemantics(
                            excluding: i != _page,
                            child: Opacity(
                              opacity: _opacityOf(i),
                              child: _StepText(step),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: spacingLg),
            MediaQuery.withClampedTextScaling(
              maxScaleFactor: _maxButtonTextScale,
              child: Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: skipLabel == null
                          ? null
                          : TextButton(
                              onPressed: () => _close(completed: false),
                              child: Text(skipLabel),
                            ),
                    ),
                  ),
                  if (steps.length > 1) _Dots(count: steps.length, page: _page),
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FilledButton(
                        onPressed: () => _goOn(steps),
                        child: Text(
                          isLast
                              ? widget.item.doneLabel(l10n)
                              : l10n.walkthroughNext,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The old text is gone before the new one comes, so they never overlap.
  double _opacityOf(int step) {
    final t = _progress;
    if (step == _page) return (2 * t - 1).clamp(0, 1);
    if (step == _previous) return (1 - 2 * t).clamp(0, 1);
    return 0;
  }
}

class _StepText extends StatelessWidget {
  const _StepText(this.step);

  final WalkthroughStep step;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      container: true,
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PhraseText(
            step.title,
            minLineWidth: _textMinLineWidth,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: spacingSm),
          PhraseText(
            step.text,
            minLineWidth: _textMinLineWidth,
            style: theme.textTheme.bodyLarge,
          ),
          for (final line in step.list)
            Padding(
              padding: const EdgeInsets.only(top: spacingMd),
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome, color: AppColors.gold),
                  const SizedBox(width: spacingMd),
                  Expanded(
                    child: Text(line, style: theme.textTheme.titleMedium),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.page});

  final int count;
  final int page;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label: AppLocalizations.of(context).walkthroughStep(page + 1, count),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: spacingSm,
        children: [
          for (var i = 0; i < count; i++)
            CircleAvatar(
              radius: _dotSize / 2,
              backgroundColor: i == page ? colors.primary : colors.outline,
            ),
        ],
      ),
    );
  }
}

/// Darkens the screen around [light] and draws a gold line round it. Asks for
/// [light] at each paint, so it moves in the same frame as a scroll.
class _ScrimPainter extends CustomPainter {
  _ScrimPainter(this.light, {super.repaint});

  final ValueGetter<Rect?> light;

  @override
  void paint(Canvas canvas, Size size) {
    final scrim = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);
    final light = this.light();
    final hole = light == null ? null : borderRadiusLg.toRRect(light);
    if (hole != null) scrim.addRRect(hole);
    canvas.drawPath(
      scrim,
      Paint()..color = Colors.black.withValues(alpha: opacityStrong),
    );
    if (hole == null) return;
    canvas.drawRRect(
      hole,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = ringWidth
        ..color = AppColors.gold,
    );
  }

  @override
  bool shouldRepaint(_ScrimPainter old) => true;
}
