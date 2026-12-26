import 'package:flutter/material.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

/// Centred icon and message for a screen or list that has no data yet.
/// With [art] that takes the place of the icon.
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.icon,
    required this.message,
    this.art,
    super.key,
  });

  final IconData icon;
  final String message;
  final Widget? art;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(spacingXxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            art ?? Icon(icon, size: spacingHuge, color: color),
            const SizedBox(height: spacingMd),
            PhraseText(
              message,
              style: theme.textTheme.bodyLarge?.copyWith(color: color),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
