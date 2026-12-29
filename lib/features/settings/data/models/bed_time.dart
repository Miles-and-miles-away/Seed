import 'package:flutter/material.dart';

/// When the mascot goes to bed and gets up, on the clock of the device.
typedef BedTime = ({TimeOfDay start, TimeOfDay end});

int minuteOfDay(TimeOfDay time) =>
    time.hour * TimeOfDay.minutesPerHour + time.minute;

/// Any whole number is a valid [minute], so stored data cannot break it.
TimeOfDay timeOfMinute(int minute) => TimeOfDay(
  hour: minute ~/ TimeOfDay.minutesPerHour % TimeOfDay.hoursPerDay,
  minute: minute % TimeOfDay.minutesPerHour,
);

extension BedTimeX on BedTime {
  /// The same start and end leave no time in bed.
  bool get isNever => start == end;

  bool contains(DateTime now) {
    final minute = minuteOfDay(TimeOfDay.fromDateTime(now));
    final (from, to) = (minuteOfDay(start), minuteOfDay(end));
    return from <= to
        ? minute >= from && minute < to
        : minute >= from || minute < to;
  }

  /// The first start or end after [now].
  DateTime nextEdge(DateTime now) => [
    for (final time in [start, end])
      for (final day in [0, 1])
        DateTime(now.year, now.month, now.day + day, time.hour, time.minute),
  ].where((edge) => edge.isAfter(now)).reduce((a, b) => a.isBefore(b) ? a : b);
}
