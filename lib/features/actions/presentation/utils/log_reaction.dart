import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/app_logger.dart';
import 'package:seed_app/core/utils/helpers.dart';
import 'package:seed_app/features/actions/data/repositories/action_log_repository.dart';
import 'package:seed_app/features/mascot/mascot.dart';
import 'package:seed_app/features/progress/presentation/providers/progress_providers.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';

part 'log_reaction.g.dart';

const _reactionCooldown = Duration(seconds: 10);
const _daysPerWeek = 7;

const Map<MascotGesture, int> _everydayReactions = {
  MascotGesture.nod: 62,
  MascotGesture.giggle: 18,
  MascotGesture.sparkle: 6,
  MascotGesture.smile: 10,
  MascotGesture.wink: 4,
};

/// The share of first logs of a day that get a gesture from the rarer pool.
const double firstLogRareChance = 0.2;

const Map<MascotGesture, int> _rareReactions = {
  MascotGesture.sparkle: 40,
  MascotGesture.rustle: 30,
  MascotGesture.fishDart: 30,
  MascotGesture.sporePuff: 30,
  MascotGesture.wink: 30,
  MascotGesture.pointWink: 30,
};

@visibleForTesting
math.Random logReactionRandom = math.Random();

/// The mascot's last reaction to a log, which holds back the next one.
@Riverpod(keepAlive: true)
class LastLogReaction extends _$LastLogReaction {
  @override
  ({MascotGesture? gesture, DateTime at})? build() => null;

  void remember(MascotGesture? gesture) =>
      state = (gesture: gesture, at: ref.read(clockProvider)());

  bool get isRecent {
    final last = state;
    if (last == null) return false;
    final age = ref.read(clockProvider)().difference(last.at);
    return !age.isNegative && age < _reactionCooldown;
  }
}

/// The size of the mascot before [result] as a share of its size now, or null
/// when the log did not make it grow inside its stage.
double? _grownFrom(WidgetRef ref, ActionLogResult result) {
  final species = ref.read(activeSpeciesProvider);
  final mascot = ref.read(activeMascotProvider).value;
  final level = result.newMascotLevel;
  if (species == null || mascot == null || mascot.mascotLevel != level) {
    return null;
  }
  final before = calculateLevel(mascot.mascotPoints - result.actionLog.points);
  if (species.getStageIndexForLevel(before) !=
      species.getStageIndexForLevel(mascot.mascotLevel)) {
    return null;
  }
  final share =
      species.getGrowthForLevel(before) /
      species.getGrowthForLevel(mascot.mascotLevel);
  return share < 1 ? share : null;
}

/// Shows how the mascot reacts to one log, for its biggest event only.
///
/// Nothing shows for a milestone, which has its own celebration. An ordinary
/// log stays quiet right after another reaction, and with [alwaysCheer] it
/// gets the jump cheer instead.
void showLogReaction(
  BuildContext context,
  WidgetRef ref,
  ActionLogResult result, {
  bool alwaysCheer = false,
  double bottomClearance = 0,
}) {
  final last = ref.read(lastLogReactionProvider.notifier);
  void show({
    MascotGesture? gesture,
    String? text,
    int? streakDays,
    double? growFrom,
  }) {
    final shown = MascotCheer.show(
      context,
      bottomClearance: bottomClearance,
      gesture: gesture,
      text: text,
      growFrom: growFrom,
      streakDays: streakDays,
      hatched: result.hatchedMascotId != null,
    );
    if (shown != null) last.remember(gesture);
  }

  if (result.shouldShowMilestone) return;

  final assetPath = ref.read(activeMascotAssetPathProvider);
  final drawn = assetPath == null ? null : drawnMascotStage(assetPath);
  MascotGesture? pick(Map<MascotGesture, int> pool) {
    if (drawn == null) return null;
    final gesture = pickGesture(
      pool,
      speciesId: drawn.speciesId,
      stage: drawn.stage,
      last: ref.read(lastLogReactionProvider)?.gesture,
      random: logReactionRandom,
    );
    final name = identical(pool, _rareReactions) ? 'rare' : 'everyday';
    appLogger.debug('Log reaction: $name pool gave ${gesture.name}');
    return gesture;
  }

  final l10n = AppLocalizations.of(context);
  final firstLogStreakDays = result.firstLogStreakDays;
  if (result.newMascotLevel case final level?) {
    // A log that passes two levels at once skips the new gesture.
    final evolved = ref.read(activeStageDataProvider)?.level == level;
    final opened = evolved && drawn != null
        ? MascotGesture.openedAt(drawn.speciesId, drawn.stage)
        : null;
    return show(
      gesture: opened ?? MascotGesture.proud,
      text: l10n.levelLabel(level),
      growFrom: _grownFrom(ref, result),
    );
  }
  if (firstLogStreakDays != null &&
      result.isLongestStreak &&
      firstLogStreakDays % _daysPerWeek == 0) {
    return show(
      gesture: pick(_rareReactions) ?? MascotGesture.proud,
      text: l10n.mascotCheerLongestStreak(firstLogStreakDays),
    );
  }
  if (firstLogStreakDays != null) {
    final rare = logReactionRandom.nextDouble() < firstLogRareChance;
    return show(
      streakDays: firstLogStreakDays,
      gesture: rare ? pick(_rareReactions) : null,
    );
  }
  if (result.challengeCompleted) return show(gesture: MascotGesture.nod);
  if (alwaysCheer ||
      result.newGoalCount == ref.read(effectiveDailyGoalTargetProvider)) {
    return show();
  }
  if (last.isRecent) return;

  final gesture = pick(_everydayReactions);
  if (gesture != null) show(gesture: gesture);
}
