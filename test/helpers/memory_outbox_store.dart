import 'package:flutter_riverpod/misc.dart';
import 'package:seed_app/features/actions/presentation/providers/outbox_providers.dart';

/// In-memory [OutboxStore] that keeps every saved state.
class MemoryOutboxStore implements OutboxStore {
  MemoryOutboxStore([this.contents = const OutboxContents()]);

  OutboxContents contents;
  final saved = <OutboxContents>[];
  bool deleted = false;

  @override
  Future<OutboxContents> load() async => contents;

  @override
  Future<void> save(OutboxContents next) async {
    contents = next;
    saved.add(next);
  }

  @override
  Future<void> delete() async => deleted = true;
}

/// An online device with an empty outbox in memory.
List<Override> outboxOverrides({OutboxStore? store, bool offline = false}) {
  final memory = store ?? MemoryOutboxStore();
  return [
    outboxStoreProvider.overrideWithValue((_) => memory),
    isOfflineProvider.overrideWithValue(() async => offline),
  ];
}
