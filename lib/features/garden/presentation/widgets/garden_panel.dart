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

/// The sheet under the garden that says what the user can do now.
/// One height for everything it says, so that the garden stays put.
class GardenPanel extends StatelessWidget {
  const GardenPanel({required this.maxHeight, required this.child, super.key});

  static const double _height = 244;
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
        child: SizedBox(
          height: math.min(_height * textScale, maxHeight),
          width: double.infinity,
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
    required this.onSeed,
    super.key,
  });

  final Widget hint;

  /// How many of each kind to choose from.
  final Map<PlantKind, int> seeds;
  final ValueChanged<PlantKind> onSeed;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      hint,
      const SizedBox(height: spacingSm),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final MapEntry(key: kind, value: count) in seeds.entries)
              _SeedTile(kind: kind, count: count, onTap: () => onSeed(kind)),
          ],
        ),
      ),
    ],
  );
}

/// The top line of the panel, as tall with a button as without.
class PanelHint extends StatelessWidget {
  const PanelHint(this.hint, {this.trailing, super.key});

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
    this.onShop,
    super.key,
  });

  final String hint;

  /// Null while today's actions are not known.
  final int? butterflies;
  final VoidCallback onLogAction;

  /// Null while the points do not pay for a seed.
  final VoidCallback? onShop;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final butterflies = this.butterflies;
    return Column(
      children: [
        PanelHint(hint),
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
        if (butterflies == 0 || onShop != null) ...[
          const SizedBox(height: spacingSm),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: spacingSm,
            children: [
              if (onShop != null)
                FilledButton.icon(
                  onPressed: onShop,
                  icon: const Icon(Icons.storefront),
                  label: Text(l10n.gardenShopOpen),
                ),
              FilledButton.tonalIcon(
                onPressed: onLogAction,
                icon: const Icon(Icons.add),
                label: Text(l10n.homeLogAction),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Words for an empty garden or bag, with the one thing to do about it.
class GardenNextStep extends StatelessWidget {
  const GardenNextStep({
    required this.hint,
    required this.note,
    required this.label,
    required this.icon,
    required this.onPressed,
    required this.onClose,
    super.key,
  });

  final String hint;
  final String note;
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  /// Null when there is nothing to close.
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        PanelHint(
          hint,
          trailing: onClose == null ? null : CloseButton(onPressed: onClose),
        ),
        const SizedBox(height: spacingXs),
        PhraseText(
          note,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: spacingMd),
        FilledButton.icon(
          onPressed: onPressed,
          icon: Icon(icon),
          label: Text(label),
        ),
      ],
    );
  }
}

class _SeedTile extends StatelessWidget {
  const _SeedTile({
    required this.kind,
    required this.count,
    required this.onTap,
  });

  static const double _width = 112;

  final PlantKind kind;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = AppLocalizations.of(context).plantName(kind);
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).gardenSeedLabel(name, count),
      excludeSemantics: true,
      onTap: onTap,
      child: Card(
        color: theme.colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: borderRadiusLg),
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
                    painter: PlantPortrait(kind),
                  ),
                  const SizedBox(height: spacingXs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(name, style: theme.textTheme.labelLarge),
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

/// The picture and name of the plant in the chosen bed. A plant that only a
/// newer version of the app knows has nothing more than this.
class PlantHeader extends StatelessWidget {
  const PlantHeader({
    required this.painter,
    required this.about,
    required this.onClose,
    super.key,
  });

  final PlantPortrait painter;
  final String about;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CustomPaint(size: const Size.square(_portraitSize), painter: painter),
        const SizedBox(width: spacingMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.of(context).plantName(painter.kind),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                about,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        CloseButton(onPressed: onClose),
      ],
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
    final stage = l10n.plantStateName(health);
    return Column(
      children: [
        PlantHeader(
          painter: PlantPortrait(kind, health),
          about: health.fullGrown || health.dormant
              ? stage
              : '$stage\n${l10n.gardenToGrow(health.wateringsToGrow)}',
          onClose: onClose,
        ),
        if (!watered && health.witherStep > 0 || health.dormant) ...[
          const SizedBox(height: spacingSm),
          PhraseText(
            health.dormant ? l10n.gardenDormantAbout : l10n.gardenWiltingAbout,
            style: theme.textTheme.bodyMedium,
          ),
        ],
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
