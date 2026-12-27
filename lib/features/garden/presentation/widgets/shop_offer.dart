import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/garden/domain/garden_account.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';
import 'package:seed_app/features/garden/presentation/garden_labels.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_purchase.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

const double shopArtSize = 72;
const IconData pointsIcon = Icons.star_outline;

/// The frame of everything in the shop: a picture, words, and what the user
/// can do with it.
class ShopCard extends StatelessWidget {
  const ShopCard({
    required this.art,
    required this.title,
    required this.children,
    super.key,
  });

  final Widget art;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: spacingSm),
    clipBehavior: Clip.antiAlias,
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
  );
}

/// The lesser words of the shop.
class ShopNote extends StatelessWidget {
  const ShopNote(this.text, {this.centred = false, super.key});

  final String text;
  final bool centred;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PhraseText(
      text,
      minLineWidth: centred ? gardenLineWidth : defaultPhraseMinLineWidth,
      textAlign: centred ? TextAlign.center : null,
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
    this.main = false,
    this.onEarn,
    super.key,
  });

  static const double _progressSize = 18;

  final ShopItem item;
  final GardenAccount account;
  final ValueChanged<ShopItem> onBuy;

  /// Whether it is the main button of its screen.
  final bool main;

  /// Leads to more points when the user has too few. Null shows no way.
  final VoidCallback? onEarn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = this.item;
    final l10n = AppLocalizations.of(context);
    final purchase = ref.watch(gardenPurchaseProvider);
    final late = purchase?.outcome == PurchaseOutcome.late;
    final underWay = purchase != null && (late || purchase.outcome == null);
    final refusal = refusalOf(
      item,
      account,
      garden: ref.watch(gardenProvider).value ?? const {},
      today: ref.watch(gardenDayProvider),
    );
    final price = priceOf(item, account);
    final buying = underWay && purchase.item == item;
    final reason = switch (refusal) {
      _ when buying => late ? l10n.gardenShopWaiting : null,
      ShopRefusal.balanceTooLow => l10n.gardenShopMissing(
        price - account.balance,
      ),
      null when late => l10n.gardenShopWaiting,
      _ => null,
    };
    final name = l10n.shopItemName(item, account.home);
    final words = item is SeedItem && account.seedsOf(item.kind) > 0
        ? l10n.gardenShopBuyAnother(price)
        : l10n.gardenShopBuyFor(price);
    return Column(
      crossAxisAlignment: main
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        (main ? FilledButton.icon : FilledButton.tonalIcon)(
          onPressed: underWay || refusal != null ? null : () => onBuy(item),
          icon: buying
              ? const SizedBox.square(
                  dimension: _progressSize,
                  child: CircularProgressIndicator(strokeWidth: ringWidth),
                )
              : const Icon(Icons.shopping_basket_outlined),
          label: _ShortText(
            words,
            short: l10n.pointsLabel(price),
            semanticsLabel: item is ExpansionItem
                ? l10n.gardenShopLandLabel(name, price)
                : l10n.gardenShopBuyLabel(name, price),
          ),
        ),
        if (reason != null) ShopNote(reason),
        if (onEarn != null && !buying && refusal == ShopRefusal.balanceTooLow)
          TextButton.icon(
            onPressed: onEarn,
            icon: const Icon(Icons.add),
            label: Text(l10n.homeLogAction),
          ),
      ],
    );
  }
}

/// [text] on one line, or [short] where that does not fit.
class _ShortText extends StatelessWidget {
  const _ShortText(this.text, {required this.short, this.semanticsLabel});

  final String text;
  final String short;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: DefaultTextStyle.of(context).style),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
    )..layout();
    final width = painter.width;
    painter.dispose();
    return LayoutBuilder(
      builder: (_, constraints) => Text(
        width <= constraints.maxWidth ? text : short,
        semanticsLabel: semanticsLabel,
      ),
    );
  }
}

/// Water for every plant at once. Only a line while no plant wants it.
class ShopRain extends ConsumerWidget {
  const ShopRain({required this.account, required this.onBuy, super.key});

  final GardenAccount account;
  final ValueChanged<ShopItem> onBuy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final refusal = refusalOf(
      const RainItem(),
      account,
      garden: ref.watch(gardenProvider).value ?? const {},
      today: ref.watch(gardenDayProvider),
    );
    final color = Theme.of(context).colorScheme.tertiary;
    if (refusal == ShopRefusal.nothingThirsty) {
      return Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          leading: Icon(Icons.water_drop_rounded, color: color),
          title: ShopNote(l10n.gardenShopNoThirst),
        ),
      );
    }
    return ShopCard(
      art: SizedBox.square(
        dimension: shopArtSize,
        child: Icon(Icons.water_drop_rounded, size: spacingHuge, color: color),
      ),
      title: l10n.gardenShopRainAbout,
      children: [
        const SizedBox(height: spacingSm),
        ShopBuyButton(item: const RainItem(), account: account, onBuy: onBuy),
      ],
    );
  }
}
