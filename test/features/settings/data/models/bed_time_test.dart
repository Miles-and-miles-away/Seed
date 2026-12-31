import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/settings/settings.dart';

BedTime _bedTime(int start, int end) => (
  start: TimeOfDay(hour: start, minute: 0),
  end: TimeOfDay(hour: end, minute: 0),
);

DateTime _at(int hour, [int minute = 0]) => DateTime(2026, 1, 2, hour, minute);

void main() {
  test('it can cross midnight', () {
    final night = _bedTime(22, 7);
    expect(night.contains(_at(21, 59)), isFalse);
    expect(night.contains(_at(22)), isTrue);
    expect(night.contains(_at(0)), isTrue);
    expect(night.contains(_at(6, 59)), isTrue);
    expect(night.contains(_at(7)), isFalse);
  });

  test('it can be in the day', () {
    final day = _bedTime(9, 17);
    expect(day.contains(_at(8, 59)), isFalse);
    expect(day.contains(_at(9)), isTrue);
    expect(day.contains(_at(17)), isFalse);
  });

  test('the same start and end is never', () {
    final never = _bedTime(22, 22);
    expect(never.isNever, isTrue);
    expect(never.contains(_at(22)), isFalse);
    expect(never.contains(_at(3)), isFalse);
  });

  test('the next edge is the first one to come', () {
    final night = _bedTime(22, 7);
    expect(night.nextEdge(_at(6)), _at(7));
    expect(night.nextEdge(_at(7)), _at(22));
    expect(night.nextEdge(_at(22)), DateTime(2026, 1, 3, 7));
  });

  test('a stored minute out of range still gives a time', () {
    expect(timeOfMinute(1439), const TimeOfDay(hour: 23, minute: 59));
    expect(timeOfMinute(24 * 60 + 5), const TimeOfDay(hour: 0, minute: 5));
    expect(timeOfMinute(-5).minute, 55);
  });
}
