import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/shared/providers/day_change_provider.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

/// The way into the garden, with a word on the plants that can get water.
class GardenCard extends ConsumerWidget {
  const GardenCard({super.key});

  static const double _artSize = 56;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final today = ref.watch(dayChangeProvider);
    final garden = ref.watch(gardenProvider).value ?? const {};
    final thirsty = garden.values.where((p) => p.thirstyOn(today)).length;
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: borderRadiusLg,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(appRoutes.garden),
        child: Padding(
          padding: const EdgeInsets.all(spacingLg),
          child: Row(
            children: [
              CustomPaint(
                size: const Size.square(_artSize),
                painter: PlantPortrait(PlantKind.sunflower, plantStageCount),
              ),
              const SizedBox(width: spacingLg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.gardenTitle,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    PhraseText(
                      thirsty == 0
                          ? l10n.gardenCardSubtitle
                          : l10n.gardenCardThirsty(thirsty),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
