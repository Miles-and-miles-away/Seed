import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/utils/helpers.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/data/services/action_scorer.dart';
import 'package:seed_app/features/challenge/domain/models/challenge_templates.dart';
import 'package:seed_app/features/mascot/data/models/evolution_stage_model.dart';
import 'package:seed_app/features/mascot/data/models/mascot_species_model.dart';

const _uid = 'user-1';
const _jst = 540;

const _action = ActionModel(
  id: 'walk',
  nameEn: 'Walk instead of drive',
  nameJa: '歩く',
  category: 'transport',
  points: 20,
  co2Grams: 500,
  relatedSdgs: ['11', '13'],
);

const _stages = [
  EvolutionStageModel(level: 1, assetPath: 'a1', nameEn: '1', nameJa: '1'),
  EvolutionStageModel(level: 25, assetPath: 'a3', nameEn: '3', nameJa: '3'),
];

const _species = [
  MascotSpeciesModel(
    id: 'seed',
    nameEn: 'Seed',
    nameJa: 'シード',
    descriptionEn: '',
    descriptionJa: '',
    evolutionStages: _stages,
  ),
  MascotSpeciesModel(
    id: 'leaf',
    nameEn: 'Leaf',
    nameJa: 'リーフ',
    descriptionEn: '',
    descriptionJa: '',
    evolutionStages: _stages,
  ),
  MascotSpeciesModel(
    id: 'coral',
    nameEn: 'Coral',
    nameJa: 'コーラル',
    descriptionEn: '',
    descriptionJa: '',
    evolutionStages: _stages,
  ),
];

const _scorer = ActionScorer(
  dailyChallengeTemplates: [
    DailyChallengeTemplate(actionId: 'bike', category: 'transport'),
  ],
  multiDayChallengeTemplates: [],
  mascotSpecies: _species,
);

// Noon JST on 2026-06-[day].
DateTime _noonJst(int day) => DateTime.utc(2026, 6, day, 3);

ScoringInput _input(DateTime instant, {String? id, int offset = _jst}) =>
    ScoringInput(
      action: _action,
      logId: id ?? 'log-${instant.millisecondsSinceEpoch}',
      instant: instant,
      utcOffsetMinutes: offset,
      languageCode: 'en',
    );

void main() {
  test('30 consecutive past days fold to a 30-day streak', () {
    final inputs = [
      for (var i = 0; i < 30; i++) _input(DateTime.utc(2026, 5, 1 + i, 3)),
    ];
    final fold = _scorer.fold(
      userId: _uid,
      user: const {},
      summaries: const {},
      inputs: inputs,
    );
    expect(fold.user[AppConstants.fieldCurrentStreak], 30);
    expect(fold.user[AppConstants.fieldLongestStreak], 30);
    expect(fold.user[AppConstants.fieldLastActionDay], '2026-05-30');
    expect(fold.user[AppConstants.fieldTotalActionsCount], 30);
    expect(fold.user[AppConstants.fieldPoints], 600);
    expect(fold.summaries.keys, [
      for (var i = 1; i <= 30; i++) '2026-05-${'$i'.padLeft(2, '0')}',
    ]);
    expect(fold.summaries.values.every((s) => s['goalCount'] == 1), isTrue);
    expect(fold.logs, hasLength(30));
    expect(fold.userUpdates[AppConstants.fieldCurrentStreak], 30);
  });

  test('two logs on one day share one summary', () {
    final fold = _scorer.fold(
      userId: _uid,
      user: const {},
      summaries: {
        '2026-06-10': const {'date': '2026-06-10', 'goalCount': 2},
      },
      inputs: [
        _input(_noonJst(10)),
        _input(_noonJst(10).add(const Duration(hours: 1))),
      ],
    );
    final summary = fold.summaries['2026-06-10']!;
    expect(summary['goalCount'], 4);
    expect(summary['totalPoints'], 40);
    expect(fold.results.last.newGoalCount, 4);
  });

  test('a backdated log never moves the stored day backward', () {
    final user = {
      AppConstants.fieldLastActionDay: '2026-06-12',
      AppConstants.fieldLastActionUtcOffsetMinutes: _jst,
      AppConstants.fieldCurrentStreak: 5,
      AppConstants.fieldLongestStreak: 5,
      AppConstants.fieldChallengeCompletedDate: '2026-06-12',
      AppConstants.fieldPoints: 100,
    };
    final scored = _scorer.score(
      userId: _uid,
      user: user,
      summary: null,
      input: _input(_noonJst(10), offset: 0),
    );
    final u = scored.userUpdates;
    expect(u[AppConstants.fieldLastActionDay], '2026-06-12');
    expect(u.containsKey(AppConstants.fieldLastActionUtcOffsetMinutes), false);
    expect(u[AppConstants.fieldCurrentStreak], 5);
    expect(u.containsKey(AppConstants.fieldChallengeCompletedDate), false);
    expect(u[AppConstants.fieldPoints], 120);
    expect(scored.summaryDay, '2026-06-10');
  });

  test('the log offset picks the local day, not the device zone', () {
    // 23:30 on 06-10 in New York is 06-11 in UTC and in Tokyo.
    final instant = DateTime.utc(2026, 6, 11, 3, 30);
    final scored = _scorer.score(
      userId: _uid,
      user: const {AppConstants.fieldLastActionDay: '2026-06-09'},
      summary: null,
      input: _input(instant, offset: -240),
    );
    expect(scored.summaryDay, '2026-06-10');
    expect(scored.userUpdates[AppConstants.fieldLastActionDay], '2026-06-10');
    expect(scored.userUpdates[AppConstants.fieldCurrentStreak], 1);
    expect(
      scored.userUpdates[AppConstants.fieldLastActionUtcOffsetMinutes],
      -240,
    );
    expect(
      scored.userUpdates[AppConstants.fieldLastActionDate],
      Timestamp.fromDate(instant),
    );
  });

  test('a legacy user without lastActionDay continues the streak', () {
    final scored = _scorer.score(
      userId: _uid,
      user: {
        AppConstants.fieldLastActionDate: Timestamp.fromDate(_noonJst(9)),
        AppConstants.fieldLastActionUtcOffsetMinutes: _jst,
        AppConstants.fieldCurrentStreak: 3,
      },
      summary: null,
      input: _input(_noonJst(10)),
    );
    expect(scored.userUpdates[AppConstants.fieldCurrentStreak], 4);
  });

  test('the result reports a level rise and a broken streak', () {
    final scored = _scorer.score(
      userId: _uid,
      user: {
        AppConstants.fieldPoints: calculatePointsForLevel(2) - _action.points,
        AppConstants.fieldLastActionDay: '2026-06-05',
        AppConstants.fieldCurrentStreak: 4,
      },
      summary: null,
      input: _input(_noonJst(10)),
    );
    expect(scored.result.newPoints, calculatePointsForLevel(2));
    expect(scored.result.newLevel, 2);
    expect(scored.result.brokenStreak, 4);
  });

  test('the result reports neither without a level rise or a break', () {
    final scored = _scorer.score(
      userId: _uid,
      user: {
        AppConstants.fieldPoints: calculatePointsForLevel(2),
        AppConstants.fieldLastActionDay: '2026-06-09',
        AppConstants.fieldCurrentStreak: 4,
      },
      summary: null,
      input: _input(_noonJst(10)),
    );
    expect(scored.result.newLevel, isNull);
    expect(scored.result.brokenStreak, isNull);
  });

  test('a log scores for its own mascot, or the active one if gone', () {
    int points(ScoredAction s, String id) =>
        (s.userUpdates[AppConstants.fieldMascots] as List)
                .cast<Map<String, dynamic>>()
                .firstWhere((m) => m['id'] == id)['mascotPoints']
            as int? ??
        0;
    ScoredAction scoreFor(String mascotId) => _scorer.score(
      userId: _uid,
      user: {
        AppConstants.fieldActiveMascotId: 'm2',
        AppConstants.fieldMascots: [
          {'id': 'm1', 'speciesId': 'seed', 'mascotLevel': 1},
          {'id': 'm2', 'speciesId': 'leaf', 'mascotLevel': 1},
        ],
      },
      summary: null,
      input: ScoringInput(
        action: _action,
        logId: 'l',
        instant: _noonJst(10),
        utcOffsetMinutes: _jst,
        languageCode: 'en',
        mascotId: mascotId,
      ),
    );

    final own = scoreFor('m1');
    expect(points(own, 'm1'), _action.points);
    expect(points(own, 'm2'), 0);
    final gone = scoreFor('removed');
    expect(points(gone, 'm1'), 0);
    expect(points(gone, 'm2'), _action.points);
  });

  test('a log from before a multi-day challenge started adds no day', () {
    const scorer = ActionScorer(
      dailyChallengeTemplates: [
        DailyChallengeTemplate(actionId: 'bike', category: 'transport'),
      ],
      multiDayChallengeTemplates: [
        MultiDayChallengeTemplate(
          id: 'md',
          category: 'transport',
          targetDays: 3,
          titleEn: '',
          titleEs: '',
          titleJa: '',
          descriptionEn: '',
          descriptionEs: '',
          descriptionJa: '',
        ),
      ],
      mascotSpecies: _species,
    );
    Object? progress(DateTime instant) => scorer
        .score(
          userId: _uid,
          user: {
            AppConstants.fieldActiveMultiDayChallenge: {
              AppConstants.fieldTemplateId: 'md',
              AppConstants.fieldCurrentDay: 0,
              AppConstants.fieldTargetDays: 3,
              AppConstants.fieldLastCompletionDate: '',
              AppConstants.fieldStartDate: Timestamp.fromDate(_noonJst(10)),
            },
          },
          summary: null,
          input: _input(instant),
        )
        .userUpdates[AppConstants.fieldActiveMultiDayChallenge];

    expect(progress(_noonJst(9)), isNull);
    expect(
      progress(_noonJst(10)),
      containsPair(AppConstants.fieldCurrentDay, 1),
    );
  });

  test('a hatch uses the log id and the same species every time', () {
    final user = {
      AppConstants.fieldActiveMascotId: 'm1',
      AppConstants.fieldMascots: [
        {'id': 'm1', 'speciesId': 'seed', 'mascotLevel': 30},
      ],
      AppConstants.fieldEgg: {
        'receivedAt': Timestamp.fromDate(_noonJst(1)),
        'hatchingStreakDays': AppConstants.eggHatchingStreakRequired - 1,
        'lastHatchingActivityDate': Timestamp.fromDate(_noonJst(9)),
      },
      AppConstants.fieldLastActionUtcOffsetMinutes: _jst,
    };
    ScoredAction run() => _scorer.score(
      userId: _uid,
      user: user,
      summary: null,
      input: _input(_noonJst(10), id: 'log-abc'),
    );
    final first = run();
    expect(first.result.hatchedMascotId, 'log-abc');
    expect(first.userUpdates[AppConstants.fieldEgg], isNull);
    expect(first.userUpdates.containsKey(AppConstants.fieldEgg), isTrue);
    final species = (first.userUpdates[AppConstants.fieldMascots] as List)
        .cast<Map<String, dynamic>>()
        .last['speciesId'];
    for (var i = 0; i < 5; i++) {
      final again = (run().userUpdates[AppConstants.fieldMascots] as List)
          .cast<Map<String, dynamic>>()
          .last['speciesId'];
      expect(again, species);
    }
  });

  test('a log made before the egg arrived leaves the egg alone', () {
    final scored = _scorer.score(
      userId: _uid,
      user: {
        AppConstants.fieldEgg: {
          'receivedAt': Timestamp.fromDate(
            _noonJst(10).add(const Duration(minutes: 1)),
          ),
          'hatchingStreakDays': 0,
        },
        AppConstants.fieldLastActionUtcOffsetMinutes: _jst,
      },
      summary: null,
      input: _input(_noonJst(10)),
    );
    expect(scored.userUpdates.containsKey(AppConstants.fieldEgg), isFalse);
  });

  test('scoring writes change only rules scoring keys', () {
    final rules = File('firestore.rules').readAsStringSync();
    final start = rules.indexOf('function scoringKeys()');
    final scoringKeys = RegExp(r"'(\w+)'")
        .allMatches(rules.substring(start, rules.indexOf('}', start)))
        .map((m) => m[1]!)
        .toSet();
    expect(scoringKeys, contains(AppConstants.fieldPoints));

    const bike = ActionModel(
      id: 'bike',
      nameEn: 'Bike',
      nameJa: '自転車',
      category: 'transport',
      points: 20,
      co2Grams: 500,
      relatedSdgs: ['13'],
    );
    final fold = _scorer.fold(
      userId: _uid,
      user: const {
        AppConstants.fieldActiveMascotId: 'm1',
        AppConstants.fieldMascots: [
          {'id': 'm1', 'speciesId': 'seed', 'mascotLevel': 30},
        ],
      },
      summaries: const {},
      inputs: [
        for (var i = 0; i < 30; i++) _input(DateTime.utc(2026, 5, 1 + i, 3)),
        ScoringInput(
          action: bike,
          logId: 'log-bike',
          instant: _noonJst(1),
          utcOffsetMinutes: _jst,
          languageCode: 'en',
        ),
      ],
    );
    expect(fold.userUpdates, contains(AppConstants.fieldChallengeStreak));
    expect(scoringKeys, containsAll(fold.userUpdates.keys));
  });

  for (final id in const [
    'electric_car_purchase',
    'used_car_purchase',
    'install_led_bulb',
    'fix_leak',
    'install_rain_collector',
  ]) {
    test('the saving of $id counts in the lifetime total only', () {
      final scored = _scorer.score(
        userId: _uid,
        user: const {},
        summary: null,
        input: ScoringInput(
          action: ActionModel(
            id: id,
            nameEn: id,
            nameJa: '',
            category: 'transport',
            points: 100,
            co2Grams: 7200000,
          ),
          logId: 'log-car',
          instant: _noonJst(10),
          utcOffsetMinutes: _jst,
          languageCode: 'en',
        ),
      );

      expect(scored.userUpdates[AppConstants.fieldTotalCo2Grams], 7200000);
      expect(scored.summaryData['totalCo2Grams'], 0);
      expect(scored.summaryData['totalPoints'], greaterThan(0));
    });
  }

  test('arrays are full merged lists, not field transforms', () {
    final scored = _scorer.score(
      userId: _uid,
      user: const {
        AppConstants.fieldUniqueActionIds: ['bike'],
      },
      summary: null,
      input: _input(_noonJst(10)),
    );
    expect(scored.userUpdates[AppConstants.fieldUniqueActionIds], [
      'bike',
      'walk',
    ]);
  });
}
