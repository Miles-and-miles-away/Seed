import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:seed_app/features/actions/domain/enums/action_category.dart';
import 'package:seed_app/features/food/presentation/providers/food_providers.dart';
import 'package:seed_app/shared/domain/bank_choice.dart';

part 'food_choice_providers.g.dart';

/// SDGs a lower-carbon food choice contributes to: 2 (zero hunger),
/// 12 (responsible consumption) and 13 (climate action) -- matching the
/// live food actions in the action library.
const kFoodChoiceSdgs = ['2', '12', '13'];

/// Banks a chosen meal as a real action (Phase 8.12). Reuses the
/// category-agnostic customActions collection and rules that the
/// transport bridge (8.6) already established.
@Riverpod(keepAlive: true)
class FoodChoiceLogger extends _$FoodChoiceLogger with ChoiceLogger {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  @override
  ActionCategory get category => ActionCategory.food;

  @override
  List<String> get relatedSdgs => kFoodChoiceSdgs;

  @override
  Object readOptions() => ref.read(mealOptionsProvider);

  @override
  void clearOptions() => ref.read(mealOptionsProvider.notifier).clear();
}
