import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/explore/presentation/explore_entries.dart';
import 'package:seed_app/features/explore/presentation/widgets/explore_tile.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';

/// The way into the garden, with a word on what waits there.
class GardenCard extends ConsumerWidget {
  const GardenCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final today = ref.watch(gardenDayProvider);
    final garden = ref.watch(gardenProvider);
    final thirsty =
        garden.value?.values.where((plant) => plant.thirstyOn(today)).length ??
        0;
    final welcomed = ref.watch(
      gardenAccountProvider.select((account) => account.value?.welcomed),
    );
    return ExploreTile(
      entry: gardenEntry,
      picture: const CustomPaint(
        size: Size(48, 80),
        painter: PlantPortrait(PlantKind.sunflower),
      ),
      subtitle: switch (null) {
        _ when ref.watch(birthdaySeedsProvider) > 0 => l10n.gardenGiftWaits,
        _ when welcomed == false => l10n.gardenCardWelcome,
        _ when ref.watch(magicBedProvider) != null => l10n.gardenMagicNews,
        _ when thirsty > 0 => l10n.gardenCardThirsty(thirsty),
        // An empty line, so that a user with plants does not read that there
        // are none.
        _ when !garden.hasValue => '',
        _ => null,
      },
    );
  }
}
