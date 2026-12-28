import 'dart:async';

import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/utils/log_error_message.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/presentation/providers/actions_providers.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/food/data/models/meal_ingredient_model.dart';
import 'package:seed_app/features/food/presentation/providers/food_choice_providers.dart';
import 'package:seed_app/features/food/presentation/providers/food_providers.dart';
import 'package:seed_app/features/transport/data/models/journey_leg_model.dart';
import 'package:seed_app/features/transport/presentation/providers/transport_choice_providers.dart';
import 'package:seed_app/features/transport/presentation/providers/transport_providers.dart';
import 'package:seed_app/shared/data/custom_action_repository.dart';
import 'package:seed_app/shared/domain/bank_choice.dart';
import 'package:seed_app/shared/models/custom_action_model.dart';
import 'package:seed_app/shared/providers/custom_action_providers.dart';

import '../../helpers/test_helpers.dart';

class _MockCustomActionRepository extends Mock
    implements CustomActionRepository {}

class _FailingActionLog extends ActionLogNotifier {
  _FailingActionLog(this.error);

  final Object error;
  final calls = <ActionModel>[];
  final uniqueKeys = <String?>[];
  final customActions = <CustomAction?>[];

  @override
  Future<ActionLogResult?> logAction(
    ActionModel action, {
    String? note,
    String languageCode = 'en',
    bool countsAsUnique = true,
    String? uniqueKey,
    CustomAction? customAction,
  }) async {
    calls.add(action);
    uniqueKeys.add(countsAsUnique ? uniqueKey : null);
    customActions.add(customAction);
    state = AsyncValue.error(error, StackTrace.current);
    return null;
  }
}

class _MockLogResult extends Mock implements ActionLogResult {}

class _WorkingActionLog extends _FailingActionLog {
  _WorkingActionLog({this.saved}) : super(StateError('unused'));

  final Future<void>? saved;

  @override
  Future<ActionLogResult?> logAction(
    ActionModel action, {
    String? note,
    String languageCode = 'en',
    bool countsAsUnique = true,
    String? uniqueKey,
    CustomAction? customAction,
  }) async {
    await saved;
    return _MockLogResult();
  }
}

const _template = CustomAction(
  id: 'tpl-1',
  name: 'Train over plane',
  co2Grams: 500,
  points: 12,
  category: 'transport',
  relatedSdgs: ['13'],
);

_MockCustomActionRepository _repo() {
  final repo = _MockCustomActionRepository();
  when(() => repo.stableId(any())).thenReturn(_template.id);
  return repo;
}

Future<ProviderContainer> _bankContainer(
  CustomActionRepository repo,
  ActionLogNotifier log,
) => pumpedContainer(
  [
    userIdProvider.overrideWith((_) => 'u'),
    customActionRepositoryProvider.overrideWithValue(repo),
    actionLogProvider.overrideWith(() => log),
  ],
  warm: userIdProvider,
  outbox: outboxOverrides(),
);

Future<AsyncValue<void>?> _bank(ProviderContainer container) => container
    .read(transportChoiceLoggerProvider.notifier)
    .logChoice(
      name: 'Train over plane',
      co2Grams: 500,
      chosenIds: const ['train'],
      baselineIds: const ['plane'],
    );

const _tofu = MealIngredient(itemId: 'tofu', grams: 100);

Future<AsyncValue<void>?> _bankMeal(ProviderContainer container) => container
    .read(foodChoiceLoggerProvider.notifier)
    .logChoice(
      name: 'Tofu over beef',
      co2Grams: 500,
      chosenIds: const ['tofu'],
      baselineIds: const ['beef'],
    );

void main() {
  setUpAll(() {
    registerFallbackValue(
      const CustomAction(
        id: '',
        name: '',
        co2Grams: 0,
        points: 0,
        category: '',
        relatedSdgs: [],
      ),
    );
  });

  test('online, the template travels with the log, unwritten', () async {
    final repo = _repo();
    final log = _FailingActionLog(Exception('rejected'));
    final container = await _bankContainer(repo, log);

    await _bank(container);

    verifyNever(() => repo.create(any(), any()));
    final template = log.customActions.single!;
    expect(template.id, _template.id);
    expect(template.co2Grams, 500);
    expect(template.category, 'transport');
    expect(log.calls.single, template.toActionModel());
  });

  test('a saving above the rules cap is refused before any write', () async {
    final repo = _repo();
    final log = _FailingActionLog(StateError('unused'));
    final container = await _bankContainer(repo, log);
    container.listen(transportChoiceLoggerProvider, (_, _) {});

    final result = await container
        .read(transportChoiceLoggerProvider.notifier)
        .logChoice(
          name: 'Train over private jet',
          co2Grams: AppConstants.maxBankCo2Grams + 1,
          chosenIds: const ['train'],
          baselineIds: const ['private_jet'],
        );

    expect(result?.error, isA<SavingTooLargeException>());
    verifyNever(() => repo.create(any(), any()));
    expect(log.calls, isEmpty);
  });

  test('a name above the rules cap is shortened, not denied', () async {
    final log = _FailingActionLog(Exception('rejected'));
    final container = await _bankContainer(_repo(), log);
    container.listen(transportChoiceLoggerProvider, (_, _) {});

    await container
        .read(transportChoiceLoggerProvider.notifier)
        .logChoice(
          name: '${'a' * 498}\u{1F96C}${'b' * 10}',
          co2Grams: 500,
          chosenIds: const ['train'],
          baselineIds: const ['plane'],
        );

    expect(log.customActions.single!.name, '${'a' * 498}\u2026');
  });

  test('an offline log failure surfaces as an offline error', () async {
    final repo = _repo();
    final container = await _bankContainer(
      repo,
      _FailingActionLog(TimeoutException('offline')),
    );

    final result = await _bank(container);

    expect(isOfflineError(result?.error), isTrue);
  });

  test('a rules rejection surfaces as permission-denied', () async {
    final repo = _repo();
    final container = await _bankContainer(
      repo,
      _FailingActionLog(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      ),
    );

    final result = await _bank(container);

    expect(
      result?.error,
      isA<FirebaseException>().having(
        (e) => e.code,
        'code',
        'permission-denied',
      ),
    );
  });

  test(
    'a banked comparison clears with no screen, a failed one stays',
    () async {
      const leg = JourneyLeg(modeId: 'train', distanceKm: 100);
      Future<bool> cleared(ActionLogNotifier log) async {
        final container = await _bankContainer(_repo(), log);
        container.read(journeyOptionsProvider.notifier).addLeg(0, leg);
        await _bank(container);
        return container.read(journeyOptionsProvider).every((o) => o.isEmpty);
      }

      expect(await cleared(_WorkingActionLog()), isTrue);
      expect(await cleared(_FailingActionLog(Exception('no'))), isFalse);
    },
  );

  test('a banked meal comparison clears, a failed one stays', () async {
    Future<bool> cleared(ActionLogNotifier log) async {
      final container = await _bankContainer(_repo(), log);
      container.read(mealOptionsProvider.notifier).addIngredient(0, _tofu);
      await _bankMeal(container);
      return container.read(mealOptionsProvider).every((o) => o.isEmpty);
    }

    expect(await cleared(_WorkingActionLog()), isTrue);
    expect(await cleared(_FailingActionLog(Exception('no'))), isFalse);
  });

  test('a comparison edited during the save stays', () async {
    const leg = JourneyLeg(modeId: 'train', distanceKm: 100);
    final saved = Completer<void>();
    final container = await _bankContainer(
      _repo(),
      _WorkingActionLog(saved: saved.future),
    );
    final banks = [_bank(container), _bankMeal(container)];
    container.read(journeyOptionsProvider.notifier).addLeg(0, leg);
    container.read(mealOptionsProvider.notifier).addIngredient(0, _tofu);
    saved.complete();
    final results = await Future.wait(banks);

    expect(results.map((r) => r?.hasError), [false, false]);
    expect(container.read(journeyOptionsProvider).first, [leg]);
    expect(container.read(mealOptionsProvider).first, [_tofu]);
  });

  test('a second bank during a save is ignored', () async {
    final saved = Completer<void>();
    final container = await _bankContainer(
      _repo(),
      _WorkingActionLog(saved: saved.future),
    );
    final first = _bank(container);
    final second = _bank(container);
    saved.complete();

    expect(await second, isNull);
    expect((await first)?.hasError, isFalse);
  });

  test('a meal is banked under the food category', () async {
    final log = _FailingActionLog(Exception('rejected'));
    final container = await _bankContainer(_repo(), log);

    await _bankMeal(container);

    expect(log.customActions.single!.category, 'food');
    expect(log.uniqueKeys, ['bank:food:tofu>beef']);
  });

  test('a banked action counts once per kind of choice', () async {
    final repo = _repo();
    final log = _FailingActionLog(Exception('rejected'));
    final container = await _bankContainer(repo, log);

    await _bank(container);

    expect(log.uniqueKeys, ['bank:transport:train>plane']);
  });

  test('the bank key ignores order and repeats of ids', () {
    expect(
      bankUniqueKey('food', ['b', 'a', 'b'], ['c']),
      bankUniqueKey('food', ['a', 'b'], ['c']),
    );
    expect(
      bankUniqueKey('food', ['a'], ['c']),
      isNot(bankUniqueKey('transport', ['a'], ['c'])),
    );
  });
}
