import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';

extension GardenLabels on AppLocalizations {
  String plantName(PlantKind kind) => switch (kind) {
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

  String plantStageName(PlantHealth health) => switch (health.stage) {
    _ when health.dormant => gardenStageDormant,
    1 => gardenStageSeedling,
    2 => gardenStageYoung,
    3 => gardenStageAlmost,
    _ => gardenStageFull,
  };
}
