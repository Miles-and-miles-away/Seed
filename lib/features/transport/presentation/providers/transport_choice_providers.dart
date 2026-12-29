import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:seed_app/features/actions/domain/enums/action_category.dart';
import 'package:seed_app/features/transport/presentation/providers/transport_providers.dart';
import 'package:seed_app/shared/domain/bank_choice.dart';

part 'transport_choice_providers.g.dart';

/// SDGs a low-carbon transport choice contributes to: 11 (sustainable
/// cities) and 13 (climate action).
const kTransportChoiceSdgs = ['11', '13'];

/// Banks a chosen transport option as a real action (Phase 8.6).
@Riverpod(keepAlive: true)
class TransportChoiceLogger extends _$TransportChoiceLogger with ChoiceLogger {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  @override
  ActionCategory get category => ActionCategory.transport;

  @override
  List<String> get relatedSdgs => kTransportChoiceSdgs;

  @override
  Object readOptions() => ref.read(journeyOptionsProvider);

  @override
  void clearOptions() => ref.read(journeyOptionsProvider.notifier).clear();
}
