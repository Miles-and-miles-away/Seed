import 'dart:math' as math;

import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:seed_app/features/actions/domain/enums/action_category.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';

part 'garden_account.freezed.dart';

/// What the user has for the garden besides the plants in the beds.
@freezed
abstract class GardenAccount with _$GardenAccount {
  const factory GardenAccount({
    /// Lifetime points, which set the level. A purchase leaves them alone.
    @Default(0) int points,
    @Default(0) int pointsSpent,

    /// The seed bag.
    @Default({}) Map<PlantKind, int> seeds,

    /// The biomes as stored. [sizes] adds the free home.
    @Default({}) Map<GardenPlace, BiomeSize> biomes,

    /// The ground of the first place.
    @Default(Biome.meadow) Biome home,

    /// Birthday seeds that all mascots together have given so far.
    @Default(0) int birthdaySeeds,

    /// Whether the user has had the first seed.
    @Default(false) bool welcomed,

    /// The day of the last water, or empty before the first.
    @Default('') String wateredOn,

    /// Lifetime logged actions.
    @Default({}) Map<ActionCategory, int> actionCounts,
  }) = _GardenAccount;

  const GardenAccount._();

  /// The points that the user can still spend.
  int get balance => math.max(0, points - pointsSpent);

  Map<GardenPlace, BiomeSize> get sizes => biomeSizes(biomes);

  int seedsOf(PlantKind kind) => seeds[kind] ?? 0;
}
