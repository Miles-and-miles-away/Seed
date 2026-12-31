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

/// [lastWatered] is a yyyy-MM-dd day, or empty before the first water.
typedef GardenPlant = ({PlantKind? kind, int waterings, String lastWatered});

/// A plant that only a newer version of the app knows. It holds its bed, and
/// this version never writes to it.
const GardenPlant mysteryPlant = (kind: null, waterings: 0, lastWatered: '');

typedef Garden = Map<GardenTile, GardenPlant>;

/// A growth step from an eco action. It waits on the plant for a tap.
typedef MagicDrop = ({String day, GardenTile bed, PlantKind kind});

/// The bed where [drop] waits, or null when its plant has gone or shows full
/// growth [today].
GardenTile? magicBedOf(
  MagicDrop? drop,
  Garden garden, {
  required GardenDay today,
}) {
  final plant = garden[drop?.bed];
  return plant != null &&
          plant.kind == drop!.kind &&
          !plant.healthOn(today).fullGrown
      ? drop.bed
      : null;
}

/// The bed of the plant that an action of [category] on [day] helps, or null.
/// It is the growing plant of that category closest to its next stage. Only the
/// first action of a day helps, on purpose. [lastDay] is the last such day.
GardenTile? bedHelpedBy(
  ActionCategory? category,
  Garden garden, {
  required String day,
  required String lastDay,
}) {
  if (category == null || lastDay.compareTo(day) >= 0) return null;
  final today = (date: day, lastAction: '');
  final growing =
      [
        for (final MapEntry(key: bed, value: plant) in garden.entries)
          if (plant.kind?.category == category)
            if (plant.healthOn(today) case final health when !health.fullGrown)
              (bed: bed, missing: health.wateringsToGrow),
      ]..sort((a, b) {
        final order = a.missing.compareTo(b.missing);
        return order != 0 ? order : bedId(a.bed).compareTo(bedId(b.bed));
      });
  return growing.firstOrNull?.bed;
}

/// How a plant is on one day. [witherStep] 0 is fresh and 2 the driest. A
/// plant that lost a stage is never at 0, a [dormant] one always.
typedef PlantHealth = ({
  int stage,
  int witherStep,
  bool dormant,
  int wateringsToGrow,
});

/// Waterings each growth stage needs, from the seed at stage 0.
const List<int> plantStageWaterings = [0, 1, 2, 4, 6];

/// The stage of a full-grown plant.
final int plantStageCount = plantStageWaterings.length - 1;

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

/// Days without water that cost one more growth stage.
const int daysPerStageLost = 7;

/// A yyyy-MM-dd day, and the last one with a logged action, or empty.
typedef GardenDay = ({String date, String lastAction});

extension GardenDayCare on GardenDay {
  /// Days since the later of [watered] and the last action, or 0 from today on.
  int daysSinceCare(String watered) {
    final care = lastAction.compareTo(watered) > 0 ? lastAction : watered;
    return math.max(
      0,
      calendarDaysBetween(DateTime.parse(care), DateTime.parse(date)),
    );
  }
}

extension PlantGrowth on GardenPlant {
  /// Only water counts: an action does not keep a plant fresh.
  int _dryDays(GardenDay today) => lastWatered.isEmpty
      ? 0
      : (date: today.date, lastAction: '').daysSinceCare(lastWatered);

  int get _storedStage =>
      plantStageWaterings.lastIndexWhere((needed) => waterings >= needed);

  /// Dryness only shows here: the next water makes a lost stage real.
  PlantHealth healthOn(GardenDay today) {
    if (kind == null) return _mysteryHealth;
    final days = _dryDays(today);
    final lost = days ~/ daysPerStageLost;
    final stage = _storedStage - lost;
    if (lost > 0 && stage < 1) {
      return (
        stage: 1,
        witherStep: 0,
        dormant: true,
        wateringsToGrow: _wateringsToGrow(1, shrunk: true),
      );
    }
    final dry = days % daysPerStageLost;
    final step = witherStepDays.where((days) => dry >= days).length;
    return (
      stage: stage,
      witherStep: lost == 0 ? step : math.max(1, step),
      dormant: false,
      wateringsToGrow: _wateringsToGrow(stage, shrunk: lost > 0),
    );
  }

  /// Waterings until the plant shows a higher stage than [stage]. The first
  /// water of a [shrunk] plant only makes it fresh.
  int _wateringsToGrow(int stage, {required bool shrunk}) {
    if (stage == plantStageCount) return 0;
    final next = plantStageWaterings[stage + 1];
    return shrunk ? 1 + next - plantStageWaterings[stage] : next - waterings;
  }

  /// A flight west can put the last water a day ahead of [date].
  bool hadWaterOn(String date) {
    final order = lastWatered.compareTo(date);
    return order == 0 ||
        order > 0 &&
            calendarDaysBetween(
                  DateTime.parse(date),
                  DateTime.parse(lastWatered),
                ) <=
                1;
  }

  /// A growing plant wants water every day, a full-grown one only when dry.
  bool thirstyOn(GardenDay today) {
    if (kind == null || hadWaterOn(today.date)) return false;
    if (lastWatered.isEmpty) return true;
    final health = healthOn(today);
    return !health.fullGrown || health.witherStep > 0;
  }

  /// Whether the plant is smaller than it was, for want of water.
  bool lostGrowthOn(GardenDay today) {
    final health = healthOn(today);
    return kind != null && !health.dormant && health.stage < _storedStage;
  }

  /// The plant after its watering on [today]. A plant that lost growth turns
  /// fresh at the stage it shows, and keeps no more.
  GardenPlant wateredOn(GardenDay today) {
    final health = healthOn(today);
    final shrunk = health.dormant || health.stage < _storedStage;
    return (
      kind: kind,
      waterings: shrunk ? plantStageWaterings[health.stage] : fed.waterings,
      lastWatered: today.date,
    );
  }

  /// The plant after its magic drop on [today]. The drop is also the water
  /// of a thirsty plant, so a lost stage becomes real before the extra step.
  GardenPlant magicOn(GardenDay today) =>
      thirstyOn(today) ? wateredOn(today).fed : fed;

  /// The plant one step on, and as thirsty as before.
  GardenPlant get fed => (
    kind: kind,
    waterings: math.min(waterings + 1, plantStageWaterings.last),
    lastWatered: lastWatered,
  );
}

/// How many plants of [garden] lose growth soon if [date] brings no water.
int plantsLosingGrowth(Garden garden, {required String date}) => garden.values
    .where((it) => it.healthOn((date: date, lastAction: '')).losesGrowthSoon)
    .length;

extension PlantHealthGrowth on PlantHealth {
  bool get fullGrown => stage == plantStageCount;

  /// Whether the plant looks dry, up to a [dormant] one.
  bool get dry => dormant || witherStep > 0;

  /// Whether the plant looks very dry. A small one does from the first step.
  bool get veryDry =>
      witherStep > 1 || (witherStep == 1 && (stage == 1 || stage == 2));

  /// Whether the plant shows a smaller stage in a day or two without water. A
  /// sprout falls asleep and keeps its stage.
  bool get losesGrowthSoon => witherStep == witherStepDays.length && stage > 1;
}
