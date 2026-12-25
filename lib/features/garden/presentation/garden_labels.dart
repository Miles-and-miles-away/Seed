import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';

final _fullStop = RegExp(r'[.。]$');

extension GardenLabels on AppLocalizations {
  String plantName(PlantKind? kind) => switch (kind) {
    null => gardenPlantMystery,
    PlantKind.sunflower => gardenPlantSunflower,
    PlantKind.pinwheel => gardenPlantPinwheel,
    PlantKind.dandelion => gardenPlantDandelion,
    PlantKind.strawberry => gardenPlantStrawberry,
    PlantKind.lantern => gardenPlantLantern,
    PlantKind.gourd => gardenPlantGourd,
    PlantKind.dewdrop => gardenPlantDewdrop,
    PlantKind.twinVine => gardenPlantTwinVine,
    PlantKind.trumpet => gardenPlantTrumpet,
    PlantKind.fiddlehead => gardenPlantFiddlehead,
    PlantKind.lavender => gardenPlantLavender,
  };

  String biomeName(Biome biome) => switch (biome) {
    Biome.meadow => gardenBiomeMeadow,
    Biome.coast => gardenBiomeCoast,
    Biome.forest => gardenBiomeForest,
  };

  String shopItemName(ShopItem item) => switch (item) {
    SeedItem(:final kind) => gardenShopSeedName(plantName(kind)),
    RainItem() => gardenShopRain,
    ExpansionItem(:final biome, line: BedLine.column) => gardenShopColumn(
      biomeName(biome),
    ),
    ExpansionItem(:final biome, line: BedLine.row) => gardenShopRow(
      biomeName(biome),
    ),
    BiomeItem(:final biome) => biomeName(biome),
  };

  /// How the plant is now, such as "Seedling" or "Seedling, very dry".
  String plantStateName(PlantHealth health) {
    if (health.dormant) return gardenStageDormant;
    final stage = _stageName(health.stage);
    return switch (health.witherStep) {
      0 => stage,
      1 => gardenStageWilting(stage),
      _ => gardenStageDry(stage),
    };
  }

  /// The plant and how it is on [today], for a screen reader.
  String plantLabel(GardenPlant plant, String today) {
    final label = gardenPlantWithState(
      plantName(plant.kind),
      plant.kind == null
          ? gardenMysteryAbout
          : plantStateName(plant.healthOn(today)),
    );
    return plant.thirstyOn(today)
        ? gardenPlantThirsty(label.replaceFirst(_fullStop, ''))
        : label;
  }

  String _stageName(int stage) => switch (stage) {
    1 => gardenStageSeedling,
    2 => gardenStageYoung,
    3 => gardenStageAlmost,
    _ => gardenStageFull,
  };
}
