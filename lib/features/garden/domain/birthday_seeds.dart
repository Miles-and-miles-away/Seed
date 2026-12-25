import 'dart:math' as math;

/// One golden lavender seed for each birthday that the mascots born on
/// [birthDates] have had by [today], less the [claimed] ones.
int birthdaySeedsDue(
  Iterable<DateTime?> birthDates,
  DateTime today, {
  required int claimed,
}) {
  final passed = birthDates.nonNulls.fold(
    0,
    (sum, birth) => sum + _birthdays(birth.toLocal(), today),
  );
  return math.max(0, passed - claimed);
}

int _birthdays(DateTime birth, DateTime today) {
  final years = today.year - birth.year;
  final thisYear = DateTime(today.year, birth.month, birth.day);
  return math.max(0, today.isBefore(thisYear) ? years - 1 : years);
}
