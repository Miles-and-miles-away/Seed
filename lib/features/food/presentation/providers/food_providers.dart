import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:seed_app/core/constants/app_constants.dart';

import 'package:seed_app/features/food/data/food_items_data.dart';
import 'package:seed_app/features/food/data/models/food_item_model.dart';
import 'package:seed_app/features/food/data/models/meal_ingredient_model.dart';
import 'package:seed_app/shared/domain/option_lists.dart';
import 'package:seed_app/shared/domain/recent_ids.dart';

part 'food_providers.g.dart';

/// All food items from the bundled dataset.
///
/// Kept alive: the asset is over 1 MB, too much to decode on each visit.
@Riverpod(keepAlive: true)
Future<List<FoodItem>> foodItems(Ref ref) => loadFoodItems();

/// Ids of items picked this session, most recent first.
///
/// keepAlive so the list survives closing the picker, but memory-only
/// like everything else in the calculator -- persisting it would mean
/// adding a local-storage dependency for a convenience, and the payoff
/// is within a session anyway: building two comparable meals means
/// reaching for the same handful of items twice.
@Riverpod(keepAlive: true)
class RecentFoodItemIds extends _$RecentFoodItemIds {
  @override
  List<String> build() => const [];

  /// Records a pick, moving a repeat to the front rather than
  /// duplicating it.
  void record(String itemId) => state = withRecent(state, itemId);
}

/// The ingredients of both meal options, indexed [optionA] / [optionB].
///
/// keepAlive: an in-progress comparison must survive navigating away
/// and back, which autoDispose silently wiped. Still memory-only --
/// nothing is persisted (Phase 8 plan).
@Riverpod(keepAlive: true)
class MealOptions extends _$MealOptions {
  @override
  List<List<MealIngredient>> build() => emptyOptions();

  /// Appends an ingredient to [option].
  void addIngredient(int option, MealIngredient ingredient) =>
      state = withAdded(state, option, ingredient);

  /// Replaces the ingredient at [index] within [option].
  void updateIngredient(int option, int index, MealIngredient ingredient) =>
      state = withUpdated(state, option, index, ingredient);

  /// Removes the ingredient at [index] within [option].
  void removeIngredient(int option, int index) =>
      state = withRemoved(state, option, index);

  /// Empties both options (after banking a choice).
  void clear() => state = build();
}
