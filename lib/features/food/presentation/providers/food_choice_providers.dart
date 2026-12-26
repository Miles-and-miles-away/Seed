import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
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
class FoodChoiceLogger extends _$FoodChoiceLogger {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  /// Banks [co2Grams] of avoided emissions under [name]. Returns the
  /// outcome, or null when nothing was attempted (a log already in
  /// flight, no user).
  Future<AsyncValue<void>?> logChoice({
    required String name,
    required int co2Grams,
    required Iterable<String> chosenIds,
    required Iterable<String> baselineIds,
  }) async {
    if (state.isLoading) return null;
    if (ref.read(userIdProvider) == null) return null;
    state = const AsyncValue.loading();

    final banked = ref.read(mealOptionsProvider);
    final result = await bankChoice(
      ref,
      name: name,
      co2Grams: co2Grams,
      category: 'food',
      relatedSdgs: kFoodChoiceSdgs,
      chosenIds: chosenIds,
      baselineIds: baselineIds,
    );
    if (result == null) return null;
    // Here, not on the screen: the user may have left or edited it mid-write.
    if (!result.hasError && identical(ref.read(mealOptionsProvider), banked)) {
      ref.read(mealOptionsProvider.notifier).clear();
    }
    state = result;
    return result;
  }
}
