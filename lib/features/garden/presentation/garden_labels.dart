import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/garden/domain/garden_account.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

/// Text across the whole page on the narrowest phone.
const double gardenLineWidth = phraseNarrowestScreenWidth - 2 * spacingLg;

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

  /// What the plant stands for.
  String plantStory(PlantKind kind) => switch (kind) {
    PlantKind.sunflower => gardenStorySunflower,
    PlantKind.pinwheel => gardenStoryPinwheel,
    PlantKind.dandelion => gardenStoryDandelion,
    PlantKind.strawberry => gardenStoryStrawberry,
    PlantKind.lantern => gardenStoryLantern,
    PlantKind.gourd => gardenStoryGourd,
    PlantKind.dewdrop => gardenStoryDewdrop,
    PlantKind.twinVine => gardenStoryTwinVine,
    PlantKind.trumpet => gardenStoryTrumpet,
    PlantKind.fiddlehead => gardenStoryFiddlehead,
    PlantKind.lavender => gardenStoryLavender,
  };

  /// What the full-grown plant does.
  String plantGrown(PlantKind kind) => switch (kind) {
    PlantKind.sunflower => gardenGrownSunflower,
    PlantKind.pinwheel => gardenGrownPinwheel,
    PlantKind.dandelion => gardenGrownDandelion,
    PlantKind.strawberry => gardenGrownStrawberry,
    PlantKind.lantern => gardenGrownLantern,
    PlantKind.gourd => gardenGrownGourd,
    PlantKind.dewdrop => gardenGrownDewdrop,
    PlantKind.twinVine => gardenGrownTwinVine,
    PlantKind.trumpet => gardenGrownTrumpet,
    PlantKind.fiddlehead => gardenGrownFiddlehead,
    PlantKind.lavender => gardenGrownLavender,
  };

  String biomeName(Biome biome) => switch (biome) {
    Biome.meadow => gardenBiomeMeadow,
    Biome.coast => gardenBiomeCoast,
    Biome.forest => gardenBiomeForest,
  };

  /// The name of [item] in a garden that starts on [home].
  String shopItemName(ShopItem item, Biome home) => switch (item) {
    SeedItem(:final kind) => gardenShopSeedName(plantName(kind)),
    RainItem() => gardenShopRain,
    ExpansionItem(:final place, line: BedLine.column) => gardenShopColumn(
      biomeName(biomeAt(place, home)),
    ),
    ExpansionItem(:final place, line: BedLine.row) => gardenShopRow(
      biomeName(biomeAt(place, home)),
    ),
    BiomeItem(:final place) => biomeName(biomeAt(place, home)),
  };

  /// How far the user is from the seed of [kind].
  String seedProgress(PlantKind kind, GardenAccount account) =>
      gardenShopProgress(
        account.actionCounts[kind.category] ?? 0,
        actionsToUnlockSeed,
        kind.category!.name,
      );

  /// How the plant is now, such as "Sprout" or "Sprout, very dry".
  String plantStateName(PlantHealth health) {
    if (health.dormant) return gardenStageDormant;
    final stage = stageName(health.stage);
    return switch (health.witherStep) {
      0 => stage,
      1 => gardenStageWilting(stage),
      _ => gardenStageDry(stage),
    };
  }

  /// The plant and how it is on [today], for a screen reader. [golden] when a
  /// golden drop waits on it.
  String plantLabel(GardenPlant plant, GardenDay today, {bool golden = false}) {
    final label = gardenPlantWithState(
      plantName(plant.kind),
      plant.kind == null
          ? gardenMysteryAbout
          : plantStateName(plant.healthOn(today)),
    );
    final open = label.replaceFirst(_fullStop, '');
    if (golden) return gardenPlantGolden(open);
    return plant.thirstyOn(today) ? gardenPlantThirsty(open) : label;
  }

  String stageName(int stage) => switch (stage) {
    0 => gardenStageSeed,
    1 => gardenStageSeedling,
    2 => gardenStageYoung,
    3 => gardenStageAlmost,
    _ => gardenStageFull,
  };
}
