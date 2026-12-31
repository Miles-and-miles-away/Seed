import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/text_styles.dart';
import 'package:seed_app/features/explore/presentation/explore_entries.dart';
import 'package:seed_app/features/explore/presentation/widgets/explore_tile.dart';
import 'package:seed_app/features/fact_games/fact_games.dart';
import 'package:seed_app/features/garden/garden.dart';
import 'package:seed_app/features/mascot/mascot.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';

/// The Explore tab: the garden, the three calculators, then the surfaces that
/// teach and play over the same data.
class ExploreScreen extends ConsumerWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.exploreTitle)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (ref.watch(hasMascotProvider))
              Padding(
                padding: const EdgeInsets.only(bottom: spacingXxl),
                child: WalkthroughFind(
                  item: WalkthroughItem.garden,
                  child: GardenCard(key: WalkthroughTarget.garden.key),
                ),
              ),
            _SectionHeader(l10n.calculatorsSheetTitle),
            for (final (i, entry) in calculatorEntries.indexed) ...[
              if (i > 0) const SizedBox(height: spacingSm),
              ExploreTile(entry: entry),
            ],
            const SizedBox(height: spacingXxl),
            _SectionHeader(l10n.explorePlayHeader),
            ExploreTile(entry: energyRankedEntry),
            const SizedBox(height: spacingSm),
            ExploreTile(entry: quizEntry),
            const SizedBox(height: spacingSm),
            FactGameExploreTile(
              entry: factPairsEntry,
              needed: factPairsMinEcoDex,
            ),
            const SizedBox(height: spacingSm),
            FactGameExploreTile(
              entry: factRecallEntry,
              needed: factRecallMinEcoDex,
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: spacingSm),
      child: Text(text.toUpperCase(), style: theme.overline),
    );
  }
}
