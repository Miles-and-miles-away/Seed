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

/// One card over Home that steps through [item]. The card keeps its place
/// and size, and the light glides from one part of the screen to the next.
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
  Rect? _from;
  Rect? _light;

  /// What the step on show lights up.
  late WalkthroughTarget _target;

  /// Where [_target] was at the last build.
  Rect? _lit;

  /// Size of [_target] when Home last scrolled to it.
  Size? _revealed;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((time) {
      _reveal(_target);
      _follow(time);
    });
  }

  /// Keeps the light on a target that scrolls, loads or grows. Asks for no
  /// frame.
  void _follow(Duration _) {
    if (!mounted) return;
    if (_rectOf(_target) != _lit) setState(() {});
    if (!_closing &&
        !_move.isAnimating &&
        _boxOf(_target.key)?.size != _revealed) {
      _reveal(_target);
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
      _from = _light;
    });
    if (_text.hasClients) _text.jumpTo(0);
    _reveal(steps[_page].target);
    unawaited(_move.forward(from: 0));
  }

  Future<void> _close({required bool completed}) async {
    if (_closing) return;
    _closing = true;
    _scrollHome();
    await _fade.reverse();
    if (mounted) widget.onClose(completed: completed);
  }

  /// Scrolls Home just enough to lift [target] clear of the card, or back to
  /// its top for a part of the bottom bar.
  void _reveal(WalkthroughTarget target) {
    final part = _boxOf(target.key);
    final card = _boxOf(_cardKey);
    _revealed = part?.size;
    if (!target.isOnHome || part == null || card == null) return _scrollHome();
    final covered = part.bottom + spacingLg - card.top;
    final room = part.top - MediaQuery.viewPaddingOf(context).top - spacingLg;
    _scrollBy(min(covered, room));
  }

  void _scrollHome() => _scrollBy(double.negativeInfinity);

  void _scrollBy(double delta) {
    final part = WalkthroughTarget.challenge.key.currentContext;
    final home = part == null ? null : Scrollable.maybeOf(part)?.position;
    if (home == null) return;
    final to = (home.pixels + delta).clamp(0.0, home.maxScrollExtent);
    if (to == home.pixels) return;
    final duration = _paced(durationMedium);
    if (duration == Duration.zero) return home.jumpTo(to);
    unawaited(
      home.animateTo(to, duration: duration, curve: Curves.easeInOutCubic),
    );
  }

  Rect? _boxOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize || box.size.isEmpty) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Rect? _rectOf(WalkthroughTarget target) => _boxOf(
    target.key,
  )?.inflate(spacingXs).intersect(Offset.zero & MediaQuery.sizeOf(context));

  Rect? _lightNow() {
    final to = _lit = _rectOf(_target);
    final t = Curves.easeInOutCubic.transform(_progress);
    return _light = to == null ? null : Rect.lerp(_from ?? to, to, t);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final mascotName = ref.watch(
      activeMascotProvider.select((m) => m.value?.name ?? ''),
    );
    final steps = widget.item.steps(l10n, mascotName: mascotName);
    _target = steps[_page].target;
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
                child: AnimatedBuilder(
                  animation: _move,
                  builder: (_, _) =>
                      CustomPaint(painter: _ScrimPainter(_lightNow())),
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
                          maxHeight: steps.any((step) => step.target.isOnHome)
                              ? max(_cardMinHeight, area.maxHeight - _litRoom)
                              : double.infinity,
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
    final openLabel = widget.item.openLabel(l10n);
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
                      child: Visibility(
                        visible: steps.length == 1 || !isLast,
                        maintainState: true,
                        maintainAnimation: true,
                        maintainSize: true,
                        child: TextButton(
                          onPressed: () => _close(completed: false),
                          child: Text(
                            openLabel == null
                                ? l10n.buttonSkip
                                : l10n.walkthroughNoThanks,
                          ),
                        ),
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
                          !isLast
                              ? l10n.walkthroughNext
                              : openLabel ?? l10n.walkthroughStart,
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

/// Darkens the screen around [light] and draws a gold line round it.
class _ScrimPainter extends CustomPainter {
  const _ScrimPainter(this.light);

  final Rect? light;

  @override
  void paint(Canvas canvas, Size size) {
    final scrim = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);
    final light = this.light;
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
  bool shouldRepaint(_ScrimPainter old) => old.light != light;
}
