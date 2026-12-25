import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';

extension GardenLabels on AppLocalizations {
  String plantName(PlantKind kind) => switch (kind) {
    PlantKind.sunflower => gardenPlantSunflower,
    PlantKind.lavender => gardenPlantLavender,
    PlantKind.strawberry => gardenPlantStrawberry,
  };

  String plantStageName(int stage) => switch (stage) {
    1 => gardenStageSeedling,
    2 => gardenStageYoung,
    3 => gardenStageAlmost,
    _ => gardenStageFull,
  };
}
