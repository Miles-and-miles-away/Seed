import 'package:flutter/material.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/external_link.dart';
import 'package:seed_app/features/eco_dex/data/models/eco_dex_entry_model.dart';
import 'package:seed_app/features/eco_dex/presentation/widgets/eco_dex_entry_image.dart';
import 'package:seed_app/shared/widgets/balanced_text.dart';
import 'package:seed_app/shared/widgets/messages.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

const double _sheetImageSize = 160;

/// Bottom sheet showing a discovered entry's full details.
class EcoDexEntrySheet extends StatelessWidget {
  const EcoDexEntrySheet({
    required this.entry,
    required this.locale,
    super.key,
  });

  final EcoDexEntry entry;
  final String locale;

  /// Opens the sheet with the standard modal configuration.
  static Future<void> show(
    BuildContext context, {
    required EcoDexEntry entry,
    required String locale,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: sheetShape,
      builder: (_) => SheetMessages(
        child: EcoDexEntrySheet(entry: entry, locale: locale),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        spacingXxl,
        spacingSm,
        spacingXxl,
        spacingXxxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Entry artwork
          Center(
            child: EcoDexEntryImage(
              iconName: entry.iconName,
              size: _sheetImageSize,
            ),
          ),
          const SizedBox(height: spacingXl),

          // Title
          SizedBox(
            width: double.infinity,
            child: Text(
              entry.name(locale),
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: spacingXs),

          // How it was discovered
          SizedBox(
            width: double.infinity,
            child: BalancedText(
              l10n.ecoDexAchievement(entry.hint(locale)),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: spacingLg),

          // Fact
          PhraseText(
            entry.fact(locale),
            minLineWidth: phraseNarrowestScreenWidth - 2 * spacingXxl,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
          ),
          const SizedBox(height: spacingLg),

          // Source
          if (entry.sourceUrl.isNotEmpty)
            TextButton(
              onPressed: () => _openSource(context),
              // Inside the button, so the flag merges into its node.
              child: Semantics(
                link: true,
                child: Text(
                  '${l10n.ecoDexViewSource} $externalLinkChar',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openSource(BuildContext context) =>
      openExternalUrl(context, entry.sourceUrl);
}
