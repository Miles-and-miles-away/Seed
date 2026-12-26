import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/text_styles.dart';
import 'package:seed_app/core/utils/reduce_motion.dart';
import 'package:seed_app/features/explore/presentation/explore_entries.dart';
import 'package:seed_app/features/explore/presentation/widgets/explore_tile.dart';
import 'package:seed_app/features/fact_games/fact_games.dart';
import 'package:seed_app/features/garden/garden.dart';
import 'package:seed_app/features/mascot/mascot.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';

/// The Explore tab: the garden, the three calculators, then the surfaces that
/// teach and play over the same data.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final _listKey = GlobalKey();

  /// The tiles the calculators walkthrough explains, in page order: the
  /// three calculators, then the ranking.
  final _tileKeys = List.generate(
    calculatorEntries.length + 1,
    (_) => GlobalKey(),
  );

  /// Walkthrough page being shown, or null.
  final _page = ValueNotifier<int?>(null);

  int get _rankedPage => calculatorEntries.length;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  /// [page]'s tile on screen, or null when the page has no tile or the
  /// tile is not wholly inside the list's viewport.
  Rect? _tileRect(int page) {
    if (page >= _tileKeys.length) return null;
    final tile = _rectOf(_tileKeys[page]);
    final viewport = _rectOf(_listKey);
    if (tile == null || viewport == null) return null;
    return viewport.intersect(tile) == tile ? tile : null;
  }

  Rect? _rectOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Widget _tile(int page, ExploreEntry entry, int? shown) => ExploreTile(
    key: _tileKeys[page],
    entry: entry,
    dimmed: shown != null && shown != page,
    ringed: shown == page,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Under the card, a short screen cuts off the tiles being explained.
    final showsGarden =
        ref.watch(hasMascotProvider) &&
        !ref.watch(userSettingsProvider).isLoading &&
        !ref.watch(walkthroughPendingProvider(WalkthroughItem.calculators));
    final garden = showsGarden
        ? Padding(
            padding: const EdgeInsets.only(bottom: spacingXxl),
            child: WalkthroughShimmer(
              item: WalkthroughItem.garden,
              borderRadius: borderRadiusLg,
              child: const GardenCard(),
            ),
          )
        : const SizedBox(width: double.infinity);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.exploreTitle)),
      body: WalkthroughTrigger(
        item: WalkthroughItem.calculators,
        spotlight: _tileRect,
        onPage: (page) => _page.value = page,
        child: ValueListenableBuilder<int?>(
          valueListenable: _page,
          builder: (context, shown, _) => ListView(
            key: _listKey,
            padding: const EdgeInsets.all(spacingLg),
            children: [
              if (reduceMotionOf(context))
                garden
              else
                AnimatedSize(duration: durationNormal, child: garden),
              _SectionHeader(l10n.calculatorsSheetTitle),
              for (final (i, entry) in calculatorEntries.indexed) ...[
                if (i > 0) const SizedBox(height: spacingSm),
                _tile(i, entry, shown),
              ],
              const SizedBox(height: spacingXxl),
              _SectionHeader(l10n.explorePlayHeader),
              _tile(_rankedPage, energyRankedEntry, shown),
              const SizedBox(height: spacingSm),
              WalkthroughShimmer(
                item: WalkthroughItem.quiz,
                borderRadius: borderRadiusLg,
                child: ExploreTile(entry: quizEntry, dimmed: shown != null),
              ),
              const SizedBox(height: spacingSm),
              FactGameExploreTile(
                entry: factPairsEntry,
                needed: factPairsMinEcoDex,
                dimmed: shown != null,
              ),
              const SizedBox(height: spacingSm),
              FactGameExploreTile(
                entry: factRecallEntry,
                needed: factRecallMinEcoDex,
                dimmed: shown != null,
              ),
            ],
          ),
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
