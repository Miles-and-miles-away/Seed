import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/core/utils/date_helpers.dart';
import 'package:seed_app/features/actions/domain/enums/action_category.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';

const _planted = '2026-01-31';

GardenPlant _plant(int waterings, [String lastWatered = _planted]) =>
    (kind: PlantKind.sunflower, waterings: waterings, lastWatered: lastWatered);

/// The day [days] after [_planted].
String _day(int days) => formatDateKey(DateTime(2026, 1, 31 + days));

GardenDay _on(String date, {String lastAction = ''}) =>
    (date: date, lastAction: lastAction);

void main() {
  test('waterings lead from the seed through the four stages', () {
    final health = [
      for (var i = 0; i <= 7; i++) _plant(i).healthOn(_on(_planted)),
    ];
    expect([for (final plant in health) plant.stage], [0, 1, 2, 2, 3, 3, 4, 4]);
    expect(
      [for (final plant in health) plant.wateringsToGrow],
      [1, 1, 2, 1, 2, 1, 0, 0],
    );
  });

  test('a seed in the ground is thirsty at once and sprouts with water', () {
    final seed = _plant(0, '');
    expect(seed.thirstyOn(_on(_planted)), isTrue);
    expect(seed.wateredOn(_on(_planted)), _plant(1));
    expect(_plant(1).healthOn(_on(_planted)).stage, 1);
    expect(_plant(1).thirstyOn(_on(_planted)), isFalse);
  });

  test('a seed in the ground waits for its water for ever', () {
    final seed = _plant(0, '').healthOn(_on('2030-01-01', lastAction: _day(1)));
    expect(seed, (stage: 0, witherStep: 0, dormant: false, wateringsToGrow: 1));
  });

  test('a plant never falls back to a seed', () {
    for (var waterings = 1; waterings <= 6; waterings++) {
      for (var days = 0; days < 60; days++) {
        final health = _plant(waterings).healthOn(_on(_day(days)));
        expect(health.stage, greaterThan(0), reason: '$waterings, $days');
      }
    }
  });

  test('a plant drinks once per day', () {
    expect(_plant(1).thirstyOn(_on(_planted)), isFalse);
    expect(_plant(1).thirstyOn(_on(_day(1))), isTrue);
    expect(_plant(2, _day(1)).thirstyOn(_on(_planted)), isFalse);
  });

  test('a full plant withers day by day until it sleeps', () {
    final days = [
      for (var i = 0; i <= 29; i++) _plant(9).healthOn(_on(_day(i))),
    ];
    expect(
      [for (final day in days) day.witherStep],
      [
        ...[0, 0, 0, 1, 1, 2, 2],
        for (var week = 1; week < 4; week++) ...[1, 1, 1, 1, 1, 2, 2],
        0,
        0,
      ],
    );
    expect(
      [for (final day in days) day.stage],
      [
        for (final stage in [4, 3, 2, 1]) ...List.filled(7, stage),
        1,
        1,
      ],
    );
    expect(
      [for (final day in days) day.dormant],
      [...List.filled(28, false), true, true],
    );
    expect(_plant(9).healthOn(_on('2030-01-01')).dormant, isTrue);
  });

  test('dry days count from the last water, whatever the last action', () {
    for (final action in ['', _day(1), _day(5)]) {
      final today = _on(_day(5), lastAction: action);
      expect(_plant(6).healthOn(today).witherStep, 2, reason: action);
    }
  });

  test('a plant that lost a stage knows it until its water', () {
    final smaller = [
      for (var day = 0; day <= 40; day++)
        if (_plant(6).lostGrowthOn(_on(_day(day)))) day,
    ];
    expect(smaller, isNotEmpty);
    final dry = _on(_day(smaller.first));
    expect(_plant(6).healthOn(dry).stage, plantStageCount - 1);
    expect(_plant(6).wateredOn(dry), _plant(4, dry.date));
    expect(_plant(6).wateredOn(dry).lostGrowthOn(dry), isFalse);
    expect(_plant(6).lostGrowthOn(_on(_day(40))), isFalse);
    expect(mysteryPlant.lostGrowthOn(dry), isFalse);
  });

  test('a plant loses growth soon on the last days before each loss', () {
    List<int> warned(GardenPlant plant) => [
      for (var day = 0; day <= 40; day++)
        if (plantsLosingGrowth({(x: 1, y: 1): plant}, date: _day(day)) > 0) day,
    ];
    expect(warned(_plant(6)), [5, 6, 12, 13, 19, 20]);
    expect(warned(_plant(4)), [5, 6, 12, 13]);
    expect(warned(_plant(2)), [5, 6]);
    expect(warned(_plant(1)), isEmpty);
    expect(warned(_plant(0, '')), isEmpty);
    expect(warned(mysteryPlant), isEmpty);
  });

  test('a plant of an unknown kind promises no growth and wants nothing', () {
    for (var day = 0; day <= 40; day++) {
      final today = _on(_day(day));
      expect(mysteryPlant.healthOn(today).wateringsToGrow, 0);
      expect(mysteryPlant.thirstyOn(today), isFalse);
    }
  });

  test('actions alone do not keep a plant awake', () {
    final today = _on(_day(40), lastAction: _day(40));
    expect(_plant(4).healthOn(today).dormant, isTrue);
    expect(_plant(4).thirstyOn(today), isTrue);
    expect(_plant(4).wateredOn(today), _plant(1, _day(40)));
  });

  test('a full plant is thirsty only once it withers', () {
    expect(
      [for (var i = 0; i <= 6; i++) _plant(6).thirstyOn(_on(_day(i)))],
      [false, false, false, true, true, true, true],
    );
    expect(_plant(6).thirstyOn(_on(_day(7))), isTrue);
    expect(_plant(6).thirstyOn(_on(_day(40))), isTrue);
    expect(_plant(6).hadWaterOn(_day(1)), isFalse);
  });

  test('a full plant of an unknown day is thirsty until its water', () {
    final today = _on(_planted, lastAction: _planted);
    final plant = _plant(6, '');
    expect(plant.healthOn(today), fullHealth);
    expect(plant.thirstyOn(today), isTrue);
    expect(plant.wateredOn(today), _plant(6));
    expect(plant.wateredOn(today).thirstyOn(today), isFalse);
  });

  test('a growing plant of an unknown day is fresh and thirsty', () {
    final plant = _plant(4, '');
    expect(plant.healthOn(_on(_planted)).witherStep, 0);
    expect(plant.thirstyOn(_on(_planted)), isTrue);
    expect(plant.wateredOn(_on(_planted)), _plant(5));
  });

  for (final gap in const [1, 6]) {
    test('water every $gap days grows a seed to a full plant', () {
      var plant = _plant(0, '');
      final stages = <int>[];
      for (var i = 0; i < plantStageWaterings.last; i++) {
        final today = _on(_day(i * gap));
        expect(plant.thirstyOn(today), isTrue);
        plant = plant.wateredOn(today);
        stages.add(plant.healthOn(today).stage);
      }
      expect(stages, [1, 2, 2, 3, 3, 4]);
    });
  }

  test('water once a week never grows a plant', () {
    var plant = _plant(2);
    for (var week = 1; week <= 3; week++) {
      plant = plant.wateredOn(_on(_day(week * daysPerStageLost)));
      expect(plant.waterings, 1, reason: 'week $week');
    }
  });

  for (final days in const [7, 14, 21, 28, 60]) {
    test('after $days dry days, water keeps only the stage that shows', () {
      final dry = _on(_day(days));
      for (var waterings = 1; waterings <= 6; waterings++) {
        final plant = _plant(waterings);
        final shown = plant.healthOn(dry).stage;
        final watered = plant.wateredOn(dry);
        expect(watered, _plant(plantStageWaterings[shown], _day(days)));
        expect(
          plant.wateredOn(_on(_day(days), lastAction: _day(days))),
          watered,
        );
        final health = watered.healthOn(dry);
        expect(
          (health.stage, health.witherStep, health.dormant),
          (shown, 0, false),
        );
      }
    });
  }

  test('the waterings that a plant still wants are true at any rhythm', () {
    for (var waterings = 0; waterings <= 6; waterings++) {
      for (final (days, action, gap) in [
        for (var day = 0; day <= 60; day++)
          for (final action in ['', _day(day)])
            for (final gap in const [1, 6]) (day, action, gap),
      ]) {
        var plant = _plant(waterings, waterings == 0 ? '' : _planted);
        var today = _on(_day(days), lastAction: action);
        final (:stage, wateringsToGrow: promised, witherStep: _, dormant: _) =
            plant.healthOn(today);
        if (stage == plantStageCount) {
          expect(promised, 0);
          continue;
        }
        var count = 0;
        do {
          today = _on(_day(days + count * gap), lastAction: action);
          plant = plant.wateredOn(today);
          count++;
        } while (count < 7 && plant.healthOn(today).stage <= stage);
        expect(count, promised, reason: '$waterings, $days, $action, $gap');
      }
    }
  });

  test('one watering wakes a sleeping plant and lets it grow', () {
    final asleep = _plant(1).healthOn(_on(_day(7)));
    expect((asleep.dormant, asleep.stage, asleep.witherStep), (true, 1, 0));
    expect(asleep.wateringsToGrow, 2);

    final awake = _plant(1).wateredOn(_on(_day(7)));
    expect(awake, _plant(1, _day(7)));
    expect(awake.healthOn(_on(_day(7))).dormant, isFalse);
    expect(awake.wateredOn(_on(_day(8))).healthOn(_on(_day(8))).stage, 2);
  });

  test('a stored day ahead of today counts as today', () {
    final plant = _plant(6, _day(1));
    expect(plant.healthOn(_on(_planted)), _plant(6).healthOn(_on(_planted)));
  });

  test('a stored day that only a wrong clock gives wants water', () {
    for (final (ahead, thirsty) in [(1, false), (2, true), (400, true)]) {
      final plant = _plant(4, _day(ahead));
      expect(
        plant.thirstyOn(_on(_planted)),
        thirsty,
        reason: '$ahead days ahead',
      );
      expect(plant.healthOn(_on(_planted)), _plant(4).healthOn(_on(_planted)));
    }
    final watered = _plant(4, _day(400)).wateredOn(_on(_planted));
    expect(watered, _plant(5));
    expect(watered.thirstyOn(_on(_planted)), isFalse);
  });

  test('a clock change does not move the days', () {
    // Both European and American changes lie in these spans.
    for (final (from, to) in [
      ('2026-03-07', '2026-03-10'),
      ('2026-03-28', '2026-03-31'),
      ('2026-10-24', '2026-10-27'),
      ('2026-10-31', '2026-11-03'),
    ]) {
      expect(_plant(6, from).healthOn(_on(to)).witherStep, 1);
    }
  });

  group('the plant that an action helps', () {
    const near = (x: 1, y: 1);
    const middle = (x: 3, y: 1);
    const far = (x: 5, y: 1);
    GardenPlant plant(PlantKind? kind, int waterings) =>
        (kind: kind, waterings: waterings, lastWatered: _planted);
    GardenTile? helpedBy(
      ActionCategory? category,
      Garden garden, {
      String lastDay = '',
    }) => bedHelpedBy(category, garden, day: _planted, lastDay: lastDay);

    for (final (why, garden, helped) in <(String, Garden, GardenTile?)>[
      (
        'has the category of the action',
        {
          near: plant(PlantKind.gourd, 1),
          middle: plant(PlantKind.pinwheel, 1),
          far: plant(PlantKind.sunflower, 1),
        },
        middle,
      ),
      (
        'is the closest to its next stage',
        {
          near: plant(PlantKind.pinwheel, 2),
          middle: plant(PlantKind.pinwheel, 5),
          far: plant(PlantKind.pinwheel, 4),
        },
        middle,
      ),
      (
        'is the closest by the growth that shows',
        {
          near: plant(PlantKind.pinwheel, 3),
          middle: (
            kind: PlantKind.pinwheel,
            waterings: 6,
            lastWatered: _day(-8),
          ),
          far: plant(PlantKind.pinwheel, 4),
        },
        near,
      ),
      (
        'is a full-grown one that lost a stage',
        {
          near: plant(PlantKind.pinwheel, 6),
          middle: (
            kind: PlantKind.pinwheel,
            waterings: 6,
            lastWatered: _day(-8),
          ),
        },
        middle,
      ),
      (
        'is the first bed of two that are equal',
        {far: plant(PlantKind.pinwheel, 3), near: plant(PlantKind.pinwheel, 5)},
        near,
      ),
      (
        'is not full grown',
        {
          near: plant(PlantKind.pinwheel, 6),
          middle: plant(PlantKind.pinwheel, 2),
        },
        middle,
      ),
      (
        'is never one of another category or of none',
        {
          near: plant(PlantKind.lavender, 1),
          middle: plant(PlantKind.gourd, 1),
          far: plant(PlantKind.sunflower, 1),
          (x: 1, y: 3): plant(null, 1),
        },
        null,
      ),
    ]) {
      test(
        why,
        () => expect(helpedBy(ActionCategory.recycling, garden), helped),
      );
    }

    test('is none for an unknown category', () {
      expect(helpedBy(null, {near: plant(PlantKind.sunflower, 1)}), isNull);
    });

    test('is one a day, and none after the clock goes back', () {
      final garden = {near: plant(PlantKind.pinwheel, 1)};
      for (final (lastDay, helped) in [
        (_day(-1), near),
        (_day(0), null),
        (_day(1), null),
      ]) {
        expect(
          helpedBy(ActionCategory.recycling, garden, lastDay: lastDay),
          helped,
        );
      }
    });
  });

  test('a magic drop needs its own plant, which still grows', () {
    const bed = (x: 1, y: 1);
    const drop = (day: '2026-01-31', bed: bed, kind: PlantKind.pinwheel);
    for (final (garden, found) in <(Garden, GardenTile?)>[
      ({bed: _plantOf(PlantKind.pinwheel, 5)}, bed),
      ({bed: _plantOf(PlantKind.pinwheel, 6)}, null),
      ({bed: _plantOf(PlantKind.gourd, 1)}, null),
      ({(x: 3, y: 1): _plantOf(PlantKind.pinwheel, 1)}, null),
    ]) {
      expect(magicBedOf(drop, garden, today: _on(_planted)), found);
    }
    expect(
      magicBedOf(null, {
        bed: _plantOf(PlantKind.pinwheel, 1),
      }, today: _on(_planted)),
      isNull,
    );
  });

  test('a magic drop stays on a full plant that lost a stage', () {
    const bed = (x: 1, y: 1);
    const drop = (day: '2026-01-31', bed: bed, kind: PlantKind.pinwheel);
    final garden = {bed: _plantOf(PlantKind.pinwheel, 6)};
    GardenTile? on(int day) => magicBedOf(drop, garden, today: _on(_day(day)));
    expect(on(daysPerStageLost - 1), isNull);
    expect(on(daysPerStageLost), bed);
  });
}

GardenPlant _plantOf(PlantKind kind, int waterings) =>
    (kind: kind, waterings: waterings, lastWatered: _planted);
