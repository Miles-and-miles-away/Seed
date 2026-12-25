import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/garden/data/garden_repository.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';

part 'garden_providers.g.dart';

@riverpod
GardenRepository gardenRepository(Ref ref) =>
    GardenRepository(ref.watch(firestoreProvider));

/// The signed-in user's planted beds.
@riverpod
Stream<Garden> garden(Ref ref) {
  final uid = ref.watch(userIdProvider);
  if (uid == null) return Stream.value(const {});
  return ref.watch(gardenRepositoryProvider).watch(uid);
}
