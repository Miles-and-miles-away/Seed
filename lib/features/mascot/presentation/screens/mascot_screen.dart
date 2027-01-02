import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/garden/garden.dart';
import 'package:seed_app/shared/widgets/error_display.dart';
import '../../data/mascot_species_loader.dart';
import '../../data/models/mascot_model.dart';
import '../providers/mascot_providers.dart';
import '../widgets/evolution_timeline.dart';
import '../widgets/mascot_collection_section.dart';
import '../widgets/mascot_display.dart';
import '../widgets/mascot_header.dart';
import '../widgets/mascot_housing.dart';
import '../widgets/mascot_stats_card.dart';
import '../widgets/max_evolution_card.dart';
import '../widgets/next_evolution_card.dart';

/// The main mascot screen with evolution timeline and
/// multi-mascot collection.
class MascotScreen extends ConsumerWidget {
  const MascotScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;

    final mascotAsync = ref.watch(activeMascotProvider);
    final mascot = mascotAsync.value;
    final species = ref.watch(activeSpeciesProvider);
    final currentStage = ref.watch(activeMascotStageProvider);
    final stageName = ref.watch(stageLocalizedNameProvider(locale));
    final nextStageData = ref.watch(activeNextStageDataProvider);
    final allMascots = ref.watch(allMascotsProvider).value ?? [];
    final hasEgg = ref.watch(hasEggProvider);

    if (mascot == null || species == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.navMascot)),
        body: Center(
          child: mascotAsync.hasError
              ? ErrorDisplay(
                  onRetry: () => ref.invalidate(activeMascotProvider),
                )
              : const CircularProgressIndicator(),
        ),
      );
    }

    final allSpecies = ref.watch(mascotSpeciesDataProvider).value ?? [];
    bool canGrow(MascotModel m) {
      final stages = getSpeciesById(m.speciesId, allSpecies)?.evolutionStages;
      return stages != null && m.mascotLevel < stages.last.level;
    }

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              floating: true,
              title: Text(l10n.navMascot),
              centerTitle: true,
              actions: [
                if (kDebugMode)
                  IconButton(
                    icon: const Icon(Icons.science_outlined),
                    onPressed: () => context.push(appRoutes.mascotLab),
                  ),
              ],
            ),
            SliverPadding(
              padding: const EdgeInsets.all(spacingXxl),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Mascot display, in the shared housing card so the
                  // background matches the home screen
                  MascotHousing(
                    child: Column(
                      children: [
                        MascotDisplay(
                          size: 220,
                          wavesOnTap: true,
                          drowsy: ref.watch(mascotDrowsyProvider),
                        ),
                        const SizedBox(height: spacingLg),
                        MascotHeader(
                          key: ValueKey(mascot.id),
                          name: mascot.name,
                          stageName:
                              stageName ?? l10n.stageFallback(currentStage),
                          mascotLevel: mascot.mascotLevel,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: spacingXxxl),

                  // Our Journey -- per-mascot stats
                  MascotStatsCard(mascot: mascot),

                  const SizedBox(height: spacingXxxl),

                  // My Mascots collection
                  MascotCollectionSection(
                    mascots: allMascots,
                    activeMascotId: mascot.id,
                    hasEgg: hasEgg,
                  ),
                  const SizedBox(height: spacingXxxl),

                  // Evolution Timeline
                  Text(
                    l10n.mascotEvolutionTimeline,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: spacingLg),
                  EvolutionTimeline(
                    stages: species.evolutionStages,
                    currentStage: currentStage,
                  ),

                  const SizedBox(height: spacingXxxl),

                  // Next Evolution / Max Evolution
                  if (nextStageData != null) ...[
                    Text(
                      l10n.mascotNextEvolution,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: spacingLg),
                    NextEvolutionCard(
                      nextStage: nextStageData,
                      mascotLevel: mascot.mascotLevel,
                      mascotPoints: mascot.mascotPoints,
                    ),
                  ] else ...[
                    MaxEvolutionCard(
                      hint: hasEgg
                          ? l10n.maxEvolutionEggHint
                          : allMascots.any(
                              (m) => m.id != mascot.id && canGrow(m),
                            )
                          ? l10n.maxEvolutionSwitchHint
                          : l10n.maxEvolutionSubtitle,
                    ),
                  ],

                  const SizedBox(height: 100),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
