import 'package:flutter/foundation.dart' show protected;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/utils/log_error_message.dart';
import 'package:seed_app/features/actions/domain/enums/action_category.dart';
import 'package:seed_app/features/actions/presentation/providers/actions_providers.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/shared/domain/carbon_comparison.dart';
import 'package:seed_app/shared/models/custom_action_model.dart';
import 'package:seed_app/shared/providers/custom_action_providers.dart';

/// Banks [co2Grams] of avoided emissions under [name] as a real action
/// (Phase 8.6 transport, 8.12 food): logs it with its custom-action
/// template through the standard action log (points/streak/mascot/daily
/// summary all handled there). The template travels with the log.
///
/// The only cap is [AppConstants.maxBankCo2Grams], the rules' per-write
/// limit, checked before any write. Users are isolated (no
/// leaderboards), so self-reported inflation only affects their own
/// stats (scoring design decision).
///
/// The calling notifier must be keepAlive, so a user who leaves the
/// calculator mid-write still gets the action logged.
///
/// Returns the resulting state, or null when the calling notifier was
/// disposed mid-flight; a null return must not be written to `state`.
Future<AsyncValue<void>?> bankChoice(
  Ref ref, {
  required String name,
  required int co2Grams,
  required String category,
  required List<String> relatedSdgs,
  required Iterable<String> chosenIds,
  required Iterable<String> baselineIds,
}) async {
  final result = await AsyncValue.guard(() async {
    if (co2Grams > AppConstants.maxBankCo2Grams) {
      throw const SavingTooLargeException();
    }
    final repository = ref.read(customActionRepositoryProvider);
    final draft = CustomAction(
      id: '',
      name: _fitName(name),
      co2Grams: co2Grams,
      points: choicePoints(co2Grams),
      category: category,
      relatedSdgs: relatedSdgs,
    );
    final template = draft.copyWith(id: repository.stableId(draft));
    final logged = await ref
        .read(actionLogProvider.notifier)
        .logAction(
          template.toActionModel(),
          languageCode: ref.read(userLanguageCodeProvider),
          uniqueKey: bankUniqueKey(category, chosenIds, baselineIds),
          customAction: template,
        );
    if (logged == null) _throwLogFailure(ref.read(actionLogProvider));
  });

  return ref.mounted ? result : null;
}

/// A calculator's notifier that banks the option the user chose. Its
/// provider must be keepAlive, see [bankChoice].
mixin ChoiceLogger on AnyNotifier<AsyncValue<void>, AsyncValue<void>> {
  @protected
  ActionCategory get category;

  /// The SDGs a lower-carbon choice contributes to.
  @protected
  List<String> get relatedSdgs;

  /// The calculator's current options.
  @protected
  Object readOptions();

  @protected
  void clearOptions();

  /// Banks [co2Grams] of avoided emissions under [name]. Returns the
  /// outcome, or null when nothing was attempted (a log already in
  /// flight, no user).
  Future<AsyncValue<void>?> logChoice({
    required String name,
    required int co2Grams,
    required Iterable<String> chosenIds,
    required Iterable<String> baselineIds,
  }) async {
    if (state.isLoading) return null;
    if (ref.read(userIdProvider) == null) return null;
    state = const AsyncValue.loading();

    final banked = readOptions();
    final result = await bankChoice(
      ref,
      name: name,
      co2Grams: co2Grams,
      category: category.name,
      relatedSdgs: relatedSdgs,
      chosenIds: chosenIds,
      baselineIds: baselineIds,
    );
    if (result == null) return null;
    // Here, not on the screen: the user may have left or edited it mid-write.
    if (!result.hasError && identical(readOptions(), banked)) clearOptions();
    state = result;
    return result;
  }
}

/// [name] cut to the rules' cap with an ellipsis, keeping surrogate pairs.
String _fitName(String name) {
  const max = AppConstants.maxCustomActionNameLength;
  if (name.length <= max) return name;
  var end = max - 1;
  final last = name.codeUnitAt(end - 1);
  if (last >= 0xD800 && last <= 0xDBFF) end -= 1;
  return '${name.substring(0, end)}\u2026';
}

/// One unique-action id per kind of choice (category and the mode or
/// food ids on each side), so repeat banks of one kind count once.
String bankUniqueKey(
  String category,
  Iterable<String> chosenIds,
  Iterable<String> baselineIds,
) {
  String ids(Iterable<String> v) => (v.toSet().toList()..sort()).join('+');
  return 'bank:$category:${ids(chosenIds)}>${ids(baselineIds)}';
}

/// Rethrows the action-log failure so the UI can tell offline and rate
/// limits apart from other errors.
Never _throwLogFailure(AsyncValue<ActionLogResult?> logState) {
  final error = logState.error;
  if (error == null) throw StateError('Action log was not written');
  Error.throwWithStackTrace(error, logState.stackTrace ?? StackTrace.current);
}
