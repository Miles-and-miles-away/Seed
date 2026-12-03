import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/shared/services/streak_service.dart';

void main() {
  group('streak calculations', () {
    group('calculateStreakUpdate', () {
      test('first action ever sets streak to 1', () {
        final result = calculateStreakUpdate(
          lastActionDate: null,
          currentStreak: 0,
          longestStreak: 0,
          now: DateTime(2026, 1, 27),
        );

        expect(result.currentStreak, equals(1));
        expect(result.longestStreak, equals(1));
        expect(result.previousStreak, equals(0));
        expect(result.crossedMilestoneWeek, isNull);
        expect(result.streakWasBroken, isFalse);
      });

      test('action on same day does not change streak', () {
        final result = calculateStreakUpdate(
          lastActionDate: DateTime(2026, 1, 27, 9),
          currentStreak: 5,
          longestStreak: 10,
          now: DateTime(2026, 1, 27, 18), // Later same day
        );

        expect(result.currentStreak, equals(5));
        expect(result.longestStreak, equals(10));
        expect(result.previousStreak, equals(5));
        expect(result.crossedMilestoneWeek, isNull);
        expect(result.streakWasBroken, isFalse);
      });

      test('action on consecutive day increments streak', () {
        final result = calculateStreakUpdate(
          lastActionDate: DateTime(2026, 1, 26),
          currentStreak: 5,
          longestStreak: 10,
          now: DateTime(2026, 1, 27),
        );

        expect(result.currentStreak, equals(6));
        expect(result.longestStreak, equals(10));
        expect(result.previousStreak, equals(5));
        expect(result.crossedMilestoneWeek, isNull);
        expect(result.streakWasBroken, isFalse);
      });

      test(
        'action on consecutive day updates longest streak when exceeded',
        () {
          final result = calculateStreakUpdate(
            lastActionDate: DateTime(2026, 1, 26),
            currentStreak: 10,
            longestStreak: 10,
            now: DateTime(2026, 1, 27),
          );

          expect(result.currentStreak, equals(11));
          expect(result.longestStreak, equals(11));
        },
      );

      test('missed day resets streak to 1', () {
        final result = calculateStreakUpdate(
          lastActionDate: DateTime(2026, 1, 25), // 2 days ago
          currentStreak: 10,
          longestStreak: 15,
          now: DateTime(2026, 1, 27),
        );

        expect(result.currentStreak, equals(1));
        expect(result.longestStreak, equals(15)); // Unchanged
        expect(result.previousStreak, equals(10));
        expect(result.streakWasBroken, isTrue);
      });

      test(
        'missed day does not set streakWasBroken if streak was already 1',
        () {
          final result = calculateStreakUpdate(
            lastActionDate: DateTime(2026, 1, 25), // 2 days ago
            currentStreak: 1,
            longestStreak: 5,
            now: DateTime(2026, 1, 27),
          );

          expect(result.currentStreak, equals(1));
          expect(result.streakWasBroken, isFalse);
        },
      );

      test('detects 1-week milestone crossing (6 to 7 days)', () {
        final result = calculateStreakUpdate(
          lastActionDate: DateTime(2026, 1, 26),
          currentStreak: 6,
          longestStreak: 6,
          now: DateTime(2026, 1, 27),
        );

        expect(result.currentStreak, equals(7));
        expect(result.crossedMilestoneWeek, equals(1));
        expect(result.shouldShowMilestone, isTrue);
      });

      test('detects 2-week milestone crossing (13 to 14 days)', () {
        final result = calculateStreakUpdate(
          lastActionDate: DateTime(2026, 1, 26),
          currentStreak: 13,
          longestStreak: 13,
          now: DateTime(2026, 1, 27),
        );

        expect(result.currentStreak, equals(14));
        expect(result.crossedMilestoneWeek, equals(2));
        expect(result.shouldShowMilestone, isTrue);
      });

      test('does not detect milestone if not a milestone week', () {
        // 8 days is not a milestone (not week 1 or 2)
        final result = calculateStreakUpdate(
          lastActionDate: DateTime(2026, 1, 26),
          currentStreak: 8,
          longestStreak: 8,
          now: DateTime(2026, 1, 27),
        );

        expect(result.currentStreak, equals(9));
        expect(result.crossedMilestoneWeek, isNull);
        expect(result.shouldShowMilestone, isFalse);
      });

      test('handles timezone edge case - action just before midnight', () {
        final result = calculateStreakUpdate(
          lastActionDate: DateTime(2026, 1, 26, 23, 59),
          currentStreak: 5,
          longestStreak: 5,
          now: DateTime(2026, 1, 27, 0, 1), // Just after midnight
        );

        expect(result.currentStreak, equals(6));
      });

      test('travelling west (now on an earlier day) does not reset', () {
        // Log at 00:30 JST, fly to Honolulu where it is still the
        // previous calendar day: a negative day difference must be
        // treated as same-day, not as a broken streak.
        final result = calculateStreakUpdate(
          lastActionDate: DateTime(2026, 6, 12, 0, 30),
          currentStreak: 12,
          longestStreak: 12,
          now: DateTime(2026, 6, 11, 23),
        );

        expect(result.currentStreak, equals(12));
        expect(result.streakWasBroken, isFalse);
      });
    });

    group('displayedStreak', () {
      test('returns the stored streak when last action was yesterday', () {
        expect(
          displayedStreak(
            storedStreak: 6,
            lastActionDate: DateTime(2026, 6, 12, 22),
            now: DateTime(2026, 6, 13, 8),
          ),
          6,
        );
      });

      test('returns 0 once a missed day broke the streak', () {
        expect(
          displayedStreak(
            storedStreak: 6,
            lastActionDate: DateTime(2026, 6, 10),
            now: DateTime(2026, 6, 13),
          ),
          0,
        );
      });

      test('treats a null lastActionDate as live (pending write)', () {
        // A pending serverTimestamp briefly reads as null right after
        // logging; the streak must not flicker to zero.
        expect(
          displayedStreak(
            storedStreak: 6,
            lastActionDate: null,
            now: DateTime(2026, 6, 13),
          ),
          6,
        );
      });
    });

    group('weekMilestones', () {
      test('contains expected milestone weeks', () {
        expect(weekMilestones, contains(1));
        expect(weekMilestones, contains(2));
        expect(weekMilestones, contains(3));
        expect(weekMilestones, contains(4));
        expect(weekMilestones, contains(8));
        expect(weekMilestones, contains(12));
        expect(weekMilestones, contains(26));
        expect(weekMilestones, contains(52));
      });

      test('is sorted in ascending order', () {
        for (var i = 0; i < weekMilestones.length - 1; i++) {
          expect(weekMilestones[i], lessThan(weekMilestones[i + 1]));
        }
      });
    });
  });

  group('streak boundaries', () {
    test('displayedStreak is 0 after a gap of exactly two days', () {
      expect(
        displayedStreak(
          storedStreak: 6,
          lastActionDate: DateTime(2026, 6, 11, 23),
          now: DateTime(2026, 6, 13),
        ),
        0,
      );
    });

    test('day 8 does not re-fire the week-one milestone', () {
      final result = calculateStreakUpdate(
        lastActionDate: DateTime(2026, 1, 26),
        currentStreak: 7,
        longestStreak: 7,
        now: DateTime(2026, 1, 27),
      );

      expect(result.currentStreak, 8);
      expect(result.crossedMilestoneWeek, isNull);
    });

    test('the same-day path never reports a milestone', () {
      final result = calculateStreakUpdate(
        lastActionDate: DateTime(2026, 1, 27, 8),
        currentStreak: 13,
        longestStreak: 13,
        now: DateTime(2026, 1, 27, 20),
      );

      expect(result.currentStreak, 13);
      expect(result.crossedMilestoneWeek, isNull);
    });
  });

  group('streak edge values', () {
    test('a gap after a two-day streak counts as broken', () {
      final result = calculateStreakUpdate(
        lastActionDate: DateTime(2026, 1, 20),
        currentStreak: 2,
        longestStreak: 2,
        now: DateTime(2026, 1, 27),
      );

      expect(result.currentStreak, 1);
      expect(result.streakWasBroken, isTrue);
    });

    test('a same-day action repairs a stored streak of 0 to 1', () {
      final result = calculateStreakUpdate(
        lastActionDate: DateTime(2026, 1, 27, 8),
        currentStreak: 0,
        longestStreak: 0,
        now: DateTime(2026, 1, 27, 20),
      );

      expect(result.currentStreak, 1);
    });
  });

  group('streak across a zone change', () {
    // 01:00 on 21 Nov in Tokyo (UTC+9).
    final tokyoLog = DateTime.utc(2026, 11, 20, 16);
    const tokyoOffset = 540;

    test('a westward next-day log increments the streak', () {
      final result = calculateStreakUpdate(
        lastActionDate: tokyoLog,
        lastActionUtcOffsetMinutes: tokyoOffset,
        currentStreak: 40,
        longestStreak: 40,
        now: DateTime(2026, 11, 22, 10),
      );

      expect(result.currentStreak, 41);
      expect(result.streakWasBroken, isFalse);
    });

    test('a westward move keeps the displayed streak', () {
      expect(
        displayedStreak(
          storedStreak: 40,
          lastActionDate: tokyoLog,
          lastActionUtcOffsetMinutes: tokyoOffset,
          now: DateTime(2026, 11, 22, 10),
        ),
        40,
      );
    });

    test('an eastward next-day log increments the streak', () {
      // 23:00 on 20 Nov in London (UTC+0).
      final result = calculateStreakUpdate(
        lastActionDate: DateTime.utc(2026, 11, 20, 23),
        lastActionUtcOffsetMinutes: 0,
        currentStreak: 6,
        longestStreak: 6,
        now: DateTime(2026, 11, 21, 20),
      );

      expect(result.currentStreak, 7);
    });
  });

  group('lastActionDay as the streak source', () {
    test('a later lastActionDate wins: a version without the day', () {
      expect(
        displayedStreak(
          storedStreak: 4,
          lastActionDate: DateTime(2026, 6, 17, 12),
          lastActionDay: '2026-06-14',
          now: DateTime(2026, 6, 17, 13),
        ),
        4,
      );
    });

    test('a stored day that is no date falls back to lastActionDate', () {
      expect(
        lastLogDay(
          lastActionDay: 'aaaaaaaaaa',
          lastActionDate: DateTime(2026, 6, 17, 12),
        ),
        DateTime(2026, 6, 17, 12),
      );
      expect(lastLogDay(lastActionDay: 'x', lastActionDate: null), isNull);
    });

    test('continues the streak from the stored day', () {
      final result = calculateStreakUpdate(
        lastActionDate: DateTime(2026, 6, 10),
        lastActionDay: '2026-06-16',
        currentStreak: 6,
        longestStreak: 6,
        now: DateTime(2026, 6, 17, 9),
      );
      expect(result.currentStreak, 7);
    });

    test('lastLogDay falls back to lastActionDate and its offset', () {
      expect(
        lastLogDay(
          lastActionDay: '',
          lastActionDate: DateTime.utc(2026, 6, 16, 20),
          lastActionUtcOffsetMinutes: 540,
        ),
        DateTime.utc(2026, 6, 17, 5),
      );
      expect(lastLogDay(lastActionDay: '', lastActionDate: null), isNull);
    });
  });
}
