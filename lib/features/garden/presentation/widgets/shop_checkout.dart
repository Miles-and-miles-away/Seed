import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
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
import 'package:seed_app/shared/widgets/confirm_dialog.dart';
import 'package:seed_app/shared/widgets/messages.dart';

/// The way from a price to a purchase, for each screen that sells.
mixin ShopCheckout<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  /// Goes on in the garden with [item].
  void leaveWith(ShopItem item);

  /// Shows where the user can buy more flowerbeds.
  void showLand();

  /// After a deep link no page waits for [answer], so the garden gets [seed].
  void closeWith(Object answer, {PlantKind? seed}) {
    final page = GoRouter.of(context).routerDelegate.currentConfiguration.last;
    if (seed != null && page is! ImperativeRouteMatch) {
      context.go(appRoutes.gardenPlanting(seed));
    } else if (context.canPop()) {
      context.pop(answer);
    }
  }

  bool get hasFreeBed => ref.read(freeBedCountProvider) > 0;

  Future<void> buy(ShopItem item, GardenAccount account) async {
    final l10n = AppLocalizations.of(context);
    final price = priceOf(item, account);
    final cost = l10n.gardenShopConfirm(price, account.balance - price);
    final hasNoBed = item is SeedItem && !hasFreeBed;
    final agreed = await showConfirmDialog(
      context,
      title: l10n.shopItemName(item, account.home),
      message: hasNoBed ? '$cost\n\n${l10n.gardenShopNoBed}' : cost,
      confirmLabel: l10n.gardenShopBuy,
      alternative: hasNoBed
          ? (label: l10n.gardenShopAddBeds, onPressed: showLand)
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
            if (outcome == PurchaseOutcome.bought && !late && isInFront) {
              unawaited(_celebrate(item));
              return;
            }
            late = outcome == PurchaseOutcome.late;
            messenger.hideCurrentSnackBar();
            showMessage(
              messenger,
              _messageOf(outcome, item, l10n),
              problem:
                  outcome != PurchaseOutcome.bought &&
                  outcome != PurchaseOutcome.late,
            );
          },
        );
  }

  bool get isInFront => mounted && (ModalRoute.of(context)?.isCurrent ?? false);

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
    if (item is RainItem) return leaveWith(item);
    if (item is SeedItem) {
      final hasBed = hasFreeBed;
      final goesOn = await showGardenCelebration(
        context,
        title: _messageOf(PurchaseOutcome.bought, item, l10n),
        art: CustomPaint(
          size: const Size.square(celebrationArtSize),
          painter: SeedPortrait(item.kind),
        ),
        actionLabel: hasBed ? l10n.gardenShopPlantNow : l10n.gardenShopAddBeds,
        laterLabel: l10n.gardenShopStay,
      );
      if (goesOn && mounted) hasBed ? leaveWith(item) : showLand();
      return;
    }
    final place = switch (item) {
      ExpansionItem(:final place) || BiomeItem(:final place) => place,
      _ => GardenPlace.home,
    };
    final world = ref.read(gardenWorldProvider);
    final looks = await showGardenCelebration(
      context,
      title: _messageOf(PurchaseOutcome.bought, item, l10n),
      art: BiomePreview(
        place: place,
        home: world.home,
        size: world.sizes[place]!,
        width: celebrationArtSize,
      ),
      actionLabel: l10n.gardenShopSeeGarden,
      laterLabel: l10n.gardenShopStay,
    );
    if (looks && mounted) leaveWith(item);
  }
}
