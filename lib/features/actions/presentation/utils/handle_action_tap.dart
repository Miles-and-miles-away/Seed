import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/app/app_bottom_nav.dart';
import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/haptics.dart';
import 'package:seed_app/core/utils/log_error_message.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/domain/enums/action_category.dart';
import 'package:seed_app/features/eco_dex/eco_dex.dart';
import 'package:seed_app/features/mascot/mascot.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/shared/widgets/balanced_text.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';
import 'package:seed_app/shared/widgets/level_message.dart';
import '../providers/actions_providers.dart';
import '../widgets/action_log_confirmation_dialog.dart';
import '../widgets/learn_only_info_dialog.dart';
import '../widgets/points_animation_overlay.dart';
import 'log_reaction.dart';

const _maxLogWait = Duration(seconds: 30);

// One waiting message for each messenger, shared by every log in flight.
final _waiting =
    Expando<ScaffoldFeatureController<SnackBar, SnackBarClosedReason>>();

// The egg reset message of each messenger, until it closes.
final _eggReset =
    Expando<ScaffoldFeatureController<SnackBar, SnackBarClosedReason>>();

/// Tells the user that a missed day started the egg's count again.
void showEggResetMessage(
  ScaffoldMessengerState messenger,
  AppLocalizations l10n,
) {
  final shown = _eggReset[messenger] = messenger.showSnackBar(
    SnackBar(
      content: Text(l10n.eggStreakResetMessage),
      behavior: SnackBarBehavior.floating,
    ),
  );
  unawaited(
    shown.closed.whenComplete(() {
      if (_eggReset[messenger] == shown) _eggReset[messenger] = null;
    }),
  );
}

/// Logs [action], with a message while it waits for the log before it.
Future<ActionLogResult?> logActionWithWaitMessage(
  BuildContext context,
  WidgetRef ref,
  ActionModel action, {
  required String languageCode,
  String? note,
  bool countsAsUnique = true,
}) async {
  final notifier = ref.read(actionLogProvider.notifier);
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context);
  var eggResetCleared = false;
  if (_waiting[messenger] == null && notifier.isBusy) {
    // Unlike the other messages, the egg reset is still news after the wait.
    eggResetCleared = _eggReset[messenger] != null;
    _eggReset[messenger] = null;
    // Emptied first: a queued message would show after the wait is over.
    clearMessages(messenger);
    messenger.removeCurrentSnackBar();
    final waiting = _waiting[messenger] = messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.actionLogging),
        behavior: SnackBarBehavior.floating,
        duration: _maxLogWait,
      ),
    );
    unawaited(
      waiting.closed.whenComplete(() {
        if (_waiting[messenger] == waiting) _waiting[messenger] = null;
      }),
    );
  }

  final result = await notifier.logAction(
    action,
    note: note,
    languageCode: languageCode,
    countsAsUnique: countsAsUnique,
  );
  if (result != null) hapticLight();
  if (!notifier.isBusy && messenger.mounted) {
    _waiting[messenger]?.close();
    _waiting[messenger] = null;
  }
  if (eggResetCleared && _eggReset[messenger] == null && messenger.mounted) {
    showEggResetMessage(messenger, l10n);
  }
  return result;
}

/// [logged], with a line for a log that waits on this device.
String withLogNews(
  AppLocalizations l10n,
  String logged,
  ActionLogResult? result,
) => [
  logged,
  if (result?.queuedOffline ?? false) l10n.actionSavedOffline,
].join('\n');

/// Reports the rest of [result] once its celebrations close: the mascot's
/// reaction, a golden drop, a new level, and a completed daily challenge. With
/// [alwaysCheer] a log without a larger event gets the jump cheer. A
/// celebration covers the message of the log, [celebrated] being one that
/// already closed, so the line for a log that waits on this device then shows
/// again.
Future<void> reportLogNews(
  BuildContext context,
  WidgetRef ref,
  ActionLogResult result, {
  bool alwaysCheer = false,
  bool celebrated = false,
  double bottomClearance = 0,
}) async {
  // The shell queues this log's celebrations at a frame's end.
  await WidgetsBinding.instance.endOfFrame;
  if (!context.mounted) return;
  final covered = celebrated || celebrationsPending(context).value > 0;
  await celebrationsDone(context);
  if (!context.mounted) return;

  showLogReaction(
    context,
    ref,
    result,
    alwaysCheer: alwaysCheer,
    bottomClearance: bottomClearance,
  );

  if (covered && result.queuedOffline) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).actionSavedOffline),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Theme.of(context).colorScheme.primary,
      ),
    );
  }

  if (result.goldenDrop) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).gardenGoldenNews),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Theme.of(context).colorScheme.primary,
      ),
    );
  }

  if (result.newLevel case final level?) showLevelReached(context, level);

  if (!result.challengeCompleted) return;
  _showChallengeCompleted(context);
  if (ref.read(mascotCelebrationPendingProvider)) return;
  unawaited(ref.read(settingsProvider.notifier).confirmDailyReminder());
}

/// Says that the daily challenge is complete and offers its eco-fact.
void _showChallengeCompleted(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  final colorScheme = Theme.of(context).colorScheme;
  // The message outlives the screen that shows it.
  final router = GoRouter.of(context);
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(
    SnackBar(
      // A SnackBarAction this wide would squeeze the text to 60% width.
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BalancedText(
            l10n.challengeCompletedSnackbar,
            textAlign: TextAlign.center,
            style: TextStyle(color: colorScheme.onPrimary),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: colorScheme.onPrimary),
            onPressed: () {
              messenger.hideCurrentSnackBar();
              router.go(appRoutes.dailyFact);
            },
            child: Text(l10n.challengeSeeFact, textAlign: TextAlign.center),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(
        spacingLg,
        spacingMd,
        spacingLg,
        spacingXs,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: borderRadiusMd),
      backgroundColor: colorScheme.primary,
    ),
  );
}

/// Handles tapping an action card: shows the appropriate
/// dialog and logs the action if confirmed.
Future<void> handleActionTap(
  BuildContext context,
  WidgetRef ref, {
  required ActionModel action,
  required String languageCode,
}) async {
  if (action.isLearnOnly) {
    await LearnOnlyInfoDialog.show(
      context,
      action: action,
      languageCode: languageCode,
    );
    return;
  }

  final result = await ActionLogConfirmationDialog.show(
    context,
    action: action,
    languageCode: languageCode,
  );

  if (result == null || !result.confirmed) return;
  if (!context.mounted) return;

  await _logAndReport(
    context,
    ref,
    action: action,
    note: result.note,
    languageCode: languageCode,
  );
}

Future<void> _logAndReport(
  BuildContext context,
  WidgetRef ref, {
  required ActionModel action,
  required String? note,
  required String languageCode,
}) async {
  // The notifier drops a repeat of a log still waiting or in flight.
  if (ref.read(actionLogProvider.notifier).isPending(action.id)) return;

  final logResult = await logActionWithWaitMessage(
    context,
    ref,
    action,
    note: note,
    languageCode: languageCode,
  );

  if (!context.mounted) return;

  if (logResult != null) {
    final category = ActionCategory.fromString(action.category);

    PointsAnimationOverlay.show(
      context,
      points: action.points,
      color: category?.color,
    );

    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          withLogNews(l10n, l10n.actionLogged(action.points), logResult),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Theme.of(context).colorScheme.primary,
      ),
    );

    final unlocked = await discoverAndCelebrateEcoDex(
      context,
      ref,
      minActionsCount: logResult.newTotalActionsCount,
    );
    if (!context.mounted) return;
    await reportLogNews(
      context,
      ref,
      logResult,
      celebrated: unlocked.isNotEmpty,
      bottomClearance: appBottomNavHeight(context),
    );
  } else {
    final logState = ref.read(actionLogProvider);
    // Null result with no error means this action is already being
    // logged -- nothing to report.
    if (logState.isLoading || !logState.hasError) return;

    final messenger = ScaffoldMessenger.of(context);
    final message = logErrorMessage(context, logState.error);
    final errorColor = Theme.of(context).colorScheme.error;
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: errorColor,
        persist: false,
        action: isOfflineError(logState.error)
            ? SnackBarAction(
                label: AppLocalizations.of(context).buttonRetry,
                textColor: Theme.of(context).colorScheme.onError,
                onPressed: () {
                  // Retry needs its screen, so repeat that nothing was saved.
                  if (!context.mounted) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(message),
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: errorColor,
                      ),
                    );
                    return;
                  }
                  unawaited(
                    _logAndReport(
                      context,
                      ref,
                      action: action,
                      note: note,
                      languageCode: languageCode,
                    ),
                  );
                },
              )
            : null,
      ),
    );
  }
}
