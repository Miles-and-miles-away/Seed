import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/core/utils/date_helpers.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';

const _planted = '2026-01-31';

GardenPlant _plant(int waterings, [String lastWatered = _planted]) =>
    (kind: PlantKind.sunflower, waterings: waterings, lastWatered: lastWatered);

/// The day [days] after [_planted].
String _day(int days) => formatDateKey(DateTime(2026, 1, 31 + days));

void main() {
  test('waterings lead through the four stages', () {
    final health = [for (var i = 0; i <= 6; i++) _plant(i).healthOn(_planted)];
    expect([for (final plant in health) plant.stage], [1, 2, 2, 3, 3, 4, 4]);
    expect(
      [for (final plant in health) plant.wateringsToGrow],
      [1, 2, 1, 2, 1, 0, 0],
    );
  });

  test('a plant drinks once per day, first on the day after planting', () {
    expect(_plant(0).thirstyOn(_planted), isFalse);
    expect(_plant(0).thirstyOn(_day(1)), isTrue);
    expect(_plant(1, _day(1)).thirstyOn(_planted), isFalse);
  });

  test('a full plant withers day by day until it sleeps', () {
    final days = [for (var i = 0; i <= 29; i++) _plant(9).healthOn(_day(i))];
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
    expect(_plant(9).healthOn('2030-01-01').dormant, isTrue);
  });

  test('a plant of an unknown day is fresh and thirsty', () {
    final plant = _plant(5, '');
    expect(plant.healthOn(_planted), fullHealth);
    expect(plant.thirstyOn(_planted), isTrue);
    expect(plant.wateredOn(_planted), _plant(5));
  });

  test('water after a lost stage counts from that stage', () {
    expect(_plant(5).wateredOn(_day(6)), _plant(5, _day(6)));
    expect(_plant(4).wateredOn(_day(6)), _plant(5, _day(6)));
    expect(_plant(9).wateredOn(_day(7)), _plant(4, _day(7)));
    expect(_plant(9).wateredOn(_day(14)), _plant(2, _day(14)));
    expect(_plant(9).wateredOn(_day(21)), _plant(1, _day(21)));
    expect(_plant(9).healthOn(_day(7)).wateringsToGrow, 2);
  });

  test('one watering wakes a sleeping plant, the next lets it grow', () {
    final asleep = _plant(0).healthOn(_day(7));
    expect((asleep.dormant, asleep.stage, asleep.witherStep), (true, 1, 0));
    expect(asleep.wateringsToGrow, 2);

    final awake = _plant(0).wateredOn(_day(7));
    expect(awake, _plant(0, _day(7)));
    expect(awake.healthOn(_day(7)).dormant, isFalse);
    expect(awake.wateredOn(_day(8)).healthOn(_day(8)).stage, 2);
  });

  test('a stored day ahead of today counts as today', () {
    final plant = _plant(5, _day(1));
    expect(plant.healthOn(_planted), _plant(5).healthOn(_planted));
  });

  test('a stored day that only a wrong clock gives wants water', () {
    for (final (ahead, thirsty) in [(1, false), (2, true), (400, true)]) {
      final plant = _plant(5, _day(ahead));
      expect(plant.thirstyOn(_planted), thirsty, reason: '$ahead days ahead');
      expect(plant.healthOn(_planted), _plant(5).healthOn(_planted));
    }
    final watered = _plant(5, _day(400)).wateredOn(_planted);
    expect(watered, _plant(5));
    expect(watered.thirstyOn(_planted), isFalse);
  });

  test('a clock change does not move the days', () {
    // Both European and American changes lie in these spans.
    for (final (from, to) in [
      ('2026-03-07', '2026-03-10'),
      ('2026-03-28', '2026-03-31'),
      ('2026-10-24', '2026-10-27'),
      ('2026-10-31', '2026-11-03'),
    ]) {
      expect(_plant(5, from).healthOn(to).witherStep, 1);
    }
  });
}
