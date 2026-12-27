import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/actions/domain/enums/action_category.dart';
import 'package:seed_app/features/garden/domain/garden_account.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';
import 'package:seed_app/features/garden/presentation/garden_labels.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/features/garden/presentation/widgets/shop_checkout.dart';
import 'package:seed_app/features/garden/presentation/widgets/shop_offer.dart';
import 'package:seed_app/shared/widgets/error_display.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

/// One seed. Pops with true to plant it and with false to look for beds.
class GardenSeedScreen extends ConsumerStatefulWidget {
  const GardenSeedScreen({required this.kind, super.key});

  final PlantKind kind;

  @override
  ConsumerState<GardenSeedScreen> createState() => _GardenSeedScreenState();
}

class _GardenSeedScreenState extends ConsumerState<GardenSeedScreen>
    with ShopCheckout {
  static const double _maxWidth = 480;
  static const double _seedSize = 128;

  bool _isOpening = false;

  @override
  void leaveWith(ShopItem item) => closeWith(true, seed: widget.kind);

  Future<void> _logAction([ActionCategory? category]) async {
    if (_isOpening || !isInFront) return;
    _isOpening = true;
    unawaited(
      context.push(
        category == null
            ? appRoutes.actionLog
            : appRoutes.actionLogForCategory(category.name),
      ),
    );
    await WidgetsBinding.instance.endOfFrame;
    _isOpening = false;
  }

  @override
  void showLand() => closeWith(false);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final kind = widget.kind;
    final loaded = ref.watch(gardenAccountProvider);
    final account = loaded.value;
    final category = kind.category;
    return Scaffold(
      appBar: AppBar(),
      body: account == null
          ? Center(
              child: loaded.hasError
                  ? ErrorDisplay(onRetry: () => reloadGarden(ref))
                  : const CircularProgressIndicator(),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                spacingLg,
                0,
                spacingLg,
                spacingXxl,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxWidth),
                  child: Column(
                    children: [
                      CustomPaint(
                        size: const Size.square(_seedSize),
                        painter: SeedPortrait(kind),
                      ),
                      const SizedBox(height: spacingMd),
                      Semantics(
                        header: true,
                        child: PhraseText(
                          l10n.plantName(kind),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (category != null) ...[
                        const SizedBox(height: spacingSm),
                        _CategoryLine(category),
                      ],
                      const SizedBox(height: spacingSm),
                      ShopNote(l10n.plantStory(kind), centred: true),
                      const SizedBox(height: spacingXl),
                      _GrowthStrip(kind),
                      const SizedBox(height: spacingSm),
                      ShopNote(l10n.plantGrown(kind), centred: true),
                      const SizedBox(height: spacingXl),
                      ..._actions(account),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  List<Widget> _actions(GardenAccount account) {
    final l10n = AppLocalizations.of(context);
    final kind = widget.kind;
    final owned = account.seedsOf(kind);
    final category = kind.category;
    return [
      if (owned > 0) ...[
        FilledButton.icon(
          onPressed: () => leaveWith(SeedItem(kind)),
          icon: const Icon(Icons.yard_outlined),
          label: Text(
            l10n.gardenShopPlantOwned(owned),
            semanticsLabel: l10n.gardenShopPlantOwnedLabel(
              l10n.plantName(kind).toLowerCase(),
              owned,
            ),
          ),
        ),
        const SizedBox(height: spacingSm),
      ],
      if (kind == PlantKind.lavender)
        _GiftNote(ref.watch(nextBirthdaySeedProvider))
      else if (category != null &&
          !ref.watch(unlockedSeedsProvider).contains(kind))
        _SeedLock(
          kind: kind,
          category: category,
          account: account,
          onLog: () => _logAction(category),
        )
      else
        ShopBuyButton(
          item: SeedItem(kind),
          account: account,
          main: owned == 0,
          onBuy: (item) => buy(item, account),
          onEarn: _logAction,
        ),
    ];
  }
}

class _CategoryLine extends StatelessWidget {
  const _CategoryLine(this.category);

  final ActionCategory category;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: category.color.withValues(alpha: opacitySubtle),
      shape: const StadiumBorder(),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: spacingMd,
        vertical: spacingXs,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(category.icon, size: _iconSize, color: category.color),
          const SizedBox(width: spacingSm),
          Flexible(
            child: Text(
              category.displayName(AppLocalizations.of(context)),
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
        ],
      ),
    ),
  );

  static const double _iconSize = 18;
}

/// Every stage from the seed, not planted yet, to the full-grown plant.
class _GrowthStrip extends StatelessWidget {
  const _GrowthStrip(this.kind);

  static const double _minStage = 60;
  static const double _artShare = 0.95;
  static const double _seedShare = 0.22;
  static const double _nameSize = 12;
  static const int _fewest = 2;

  final PlantKind kind;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final textScale =
        MediaQuery.textScalerOf(context).scale(_nameSize) / _nameSize;
    final stages = plantStageCount + 1;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(spacingMd),
        child: Column(
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.gardenShopGrowth,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ShopNote(
              l10n.gardenShopGrowthEffort(plantStageWaterings.last),
              centred: true,
            ),
            if (kind.category case final category?)
              ShopNote(
                l10n.gardenShopGrowthBonus(category.displayName(l10n)),
                centred: true,
              ),
            const SizedBox(height: spacingSm),
            LayoutBuilder(
              builder: (_, constraints) {
                final width =
                    constraints.maxWidth /
                    (constraints.maxWidth ~/ (_minStage * textScale)).clamp(
                      _fewest,
                      stages,
                    );
                return Wrap(
                  alignment: WrapAlignment.center,
                  runSpacing: spacingMd,
                  children: [
                    for (var stage = 0; stage < stages; stage++)
                      SizedBox(
                        width: width,
                        child: Column(
                          children: [
                            SizedBox.square(
                              dimension: width * _artShare,
                              child: stage == 0
                                  ? FractionallySizedBox(
                                      alignment: Alignment.bottomCenter,
                                      widthFactor: _seedShare,
                                      heightFactor: _seedShare,
                                      child: CustomPaint(
                                        painter: SeedPortrait(
                                          kind,
                                          marked: false,
                                        ),
                                      ),
                                    )
                                  : CustomPaint(
                                      painter: PlantPortrait(kind, (
                                        stage: stage,
                                        witherStep: 0,
                                        dormant: false,
                                        wateringsToGrow: 0,
                                      )),
                                    ),
                            ),
                            const SizedBox(height: spacingXs),
                            PhraseText(
                              l10n.stageName(stage),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.labelMedium,
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// How far the user is from a locked seed, and what opens it.
class _SeedLock extends StatelessWidget {
  const _SeedLock({
    required this.kind,
    required this.category,
    required this.account,
    required this.onLog,
  });

  final PlantKind kind;
  final ActionCategory category;
  final GardenAccount account;
  final VoidCallback onLog;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final logged = account.actionCounts[category] ?? 0;
    final progress = l10n.seedProgress(kind, account);
    return Column(
      children: [
        Semantics(
          label: l10n.gardenShopLocked(progress),
          excludeSemantics: true,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock),
                  const SizedBox(width: spacingSm),
                  Text(
                    '$logged/$actionsToUnlockSeed',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: spacingSm),
              LinearProgressIndicator(
                value: logged / actionsToUnlockSeed,
                minHeight: spacingSm,
                borderRadius: borderRadiusSm,
                color: category.color,
              ),
              const SizedBox(height: spacingSm),
              PhraseText(
                progress,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
            ],
          ),
        ),
        ShopNote(
          l10n.gardenShopWhatCounts(category.displayName(l10n)),
          centred: true,
        ),
        const SizedBox(height: spacingMd),
        FilledButton.icon(
          onPressed: onLog,
          icon: const Icon(Icons.add),
          label: Text(l10n.homeLogAction),
        ),
      ],
    );
  }
}

/// The golden lavender, which no points can buy.
class _GiftNote extends StatelessWidget {
  const _GiftNote(this.nextBirthday);

  final DateTime? nextBirthday;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final birthday = nextBirthday;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.card_giftcard),
            const SizedBox(width: spacingSm),
            Flexible(
              child: Text(
                l10n.gardenShopBirthday,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const SizedBox(height: spacingXs),
        ShopNote(l10n.gardenShopGift, centred: true),
        if (birthday != null)
          ShopNote(
            l10n.gardenShopGiftDate(
              DateFormat.yMMMMd(
                l10n.localeName == 'en' ? 'en_GB' : l10n.localeName,
              ).format(birthday),
            ),
            centred: true,
          ),
      ],
    );
  }
}
