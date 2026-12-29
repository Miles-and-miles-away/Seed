import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/app_logger.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/presentation/providers/outbox_providers.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';
import 'package:seed_app/shared/providers/day_change_provider.dart';
import 'package:seed_app/shared/widgets/messages.dart';

const _expiryWarningDays = 3;
const _badgeSize = 10.0;
const _maxListedRejections = 2;

/// App bar button for the actions saved on this device. It shows while
/// entries logged offline wait or the last sync failed, and a tap
/// retries the sync.
/// Refused or expired entries are reported once in a snackbar.
class SyncIconButton extends ConsumerStatefulWidget {
  const SyncIconButton({super.key});

  @override
  ConsumerState<SyncIconButton> createState() => _SyncIconButtonState();
}

class _SyncIconButtonState extends ConsumerState<SyncIconButton> {
  final _reported = <String>{};

  @override
  void initState() {
    super.initState();
    ref.listenManual(
      actionOutboxProvider.select((s) => s.contents.rejected.length),
      (_, count) {
        if (count > 0) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _reportRejected(),
          );
        }
      },
      fireImmediately: true,
    );
  }

  void _reportRejected() {
    if (!mounted) return;
    final rejected = [
      for (final e in ref.read(actionOutboxProvider).contents.rejected)
        if (_reported.add(e.logId)) e,
    ];
    if (rejected.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    final outbox = ref.read(actionOutboxProvider.notifier);
    final shown = showMessage(
      ScaffoldMessenger.of(context),
      [
        l10n.offlineSyncRejected(rejected.length),
        for (final e in rejected.take(_maxListedRejections))
          l10n.offlineSyncRejectedItem(
            e.action.name(l10n.localeName),
            _reasonText(l10n, e.reason),
          ),
        if (rejected.length > _maxListedRejections)
          l10n.offlineSyncRejectedMore(rejected.length - _maxListedRejections),
      ].join('\n'),
      problem: true,
      lasting: true,
    );
    unawaited(
      _acknowledgeAfter(shown.closed, outbox, {
        for (final e in rejected) e.logId,
      }),
    );
  }

  /// Keeps the entries until the message closes, and reports them again when
  /// another message cleared it or the app died first.
  Future<void> _acknowledgeAfter(
    Future<SnackBarClosedReason> closed,
    ActionOutbox outbox,
    Set<String> ids,
  ) async {
    final reason = await closed;
    if (reason == SnackBarClosedReason.hide ||
        reason == SnackBarClosedReason.remove) {
      _reported.removeAll(ids);
      _reportRejected();
      return;
    }
    try {
      await outbox.acknowledgeRejected(ids);
    } on Object catch (e) {
      appLogger.warning('Outbox: could not drop the reported entries: $e');
    }
  }

  Future<void> _sync() async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    final reports = _reported.length;
    await ref.read(actionOutboxProvider.notifier).drain(retryNow: true);
    if (!mounted) return;
    final outbox = ref.read(actionOutboxProvider);
    final count = outbox.pending.length;
    // The lost-log snackbar already reports an outbox the server refused.
    if (count == 0 &&
        (_reported.length > reports || outbox.contents.rejected.isNotEmpty)) {
      return;
    }
    final text = switch (()) {
      _ when count == 0 => l10n.offlineSyncDone,
      _ when outbox.failed => l10n.offlineSyncFailed(count),
      _ => l10n.offlineSyncWaiting(count),
    };
    showMessage(messenger, text, problem: count > 0 && outbox.failed);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final outbox = ref.watch(actionOutboxProvider);
    ref.watch(dayChangeProvider);
    final pending = outbox.pending;
    if (!outbox.showsWaiting) return const SizedBox.shrink();
    final expiry = _expiry(pending, ref.read(clockProvider)());

    final tooltip = switch (()) {
      _ when outbox.syncing => l10n.offlineSyncSyncing(pending.length),
      _ when expiry != null => l10n.offlineSyncExpiry(
        expiry.days,
        expiry.count,
      ),
      _ when outbox.failed => l10n.offlineSyncRetry,
      _ => l10n.offlineSyncWaiting(pending.length),
    };
    return IconButton(
      onPressed: outbox.syncing ? null : _sync,
      tooltip: tooltip,
      icon: const Badge(smallSize: _badgeSize, child: Icon(Icons.sync)),
    );
  }
}

String _reasonText(AppLocalizations l10n, String? reason) => switch (reason) {
  'expired' => l10n.offlineSyncReasonExpired(AppConstants.maxOfflineLogAgeDays),
  'mismatch' => l10n.offlineSyncReasonMismatch,
  'summary-limit' => l10n.offlineSyncReasonLimit,
  _ => l10n.offlineSyncReasonOther,
};

/// The days left before the oldest waiting entries pass the age limit,
/// and how many entries that is; null while no entry is close.
({int days, int count})? _expiry(List<OutboxEntry> pending, DateTime now) {
  int daysLeft(OutboxEntry e) {
    final left = e.loggedAt
        .add(const Duration(days: AppConstants.maxOfflineLogAgeDays))
        .difference(now);
    return (left.inMinutes / Duration.minutesPerDay).ceil();
  }

  if (pending.isEmpty) return null;
  final days = daysLeft(pending.first);
  if (days > _expiryWarningDays || days < 1) return null;
  return (days: days, count: pending.where((e) => daysLeft(e) <= days).length);
}
