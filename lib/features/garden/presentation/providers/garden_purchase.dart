import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:seed_app/core/utils/app_logger.dart';
import 'package:seed_app/core/utils/is_offline.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/garden/data/garden_repository.dart';
import 'package:seed_app/features/garden/domain/garden_account.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/shared/providers/analytics_providers.dart';

part 'garden_purchase.g.dart';

enum PurchaseOutcome {
  bought,

  /// The price or the garden has changed since the user looked.
  refused,
  offline,

  /// Sent, but the server has not answered yet. Another outcome follows.
  late,
  failed,
}

/// A purchase, with no outcome until something is known of it.
typedef GardenPurchaseStatus = ({ShopItem item, PurchaseOutcome? outcome});

@riverpod
Future<bool> Function() offlineProbe(Ref ref) => isOffline;

/// The last purchase of the user. One is under way until the app shows
/// what was bought, so a double tap never buys twice or at an old price.
@Riverpod(keepAlive: true)
class GardenPurchase extends _$GardenPurchase {
  static const Duration _patience = Duration(seconds: 10);

  /// Tells the purchase of this user from one of the user before.
  Object? _ticket;

  @override
  GardenPurchaseStatus? build() {
    ref.watch(userIdProvider);
    _ticket = null;
    return null;
  }

  bool get _isUnderWay => switch (state) {
    null => false,
    (item: _, :final outcome) =>
      outcome == null || outcome == PurchaseOutcome.late,
  };

  /// Buys [item] at the [price] that the user agreed to. [onOutcome] hears
  /// a late purchase twice, and nothing once another user has signed in.
  Future<void> buy(
    ShopItem item, {
    required int price,
    required void Function(PurchaseOutcome outcome) onOutcome,
  }) async {
    final uid = ref.read(userIdProvider);
    if (uid == null || _isUnderWay) return;
    final ticket = _ticket = Object();
    state = (item: item, outcome: null);

    void report(PurchaseOutcome outcome) {
      if (ref.read(userIdProvider) != uid || _ticket != ticket) return;
      state = (item: item, outcome: outcome);
      onOutcome(outcome);
    }

    final sent = _send(uid, item, price);
    try {
      report(await sent.timeout(_patience));
    } on TimeoutException {
      report(PurchaseOutcome.late);
      report(await sent);
    }
  }

  Future<PurchaseOutcome> _send(String uid, ShopItem item, int price) async {
    final account = ref.listen(gardenAccountProvider, (_, _) {});
    final garden = ref.listen(gardenProvider, (_, _) {});
    try {
      if (await ref.read(offlineProbeProvider)()) {
        return PurchaseOutcome.offline;
      }
      final before = account.read().value;
      if (before == null) return PurchaseOutcome.failed;
      if (priceOf(item, before) != price) return PurchaseOutcome.refused;
      await _buy(uid, item, before, garden.read().value ?? const {});
      _report(item, price);
      return PurchaseOutcome.bought;
    } on PurchaseRefused {
      return PurchaseOutcome.refused;
    } on Object catch (error) {
      appLogger.warning('Garden purchase failed: $error');
      return PurchaseOutcome.failed;
    } finally {
      account.close();
      garden.close();
    }
  }

  void _report(ShopItem item, int price) {
    final (type, id) = switch (item) {
      SeedItem(:final kind) => ('seed', kind.name),
      RainItem() => ('rain', 'rain'),
      ExpansionItem(:final place, :final line) => (
        'expansion',
        '${place.name}_${line.name}',
      ),
      BiomeItem(:final place) => ('biome', place.name),
    };
    unawaited(
      ref
          .read(analyticsServiceProvider)
          .logShopItemPurchased(itemId: id, itemType: type, pointsSpent: price)
          .catchError(
            (Object error) =>
                appLogger.warning('Purchase event not logged: $error'),
          ),
    );
  }

  Future<void> _buy(
    String uid,
    ShopItem item,
    GardenAccount before,
    Garden garden,
  ) async {
    final shown = Completer<void>();
    final account = ref.listen(gardenAccountProvider, (_, next) {
      final now = next.value;
      if (now != null && !shown.isCompleted && _shows(item, before, now)) {
        shown.complete();
      }
    });
    final repository = ref.read(gardenRepositoryProvider);
    try {
      await switch (item) {
        SeedItem(:final kind) => repository.buySeed(uid, before, kind),
        RainItem() => repository.buyRain(
          uid,
          before,
          garden,
          ref.read(gardenDayProvider),
        ),
        ExpansionItem(:final place, :final line) => repository.buyExpansion(
          uid,
          before,
          place,
          line,
        ),
        BiomeItem(:final place) => repository.buyBiome(uid, before, place),
      };
      await shown.future;
    } finally {
      account.close();
    }
  }

  static bool _shows(ShopItem item, GardenAccount before, GardenAccount now) =>
      now.pointsSpent > before.pointsSpent &&
      switch (item) {
        SeedItem(:final kind) => now.seedsOf(kind) > before.seedsOf(kind),
        RainItem() => true,
        ExpansionItem(:final place) ||
        BiomeItem(:final place) => now.sizes[place] != before.sizes[place],
      };
}
