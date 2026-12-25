import 'dart:math' as math;

import 'package:seed_app/core/utils/date_helpers.dart';
import 'package:seed_app/features/actions/domain/enums/action_category.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';

/// The names are stored in Firestore; do not rename them.
enum PlantKind {
  /// The first plant, which needs no actions.
  sunflower(null),
  pinwheel(ActionCategory.recycling),
  dandelion(ActionCategory.transport),
  strawberry(ActionCategory.food),
  lantern(ActionCategory.energy),
  gourd(ActionCategory.consumption),
  dewdrop(ActionCategory.water),
  twinVine(ActionCategory.community),
  trumpet(ActionCategory.advocacy),
  fiddlehead(ActionCategory.learning),

  /// The golden lavender, a gift that the shop never sells.
  lavender(null);

  const PlantKind(this.category);

  /// The category whose actions open the seed in the shop.
  final ActionCategory? category;
}

/// [lastWatered] is a yyyy-MM-dd day. The day of planting counts as one.
/// An empty day is unknown: the plant is fresh and thirsty. Without a [kind]
/// it is a [mysteryPlant].
typedef GardenPlant = ({PlantKind? kind, int waterings, String lastWatered});

/// A plant that only a newer version of the app knows. It holds its bed, and
/// this version never writes to it.
const GardenPlant mysteryPlant = (kind: null, waterings: 0, lastWatered: '');

typedef Garden = Map<GardenTile, GardenPlant>;

/// How a plant is on one day. [witherStep] 0 is fresh and 2 the driest. A
/// plant that lost a stage is never at 0, a [dormant] one always.
typedef PlantHealth = ({
  int stage,
  int witherStep,
  bool dormant,
  int wateringsToGrow,
});

/// Waterings each growth stage needs, from the seedling to the full plant.
const List<int> plantStageWaterings = [0, 1, 3, 5];

final int plantStageCount = plantStageWaterings.length;

const PlantHealth fullHealth = (
  stage: 4,
  witherStep: 0,
  dormant: false,
  wateringsToGrow: 0,
);

const PlantHealth _mysteryHealth = (
  stage: 1,
  witherStep: 0,
  dormant: false,
  wateringsToGrow: 0,
);

/// Days without water until each wither step.
const List<int> witherStepDays = [3, 5];

/// Days without water that cost one growth stage, again and again.
const int daysPerStageLost = 7;

extension PlantGrowth on GardenPlant {
  /// A stored day after [today] counts as today.
  int _dryDays(String today) => lastWatered.isEmpty
      ? 0
      : math.max(
          0,
          calendarDaysBetween(
            DateTime.parse(lastWatered),
            DateTime.parse(today),
          ),
        );

  /// The waterings that count on [today], or null for a dormant plant.
  int? _wateringsLeft(String today) {
    final lost = _dryDays(today) ~/ daysPerStageLost;
    if (lost == 0) return waterings;
    final stage = _stageOf(waterings) - lost;
    return stage < 1 ? null : plantStageWaterings[stage - 1];
  }

  static int _stageOf(int waterings) =>
      plantStageWaterings.lastIndexWhere((needed) => waterings >= needed) + 1;

  PlantHealth healthOn(String today) {
    if (kind == null) return _mysteryHealth;
    final left = _wateringsLeft(today);
    // The first watering only wakes a dormant plant.
    if (left == null) {
      return (
        stage: 1,
        witherStep: 0,
        dormant: true,
        wateringsToGrow: 1 + plantStageWaterings[1],
      );
    }
    final stage = _stageOf(left);
    final days = _dryDays(today);
    final dry = days % daysPerStageLost;
    final step = witherStepDays.where((days) => dry >= days).length;
    return (
      stage: stage,
      witherStep: days < daysPerStageLost ? step : math.max(1, step),
      dormant: false,
      wateringsToGrow: stage == plantStageCount
          ? 0
          : plantStageWaterings[stage] - left,
    );
  }

  /// One watering counts per calendar day. A flight west can put the last
  /// one a day ahead of [today]. Only a wrong clock puts it further.
  bool thirstyOn(String today) {
    if (kind == null) return false;
    final order = lastWatered.compareTo(today);
    return order < 0 ||
        order > 0 &&
            calendarDaysBetween(
                  DateTime.parse(today),
                  DateTime.parse(lastWatered),
                ) >
                1;
  }

  /// The plant after its watering on [today].
  GardenPlant wateredOn(String today) => (
    kind: kind,
    waterings: math.min(
      (_wateringsLeft(today) ?? -1) + 1,
      plantStageWaterings.last,
    ),
    lastWatered: today,
  );
}

extension PlantHealthGrowth on PlantHealth {
  bool get fullGrown => stage == plantStageCount;
}
