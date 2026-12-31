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

/// Keeps a seed or a button in sight under the words on a small phone.
const double largestPanelHintScale = 1.2;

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
      MediaQuery.withClampedTextScaling(
        maxScaleFactor: largestPanelHintScale,
        child: hint,
      ),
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
              minLineWidth: trailing == null
                  ? gardenLineWidth
                  : defaultPhraseMinLineWidth,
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

/// Words for a garden with no seed to plant.
class GardenAtRest extends StatelessWidget {
  const GardenAtRest({required this.hint, required this.notes, super.key});

  final Widget hint;
  final List<String> notes;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      hint,
      for (final note in notes) ...[
        const SizedBox(height: spacingXs),
        _PanelNote(note),
      ],
    ],
  );
}

class _PanelNote extends StatelessWidget {
  const _PanelNote(this.note);

  final String note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PhraseText(
      note,
      minLineWidth: gardenLineWidth,
      textAlign: TextAlign.center,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// Words with the one thing to do about them.
class GardenNextStep extends StatelessWidget {
  const GardenNextStep({
    required this.hint,
    required this.note,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.trailing,
    super.key,
  });

  final String hint;
  final String note;
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        PanelHint(hint, trailing: trailing),
        const SizedBox(height: spacingXs),
        _PanelNote(note),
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
                    painter: SeedPortrait(kind),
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

  /// Keeps the longest word whole between the portrait and the button.
  static const double _largestNameScale = 1.5;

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
              Semantics(
                header: true,
                child: Text(
                  AppLocalizations.of(context).plantName(painter.kind),
                  textScaler: MediaQuery.textScalerOf(
                    context,
                  ).clamp(maxScaleFactor: _largestNameScale),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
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

/// One plant: how far it has grown, what it can get today and its story.
class PlantDetails extends StatelessWidget {
  const PlantDetails({
    required this.kind,
    required this.plant,
    required this.beforeWater,
    required this.hadMagic,
    required this.today,
    required this.logged,
    required this.onWater,
    required this.onMove,
    required this.onClose,
    super.key,
  });

  /// Beside the icon and the button on the narrowest phone.
  static const double _stateLineWidth = 170;

  final PlantKind kind;
  final GardenPlant plant;

  /// How the plant was before the water that the user just gave.
  final PlantHealth? beforeWater;

  /// Whether the user just gave the plant its magic drop.
  final bool hadMagic;
  final GardenDay today;

  /// Lifetime actions in the category of the plant.
  final int logged;

  /// Null while there is nothing to water.
  final VoidCallback? onWater;

  /// Null while the mascot has work at this bed.
  final VoidCallback? onMove;
  final VoidCallback onClose;

  String? _about(AppLocalizations l10n, PlantHealth health) {
    if (hadMagic) return l10n.gardenMagicAbout;
    // A refused save takes the water back.
    if (plant.hadWaterOn(today.date)) {
      switch (beforeWater) {
        case PlantHealth(dormant: true):
          return l10n.gardenWokeAbout;
        case PlantHealth(stage: 0):
          return l10n.gardenSproutedAbout;
        case PlantHealth(:final witherStep) when witherStep > 0:
          return l10n.gardenRevivedAbout;
        case _:
          break;
      }
    }
    if (health.dormant) return l10n.gardenDormantAbout;
    if (health.stage == 0) return l10n.gardenSeedAbout;
    if (health.witherStep == 0) return null;
    if (health.losesGrowthSoon) return l10n.gardenDryWarningAbout;
    if (plant.lostGrowthOn(today)) return l10n.gardenLostGrowthAbout;
    if (!health.veryDry) return l10n.gardenThirstyAbout;
    // A sprout falls asleep and keeps its stage.
    return health.stage == 1 ? l10n.gardenDryAbout : l10n.gardenDryWarningAbout;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final health = plant.healthOn(today);
    final watered = plant.hadWaterOn(today.date);
    final stage = l10n.plantStateName(health);
    final about = _about(l10n, health);
    final category = kind.category;
    return Column(
      children: [
        PlantHeader(
          painter: PlantPortrait(kind, health),
          about: health.fullGrown || health.dormant || health.stage == 0
              ? stage
              : '$stage\n${l10n.gardenToGrow(health.wateringsToGrow)}',
          onClose: onClose,
        ),
        if (about != null) ...[
          const SizedBox(height: spacingSm),
          PhraseText(
            about,
            minLineWidth: gardenLineWidth,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
        ],
        const SizedBox(height: spacingMd),
        Row(
          children: [
            Expanded(
              child: onWater != null
                  ? FilledButton.icon(
                      onPressed: onWater,
                      icon: const Icon(Icons.water_drop),
                      label: Text(l10n.gardenWater),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          watered ? Icons.check_circle : Icons.favorite,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: spacingSm),
                        Flexible(
                          child: Semantics(
                            liveRegion: true,
                            child: PhraseText(
                              watered ? l10n.gardenWatered : l10n.gardenHappy,
                              minLineWidth: _stateLineWidth,
                              style: theme.textTheme.titleSmall,
                            ),
                          ),
                        ),
                      ],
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
        const SizedBox(height: spacingMd),
        _PanelNote(l10n.plantStory(kind)),
        if (category != null && logged > 0) ...[
          const SizedBox(height: spacingXs),
          _PanelNote(l10n.gardenLoggedActions(logged, category.name)),
        ],
      ],
    );
  }
}
