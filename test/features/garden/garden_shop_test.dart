import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/actions/domain/enums/action_category.dart';
import 'package:seed_app/features/garden/domain/birthday_seeds.dart';
import 'package:seed_app/features/garden/domain/garden_account.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';

const _today = '2026-01-31';
const GardenDay _day = (date: _today, lastAction: '');
const _rich = GardenAccount(points: 100000);

ShopRefusal? _refusal(
  ShopItem item, [
  GardenAccount account = _rich,
  Garden garden = const {},
]) => refusalOf(item, account, garden: garden, today: _day);

class _BirthAbroad extends Fake implements DateTime {
  @override
  DateTime toLocal() => DateTime(2024, 6, 15);
}

void main() {
  test('the balance is what the user has not spent', () {
    expect(const GardenAccount(points: 300).balance, 300);
    expect(const GardenAccount(points: 300, pointsSpent: 75).balance, 225);
    expect(const GardenAccount(points: 10, pointsSpent: 75).balance, 0);
  });

  group('seeds', () {
    test('each category has one kind', () {
      final categories = [for (final kind in PlantKind.values) ?kind.category];
      expect(categories, unorderedEquals(ActionCategory.values));
      expect(PlantKind.values, hasLength(11));
    });

    test('open after ten actions in the category', () {
      for (final kind in PlantKind.values) {
        final category = kind.category;
        if (category == null) continue;
        GardenAccount after(int actions) =>
            _rich.copyWith(actionCounts: {category: actions});
        expect(_refusal(SeedItem(kind)), ShopRefusal.locked);
        expect(_refusal(SeedItem(kind), after(9)), ShopRefusal.locked);
        expect(_refusal(SeedItem(kind), after(10)), isNull);
      }
    });

    test('the sunflower needs none and the golden lavender is no goods', () {
      expect(_refusal(const SeedItem(PlantKind.sunflower)), isNull);
      expect(
        _refusal(const SeedItem(PlantKind.lavender)),
        ShopRefusal.notForSale,
      );
      expect(
        shopItems(_rich).whereType<SeedItem>().map((item) => item.kind),
        isNot(contains(PlantKind.lavender)),
      );
    });
  });

  test('rain needs a thirsty plant', () {
    GardenPlant gourd(String day) =>
        (kind: PlantKind.gourd, waterings: 2, lastWatered: day);
    const bed = (x: 1, y: 1);
    expect(_refusal(const RainItem()), ShopRefusal.nothingThirsty);
    expect(
      _refusal(const RainItem(), _rich, {bed: gourd(_today)}),
      ShopRefusal.nothingThirsty,
    );
    expect(
      _refusal(const RainItem(), _rich, {bed: gourd('2026-01-30')}),
      isNull,
    );
    expect(
      _refusal(const RainItem(), _rich, {bed: mysteryPlant}),
      ShopRefusal.nothingThirsty,
    );
  });

  test('every item has its price', () {
    const lines = [
      ExpansionItem(GardenPlace.home, BedLine.column),
      ExpansionItem(GardenPlace.home, BedLine.row),
    ];
    final wide = _rich.copyWith(biomes: {GardenPlace.home: (cols: 4, rows: 3)});
    expect(
      [
        for (final item in [
          const SeedItem(PlantKind.sunflower),
          const RainItem(),
          const BiomeItem(GardenPlace.left),
          ...lines,
        ])
          priceOf(item, wide),
      ],
      [75, 15, 600, 120, 160],
    );
  });

  test('the security rules ask the same prices', () {
    final rules = File('firestore.rules').readAsStringSync();
    int priceIn(String name) => int.parse(
      RegExp('function $name\\(\\) { return (\\d+); }').firstMatch(rules)![1]!,
    );
    expect(priceIn('seedPrice'), seedPrice);
    expect(priceIn('bedPrice'), bedPrice);
    expect(priceIn('biomePrice'), biomePrice);
  });

  test('an expansion costs by the bed and stops at the largest size', () {
    const item = ExpansionItem(GardenPlace.home, BedLine.row);
    expect(priceOf(item, _rich), 3 * bedPrice);
    final wide = _rich.copyWith(biomes: {GardenPlace.home: (cols: 5, rows: 3)});
    expect(priceOf(item, wide), 5 * bedPrice);
    expect(_refusal(item, wide), isNull);
    expect(
      _refusal(const ExpansionItem(GardenPlace.home, BedLine.column), wide),
      ShopRefusal.largestSize,
    );
    expect(
      _refusal(const ExpansionItem(GardenPlace.left, BedLine.row)),
      ShopRefusal.biomeMissing,
    );
  });

  test('a biome sells once', () {
    const coast = BiomeItem(GardenPlace.left);
    expect(_refusal(coast), isNull);
    final owner = _rich.copyWith(biomes: {GardenPlace.left: newBiomeSize});
    expect(_refusal(coast, owner), ShopRefusal.alreadyOwned);
    expect(
      _refusal(const BiomeItem(GardenPlace.home)),
      ShopRefusal.alreadyOwned,
    );
    expect(shopItems(_rich).whereType<BiomeItem>(), hasLength(2));
    expect(shopItems(owner).whereType<BiomeItem>(), hasLength(1));
    expect(shopItems(owner).whereType<ExpansionItem>(), hasLength(4));
  });

  test('the balance must cover the price', () {
    for (final item in shopItems(_rich)) {
      final price = priceOf(item, _rich);
      expect(price, isPositive);
      final counts = {for (final it in ActionCategory.values) it: 10};
      final garden = {
        (x: 1, y: 1): (
          kind: PlantKind.gourd,
          waterings: 2,
          lastWatered: '2026-01-30',
        ),
      };
      final account = GardenAccount(
        points: price + 100,
        pointsSpent: 100,
        actionCounts: counts,
      );
      expect(_refusal(item, account, garden), isNull);
      expect(
        _refusal(item, account.copyWith(pointsSpent: 101), garden),
        ShopRefusal.balanceTooLow,
      );
    }
  });

  test('the nearest seed to open is the one with the fewest actions left', () {
    PlantKind? next(Map<ActionCategory, int> counts) =>
        nearestUnlock(GardenAccount(actionCounts: counts))?.kind;
    expect(
      nearestUnlock(
        const GardenAccount(
          actionCounts: {
            ActionCategory.transport: 12,
            ActionCategory.recycling: 6,
            ActionCategory.food: 5,
          },
        ),
      ),
      (kind: PlantKind.pinwheel, missing: 4),
    );
    final last = PlantKind.values.lastWhere((kind) => kind.category != null);
    expect(next({last.category!: 1}), last);
    final first = PlantKind.values.firstWhere((kind) => kind.category != null);
    expect(next(const {}), first);
    expect(next({for (final open in ActionCategory.values) open: 10}), isNull);
  });

  test('a birthday has a name when it is the birthday of one mascot', () {
    final today = DateTime(2026, 6, 5);
    final pip = (name: 'Pip', born: DateTime(2025, 6, 5));
    final young = (name: 'Bo', born: DateTime(2025, 6, 6));
    expect(birthdayName([pip, young, (name: 'Al', born: null)], today), 'Pip');
    expect(birthdayName([pip, pip], today), isNull);
    expect(birthdayName([(name: '', born: pip.born)], today), isNull);
    expect(birthdayName([young], today), isNull);
  });

  group('birthday seeds', () {
    int due(List<DateTime?> births, DateTime today, [int claimed = 0]) =>
        birthdaySeedsDue(births, today, claimed: claimed);

    test('come on each birthday and wait', () {
      final birth = DateTime(2024, 6, 15, 23, 59);
      expect(due([birth], DateTime(2024, 6, 15)), 0);
      expect(due([birth], DateTime(2025, 6, 14)), 0);
      expect(due([birth], DateTime(2025, 6, 15)), 1);
      expect(due([birth], DateTime(2027, 6, 15)), 3);
      expect(due([birth], DateTime(2027, 6, 15), 1), 2);
      expect(due([birth], DateTime(2027, 6, 15), 3), 0);
      expect(due([birth], DateTime(2025), 3), 0);
      expect(due([birth], DateTime(2023)), 0);
    });

    test('count from the day of birth where the user is', () {
      expect(due([_BirthAbroad()], DateTime(2025, 6, 14)), 0);
      expect(due([_BirthAbroad()], DateTime(2025, 6, 15)), 1);
    });

    test('count every mascot with a known birth', () {
      expect(
        due([DateTime(2024, 1, 5), null, DateTime(2025)], DateTime(2026, 1, 5)),
        3,
      );
      expect(due([null], DateTime(2026)), 0);
    });

    test('of a leap day fall on 1 March in a common year', () {
      final birth = DateTime(2024, 2, 29);
      expect(due([birth], DateTime(2025, 2, 28)), 0);
      expect(due([birth], DateTime(2025, 3)), 1);
      expect(due([birth], DateTime(2028, 2, 28)), 3);
      expect(due([birth], DateTime(2028, 2, 29)), 4);
    });
  });
}
