import 'dart:async';

import 'package:flutter/material.dart';

import 'package:seed_app/core/l10n/generated/app_localizations.dart';

// The level that each messenger's waiting or visible level message shows.
final _levels = Expando<ValueNotifier<int>>();

/// Says that the user reached [level]. A level message that still waits or
/// shows changes to [level], so quick logs do not queue one each.
void showLevelReached(BuildContext context, int level) {
  final messenger = ScaffoldMessenger.of(context);
  final open = _levels[messenger];
  if (open != null) {
    open.value = level;
    return;
  }
  final shown = _levels[messenger] = ValueNotifier(level);
  unawaited(
    messenger
        .showSnackBar(
          SnackBar(
            content: ValueListenableBuilder(
              valueListenable: shown,
              builder: (context, level, _) =>
                  Text(AppLocalizations.of(context).levelReached(level)),
            ),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Theme.of(context).colorScheme.primary,
          ),
        )
        .closed
        .whenComplete(() {
          if (_levels[messenger] == shown) _levels[messenger] = null;
        }),
  );
}

/// Clears [messenger]'s messages. Use it instead of `clearSnackBars`, which
/// never completes the `closed` future of a queued level message.
void clearMessages(ScaffoldMessengerState messenger) {
  messenger.clearSnackBars();
  _levels[messenger] = null;
}
