import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/garden/domain/garden_account.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';
import 'package:seed_app/features/garden/presentation/garden_labels.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_purchase.dart';
import 'package:seed_app/shared/providers/day_change_provider.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

const double shopArtSize = 64;

/// The frame of everything in the shop: a picture, words, and what the user
/// can do with it.
class ShopCard extends StatelessWidget {
  const ShopCard({
    required this.art,
    required this.title,
    required this.children,
    this.onTap,
    super.key,
  });

  final Widget art;
  final String title;
  final List<Widget> children;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: spacingSm),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(spacingMd),
        child: Row(
          children: [
            ExcludeSemantics(child: art),
            const SizedBox(width: spacingMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  ...children,
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The lesser words of a [ShopCard].
class ShopNote extends StatelessWidget {
  const ShopNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PhraseText(
      text,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// Buys [item] for the price on it. Says what is missing when it cannot,
/// and turns while the purchase is under way.
class ShopBuyButton extends ConsumerWidget {
  const ShopBuyButton({
    required this.item,
    required this.account,
    required this.onBuy,
    super.key,
  });

  static const double _progressSize = 18;

  final ShopItem item;
  final GardenAccount account;
  final ValueChanged<ShopItem> onBuy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final purchase = ref.watch(gardenPurchaseProvider);
    final late = purchase?.outcome == PurchaseOutcome.late;
    final underWay = purchase != null && (late || purchase.outcome == null);
    final refusal = refusalOf(
      item,
      account,
      garden: ref.watch(gardenProvider).value ?? const {},
      today: ref.watch(dayChangeProvider),
    );
    final price = priceOf(item, account);
    final buying = underWay && purchase.item == item;
    final reason = switch (refusal) {
      _ when buying => late ? l10n.gardenShopWaiting : null,
      ShopRefusal.balanceTooLow => l10n.gardenShopMissing(
        price - account.balance,
      ),
      _ => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FilledButton.tonalIcon(
          onPressed: underWay || refusal != null ? null : () => onBuy(item),
          icon: buying
              ? const SizedBox.square(
                  dimension: _progressSize,
                  child: CircularProgressIndicator(strokeWidth: ringWidth),
                )
              : const Icon(Icons.shopping_basket_outlined),
          label: Text(
            l10n.pointsLabel(price),
            semanticsLabel: l10n.gardenShopBuyLabel(
              l10n.shopItemName(item),
              price,
            ),
          ),
        ),
        if (reason != null) ShopNote(reason),
      ],
    );
  }
}

/// Water for every plant at once. Only a line while no plant wants it.
class ShopRain extends ConsumerWidget {
  const ShopRain({required this.account, required this.onBuy, super.key});

  static const double _iconSize = 44;

  final GardenAccount account;
  final ValueChanged<ShopItem> onBuy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final refusal = refusalOf(
      const RainItem(),
      account,
      garden: ref.watch(gardenProvider).value ?? const {},
      today: ref.watch(dayChangeProvider),
    );
    final color = Theme.of(context).colorScheme.tertiary;
    if (refusal == ShopRefusal.nothingThirsty) {
      return Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          leading: Icon(Icons.water_drop_rounded, color: color),
          title: Text(l10n.gardenShopRain),
          subtitle: ShopNote(l10n.gardenShopNoThirst),
        ),
      );
    }
    return ShopCard(
      art: SizedBox.square(
        dimension: shopArtSize,
        child: Icon(Icons.water_drop_rounded, size: _iconSize, color: color),
      ),
      title: l10n.gardenShopRain,
      children: [
        ShopNote(l10n.gardenShopRainAbout),
        const SizedBox(height: spacingSm),
        ShopBuyButton(item: const RainItem(), account: account, onBuy: onBuy),
      ],
    );
  }
}
