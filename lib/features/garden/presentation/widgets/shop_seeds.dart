import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/garden/domain/garden_account.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';
import 'package:seed_app/features/garden/presentation/garden_labels.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/features/garden/presentation/widgets/shop_offer.dart';

const double _priceSize = 16;
const double _priceHeight = 24;

/// Tiles of one size, as many in a row as fit.
class SeedGrid extends StatelessWidget {
  const SeedGrid({required this.children, super.key});

  static const double _minTile = 100;
  static const int _fewest = 2;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final textScale =
        MediaQuery.textScalerOf(context).scale(_priceSize) / _priceSize;
    return LayoutBuilder(
      builder: (_, constraints) {
        final fitting =
            (constraints.maxWidth + spacingSm) ~/
            (_minTile * textScale + spacingSm);
        return GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: fitting < _fewest ? _fewest : fitting,
            mainAxisSpacing: spacingSm,
            crossAxisSpacing: spacingSm,
            mainAxisExtent:
                shopArtSize +
                spacingMd * 2 +
                spacingSm +
                _priceHeight * textScale,
          ),
          children: children,
        );
      },
    );
  }
}

/// A seed and its price. Its own screen says the rest.
class SeedTile extends ConsumerWidget {
  const SeedTile({
    required this.kind,
    required this.account,
    required this.onTap,
    super.key,
  });

  final PlantKind kind;
  final GardenAccount account;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final gift = kind == PlantKind.lavender;
    final owned = account.seedsOf(kind);
    final label = [
      l10n.gardenShopSeedName(l10n.plantName(kind)),
      if (gift)
        l10n.gardenShopBirthday
      else if (!ref.watch(unlockedSeedsProvider).contains(kind))
        l10n.gardenShopLocked(l10n.seedProgress(kind, account)),
      if (owned > 0) l10n.gardenShopInBag(owned),
      if (!gift) l10n.pointsLabel(seedPrice),
    ].reduce(l10n.gardenPlantWithState);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CustomPaint(
                size: const Size.square(shopArtSize),
                painter: SeedPortrait(kind),
              ),
              if (!gift) ...[
                const SizedBox(height: spacingSm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      pointsIcon,
                      size: MediaQuery.textScalerOf(context).scale(_priceSize),
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: spacingXs),
                    Text(
                      '$seedPrice',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
