import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/features/explore/presentation/explore_entries.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

const _discRadius = 24.0;
const _iconSize = 24.0;

/// White clears 3:1 on a disc up to this luminance.
const _whiteIconMaxLuminance = 0.3;

/// Title and subtitle width at 320pt, beside the disc and the chevron.
const _rowMinLineWidth =
    phraseNarrowestScreenWidth -
    5 * spacingLg -
    spacingSm -
    2 * _discRadius -
    _iconSize;

/// The same in a stacked tile that shares its row with another.
const _stackedMinLineWidth =
    (phraseNarrowestScreenWidth - 2 * spacingLg - spacingSm) / 2 -
    2 * spacingMd;

/// The same at large text, where a stacked tile has the whole width.
const _largeTextMinLineWidth =
    phraseNarrowestScreenWidth - 2 * spacingLg - 2 * spacingMd;

/// One Explore destination: a titled, described tile that pushes its route.
class ExploreTile extends StatelessWidget {
  const ExploreTile({
    required this.entry,
    this.subtitle,
    this.trailingIcon,
    this.picture,
    this.stacked = false,
    super.key,
  });

  final ExploreEntry entry;

  /// Replaces the entry's own subtitle, for a state such as locked.
  final String? subtitle;

  /// Replaces the chevron of a row. A stacked tile has no chevron.
  final IconData? trailingIcon;

  /// Replaces the disc, on a gradient that sets the tile apart.
  final Widget? picture;

  /// Puts the disc above the text. Large text always does.
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final large = isLargeText(context);
    final stacked = this.stacked || large;
    final minLineWidth = large
        ? _largeTextMinLineWidth
        : stacked
        ? _stackedMinLineWidth
        : _rowMinLineWidth;
    final trailingIcon =
        this.trailingIcon ?? (stacked ? null : Icons.chevron_right);

    Color tint(double opacity) => Color.alphaBlend(
      entry.color.withValues(alpha: opacity),
      scheme.surface,
    );

    final leading = ExcludeSemantics(
      child:
          picture ??
          CircleAvatar(
            radius: _discRadius,
            backgroundColor: entry.color,
            child: Icon(
              entry.icon,
              color: entry.color.computeLuminance() <= _whiteIconMaxLuminance
                  ? Colors.white
                  : AppColors.neutral900,
            ),
          ),
    );
    final trailing = trailingIcon == null
        ? null
        : Icon(trailingIcon, size: _iconSize, color: scheme.onSurfaceVariant);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        PhraseText(
          entry.title(l10n),
          minLineWidth: minLineWidth,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        PhraseText(
          subtitle ?? entry.subtitle(l10n),
          minLineWidth: minLineWidth,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );

    return Card(
      margin: EdgeInsets.zero,
      color: tint(opacityLight),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: picture == null
            ? null
            : BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [tint(opacityLight), tint(opacityMedium)],
                ),
              ),
        child: InkWell(
          onTap: () => context.push(entry.route),
          child: Semantics(
            button: true,
            child: Padding(
              padding: stacked
                  ? const EdgeInsets.all(spacingMd)
                  : EdgeInsets.symmetric(
                      horizontal: spacingLg,
                      vertical: picture == null ? spacingMd : spacingSm,
                    ),
              child: stacked
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: spacingMd,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [leading, ?trailing],
                        ),
                        words,
                      ],
                    )
                  : Row(
                      children: [
                        leading,
                        const SizedBox(width: spacingLg),
                        Expanded(child: words),
                        const SizedBox(width: spacingSm),
                        ?trailing,
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
