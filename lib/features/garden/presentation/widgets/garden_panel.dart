import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';
import 'package:seed_app/features/garden/presentation/garden_labels.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

const double _portraitSize = 72;
const double _seedSize = 56;

/// The sheet under the garden that holds [SeedTray], [PlantDetails] or
/// [GardenAtRest].
/// Keeps its height when they swap, so that the garden stays put.
class GardenPanel extends StatelessWidget {
  const GardenPanel({required this.maxHeight, required this.child, super.key});

  static const double _minHeight = 212;
  static const double _maxWidth = 480;
  static const double _textSize = 16;

  final double maxHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final textScale =
        MediaQuery.textScalerOf(context).scale(_textSize) / _textSize;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: sheetShape,
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: math.min(_minHeight * textScale, maxHeight),
            maxHeight: maxHeight,
            minWidth: double.infinity,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(spacingLg),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxWidth),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What to do next, and the seeds to plant.
class SeedTray extends StatelessWidget {
  const SeedTray({
    required this.hint,
    required this.seeds,
    required this.chosen,
    required this.onSeed,
    required this.onCancel,
    super.key,
  });

  final String hint;

  /// How many of each kind to choose from.
  final Map<PlantKind, int> seeds;
  final PlantKind? chosen;
  final ValueChanged<PlantKind> onSeed;

  /// Null when there is nothing to cancel.
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _PanelHint(
        hint,
        trailing: onCancel == null
            ? null
            : TextButton(
                onPressed: onCancel,
                child: Text(AppLocalizations.of(context).buttonCancel),
              ),
      ),
      const SizedBox(height: spacingSm),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final MapEntry(key: kind, value: count) in seeds.entries)
              _SeedTile(
                kind: kind,
                count: count,
                chosen: kind == chosen,
                onTap: () => onSeed(kind),
              ),
          ],
        ),
      ),
    ],
  );
}

/// The top line of the panel, as tall with a button as without.
class _PanelHint extends StatelessWidget {
  const _PanelHint(this.hint, {this.trailing});

  final String hint;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: PhraseText(
              hint,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// What to look forward to once every plant has its water and no seed is
/// left: the next growth, and the butterflies that eco actions bring.
class GardenAtRest extends StatelessWidget {
  const GardenAtRest({
    required this.hint,
    required this.butterflies,
    required this.onLogAction,
    super.key,
  });

  final String hint;

  /// Null while today's actions are not known.
  final int? butterflies;
  final VoidCallback onLogAction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final butterflies = this.butterflies;
    return Column(
      children: [
        _PanelHint(hint),
        if (butterflies != null) ...[
          const SizedBox(height: spacingXs),
          PhraseText(
            butterflies == 0
                ? l10n.gardenInviteButterfly
                : l10n.gardenButterflies(butterflies),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        if (butterflies == 0) ...[
          const SizedBox(height: spacingSm),
          FilledButton.tonalIcon(
            onPressed: onLogAction,
            icon: const Icon(Icons.add),
            label: Text(l10n.homeLogAction),
          ),
        ],
      ],
    );
  }
}

class _SeedTile extends StatelessWidget {
  const _SeedTile({
    required this.kind,
    required this.count,
    required this.chosen,
    required this.onTap,
  });

  static const double _width = 112;

  final PlantKind kind;
  final int count;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final name = AppLocalizations.of(context).plantName(kind);
    return Semantics(
      button: true,
      selected: chosen,
      label: AppLocalizations.of(context).gardenSeedLabel(name, count),
      excludeSemantics: true,
      onTap: onTap,
      child: Card(
        color: chosen ? colors.primaryContainer : colors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadiusLg,
          side: chosen
              ? BorderSide(color: colors.primary, width: ringWidth)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: _width,
            child: Padding(
              padding: const EdgeInsets.all(spacingSm),
              child: Column(
                children: [
                  CustomPaint(
                    size: const Size.square(_seedSize),
                    painter: PlantPortrait(kind, plantStageCount),
                  ),
                  const SizedBox(height: spacingXs),
                  Text(
                    name,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelLarge,
                  ),
                  if (count > 1)
                    Text('x$count', style: theme.textTheme.labelMedium),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One plant: how far it has grown and what it can get today.
class PlantDetails extends StatelessWidget {
  const PlantDetails({
    required this.kind,
    required this.health,
    required this.watered,
    required this.onWater,
    required this.onMove,
    required this.onClose,
    super.key,
  });

  final PlantKind kind;
  final PlantHealth health;

  /// Whether the plant had its water today.
  final bool watered;

  /// Null, like [onMove], while the mascot has work at this bed.
  final VoidCallback? onWater;
  final VoidCallback? onMove;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final stage = l10n.plantStageName(health);
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CustomPaint(
              size: const Size.square(_portraitSize),
              painter: PlantPortrait(kind, health.stage),
            ),
            const SizedBox(width: spacingMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.plantName(kind),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    health.fullGrown || health.dormant
                        ? stage
                        : '$stage\n'
                              '${l10n.gardenToGrow(health.wateringsToGrow)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            CloseButton(onPressed: onClose),
          ],
        ),
        const SizedBox(height: spacingMd),
        Row(
          children: [
            Expanded(
              child: watered
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: spacingSm),
                        Flexible(
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              l10n.gardenWatered,
                              style: theme.textTheme.titleSmall,
                            ),
                          ),
                        ),
                      ],
                    )
                  : FilledButton.icon(
                      onPressed: onWater,
                      icon: const Icon(Icons.water_drop),
                      label: Text(l10n.gardenWater),
                    ),
            ),
            const SizedBox(width: spacingMd),
            OutlinedButton.icon(
              onPressed: onMove,
              icon: const Icon(Icons.open_with),
              label: Text(l10n.gardenMove),
            ),
          ],
        ),
      ],
    );
  }
}
