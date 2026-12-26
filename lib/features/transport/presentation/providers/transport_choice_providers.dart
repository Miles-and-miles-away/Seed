import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/transport/presentation/providers/transport_providers.dart';
import 'package:seed_app/shared/domain/bank_choice.dart';

part 'transport_choice_providers.g.dart';

/// SDGs a low-carbon transport choice contributes to: 11 (sustainable
/// cities) and 13 (climate action).
const kTransportChoiceSdgs = ['11', '13'];

/// Banks a chosen transport option as a real action (Phase 8.6).
@Riverpod(keepAlive: true)
class TransportChoiceLogger extends _$TransportChoiceLogger {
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

    final banked = ref.read(journeyOptionsProvider);
    final result = await bankChoice(
      ref,
      name: name,
      co2Grams: co2Grams,
      category: 'transport',
      relatedSdgs: kTransportChoiceSdgs,
      chosenIds: chosenIds,
      baselineIds: baselineIds,
    );
    if (result == null) return null;
    // Here, not on the screen: the user may have left or edited it mid-write.
    if (!result.hasError &&
        identical(ref.read(journeyOptionsProvider), banked)) {
      ref.read(journeyOptionsProvider.notifier).clear();
    }
    state = result;
    return result;
  }
}
