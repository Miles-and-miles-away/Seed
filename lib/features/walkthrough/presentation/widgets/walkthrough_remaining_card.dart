import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/core/theme/text_styles.dart';

import '../providers/walkthrough_providers.dart';
import '../walkthrough_items.dart';

const _iconSize = 18.0;

/// The checklist entries still to find, with a found count. Takes no space
/// while nothing is pending: before the intro, after a skip, or when done.
class WalkthroughRemainingCard extends ConsumerWidget {
  const WalkthroughRemainingCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checklist = WalkthroughItem.checklist;
    final remaining = [
      for (final item in checklist)
        if (ref.watch(walkthroughPendingProvider(item))) item,
    ];
    if (remaining.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final found = checklist.length - remaining.length;
    final iconColor = readableTextColor(
      AppColors.gold,
      theme.brightness,
      large: true,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: spacingMd),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(spacingLg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.walkthroughChecklistTitle.toUpperCase(),
                      style: theme.overline,
                    ),
                  ),
                  const SizedBox(width: spacingSm),
                  Text('$found/${checklist.length}', style: theme.overline),
                ],
              ),
              const SizedBox(height: spacingXs),
              for (final item in remaining)
                Padding(
                  padding: const EdgeInsets.only(top: spacingXs),
                  child: Row(
                    children: [
                      Icon(
                        Icons.radio_button_unchecked,
                        size: _iconSize,
                        color: iconColor,
                      ),
                      const SizedBox(width: spacingSm),
                      Expanded(
                        child: Text(
                          item.label(l10n),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
