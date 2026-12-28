import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/features/actions/domain/constants/lifetime_savings.dart';
import 'package:seed_app/features/actions/domain/enums/action_category.dart';

/// The rules file and the functions repeat these limits as literals; a
/// client-side change that forgets them would otherwise pass every Dart test.
void main() {
  final rules = File('firestore.rules').readAsStringSync();
  final sync = File('functions/src/syncOfflineLogs.ts').readAsStringSync();

  /// Every number [pattern] captures in [source]; fails when it finds none.
  Set<int> numbers(String source, String pattern) {
    final found = {
      for (final m in RegExp(pattern).allMatches(source)) int.parse(m[1]!),
    };
    expect(found, isNotEmpty, reason: 'no match for $pattern');
    return found;
  }

  /// The quoted strings in the list that follows [start] in [source].
  Set<String> strings(String source, String start) {
    final from = source.indexOf(start);
    expect(from, isNonNegative, reason: 'no match for $start');
    final list = source.substring(from, source.indexOf(']', from));
    return {for (final m in RegExp("'([a-z_]+)'").allMatches(list)) m[1]!};
  }

  final categories = {for (final c in ActionCategory.values) c.name};

  group('firestore.rules mirrors the client', () {
    final sizes = {
      r'd\.displayName': AppConstants.maxDisplayNameLength,
      r'd\.personalGoal': AppConstants.maxPersonalGoalLength,
      r'd\.mascots': AppConstants.maxMascotsPerUser,
      r'd\.recentChallengeIds': AppConstants.recentChallengeIdsLimit,
      r'd\.uniqueActionIds': AppConstants.maxUniqueActionIds,
      r'log\.note': AppConstants.maxNoteLength,
      r'\ba\.name': AppConstants.maxCustomActionNameLength,
      r'log\.actionName': AppConstants.maxCustomActionNameLength,
      r'\.relatedSdgs': AppConstants.sdgMaxGoal,
      r'\.completedSdgs': AppConstants.sdgMaxGoal,
    };
    for (final MapEntry(key: field, value: max) in sizes.entries) {
      test('size of $field', () {
        expect(numbers(rules, '$field\\.size\\(\\)\\s*<=\\s*(\\d+)'), {max});
      });
    }

    test('banked CO2 ceiling', () {
      const max = {AppConstants.maxBankCo2Grams};
      expect(numbers(rules, r'co2 - oldCo2 <= (\d+)'), max);
      expect(numbers(rules, r'a\.co2Grams <= (\d+)'), max);
    });

    test('gap between two action logs', () {
      expect(numbers(rules, r"duration\.value\((\d+), 's'\)"), {
        AppConstants.actionLogGap.inSeconds,
      });
    });

    test('summary categories', () {
      expect(strings(rules, 'return m.keys().hasOnly(['), categories);
    });
  });

  group('syncOfflineLogs mirrors the client', () {
    final limits = {
      r'MAX_LOG_AGE_DAYS = (\d+);': AppConstants.maxOfflineLogAgeDays,
      r'MAX_LOGS_PER_CALL = (\d+);': AppConstants.maxOfflineLogsPerSync,
      r'MIN_SYNC_GAP_MS = (\d+) \* 1000;': AppConstants.syncGap.inSeconds,
      r'SDGS = Array\.from\(\{ length: (\d+) \}': AppConstants.sdgMaxGoal,
      r"'uniqueActionIds': return isList\(v, (\d+)\)":
          AppConstants.maxUniqueActionIds,
      r"'mascots': return isList\(v, (\d+)\)": AppConstants.maxMascotsPerUser,
      r"'recentChallengeIds': return isList\(v, (\d+)\)":
          AppConstants.recentChallengeIdsLimit,
      r'isStr\(log\.note, 0, (\d+)\)': AppConstants.maxNoteLength,
      r'isStr\(a\.name, 1, (\d+)\)': AppConstants.maxCustomActionNameLength,
      r'isStr\(log\.actionName, 1, (\d+)\)':
          AppConstants.maxCustomActionNameLength,
      r'isInt\(a\.co2Grams, 0, (\d+)\)': AppConstants.maxBankCo2Grams,
      r'isList\(v, (\d+)\) && v\.every': AppConstants.sdgMaxGoal,
    };
    for (final MapEntry(key: pattern, value: limit) in limits.entries) {
      test(pattern, () => expect(numbers(sync, pattern), {limit}));
    }

    test('categories', () {
      expect(strings(sync, 'const CATEGORIES = ['), categories);
    });

    test('lifetime saving actions', () {
      expect(
        strings(sync, 'const LIFETIME_SAVING_ACTION_IDS = new Set(['),
        lifetimeSavingActionIds,
      );
    });
  });

  test('every function runs in the region the client calls', () {
    final regions = {
      for (final file in Directory('functions/src').listSync())
        if (file is File && file.path.endsWith('.ts'))
          for (final m in RegExp(
            "region: '([^']+)'",
          ).allMatches(file.readAsStringSync()))
            m[1],
    };
    expect(regions, {AppConstants.functionsRegion});
  });
}
