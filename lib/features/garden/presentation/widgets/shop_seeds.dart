import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/garden/domain/garden_account.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';
import 'package:seed_app/features/garden/presentation/garden_labels.dart';
import 'package:seed_app/features/garden/presentation/widgets/shop_offer.dart';
import 'package:seed_app/shared/widgets/explainer_dialog.dart';

/// A seed to buy, or how far the user is from it.
class ShopSeedRow extends StatelessWidget {
  const ShopSeedRow({
    required this.kind,
    required this.account,
    required this.unlocked,
    required this.onBuy,
    required this.onPlant,
    super.key,
  });

  final PlantKind kind;
  final GardenAccount account;
  final bool unlocked;
  final ValueChanged<ShopItem> onBuy;
  final VoidCallback onPlant;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = l10n.plantName(kind);
    final category = kind.category;
    if (!unlocked && category != null) {
      final logged = account.actionCounts[category] ?? 0;
      return ShopCard(
        art: _Portrait(kind, locked: true),
        title: name,
        onTap: () => showExplainerDialog(
          context,
          title: name,
          body: l10n.gardenShopLockedAbout(
            actionsToUnlockSeed,
            category.name,
            logged,
          ),
        ),
        children: [
          ShopNote(
            l10n.gardenShopProgress(logged, actionsToUnlockSeed, category.name),
          ),
          const SizedBox(height: spacingSm),
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: logged / actionsToUnlockSeed,
              minHeight: spacingSm,
              borderRadius: borderRadiusSm,
              color: category.color,
            ),
          ),
        ],
      );
    }
    final owned = account.seedsOf(kind);
    return ShopCard(
      art: _Portrait(kind),
      title: name,
      children: [
        ShopNote(
          category == null
              ? l10n.gardenShopForEveryone
              : category.displayName(l10n),
        ),
        const SizedBox(height: spacingXs),
        Wrap(
          spacing: spacingSm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ShopBuyButton(item: SeedItem(kind), account: account, onBuy: onBuy),
            if (owned > 0) _PlantButton(owned: owned, onPlant: onPlant),
          ],
        ),
      ],
    );
  }
}

/// The golden lavender, which no points can buy.
class ShopGiftRow extends StatelessWidget {
  const ShopGiftRow({
    required this.owned,
    required this.nextBirthday,
    required this.onPlant,
    super.key,
  });

  static const PlantKind kind = PlantKind.lavender;

  final int owned;
  final DateTime? nextBirthday;
  final VoidCallback onPlant;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final birthday = nextBirthday;
    return ShopCard(
      art: const _Portrait(kind),
      title: l10n.plantName(kind),
      children: [
        ShopNote(l10n.gardenShopGift),
        if (birthday != null)
          ShopNote(
            l10n.gardenShopGiftDate(
              DateFormat.yMMMMd(
                l10n.localeName == 'en' ? 'en_GB' : l10n.localeName,
              ).format(birthday),
            ),
          ),
        if (owned > 0) _PlantButton(owned: owned, onPlant: onPlant),
      ],
    );
  }
}

class _PlantButton extends StatelessWidget {
  const _PlantButton({required this.owned, required this.onPlant});

  final int owned;
  final VoidCallback onPlant;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPlant,
    style: TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: spacingXs),
    ),
    child: Text(AppLocalizations.of(context).gardenShopPlantOwned(owned)),
  );
}

class _Portrait extends StatelessWidget {
  const _Portrait(this.kind, {this.locked = false});

  static const double _lockSize = 20;

  final PlantKind kind;
  final bool locked;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: shopArtSize,
    child: Stack(
      children: [
        Opacity(
          opacity: locked ? opacityMedium : 1,
          child: CustomPaint(
            size: const Size.square(shopArtSize),
            painter: PlantPortrait(kind),
          ),
        ),
        if (locked)
          const Positioned(
            right: 0,
            bottom: 0,
            child: Icon(Icons.lock, size: _lockSize),
          ),
      ],
    ),
  );
}
