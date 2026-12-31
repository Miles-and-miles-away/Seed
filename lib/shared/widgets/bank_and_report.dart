import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/haptics.dart';
import 'package:seed_app/core/utils/log_error_message.dart';
import 'package:seed_app/shared/widgets/messages.dart';

/// Runs [log] and reports the outcome on [context]'s messenger: on
/// success [successMessage] then [onSuccess], otherwise the matching
/// error. A null outcome means nothing was attempted, so nothing is
/// shown. Nothing touches the tree once [context] is unmounted.
Future<void> bankAndReport(
  BuildContext context, {
  required Future<AsyncValue<void>?> Function() log,
  required String Function() successMessage,
  required VoidCallback onSuccess,
}) async {
  // A stale Retry would bank the same saving again.
  final messenger = ScaffoldMessenger.of(context);
  clearMessages(messenger);
  final result = await log();
  if (result != null && !result.hasError) hapticLight();
  if (result == null || !context.mounted) return;
  if (result.hasError) {
    final message = logErrorMessage(context, result.error);
    showMessage(
      messenger,
      message,
      problem: true,
      action: isOfflineError(result.error)
          ? (
              label: AppLocalizations.of(context).buttonRetry,
              onPressed: () {
                // Retry needs its screen, so repeat that nothing was saved.
                if (!context.mounted) {
                  showMessage(messenger, message, problem: true);
                  return;
                }
                unawaited(
                  bankAndReport(
                    context,
                    log: log,
                    successMessage: successMessage,
                    onSuccess: onSuccess,
                  ),
                );
              },
            )
          : null,
    );
  } else {
    showMessage(messenger, successMessage());
    onSuccess();
  }
}
