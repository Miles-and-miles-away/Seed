import 'dart:math';
import 'dart:ui' show clampDouble, lerpDouble;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'package:seed_app/core/constants/ui_constants.dart';

/// Between stacked tokens, whose card margins add to it.
const _stackGap = spacingSm;

/// What a token shows: everything but the figure, the name alone while a
/// finger is on either token, or the answer.
enum QuizTokenFace { full, name, revealed }

/// Two tokens on opposite ends of one wheel, always at one height.
///
/// Side by side at [turn] 0, stacked at a quarter turn. The wheel is an
/// ellipse, so stacked tokens clear each other, and the tokens never
/// rotate. The space is the full tokens' own height, which two names
/// usually turn inside. Revealed tokens widen to the whole width.
class QuizTokenPair extends StatefulWidget {
  const QuizTokenPair({
    required this.left,
    required this.right,
    required this.gap,
    this.face = QuizTokenFace.full,
    this.turn = 0,
    this.heldIndex,
    super.key,
  });

  final Widget left;
  final Widget right;
  final double gap;
  final QuizTokenFace face;

  /// Radians. Positive raises the right token.
  final double turn;

  /// The token under the finger: on top, with [turn] followed exactly.
  final int? heldIndex;

  @override
  State<QuizTokenPair> createState() => _QuizTokenPairState();
}

class _QuizTokenPairState extends State<QuizTokenPair>
    with SingleTickerProviderStateMixin {
  late final _resize = AnimationController(
    vsync: this,
    duration: durationFast,
    value: 1,
  );
  late final _resizeCurve = CurvedAnimation(
    parent: _resize,
    curve: Curves.easeOut,
  );

  @override
  void didUpdateWidget(QuizTokenPair oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.face != widget.face) _resize.forward(from: 0);
  }

  @override
  void dispose() {
    _resizeCurve.dispose();
    _resize.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: widget.turn),
    duration: widget.heldIndex == null ? durationEmphasis : Duration.zero,
    curve: Curves.elasticOut,
    builder: (context, turn, _) => AnimatedBuilder(
      animation: _resizeCurve,
      builder: (context, _) => _TokenWheel(
        gap: widget.gap,
        face: widget.face,
        turn: turn,
        resize: _resizeCurve.value,
        heldIndex: widget.heldIndex,
        children: [widget.left, widget.right],
      ),
    ),
  );
}

class _TokenWheel extends MultiChildRenderObjectWidget {
  const _TokenWheel({
    required this.gap,
    required this.face,
    required this.turn,
    required this.resize,
    required this.heldIndex,
    required super.children,
  });

  final double gap;
  final QuizTokenFace face;
  final double turn;
  final double resize;
  final int? heldIndex;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTokenWheel(this);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderTokenWheel).update(this);
}

class _WheelParentData extends ContainerBoxParentData<RenderBox> {}

/// Heights are found by layout: a paragraph's intrinsic sizes depend on
/// the order they are asked in.
class _RenderTokenWheel extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _WheelParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _WheelParentData> {
  _RenderTokenWheel(this._config);

  _TokenWheel _config;

  void update(_TokenWheel value) {
    if (value.face != _config.face) {
      _fromHeight = _height;
      _fromArea = size.height;
    }
    _config = value;
    markNeedsLayout();
  }

  /// The tokens' current height, and what the resize started from.
  double _height = 0;
  double _fromHeight = 0;
  double _fromArea = 0;

  /// The full tokens' height, kept as the space while they show less.
  double _fullHeight = 0;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _WheelParentData) {
      child.parentData = _WheelParentData();
    }
  }

  @override
  void performLayout() {
    final _TokenWheel(:gap, :face, :turn, :resize) = _config;
    final left = firstChild!;
    final right = lastChild!;
    final maxWidth = constraints.maxWidth;
    final half = (maxWidth - gap) / 2;
    final width = face == QuizTokenFace.revealed
        ? lerpDouble(half, maxWidth, sin(turn).abs())!
        : half;

    final natural = BoxConstraints.tightFor(width: width);
    left.layout(natural, parentUsesSize: true);
    right.layout(natural, parentUsesSize: true);
    final height = max(left.size.height, right.size.height);
    final stacked = 2 * height + _stackGap;
    if (face == QuizTokenFace.full) _fullHeight = height;
    final area = switch (face) {
      QuizTokenFace.full => height,
      QuizTokenFace.name => max(_fullHeight, stacked),
      QuizTokenFace.revealed => stacked,
    };
    _height = lerpDouble(_fromHeight, height, resize)!;

    // Not tight at rest, so a change inside a token lays the pair out again.
    final shared = natural.copyWith(
      minHeight: _height,
      maxHeight: resize < 1 ? _height : double.infinity,
    );
    left.layout(shared, parentUsesSize: true);
    right.layout(shared, parentUsesSize: true);
    size = constraints.constrain(
      Size(maxWidth, lerpDouble(_fromArea, area, resize)!),
    );

    final dx = (half + gap) / 2 * cos(turn);
    final dy = (_height + _stackGap) / 2 * sin(turn);
    void place(RenderBox child, double sign) {
      final x = (maxWidth - width) / 2 - sign * dx;
      (child.parentData! as _WheelParentData).offset = Offset(
        clampDouble(x, 0, maxWidth - width),
        (size.height - _height) / 2 + sign * dy,
      );
    }

    place(left, 1);
    place(right, -1);
  }

  List<RenderBox> get _bottomToTop => _config.heldIndex == 0
      ? [lastChild!, firstChild!]
      : [firstChild!, lastChild!];

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final child in _bottomToTop) {
      final data = child.parentData! as _WheelParentData;
      context.paintChild(child, data.offset + offset);
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final child in _bottomToTop.reversed) {
      final hit = result.addWithPaintOffset(
        offset: (child.parentData! as _WheelParentData).offset,
        position: position,
        hitTest: (result, local) => child.hitTest(result, position: local),
      );
      if (hit) return true;
    }
    return false;
  }
}
