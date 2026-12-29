import 'package:flutter/material.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';

import '../walkthrough_items.dart';

const _iconSize = 20.0;

/// One item still to find.
class WalkthroughChecklistRow extends StatelessWidget {
  const WalkthroughChecklistRow({
    required this.item,
    required this.iconColor,
    this.textColor,
    super.key,
  });

  final WalkthroughItem item;
  final Color iconColor;
  final Color? textColor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: spacingXs),
    child: Row(
      children: [
        Icon(Icons.radio_button_unchecked, size: _iconSize, color: iconColor),
        const SizedBox(width: spacingSm),
        Expanded(
          child: Text(
            item.label(AppLocalizations.of(context)),
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: textColor),
          ),
        ),
      ],
    ),
  );
}
