import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/reduce_motion.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot_painter.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_display.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_image.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';
import 'package:seed_app/shared/services/streak_service.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';
import 'package:seed_app/shared/widgets/goal_picker_sheet.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

const _maxBubbleWidth = 200.0;

const _minBubbleWidth = 150.0;
const _maxTextScale = 1.3;
const _outlineWidth = 2.0;

const _headGap = 4.0;

/// How far the bubble floats above the mouth, as a fraction of that box.
const _bubbleRise = 0.14;

/// The top of the mascot's hop to its place beside the bubble.
const _hopHeight = 20.0;

const _greetingStay = Duration(seconds: 4);
const _goalStay = Duration(seconds: 6);

/// The room for a remembered goal on the narrowest phone, under the title.
@visibleForTesting
const goalTextHeight = 184.0;
const _textLineHeight = 20.0;
const _goalOdds = 3;

/// [speech], with a line for the days left for an egg while there is one.
String withEggDays(AppLocalizations l10n, String speech, int? daysLeft) =>
    daysLeft == null ? speech : '$speech\n${l10n.eggHatchesIn(daysLeft)}';

/// The mascot's speech: a comic oval with a [tail], if any, at its lower left.
class SpeechBubble extends StatelessWidget {
  const SpeechBubble({
    required this.text,
    required this.tail,
    this.title,
    this.maxTextHeight,
    super.key,
  });

  final String text;
  final String? title;

  /// Whole lines beyond this height end in an ellipsis.
  final double? maxTextHeight;

  /// Where the tail ends, from the bottom left corner of the oval.
  final Offset? tail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final title = this.title;
    final lineHeight = MediaQuery.textScalerOf(context).scale(_textLineHeight);
    final maxLines = switch (maxTextHeight) {
      final height? => height ~/ lineHeight,
      null => null,
    };
    return Semantics(
      liveRegion: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxBubbleWidth),
        child: CustomPaint(
          painter: _BubblePainter(
            color: theme.colorScheme.surface,
            outline: ink,
            tail: tail,
          ),
          child: Padding(
            padding: const EdgeInsets.all(spacingLg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (title != null)
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: ink,
                    ),
                  ),
                PhraseText(
                  text,
                  textAlign: TextAlign.center,
                  maxLines: maxLines,
                  overflow: maxLines == null ? null : TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(color: ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BubblePainter extends CustomPainter {
  const _BubblePainter({
    required this.color,
    required this.outline,
    required this.tail,
  });

  /// The handle length of each quarter: 0.55 is an ellipse, 1 a rectangle.
  /// The fuller oval leaves room for the corners of the text.
  static const double _fullness = 0.74;

  final Color color;
  final Color outline;
  final Offset? tail;

  @override
  void paint(Canvas canvas, Size size) {
    final oval = (Offset.zero & size).deflate(_outlineWidth / 2);
    final centre = oval.center;
    final handle = Offset(oval.width, oval.height) / 2 * _fullness;
    final body = Path()
      ..moveTo(centre.dx, oval.top)
      ..cubicTo(
        centre.dx + handle.dx,
        oval.top,
        oval.right,
        centre.dy - handle.dy,
        oval.right,
        centre.dy,
      )
      ..cubicTo(
        oval.right,
        centre.dy + handle.dy,
        centre.dx + handle.dx,
        oval.bottom,
        centre.dx,
        oval.bottom,
      )
      ..cubicTo(
        centre.dx - handle.dx,
        oval.bottom,
        oval.left,
        centre.dy + handle.dy,
        oval.left,
        centre.dy,
      )
      ..cubicTo(
        oval.left,
        centre.dy - handle.dy,
        centre.dx - handle.dx,
        oval.top,
        centre.dx,
        oval.top,
      )
      ..close();
    final tail = this.tail;
    final bubble = tail == null
        ? body
        : Path.combine(
            PathOperation.union,
            body,
            _pointer(size, oval, size.bottomLeft(tail)),
          );
    canvas
      ..drawPath(bubble, Paint()..color = color)
      ..drawPath(
        bubble,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _outlineWidth
          ..strokeJoin = StrokeJoin.round
          ..color = outline,
      );
  }

  /// The tail falls from the oval, then bends to end level with the mouth.
  Path _pointer(Size size, Rect oval, Offset tip) {
    final root = Offset(
      oval.left + math.min(size.height * 0.4, size.width * 0.3),
      oval.center.dy,
    );
    return Path()
      ..moveTo(root.dx, root.dy)
      ..quadraticBezierTo(root.dx - 6, tip.dy - 10, tip.dx, tip.dy)
      ..quadraticBezierTo(root.dx + 14, tip.dy + 1, root.dx + 30, root.dy)
      ..close();
  }

  @override
  bool shouldRepaint(_BubblePainter old) =>
      old.color != color || old.outline != outline || old.tail != tail;
}

/// A mascot over its [details], if any. While its bubble shows, the mascot
/// hops down to the bottom left in their place and the bubble has the rest.
class MascotWithBubble extends StatelessWidget {
  const MascotWithBubble({
    required this.assetPath,
    required this.size,
    required this.mascot,
    this.details,
    this.bubble,
    this.growth = 1,
    this.lift = 0,
    super.key,
  });

  final String? assetPath;

  /// The drawn size of the figure, as a share of its full size.
  final double growth;

  /// How far [mascot] raises the figure, as a fraction of [size].
  final double lift;

  /// The side of the square box that [mascot] fills.
  final double size;
  final Widget mascot;
  final Widget? details;

  /// Builds the bubble with its [SpeechBubble.tail].
  final SpeechBubble Function(Offset tail)? bubble;

  ({Offset speech, double head}) get _edges {
    final path = assetPath;
    final drawn = path == null ? null : drawnMascotStage(path);
    if (drawn == null) return (speech: Offset(size, size) / 2, head: size);
    final painter = drawnMascotPainter(drawn.speciesId, drawn.stage);
    const feet = Offset(
      DrawnMascotPainter.designSize / 2,
      DrawnMascotPainter.groundY,
    );
    final scale = size / DrawnMascotPainter.designSize;
    final speech = feet + (painter.speechPoint - feet) * growth;
    return (
      speech: speech * scale - Offset(0, lift * size),
      head: (feet.dx + (painter.headRight - feet.dx) * growth) * scale,
    );
  }

  @override
  Widget build(BuildContext context) {
    final speaking = bubble != null;
    final fade = reduceMotionOf(context) ? Duration.zero : durationMedium;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(width: double.infinity, height: size),
            if (details case final details?)
              IgnorePointer(
                ignoring: speaking,
                child: AnimatedOpacity(
                  opacity: speaking ? 0 : 1,
                  duration: fade,
                  child: details,
                ),
              ),
          ],
        ),
        // Reaches into the padding around it.
        Positioned.fill(
          left: -spacingLg,
          right: -spacingLg,
          child: LayoutBuilder(
            builder: (context, constraints) =>
                _buildScene(context, constraints.maxWidth),
          ),
        ),
      ],
    );
  }

  Widget _buildScene(BuildContext context, double width) {
    final reduce = reduceMotionOf(context);
    final hop = reduce ? Duration.zero : durationSlow;
    final (:speech, :head) = _edges;
    // A narrow screen shrinks the mascot, so the bubble keeps its width.
    final shrink = ((width - _minBubbleWidth - _headGap) / head).clamp(
      0.5,
      1.0,
    );
    final start = head * shrink + _headGap;
    final rise = size * _bubbleRise;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: bubble == null ? 0 : 1),
            duration: hop,
            curve: Curves.easeInOut,
            builder: (_, aside, child) => Transform.translate(
              offset: Offset(0, -_hopHeight * math.sin(math.pi * aside)),
              child: Align(
                alignment: Alignment.lerp(
                  Alignment.topCenter,
                  Alignment.bottomLeft,
                  aside,
                )!,
                child: Transform.scale(
                  scale: 1 - (1 - shrink) * aside,
                  alignment: Alignment.bottomLeft,
                  child: child,
                ),
              ),
            ),
            child: mascot,
          ),
        ),
        Positioned(
          left: start,
          right: 0,
          bottom: (size - speech.dy) * shrink + rise,
          child: IgnorePointer(
            child: Align(
              alignment: Alignment.bottomLeft,
              // Larger text would break words beside the mascot.
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: _maxTextScale,
                child: AnimatedSwitcher(
                  // Waits for the mascot to land.
                  duration: hop * 2,
                  switchInCurve: const Interval(0.5, 1),
                  reverseDuration: reduce ? Duration.zero : durationMedium,
                  child:
                      bubble?.call(Offset(speech.dx * shrink - start, rise)) ??
                      const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Shows the daily greeting beside [child] (Home's mascot) while it plays,
/// or a [clue] for as long as there is one, in place of the [details] below
/// it.
/// One greeting in three recalls the personal goal in place of the streak,
/// but never after a break.
class MascotGreetingBubble extends ConsumerStatefulWidget {
  const MascotGreetingBubble({
    required this.size,
    required this.child,
    this.details,
    this.clue,
    this.asleep = false,
    this.random,
    super.key,
  });

  /// The side of the square box that [child] fills.
  final double size;
  final Widget child;
  final Widget? details;
  final String? clue;

  /// Whether a sign stands in for the mascot, so the [clue] has no speaker.
  final bool asleep;
  final math.Random? random;

  @override
  ConsumerState<MascotGreetingBubble> createState() =>
      _MascotGreetingBubbleState();
}

class _MascotGreetingBubbleState extends ConsumerState<MascotGreetingBubble> {
  late final math.Random _random = widget.random ?? math.Random();
  bool _showing = false;
  String? _goal;
  Timer? _timer;
  ValueListenable<int>? _celebrations;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _celebrations?.removeListener(_standAside);
    _celebrations = celebrationsPending(context)..addListener(_standAside);
  }

  @override
  void dispose() {
    _celebrations?.removeListener(_standAside);
    _timer?.cancel();
    super.dispose();
  }

  void _show() {
    _timer?.cancel();
    final recallsGoal =
        !ref.read(returningAfterBreakProvider) &&
        _random.nextInt(_goalOdds) == 0;
    setState(() {
      _showing = true;
      _goal = recallsGoal
          ? ref.read(currentUserProvider).value?.personalGoal
          : null;
    });
    _timer = Timer(_goal == null ? _greetingStay : _goalStay, () {
      if (!mounted) return;
      setState(() => _showing = false);
      ref.read(dailyGreetedProvider.notifier).store();
    });
  }

  // A celebration covers the greeting, so the greeting plays again after it.
  void _standAside() {
    if (!_showing || _celebrations!.value == 0) return;
    _timer?.cancel();
    setState(() => _showing = false);
    ref.read(dailyGreetedProvider.notifier).interrupt();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(dailyGreetedProvider, (_, day) {
      if (day != null) _show();
    });
    final assetPath = ref.watch(activeMascotAssetPathProvider);
    final growth = ref.watch(activeMascotGrowthProvider);
    return MascotWithBubble(
      assetPath: assetPath,
      size: widget.size,
      growth: growth,
      lift: assetPath == null ? 0 : mascotCentreLift(assetPath, growth: growth),
      mascot: widget.child,
      details: widget.details,
      bubble: switch (widget.clue) {
        final clue? => (tail) => SpeechBubble(
          key: ValueKey(clue),
          tail: widget.asleep ? null : tail,
          text: clue,
        ),
        null => _showing ? _bubble : null,
      },
    );
  }

  SpeechBubble _bubble(Offset tail) {
    final l10n = AppLocalizations.of(context);
    final user = ref.read(currentUserProvider).value;
    final streak = displayedStreak(
      storedStreak: user?.currentStreak ?? 0,
      lastActionDate: user?.lastActionDate,
      lastActionUtcOffsetMinutes: user?.lastActionUtcOffsetMinutes,
      lastActionDay: user?.lastActionDay ?? '',
      now: ref.read(clockProvider)(),
    );
    final goal = _goal;
    final greeting = streak > 0
        ? l10n.mascotGreetingStreak(streak)
        : ref.read(returningAfterBreakProvider)
        ? l10n.mascotGreetingReturn
        : (user?.currentStreak ?? 0) > 1
        ? l10n.streakBrokenMessage
        : l10n.mascotGreetingNoStreak;
    return SpeechBubble(
      key: const ValueKey('greeting'),
      tail: tail,
      title: l10n.mascotGreetingWelcome,
      maxTextHeight: goal == null ? null : goalTextHeight,
      text: goal == null
          ? withEggDays(l10n, greeting, ref.read(eggDaysLeftProvider))
          : l10n.mascotRemembersGoal(localizedPersonalGoal(goal, l10n)),
    );
  }
}
