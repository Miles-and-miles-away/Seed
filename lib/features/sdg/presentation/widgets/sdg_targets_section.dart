import 'package:flutter/material.dart' hide Durations;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/text_styles.dart';
import 'package:seed_app/core/utils/external_link.dart';
import 'package:seed_app/features/sdg/data/sdg_data.dart';
import 'package:seed_app/features/sdg/data/sdg_targets.dart';
import 'package:seed_app/features/sdg/presentation/providers/sdg_providers.dart';
import 'package:seed_app/features/sdg/presentation/widgets/sdg_section_header.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

/// Expandable section showing an SDG's description
/// and its UN targets.
class SdgTargetsSection extends ConsumerStatefulWidget {
  const SdgTargetsSection({
    required this.goal,
    required this.locale,
    super.key,
  });

  final SdgGoal goal;
  final String locale;

  @override
  ConsumerState<SdgTargetsSection> createState() => _SdgTargetsSectionState();
}

class _SdgTargetsSectionState extends ConsumerState<SdgTargetsSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final goal = widget.goal;

    return Container(
      padding: const EdgeInsets.all(spacingXl),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: borderRadiusLg,
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(
            alpha: opacityHalf,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            expanded: _expanded,
            child: GestureDetector(
              onTap: () => setState(() => _expanded = !_expanded),
              behavior: HitTestBehavior.opaque,
              child: SdgSectionHeader(
                icon: Icons.article_outlined,
                title: l10n.sdgAboutGoal,
                color: goal.color,
                trailing: AnimatedRotation(
                  turns: _expanded ? 0.5 : 0,
                  duration: durationNormal,
                  child: Icon(
                    Icons.expand_more,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: spacingLg),
          Text(
            goal.description(widget.locale),
            style: theme.textTheme.bodyLarge?.copyWith(
              height: 1.6,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (goal.keyFigureEn.isNotEmpty)
            TextButton(
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                textStyle: theme.textTheme.bodySmall,
              ),
              onPressed: () => openExternalUrl(
                context,
                sourcesEntryUrl(context, 'sdg-${goal.number}'),
              ),
              child: Text('${l10n.sourcesPageLink} $externalLinkChar'),
            ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: _buildTargets(theme, l10n, goal),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: durationNormal,
          ),
        ],
      ),
    );
  }

  Widget _buildTargets(ThemeData theme, AppLocalizations l10n, SdgGoal goal) {
    final allTargets = ref.watch(sdgTargetsDataProvider).value ?? {};
    final targets = allTargets[goal.number] ?? [];
    if (targets.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: spacingXl),
        const Divider(height: 1),
        const SizedBox(height: spacingLg),
        Text(l10n.sdgTargetsTitle.toUpperCase(), style: theme.overline),
        const SizedBox(height: spacingMd),
        ...targets.map(
          (t) => _TargetRow(
            target: t,
            goalColor: goal.color,
            locale: widget.locale,
          ),
        ),
      ],
    );
  }
}

class _TargetRow extends StatelessWidget {
  const _TargetRow({
    required this.target,
    required this.goalColor,
    required this.locale,
  });

  final SdgTarget target;
  final Color goalColor;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: spacingMd),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: spacingSm,
              vertical: spacingXs,
            ),
            decoration: BoxDecoration(
              color: goalColor.withValues(alpha: opacitySubtle),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              target.code,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: PhraseText(
              target.description(locale),
              style: theme.textTheme.bodySmall?.copyWith(
                height: 1.5,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
