import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/features/actions/data/models/action_model.dart';
import 'package:seed_app/features/actions/domain/constants/action_icons.dart';
import 'package:seed_app/features/actions/domain/enums/action_category.dart';
import 'package:seed_app/features/actions/presentation/providers/actions_providers.dart';
import 'package:seed_app/features/actions/presentation/widgets/sdg_badge.dart';
import 'package:seed_app/features/sdg/data/sdg_data.dart';
import 'package:seed_app/features/sdg/presentation/providers/sdg_providers.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/features/settings/presentation/widgets/action_reminder_sheet.dart';
import 'package:seed_app/shared/providers/notification_providers.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

/// Tiles per row in the Action log grid.
const actionGridColumns = 2;

/// Tile title width at 320pt, one grid cell less chrome: the phrase default.
const actionTileTitleWidth =
    (phraseNarrowestScreenWidth -
            2 * spacingLg -
            (actionGridColumns - 1) * spacingMd) /
        actionGridColumns -
    2 * (cardMargin + spacingLg);

/// The shared grid-tile look for anything logged from the Action log:
/// accent bar, icon, title and a small badge. Kept generic so entries
/// that are not library actions (the carbon calculators) match exactly.
class ActionTile extends StatelessWidget {
  const ActionTile({
    required this.accentColor,
    required this.contentColor,
    required this.icon,
    required this.title,
    required this.badgeLabel,
    required this.onTap,
    this.badgeIcon,
    this.footer,
    this.titleLocale,
    this.highlighted = false,
    this.cornerAction,
    super.key,
  });

  final Color accentColor;
  final Color contentColor;
  final IconData icon;
  final String title;
  final String badgeLabel;
  final IconData? badgeIcon;
  final Widget? footer;
  final VoidCallback onTap;

  /// The title's language when it can differ from the app locale.
  final Locale? titleLocale;

  /// Rings the tile as the daily challenge's action.
  final bool highlighted;

  /// A small button over the tile's top-right corner.
  final Widget? cornerAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: highlighted
          ? RoundedRectangleBorder(
              side: BorderSide(
                color: theme.colorScheme.tertiary,
                width: ringWidth,
              ),
              borderRadius: borderRadiusLg,
            )
          : null,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Semantics(
            hint: highlighted
                ? AppLocalizations.of(context).challengeOverline
                : null,
            child: InkWell(
              onTap: onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The ring paints over the card's edge, so drop the bar below it.
                  if (highlighted) const SizedBox(height: ringWidth),
                  Container(height: 4, color: accentColor),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(spacingLg),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(icon, size: 36, color: contentColor),
                          const SizedBox(height: spacingSm),
                          PhraseText(
                            title,
                            locale: titleLocale,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: spacingXs),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: spacingSm,
                              vertical: spacingXs,
                            ),
                            decoration: BoxDecoration(
                              color: contentColor.withValues(
                                alpha: opacityFaint,
                              ),
                              borderRadius: borderRadiusMd,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (badgeIcon != null) ...[
                                  Icon(
                                    badgeIcon,
                                    size: 12,
                                    color: contentColor,
                                  ),
                                  const SizedBox(width: spacingXs),
                                ],
                                Flexible(
                                  child: Text(
                                    badgeLabel,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      // Darkened: the raw category colour on
                                      // a tint of itself is about 1.5:1, so
                                      // the label washed out. The accent bar
                                      // and the icon keep the colour as it is.
                                      color: readableTextColor(
                                        contentColor,
                                        theme.brightness,
                                      ),
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (footer != null) ...[
                            const SizedBox(height: 6),
                            footer!,
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (cornerAction != null)
            PositionedDirectional(
              top: highlighted ? ringWidth : 0,
              end: 0,
              child: cornerAction!,
            ),
        ],
      ),
    );
  }
}

/// A card widget displaying an action that can be logged.
class ActionCard extends ConsumerWidget {
  const ActionCard({
    required this.action,
    required this.languageCode,
    required this.onTap,
    this.highlighted = false,
    super.key,
  });

  final ActionModel action;
  final String languageCode;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final category = ActionCategory.fromString(action.category);
    final categoryColor = category?.color ?? theme.colorScheme.primary;
    final l10n = AppLocalizations.of(context);
    final goalMap = ref.watch(sdgGoalsDataProvider).value?.goalMap ?? {};

    final isLearnOnly = action.isLearnOnly;

    return ActionTile(
      accentColor: categoryColor,
      contentColor: isLearnOnly ? theme.colorScheme.outline : categoryColor,
      icon: getActionIcon(action.iconName),
      title: action.name(languageCode),
      titleLocale: Locale(languageCode),
      badgeLabel: isLearnOnly
          ? l10n.learnOnlyBadge
          : l10n.pointsLabel(action.points),
      badgeIcon: isLearnOnly ? Icons.menu_book : null,
      footer: action.relatedSdgs.isEmpty
          ? null
          : _buildSdgBadges(action.relatedSdgs, goalMap),
      onTap: onTap,
      highlighted: highlighted,
      cornerAction: isLearnOnly
          ? null
          : _ReminderBell(
              action: action,
              languageCode: languageCode,
              color: categoryColor,
            ),
    );
  }

  /// Builds a row of small SDG badges showing which goals this action supports.
  Widget _buildSdgBadges(List<String> sdgNumbers, Map<int, SdgGoal> goalMap) {
    final parsedNumbers = parsedSdgNumbers(sdgNumbers);
    final visibleCount = parsedNumbers.length > 4 ? 3 : parsedNumbers.length;
    final remainingCount = parsedNumbers.length - visibleCount;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < visibleCount; i++) ...[
          if (i > 0) const SizedBox(width: 3),
          SdgNumberBadge(
            '${parsedNumbers[i]}',
            goalMap[parsedNumbers[i]]?.color ?? Colors.grey,
          ),
        ],
        if (remainingCount > 0) ...[
          const SizedBox(width: 3),
          SdgNumberBadge('+$remainingCount', Colors.grey.shade400),
        ],
      ],
    );
  }
}

/// Sets or edits the action's reminder; filled once one is set
/// and the OS does not block it.
class _ReminderBell extends ConsumerWidget {
  const _ReminderBell({
    required this.action,
    required this.languageCode,
    required this.color,
  });

  final ActionModel action;
  final String languageCode;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isSet = ref.watch(
      actionRemindersProvider.select((r) => r.containsKey(action.id)),
    );
    final enabled = isSet && ref.watch(actionRemindersEnabledProvider);
    final blocked =
        enabled &&
        ref.watch(notificationPermissionStatusProvider).value == false;
    final on = enabled && !blocked;
    final doneToday = ref.watch(
      todayActionsProvider.select(
        (logs) => [...?logs.value].any((log) => log.actionId == action.id),
      ),
    );
    return IconButton(
      iconSize: 20,
      tooltip: switch ((isSet, on)) {
        _ when blocked => l10n.notifBlockedTitle,
        (false, _) => l10n.reminderSetTooltip,
        (true, true) => l10n.reminderEditTooltip,
        (true, false) => l10n.reminderPausedTooltip,
      },
      icon: Icon(
        isSet && !blocked
            ? Icons.notifications_active
            : Icons.notifications_none,
        color: on ? color : Theme.of(context).colorScheme.outline,
      ),
      onPressed: () => showActionReminderSheet(
        context,
        ref,
        action: action,
        languageCode: languageCode,
        doneToday: doneToday,
      ),
    );
  }
}
