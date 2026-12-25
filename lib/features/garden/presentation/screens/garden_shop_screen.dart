import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/reduce_motion.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/garden/domain/garden_account.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';
import 'package:seed_app/features/garden/presentation/garden_labels.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_purchase.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_celebration.dart';
import 'package:seed_app/features/garden/presentation/widgets/shop_land.dart';
import 'package:seed_app/features/garden/presentation/widgets/shop_offer.dart';
import 'package:seed_app/features/garden/presentation/widgets/shop_seeds.dart';
import 'package:seed_app/shared/widgets/confirm_dialog.dart';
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

class _GardenShopScreenState extends ConsumerState<GardenShopScreen> {
  final GlobalKey _landKey = GlobalKey();

  int _countFree(GardenWorld world, Garden garden) =>
      world.beds.where((bed) => !garden.containsKey(bed)).length;

  bool get _hasFreeBed =>
      _countFree(
        ref.read(gardenWorldProvider),
        ref.read(gardenProvider).value ?? const {},
      ) >
      0;

  void _showLand() => Scrollable.ensureVisible(
    _landKey.currentContext!,
    duration: reduceMotionOf(context) ? Duration.zero : durationMedium,
    curve: Curves.easeInOut,
  );

  void _leaveWith(ShopItem item) {
    if (context.canPop()) {
      context.pop(item);
    }
  }

  Future<void> _buy(ShopItem item, GardenAccount account) async {
    final l10n = AppLocalizations.of(context);
    final price = priceOf(item, account);
    final cost = l10n.gardenShopConfirm(price, account.balance - price);
    final hasNoBed = item is SeedItem && !_hasFreeBed;
    final agreed = await showConfirmDialog(
      context,
      title: l10n.shopItemName(item),
      message: hasNoBed ? '$cost\n\n${l10n.gardenShopNoBed}' : cost,
      confirmLabel: l10n.gardenShopBuy,
      alternative: hasNoBed
          ? (label: l10n.gardenShopAddBeds, onPressed: _showLand)
          : null,
    );
    if (!agreed || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    var late = false;
    await ref
        .read(gardenPurchaseProvider.notifier)
        .buy(
          item,
          price: price,
          onOutcome: (outcome) {
            if (outcome == PurchaseOutcome.bought && !late && _isInFront) {
              unawaited(_celebrate(item));
              return;
            }
            late = outcome == PurchaseOutcome.late;
            messenger
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(_messageOf(outcome, item, l10n))),
              );
          },
        );
  }

  bool get _isInFront =>
      mounted && (ModalRoute.of(context)?.isCurrent ?? false);

  static String _messageOf(
    PurchaseOutcome outcome,
    ShopItem item,
    AppLocalizations l10n,
  ) => switch (outcome) {
    PurchaseOutcome.bought => switch (item) {
      SeedItem(:final kind) => l10n.gardenShopSeedBought(
        l10n.plantName(kind).toLowerCase(),
      ),
      RainItem() => l10n.gardenShopRained,
      ExpansionItem() || BiomeItem() => l10n.gardenShopLandBought,
    },
    PurchaseOutcome.refused => l10n.gardenShopChanged,
    PurchaseOutcome.offline => l10n.gardenShopOffline,
    PurchaseOutcome.late => l10n.gardenShopLate,
    PurchaseOutcome.failed => l10n.errorGeneric,
  };

  Future<void> _celebrate(ShopItem item) async {
    final l10n = AppLocalizations.of(context);
    if (item is RainItem) return _leaveWith(item);
    if (item is SeedItem) {
      final hasBed = _hasFreeBed;
      final goesOn = await showGardenCelebration(
        context,
        title: _messageOf(PurchaseOutcome.bought, item, l10n),
        art: CustomPaint(
          size: const Size.square(celebrationArtSize),
          painter: PlantPortrait(item.kind),
        ),
        actionLabel: hasBed ? l10n.gardenShopPlantNow : l10n.gardenShopAddBeds,
        laterLabel: l10n.gardenShopStay,
      );
      if (goesOn && mounted) hasBed ? _leaveWith(item) : _showLand();
      return;
    }
    final biome = switch (item) {
      ExpansionItem(:final biome) || BiomeItem(:final biome) => biome,
      _ => Biome.meadow,
    };
    final looks = await showGardenCelebration(
      context,
      title: _messageOf(PurchaseOutcome.bought, item, l10n),
      art: BiomePreview(
        biome: biome,
        size: ref.read(gardenWorldProvider).sizes[biome]!,
        width: celebrationArtSize,
      ),
      actionLabel: l10n.gardenShopSeeGarden,
      laterLabel: l10n.gardenShopStay,
    );
    if (looks && mounted) _leaveWith(item);
  }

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
          ? Center(
              child: ErrorDisplay(
                onRetry: () => ref
                  ..invalidate(gardenDocProvider)
                  ..invalidate(currentUserDataProvider),
              ),
            )
          : const _ShopSkeleton(),
    );
  }

  Widget _buildShop(GardenAccount account) {
    final l10n = AppLocalizations.of(context);
    final unlocked = ref.watch(unlockedSeedsProvider);
    void buy(ShopItem item) => _buy(item, account);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(spacingLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Balance(
            account,
            freeBeds: _countFree(
              ref.watch(gardenWorldProvider),
              ref.watch(gardenProvider).value ?? const {},
            ),
            onAddBeds: _showLand,
          ),
          const SizedBox(height: spacingLg),
          _Heading(l10n.gardenShopSeeds),
          const SizedBox(height: spacingSm),
          for (final item in shopItems(account).whereType<SeedItem>())
            ShopSeedRow(
              kind: item.kind,
              account: account,
              unlocked: unlocked.contains(item.kind),
              onBuy: buy,
              onPlant: () => _leaveWith(item),
            ),
          ShopGiftRow(
            owned: account.seedsOf(ShopGiftRow.kind),
            nextBirthday: ref.watch(nextBirthdaySeedProvider),
            onPlant: () => _leaveWith(const SeedItem(ShopGiftRow.kind)),
          ),
          const SizedBox(height: spacingXxl),
          ShopRain(account: account, onBuy: buy),
          const SizedBox(height: spacingXxl),
          _Heading(l10n.gardenShopLand, key: _landKey),
          const SizedBox(height: spacingSm),
          for (final biome in Biome.values)
            if (account.sizes[biome] case final size?)
              ShopSizeCard(
                biome: biome,
                size: size,
                account: account,
                onBuy: buy,
              )
            else
              ShopBiomeCard(biome: biome, account: account, onBuy: buy),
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
    required this.freeBeds,
    required this.onAddBeds,
  });

  final GardenAccount account;
  final int freeBeds;
  final VoidCallback onAddBeds;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(spacingLg),
        child: Column(
          children: [
            PhraseText(
              l10n.gardenShopBalance(account.balance),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                color: colors.onPrimaryContainer,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (freeBeds > 0)
              Text(
                l10n.gardenShopFreeBeds(freeBeds),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onPrimaryContainer,
                ),
              )
            else
              TextButton(
                onPressed: onAddBeds,
                style: TextButton.styleFrom(
                  foregroundColor: colors.onPrimaryContainer,
                ),
                child: Text(
                  '${l10n.gardenShopFreeBeds(0)}\n${l10n.gardenShopAddBeds}',
                  textAlign: TextAlign.center,
                ),
              ),
            if (account.pointsSpent == 0) ...[
              const SizedBox(height: spacingXs),
              PhraseText(
                l10n.gardenShopLevelSafe,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onPrimaryContainer,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Stands in for the shop, with the balance and rows at their places.
class _ShopSkeleton extends StatelessWidget {
  const _ShopSkeleton();

  static const int _rows = 5;

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.all(spacingLg),
    children: [
      for (var row = 0; row < _rows; row++)
        const Card(
          margin: EdgeInsets.only(bottom: spacingLg),
          child: Padding(
            padding: EdgeInsets.all(spacingLg),
            child: Row(
              children: [
                SkeletonLine(width: shopArtSize, height: shopArtSize),
                SizedBox(width: spacingLg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonLine(),
                      SizedBox(height: spacingSm),
                      SkeletonLine(width: 96),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}
