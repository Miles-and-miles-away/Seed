import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';

/// The buttons over the garden: the shop, the map, and the way back to the
/// mascot while the user looks round.
class GardenControls extends StatelessWidget {
  const GardenControls({
    required this.shopKey,
    required this.following,
    required this.onFollow,
    required this.onMap,
    required this.onShop,
    super.key,
  });

  static const Size _least = Size.square(kMinInteractiveDimension);

  final Key shopKey;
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
        FilledButton.tonalIcon(
          key: shopKey,
          onPressed: onShop,
          style: FilledButton.styleFrom(minimumSize: _least),
          icon: const Icon(Icons.storefront),
          label: Text(l10n.gardenShopTitle),
        ),
        const Spacer(),
        ValueListenableBuilder(
          valueListenable: following,
          builder: (_, isFollowing, button) =>
              isFollowing ? const SizedBox.shrink() : button!,
          child: IconButton.filled(
            onPressed: onFollow,
            style: IconButton.styleFrom(minimumSize: _least),
            tooltip: l10n.gardenFollow,
            icon: const Icon(Icons.center_focus_strong),
          ),
        ),
        const SizedBox(width: spacingSm),
        IconButton.filledTonal(
          onPressed: onMap,
          style: IconButton.styleFrom(minimumSize: _least),
          tooltip: l10n.gardenMapTitle,
          icon: const Icon(Icons.map_outlined),
        ),
      ],
    );
  }
}
