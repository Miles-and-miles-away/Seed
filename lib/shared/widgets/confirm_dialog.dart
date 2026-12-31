import 'package:flutter/material.dart';

import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

/// Cancel / confirm prompt. Resolves true only when [confirmLabel] is
/// tapped; dismissing the barrier counts as cancel. An [alternative] is
/// another way out, which also cancels.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String message,
  required String confirmLabel,
  String? title,
  bool destructive = false,
  ({String label, VoidCallback onPressed})? alternative,
}) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: title == null
          ? null
          : PhraseText(title, minLineWidth: phraseDialogMinLineWidth),
      content: PhraseText(message, minLineWidth: phraseDialogMinLineWidth),
      actions: [
        if (alternative != null)
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
              alternative.onPressed();
            },
            child: Text(alternative.label),
          ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(l10n.buttonCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: Theme.of(dialogContext).colorScheme.error,
                )
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
