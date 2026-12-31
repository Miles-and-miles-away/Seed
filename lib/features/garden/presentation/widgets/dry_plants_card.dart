import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/shared/providers/day_change_provider.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

/// Warns of plants that lose growth soon, and opens the garden. Takes no space
/// without such a plant.
class DryPlantsCard extends ConsumerWidget {
  const DryPlantsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = plantsLosingGrowth(
      ref.watch(gardenProvider).value ?? const {},
      date: ref.watch(dayChangeProvider),
    );
    if (count == 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: spacingMd),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: Icon(
            Icons.water_drop_outlined,
            color: Theme.of(context).colorScheme.primary,
          ),
          title: PhraseText(
            AppLocalizations.of(context).gardenDryWarning(count),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(appRoutes.garden),
        ),
      ),
    );
  }
}
