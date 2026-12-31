import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/reduce_motion.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/garden/domain/garden_account.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';
import 'package:seed_app/features/garden/presentation/garden_labels.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/features/garden/presentation/widgets/shop_checkout.dart';
import 'package:seed_app/features/garden/presentation/widgets/shop_land.dart';
import 'package:seed_app/features/garden/presentation/widgets/shop_offer.dart';
import 'package:seed_app/features/garden/presentation/widgets/shop_seeds.dart';
import 'package:seed_app/shared/widgets/error_display.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';
import 'package:seed_app/shared/widgets/skeleton_line.dart';

/// Where points become seeds, rain and ground. Pops with the item that the
/// garden goes on with: rain that falls, or a seed to plant.
class GardenShopScreen extends ConsumerStatefulWidget {
  const GardenShopScreen({super.key});

  @override
  ConsumerState<GardenShopScreen> createState() => _GardenShopScreenState();
}

class _GardenShopScreenState extends ConsumerState<GardenShopScreen>
    with ShopCheckout {
  final GlobalKey _landKey = GlobalKey();

  /// Until the page of a seed covers the shop.
  bool _isOpening = false;

  @override
  void showLand() => Scrollable.ensureVisible(
    _landKey.currentContext!,
    duration: reduceMotionOf(context) ? Duration.zero : durationMedium,
    curve: Curves.easeInOut,
  );

  @override
  void leaveWith(ShopItem item) =>
      closeWith(item, seed: item is SeedItem ? item.kind : null);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final account = ref.watch(gardenAccountProvider);
    final garden = ref.watch(gardenProvider);
    final value = account.value;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.gardenShopTitle), centerTitle: true),
      body: value != null && garden.hasValue
          ? _buildShop(value)
          : account.hasError || garden.hasError
          ? Center(child: ErrorDisplay(onRetry: () => reloadGarden(ref)))
          : const _ShopSkeleton(),
    );
  }

  /// The seed page answers true to plant, and false for more flowerbeds.
  Future<void> _openSeed(PlantKind kind) async {
    if (_isOpening || !isInFront) return;
    _isOpening = true;
    final answer = context.push<bool>(appRoutes.gardenSeed(kind));
    await WidgetsBinding.instance.endOfFrame;
    _isOpening = false;
    final plant = await answer;
    // The purchase can change the layout that the scroll measures.
    await WidgetsBinding.instance.endOfFrame;
    if (plant == null || !mounted) return;
    plant ? leaveWith(SeedItem(kind)) : showLand();
  }

  Widget _buildShop(GardenAccount account) {
    final l10n = AppLocalizations.of(context);
    void onBuy(ShopItem item) => buy(item, account);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(spacingLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Balance(
            account,
            onTheWay:
                ref.watch(
                  currentUserProvider.select((user) => user.value?.points ?? 0),
                ) -
                account.points,
            freeBeds: ref.watch(freeBedCountProvider),
            onAddBeds: showLand,
          ),
          const SizedBox(height: spacingLg),
          _Heading(l10n.gardenShopSeeds),
          const SizedBox(height: spacingSm),
          SeedGrid(
            children: [
              for (final kind in PlantKind.values)
                SeedTile(
                  kind: kind,
                  account: account,
                  onTap: () => _openSeed(kind),
                ),
            ],
          ),
          const SizedBox(height: spacingXxl),
          _Heading(l10n.gardenShopRain),
          const SizedBox(height: spacingSm),
          ShopRain(account: account, onBuy: onBuy),
          const SizedBox(height: spacingXxl),
          _Heading(l10n.gardenShopLand, key: _landKey),
          const SizedBox(height: spacingSm),
          for (final place in GardenPlace.values)
            if (account.sizes[place] case final size?)
              ShopSizeCard(
                place: place,
                size: size,
                account: account,
                onBuy: onBuy,
              )
            else
              ShopBiomeCard(place: place, account: account, onBuy: onBuy),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
    ),
  );
}

class _Balance extends StatelessWidget {
  const _Balance(
    this.account, {
    required this.onTheWay,
    required this.freeBeds,
    required this.onAddBeds,
  });

  final GardenAccount account;

  /// Points of logged actions that the server does not have yet.
  final int onTheWay;
  final int freeBeds;
  final VoidCallback onAddBeds;

  /// The padding of the pill, its icon and the gap between.
  static const double _pillChrome = 2 * spacingXl + spacingXxl + spacingSm;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      children: [
        DecoratedBox(
          decoration: ShapeDecoration(
            color: colors.primaryContainer,
            shape: const StadiumBorder(),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: spacingXl,
              vertical: spacingSm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(pointsIcon, color: colors.onPrimaryContainer),
                const SizedBox(width: spacingSm),
                Flexible(
                  child: PhraseText(
                    l10n.gardenShopBalance(account.balance),
                    minLineWidth: gardenLineWidth - _pillChrome,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colors.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (onTheWay > 0) ...[
          const SizedBox(height: spacingXs),
          ShopNote(l10n.gardenShopOnTheWay(onTheWay), centred: true),
        ],
        if (freeBeds > 0) ...[
          const SizedBox(height: spacingSm),
          Text(
            l10n.gardenShopFreeBeds(freeBeds),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
        ] else
          TextButton(
            onPressed: onAddBeds,
            child: Text(
              '${l10n.gardenShopFreeBeds(0)}\n${l10n.gardenShopAddBeds}',
              textAlign: TextAlign.center,
            ),
          ),
        if (account.pointsSpent == 0) ...[
          const SizedBox(height: spacingXs),
          PhraseText(
            l10n.gardenShopLevelSafe,
            minLineWidth: gardenLineWidth,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

/// Stands in for the shop, with the balance and the seeds at their places.
class _ShopSkeleton extends StatelessWidget {
  const _ShopSkeleton();

  static const Size _pill = Size(220, 40);

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.all(spacingLg),
    children: [
      Center(
        child: SkeletonLine(width: _pill.width, height: _pill.height),
      ),
      const SizedBox(height: spacingHuge),
      SeedGrid(
        children: [
          for (final _ in PlantKind.values)
            const Card(
              margin: EdgeInsets.zero,
              child: Center(
                child: SkeletonLine(width: shopArtSize, height: shopArtSize),
              ),
            ),
        ],
      ),
    ],
  );
}
