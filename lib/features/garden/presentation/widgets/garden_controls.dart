import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';

/// The buttons over the garden: the map, the shop while its hut is out of
/// view, and the way back to the mascot while the user looks round.
class GardenControls extends StatelessWidget {
  const GardenControls({
    required this.shopKey,
    required this.showsShop,
    required this.following,
    required this.onFollow,
    required this.onMap,
    required this.onShop,
    super.key,
  });

  static const Size _least = Size.square(kMinInteractiveDimension);
  static final ButtonStyle _small = FilledButton.styleFrom(
    minimumSize: _least,
    padding: const EdgeInsets.symmetric(
      horizontal: spacingMd,
      vertical: spacingXs,
    ),
    shape: RoundedRectangleBorder(borderRadius: borderRadiusLg),
  );

  final Key shopKey;

  /// Whether the camera shows the shop hut.
  final ValueListenable<bool> showsShop;
  final ValueListenable<bool> following;
  final VoidCallback onFollow;
  final VoidCallback onMap;
  final VoidCallback onShop;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.bottomLeft,
            child: ValueListenableBuilder(
              valueListenable: showsShop,
              builder: (_, isShown, button) =>
                  isShown ? const SizedBox.shrink() : button!,
              child: FilledButton.tonalIcon(
                key: shopKey,
                onPressed: onShop,
                style: FilledButton.styleFrom(minimumSize: _least),
                icon: const Icon(Icons.storefront),
                label: Text(l10n.gardenShopTitle, softWrap: false),
              ),
            ),
          ),
        ),
        ValueListenableBuilder(
          valueListenable: following,
          builder: (_, isFollowing, button) =>
              isFollowing ? const SizedBox.shrink() : button!,
          child: FilledButton(
            onPressed: onFollow,
            style: _small,
            child: _IconOverWord(
              icon: Icons.center_focus_strong,
              word: l10n.gardenFollowShort,
              label: l10n.gardenFollow,
            ),
          ),
        ),
        const SizedBox(width: spacingSm),
        FilledButton.tonal(
          onPressed: onMap,
          style: _small,
          child: _IconOverWord(
            icon: Icons.map_outlined,
            word: l10n.gardenMapShort,
            label: l10n.gardenMapTitle,
          ),
        ),
      ],
    );
  }
}

class _IconOverWord extends StatelessWidget {
  const _IconOverWord({
    required this.icon,
    required this.word,
    required this.label,
  });

  /// Beyond this text scale the words of a small phone do not fit in a row.
  static const double _largestScale = 1.3;

  final IconData icon;
  final String word;

  /// The full words for screen readers and long presses.
  final String label;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall;
    final size = style!.fontSize!;
    final scaled = MediaQuery.textScalerOf(context).scale(size);
    return Tooltip(
      message: label,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon),
          if (scaled <= size * _largestScale)
            ExcludeSemantics(
              child: Text(
                word,
                style: style.copyWith(color: IconTheme.of(context).color),
              ),
            ),
        ],
      ),
    );
  }
}
