import 'package:flutter/material.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/core/theme/app_theme.dart';
import 'package:seed_app/core/utils/helpers.dart';
import 'package:seed_app/features/sdg/data/sdg_data.dart';

/// A horizontally scrolling carousel of SDG goal
/// cards with infinite scroll.
class SdgCarousel extends StatefulWidget {
  const SdgCarousel({
    required this.goals,
    required this.onGoalTap,
    this.locale = 'en',
    this.resetSignal = 0,
    super.key,
  });

  final List<SdgGoal> goals;
  final void Function(SdgGoal goal) onGoalTap;
  final String locale;

  /// Re-centers the carousel on the first goal whenever this value changes,
  /// so each fresh visit to the host screen starts there.
  final int resetSignal;

  /// Height that fits a card: the icon and a label of two lines.
  static double heightFor(TextScaler scaler) =>
      scaledTextHeight(scaler, chrome: 108, text: 32, textSize: fontSizeSmall);

  @override
  State<SdgCarousel> createState() => _SdgCarouselState();
}

class _SdgCarouselState extends State<SdgCarousel> {
  static const _cardSpacing = 12.0;
  static const _firstGoal = ValueKey('first goal');

  // Offset 0 is the left edge of goal 1, so half a card centers it.
  final _controller = ScrollController(
    initialScrollOffset: SdgCard.width / 2,
    keepScrollOffset: false,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.goals.length;
    if (count == 0) return const SizedBox.shrink();
    // Two unbounded slivers meet at goal 1 in the middle of the viewport.
    return CustomScrollView(
      key: ValueKey(widget.resetSignal),
      controller: _controller,
      scrollDirection: Axis.horizontal,
      anchor: 0.5,
      center: _firstGoal,
      slivers: [
        _goalSliver((index) => count - 1 - index % count),
        _goalSliver((index) => index % count, key: _firstGoal),
      ],
    );
  }

  Widget _goalSliver(int Function(int index) goalIndex, {Key? key}) =>
      SliverFixedExtentList.builder(
        key: key,
        itemExtent: SdgCard.width + _cardSpacing,
        itemBuilder: (context, index) {
          final goal = widget.goals[goalIndex(index)];
          return Padding(
            padding: const EdgeInsets.only(right: _cardSpacing),
            child: SdgCard(
              goal: goal,
              locale: widget.locale,
              onTap: () => widget.onGoalTap(goal),
            ),
          );
        },
      );
}

/// A single SDG goal card showing icon and number.
class SdgCard extends StatelessWidget {
  const SdgCard({
    required this.goal,
    required this.onTap,
    this.locale = 'en',
    super.key,
  });

  static const double width = 120;

  final SdgGoal goal;
  final VoidCallback onTap;
  final String locale;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: width,
          decoration: BoxDecoration(
            color: goal.color,
            borderRadius: borderRadiusLg,
            boxShadow: [
              BoxShadow(
                color: goal.color.withValues(alpha: opacityMedium),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                goal.iconAsset(locale),
                width: 80,
                height: 80,
                excludeFromSemantics: true,
              ),
              const SizedBox(height: spacingSm),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: spacingSm),
                child: Text(
                  goal.shortTitle(locale),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: inkOnFill(goal.color),
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
