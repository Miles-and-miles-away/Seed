import 'package:seed_app/features/garden/domain/garden_grid.dart';

/// The names are stored in Firestore; do not rename them.
enum PlantKind { sunflower, lavender, strawberry }

/// [lastWatered] is a yyyy-MM-dd day, or null for a plant never watered.
typedef GardenPlant = ({PlantKind kind, int waterings, String? lastWatered});

typedef Garden = Map<GardenTile, GardenPlant>;

/// Waterings each growth stage needs, from the seedling to the full plant.
const List<int> plantStageWaterings = [0, 1, 3, 5];

final int plantStageCount = plantStageWaterings.length;

extension PlantGrowth on GardenPlant {
  /// 1 to [plantStageCount].
  int get stage =>
      plantStageWaterings.lastIndexWhere((needed) => waterings >= needed) + 1;

  bool get fullGrown => stage == plantStageCount;

  /// Waterings until the next stage, or 0 once full grown.
  int get wateringsToGrow =>
      fullGrown ? 0 : plantStageWaterings[stage] - waterings;

  /// One watering counts per calendar day. A later stored day, after a
  /// flight west, still counts as watered.
  bool thirstyOn(String today) =>
      lastWatered == null || lastWatered!.compareTo(today) < 0;
}

/// Seeds still in the bag: one of each kind until the shop exists.
List<PlantKind> seedsLeft(Garden garden) {
  final planted = {for (final plant in garden.values) plant.kind};
  return [
    for (final kind in PlantKind.values)
      if (!planted.contains(kind)) kind,
  ];
}
