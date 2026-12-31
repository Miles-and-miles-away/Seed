import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/app_logger.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/presentation/providers/outbox_providers.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

const _maxListed = 2;
const _maxTextShare = 0.5;

/// Names the offline actions that expired or that the server refused, until
/// the user closes it. Part of the page, so it holds back no message.
class RefusedActionsBanner extends ConsumerWidget {
  const RefusedActionsBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final refused = ref.watch(
      actionOutboxProvider.select((s) => s.contents.rejected),
    );
    if (refused.isEmpty) return const SizedBox.shrink();

    Future<void> close() async {
      try {
        await ref.read(actionOutboxProvider.notifier).acknowledgeRejected({
          for (final e in refused) e.logId,
        });
      } on Object catch (e) {
        appLogger.warning('Outbox: could not drop the reported entries: $e');
      }
    }

    return Semantics(
      container: true,
      liveRegion: true,
      child: MaterialBanner(
        padding: const EdgeInsets.fromLTRB(spacingLg, spacingMd, spacingLg, 0),
        forceActionsBelow: true,
        // The banner is pinned, so a long name must not push the button away.
        content: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * _maxTextShare,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final line in [
                  l10n.offlineSyncRejected(refused.length),
                  for (final e in refused.take(_maxListed))
                    l10n.offlineSyncRejectedItem(
                      e.action.name(l10n.localeName),
                      _reasonText(l10n, e.reason),
                    ),
                  if (refused.length > _maxListed)
                    l10n.offlineSyncRejectedMore(refused.length - _maxListed),
                ])
                  PhraseText(
                    line,
                    minLineWidth: phraseNarrowestScreenWidth - 2 * spacingLg,
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => unawaited(close()),
            child: Text(l10n.buttonClose),
          ),
        ],
      ),
    );
  }
}

String _reasonText(AppLocalizations l10n, String? reason) => switch (reason) {
  'expired' => l10n.offlineSyncReasonExpired(AppConstants.maxOfflineLogAgeDays),
  'mismatch' => l10n.offlineSyncReasonMismatch,
  'summary-limit' => l10n.offlineSyncReasonLimit,
  _ => l10n.offlineSyncReasonOther,
};
