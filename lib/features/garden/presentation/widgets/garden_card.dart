import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ground_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_life_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_sky_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/garden_animator.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/features/garden/presentation/providers/mascot_sleep.dart';
import 'package:seed_app/features/mascot/mascot.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

/// The way into the garden: a still picture of it, with a word on what waits
/// there. Nothing before there is a mascot to live in it.
class GardenCard extends ConsumerWidget {
  const GardenCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assetPath = ref.watch(activeMascotAssetPathProvider);
    final mascot = assetPath == null ? null : drawnMascotStage(assetPath);
    if (mascot == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final today = ref.watch(gardenDayProvider);
    final stored = ref.watch(gardenProvider);
    final garden = stored.value ?? const <GardenTile, GardenPlant>{};
    final magicBed = ref.watch(magicBedProvider);
    final thirsty = garden.entries
        .where((it) => it.value.thirstyOn(today))
        .length;
    final welcomed = ref.watch(
      gardenAccountProvider.select((account) => account.value?.welcomed),
    );
    return Semantics(
      button: true,
      child: Material(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: borderRadiusLg,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(appRoutes.garden),
          child: Column(
            children: [
              _GardenPicture(
                mascot: mascot,
                growth: ref.watch(activeMascotGrowthProvider),
                world: ref.watch(gardenWorldProvider),
                garden: garden,
                today: today,
                magicBed: magicBed,
                asleep: ref.watch(mascotAsleepProvider) ?? false,
              ),
              Padding(
                padding: const EdgeInsets.all(spacingLg),
                child: Row(
                  children: [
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
                            switch (null) {
                              _ when ref.watch(birthdaySeedsProvider) > 0 =>
                                l10n.gardenGiftWaits,
                              _ when welcomed == false =>
                                l10n.gardenCardWelcome,
                              _ when magicBed != null => l10n.gardenMagicNews,
                              _ when thirsty > 0 => l10n.gardenCardThirsty(
                                thirsty,
                              ),
                              // An empty line, so that a user with plants does
                              // not read that there are none.
                              _ when !stored.hasValue => '',
                              _ => l10n.gardenCardSubtitle,
                            },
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
            ],
          ),
        ),
      ),
    );
  }
}

class _GardenPicture extends StatefulWidget {
  const _GardenPicture({
    required this.mascot,
    required this.growth,
    required this.world,
    required this.garden,
    required this.today,
    required this.magicBed,
    required this.asleep,
  });

  final ({String speciesId, int stage}) mascot;
  final double growth;
  final GardenWorld world;
  final Garden garden;
  final GardenDay today;
  final GardenTile? magicBed;
  final bool asleep;

  @override
  State<_GardenPicture> createState() => _GardenPictureState();
}

class _GardenPictureState extends State<_GardenPicture> {
  static const double _height = 208;

  final GardenAnimator _animator = GardenAnimator();

  /// The picture is still, so the GPU copies one image of it on each frame.
  final SnapshotController _snapshot = SnapshotController(
    allowSnapshotting: true,
  );

  @override
  void dispose() {
    _animator.dispose();
    _snapshot.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final _GardenPicture(:mascot, :world, :garden, :today, :magicBed) = widget;
    final dark = Theme.of(context).brightness == Brightness.dark;
    _animator
      ..gardener.mascotStage = mascot.stage
      ..growth = widget.growth
      ..sync(garden, world: world, today: today, magicBed: magicBed)
      ..setNight(enabled: widget.asleep, atOnce: true);
    _snapshot.clear();
    return ExcludeSemantics(
      child: SizedBox(
        height: _height,
        child: LayoutBuilder(
          builder: (_, constraints) {
            final size = constraints.biggest;
            final view = GardenView.fit(size, world);
            return ClipRect(
              child: SnapshotWidget(
                controller: _snapshot,
                autoresize: true,
                child: Stack(
                  children: [
                    for (final painter in <CustomPainter>[
                      GardenSkyPainter(view: view, dark: dark),
                      GardenGroundPainter(view: view, dark: dark),
                      GardenLifePainter(
                        view: view,
                        animator: _animator,
                        speciesId: mascot.speciesId,
                        stage: mascot.stage,
                        today: today,
                        openBeds: const {},
                        selected: null,
                        dark: dark,
                      ),
                    ])
                      CustomPaint(size: size, painter: painter),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
