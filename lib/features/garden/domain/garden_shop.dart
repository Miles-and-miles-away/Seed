import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:seed_app/features/garden/domain/garden_account.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';

const int seedPrice = 75;
const int rainPrice = 15;

/// Price of one bed; an expansion pays for each bed that it adds.
const int bedPrice = 40;
const int biomePrice = 600;

/// Lifetime actions in a category that open its seed.
const int actionsToUnlockSeed = 10;

/// Whether an expansion adds a column or a row to a biome.
enum BedLine { column, row }

@immutable
sealed class ShopItem {
  const ShopItem();

  Object get _key;

  @override
  bool operator ==(Object other) => other is ShopItem && other._key == _key;

  @override
  int get hashCode => _key.hashCode;
}

class SeedItem extends ShopItem {
  const SeedItem(this.kind);

  final PlantKind kind;

  @override
  Object get _key => kind;
}

/// Water for every thirsty plant at once.
class RainItem extends ShopItem {
  const RainItem();

  @override
  Object get _key => RainItem;
}

class ExpansionItem extends ShopItem {
  const ExpansionItem(this.place, this.line);

  final GardenPlace place;
  final BedLine line;

  @override
  Object get _key => (place, line);
}

class BiomeItem extends ShopItem {
  const BiomeItem(this.place);

  final GardenPlace place;

  @override
  Object get _key => place;
}

/// Why the shop does not sell an item right now.
enum ShopRefusal {
  notForSale,

  /// Needs more logged actions in the category of the plant.
  locked,

  /// An expansion of a biome that the user does not have.
  biomeMissing,
  alreadyOwned,
  largestSize,
  nothingThirsty,
  balanceTooLow,
}

/// Everything that the shop can offer to [account], bar what is sold out.
List<ShopItem> shopItems(GardenAccount account) => [
  for (final kind in PlantKind.values)
    if (kind != PlantKind.lavender) SeedItem(kind),
  const RainItem(),
  for (final place in account.sizes.keys)
    for (final line in BedLine.values)
      if (expandedSize(account.sizes[place]!, line) != null)
        ExpansionItem(place, line),
  for (final place in GardenPlace.values)
    if (!account.sizes.containsKey(place)) BiomeItem(place),
];

/// [size] with one more [line], or null at the largest size.
BiomeSize? expandedSize(BiomeSize size, BedLine line) {
  final (:cols, :rows) = switch (line) {
    BedLine.column => (cols: size.cols + 1, rows: size.rows),
    BedLine.row => (cols: size.cols, rows: size.rows + 1),
  };
  return cols > maxBiomeSide || rows > maxBiomeSide
      ? null
      : (cols: cols, rows: rows);
}

int priceOf(ShopItem item, GardenAccount account) => switch (item) {
  SeedItem() => seedPrice,
  RainItem() => rainPrice,
  BiomeItem() => biomePrice,
  ExpansionItem(:final place, :final line) =>
    bedPrice *
        switch ((account.sizes[place] ?? newBiomeSize, line)) {
          (final size, BedLine.column) => size.rows,
          (final size, BedLine.row) => size.cols,
        },
};

bool isSeedUnlocked(PlantKind kind, GardenAccount account) =>
    kind.category == null ||
    (account.actionCounts[kind.category] ?? 0) >= actionsToUnlockSeed;

/// The locked seed that needs the fewest further actions, if any.
({PlantKind kind, int missing})? nearestUnlock(GardenAccount account) {
  ({PlantKind kind, int missing})? nearest;
  for (final kind in PlantKind.values) {
    if (isSeedUnlocked(kind, account)) continue;
    final missing =
        actionsToUnlockSeed - (account.actionCounts[kind.category] ?? 0);
    if (nearest == null || missing < nearest.missing) {
      nearest = (kind: kind, missing: missing);
    }
  }
  return nearest;
}

/// Why [account] cannot buy [item] on [today], or null when it can.
ShopRefusal? refusalOf(
  ShopItem item,
  GardenAccount account, {
  required Garden garden,
  required GardenDay today,
}) {
  final size = switch (item) {
    ExpansionItem(:final place) ||
    BiomeItem(:final place) => account.sizes[place],
    _ => null,
  };
  return switch (item) {
    SeedItem(kind: PlantKind.lavender) => ShopRefusal.notForSale,
    SeedItem(:final kind) when !isSeedUnlocked(kind, account) =>
      ShopRefusal.locked,
    RainItem() when !garden.values.any((plant) => plant.thirstyOn(today)) =>
      ShopRefusal.nothingThirsty,
    ExpansionItem() when size == null => ShopRefusal.biomeMissing,
    ExpansionItem(:final line) when expandedSize(size!, line) == null =>
      ShopRefusal.largestSize,
    BiomeItem() when size != null => ShopRefusal.alreadyOwned,
    _ when priceOf(item, account) > account.balance =>
      ShopRefusal.balanceTooLow,
    _ => null,
  };
}
