import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/actions/presentation/providers/outbox_providers.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';
import 'package:seed_app/shared/providers/day_change_provider.dart';

const _expiryWarningDays = 3;

/// Tells the user about the actions saved on this device: refused ones,
/// ones close to the age limit, a sync in progress, a failed sync, or
/// ones waiting.
class OfflineOutboxBanner extends ConsumerWidget {
  const OfflineOutboxBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final outbox = ref.watch(actionOutboxProvider);
    ref.watch(dayChangeProvider);
    final pending = outbox.pending;
    final rejected = outbox.unseenRejected;
    if (rejected == 0 && pending.isEmpty) return const SizedBox.shrink();
    final expiry = _expiry(pending, ref.read(clockProvider)());

    final (IconData icon, String text, bool error) = switch (()) {
      _ when rejected > 0 => (
        Icons.error_outline,
        l10n.offlineBannerRejected(rejected),
        true,
      ),
      _ when outbox.syncing => (
        Icons.sync,
        l10n.offlineBannerSyncing(pending.length),
        false,
      ),
      _ when expiry != null => (
        Icons.schedule,
        l10n.offlineBannerExpiry(expiry.days, expiry.count),
        true,
      ),
      _ when outbox.failed => (
        Icons.sync_problem,
        l10n.offlineBannerFailed(pending.length),
        false,
      ),
      _ => (Icons.cloud_off, l10n.offlineBannerWaiting(pending.length), false),
    };
    final foreground = error
        ? colorScheme.onErrorContainer
        : colorScheme.onSecondaryContainer;
    return Padding(
      padding: const EdgeInsets.only(bottom: spacingMd),
      child: Card(
        color: error
            ? colorScheme.errorContainer
            : colorScheme.secondaryContainer,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: spacingLg,
            vertical: spacingSm,
          ),
          child: Row(
            children: [
              Icon(icon, color: foreground),
              const SizedBox(width: spacingMd),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(text, style: TextStyle(color: foreground)),
                ),
              ),
              if (rejected > 0)
                IconButton(
                  icon: const Icon(Icons.close),
                  color: foreground,
                  tooltip: l10n.buttonClose,
                  onPressed: () => ref
                      .read(actionOutboxProvider.notifier)
                      .acknowledgeRejected(),
                ),
            ],
          ),
        ),
      ),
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
