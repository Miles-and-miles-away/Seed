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

/// The name of the only mascot that brings seeds, or null.
String? birthdayName(
  Iterable<({String name, DateTime? born})> mascots,
  DateTime today,
) {
  final names = [
    for (final (:name, :born) in mascots)
      if (born != null && _birthdays(born.toLocal(), today) > 0) name,
  ];
  return names.length == 1 && names.single.isNotEmpty ? names.single : null;
}

int _birthdays(DateTime birth, DateTime today) {
  final years = today.year - birth.year;
  final thisYear = DateTime(today.year, birth.month, birth.day);
  return math.max(0, today.isBefore(thisYear) ? years - 1 : years);
}

/// The next day after [today] on which one of these mascots has a birthday.
DateTime? nextBirthday(Iterable<DateTime?> birthDates, DateTime today) {
  final next = birthDates.nonNulls.map((birth) {
    final local = birth.toLocal();
    final thisYear = DateTime(today.year, local.month, local.day);
    return thisYear.isAfter(today)
        ? thisYear
        : DateTime(today.year + 1, local.month, local.day);
  });
  return next.isEmpty ? null : next.reduce((a, b) => a.isBefore(b) ? a : b);
}
