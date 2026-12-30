import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/actions/presentation/providers/outbox_providers.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';
import 'package:seed_app/shared/providers/day_change_provider.dart';
import 'package:seed_app/shared/widgets/messages.dart';

const _expiryWarningDays = 3;
const _badgeSize = 10.0;

/// App bar button for the actions saved on this device. It shows while
/// entries logged offline wait or the last sync failed, and a tap
/// retries the sync.
class SyncIconButton extends ConsumerWidget {
  const SyncIconButton({super.key});

  Future<void> _sync(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    await ref.read(actionOutboxProvider.notifier).drain(retryNow: true);
    if (!context.mounted) return;
    final outbox = ref.read(actionOutboxProvider);
    final count = outbox.pending.length;
    // The banner of refused actions already tells the result.
    if (count == 0 && outbox.contents.rejected.isNotEmpty) return;
    final text = switch (()) {
      _ when count == 0 => l10n.offlineSyncDone,
      _ when outbox.failed => l10n.offlineSyncFailed(count),
      _ => l10n.offlineSyncWaiting(count),
    };
    showMessage(messenger, text, problem: count > 0 && outbox.failed);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
      onPressed: outbox.syncing ? null : () => _sync(context, ref),
      tooltip: tooltip,
      icon: const Badge(smallSize: _badgeSize, child: Icon(Icons.sync)),
    );
  }
}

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
