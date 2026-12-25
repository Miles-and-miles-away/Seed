import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/app_logger.dart';
import 'package:seed_app/core/utils/reduce_motion.dart';
import 'package:seed_app/features/actions/presentation/providers/actions_providers.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/garden/data/garden_repository.dart';
import 'package:seed_app/features/garden/domain/garden_account.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_life_painter.dart';
import 'package:seed_app/features/garden/presentation/garden_animator.dart';
import 'package:seed_app/features/garden/presentation/garden_labels.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_panel.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_scene.dart';
import 'package:seed_app/features/mascot/mascot.dart';
import 'package:seed_app/shared/providers/day_change_provider.dart';
import 'package:seed_app/shared/widgets/error_display.dart';

/// The garden, where the mascot strolls and tends the plants that the
/// user puts in the beds.
class GardenScreen extends ConsumerStatefulWidget {
  const GardenScreen({super.key});

  @override
  ConsumerState<GardenScreen> createState() => _GardenScreenState();
}

class _GardenScreenState extends ConsumerState<GardenScreen>
    with SingleTickerProviderStateMixin {
  static const double _maxPanelShare = 0.5;

  final GardenAnimator _animator = GardenAnimator();
  late final Ticker _ticker = createTicker(_onTick);
  Duration _lastTick = Duration.zero;

  /// The plants in the user's beds, with water that is still to be saved.
  Garden _garden = const {};
  PlantKind? _seed;
  GardenTile? _selected;
  bool _moving = false;
  bool _welcomeAsked = false;
  late final Waterings _waterings;

  @override
  void initState() {
    super.initState();
    _waterings = ref.read(wateringsProvider.notifier);
    ref
      ..listenManual(gardenProvider, (_, _) => _sync())
      ..listenManual(gardenWorldProvider, (_, _) => _sync())
      ..listenManual(dayChangeProvider, (_, _) => _sync())
      ..listenManual(
        gardenAccountProvider,
        (_, next) => _onAccount(next.value),
        fireImmediately: true,
      );
    _sync();
  }

  void _sync() {
    _garden = ref.read(gardenProvider).value ?? const {};
    _animator.sync(
      _garden,
      world: ref.read(gardenWorldProvider),
      today: ref.read(dayChangeProvider),
    );
  }

  void _onAccount(GardenAccount? account) {
    if (account == null) return;
    if (_seed case final seed? when account.seedsOf(seed) < 1) _seed = null;
    if (!account.welcomed && !_welcomeAsked) {
      _welcomeAsked = true;
      final uid = ref.read(userIdProvider);
      if (uid == null) return;
      unawaited(
        ref
            .read(gardenRepositoryProvider)
            .claimWelcomeSeed(uid)
            .catchError(
              (Object error) => appLogger.warning('No first seed: $error'),
            ),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = reduceMotionOf(context);
    _animator.setReduceMotion(enabled: still);
    if (still) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _lastTick = Duration.zero;
      unawaited(_ticker.start());
    }
  }

  @override
  void dispose() {
    _waterings.save();
    _ticker.dispose();
    _animator.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final frame = elapsed - _lastTick;
    _lastTick = elapsed;
    _animator.tick(frame.inMicroseconds / Duration.microsecondsPerSecond);
  }

  void _reload() => ref
    ..invalidate(gardenDocProvider)
    ..invalidate(currentUserDataProvider);

  void _clear() => setState(() {
    _seed = null;
    _selected = null;
    _moving = false;
  });

  Map<PlantKind, int> get _seeds =>
      ref.read(gardenAccountProvider).value?.seeds ?? const {};

  bool _isPending(GardenTile bed) =>
      _animator.picture.value.pending.contains(bed);

  /// A bed that the mascot still has to empty looks planted, but is not.
  bool _isFree(GardenTile bed) => !_garden.containsKey(bed) && !_isPending(bed);

  void _tapBed(GardenTile? bed) {
    final seed = _seed;
    final selected = _selected;
    if (bed == null) {
      _clear();
    } else if (_moving && selected != null) {
      _move(selected, bed);
    } else if (seed != null) {
      _plant(bed, seed);
    } else if (bed == selected && !_garden.containsKey(bed)) {
      _clear();
    } else {
      _water(bed);
      setState(() => _selected = bed);
    }
  }

  void _tapSeed(PlantKind kind) {
    if (!_seeds.containsKey(kind)) return;
    final bed = _selected;
    if (bed != null && _isFree(bed)) {
      _plant(bed, kind);
    } else {
      setState(() {
        _seed = kind == _seed ? null : kind;
        _moving = false;
      });
    }
  }

  void _plant(GardenTile bed, PlantKind kind) {
    if (_isFree(bed) && _seeds.containsKey(kind)) {
      final today = ref.read(dayChangeProvider);
      _animator.plant(bed);
      _save((garden, uid) => garden.plant(uid, bed, kind, today));
    }
    _clear();
  }

  /// Waters the plant in [bed], if there is one and it wants water.
  void _water(GardenTile bed) {
    final plant = _garden[bed];
    final today = ref.read(dayChangeProvider);
    if (plant == null || !plant.thirstyOn(today) || _isPending(bed)) return;
    _animator.water(bed);
    unawaited(HapticFeedback.lightImpact());
    _waterings.water(bed, plant.wateredOn(today), onError: _onSaveFailed);
  }

  void _startMove(GardenTile bed) {
    if (!_isPending(bed)) setState(() => _moving = true);
  }

  void _move(GardenTile from, GardenTile to) {
    final plant = _garden[from];
    if (plant != null && !_isPending(from) && _isFree(to)) {
      _animator.move(from, to);
      _waterings.save();
      _save((garden, uid) => garden.move(uid, from, to, plant));
    }
    _clear();
  }

  /// Offline, the write ends only with the next connection, so the garden
  /// goes on without it.
  void _save(Future<void> Function(GardenRepository garden, String uid) write) {
    final uid = ref.read(userIdProvider);
    if (uid == null) return;
    unawaited(HapticFeedback.lightImpact());
    unawaited(
      write(ref.read(gardenRepositoryProvider), uid).catchError(_onSaveFailed),
    );
  }

  void _onSaveFailed(Object error) {
    appLogger.warning('Garden write failed: $error');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).errorGeneric)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final today = ref.watch(dayChangeProvider);
    final stored = ref.watch(gardenProvider);
    final account = ref.watch(gardenAccountProvider);
    final world = ref.watch(gardenWorldProvider);
    final logged = ref.watch(todayActionsProvider).value?.length;
    final assetPath = ref.watch(activeMascotAssetPathProvider);
    final mascot = assetPath == null ? null : drawnMascotStage(assetPath);
    final loaded = stored.hasValue && account.hasValue;
    if (mascot != null) _animator.gardener.mascotStage = mascot.stage;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.gardenTitle), centerTitle: true),
      body: !loaded && (stored.hasError || account.hasError)
          ? Center(child: ErrorDisplay(onRetry: _reload))
          : !loaded
          ? _Loading(onRetry: _reload)
          : mascot == null
          ? const Center(child: CircularProgressIndicator())
          : ValueListenableBuilder(
              valueListenable: _animator.picture,
              builder: (_, picture, _) =>
                  _buildGarden(l10n, today, world, picture, mascot, logged),
            ),
    );
  }

  Widget _buildGarden(
    AppLocalizations l10n,
    String today,
    GardenWorld world,
    GardenPicture picture,
    ({String speciesId, int stage}) mascot,
    int? logged,
  ) {
    final garden = _garden;
    bool thirsty(GardenTile bed) =>
        garden[bed]!.thirstyOn(today) && !picture.pending.contains(bed);
    final free = {
      for (final bed in world.beds)
        if (_isFree(bed)) bed,
    };
    final seeds = _seeds;
    final selected = _selected;
    final plant = garden[selected];
    final shown = picture.garden[selected] ?? plant;
    final moving = _moving && plant != null;
    final choosing = moving || _seed != null;
    final resting =
        seeds.isEmpty && !garden.values.any((plant) => plant.thirstyOn(today));
    final nextToGrow = garden.values
        .where((plant) => plant.healthOn(today).wateringsToGrow == 1)
        .firstOrNull;
    return LayoutBuilder(
      builder: (_, constraints) => Column(
        children: [
          Expanded(
            child: GardenScene(
              animator: _animator,
              mascot: mascot,
              world: world,
              garden: garden,
              today: today,
              choosing: choosing,
              liveBeds: {
                if (choosing || seeds.isNotEmpty) ...free,
                if (!choosing) ...garden.keys,
              },
              selected: selected,
              onBed: _tapBed,
              butterflies: logged ?? 0,
            ),
          ),
          GardenPanel(
            maxHeight: constraints.maxHeight * _maxPanelShare,
            child: selected != null && plant != null && shown != null && !moving
                ? PlantDetails(
                    kind: shown.kind,
                    health: shown.healthOn(today),
                    watered: !shown.thirstyOn(today),
                    onWater: thirsty(selected) ? () => _water(selected) : null,
                    onMove: picture.pending.contains(selected)
                        ? null
                        : () => _startMove(selected),
                    onClose: _clear,
                  )
                : resting && !choosing
                ? GardenAtRest(
                    hint: nextToGrow == null
                        ? l10n.gardenAllWatered
                        : l10n.gardenGrowsTomorrow(
                            l10n.plantName(nextToGrow.kind).toLowerCase(),
                          ),
                    butterflies: logged == null
                        ? null
                        : math.min(logged, maxButterflies),
                    onLogAction: () => context.push(appRoutes.actionLog),
                  )
                : SeedTray(
                    hint: switch (null) {
                      _ when moving => l10n.gardenChooseMoveBed(
                        l10n.plantName(plant.kind).toLowerCase(),
                      ),
                      _ when _seed != null => l10n.gardenChooseBed,
                      _ when selected != null && seeds.isNotEmpty =>
                        l10n.gardenChooseSeedForBed,
                      _ when seeds.isEmpty || garden.keys.any(thirsty) =>
                        l10n.gardenTapThirsty,
                      _ => l10n.gardenChooseSeed,
                    },
                    seeds: moving ? const {} : seeds,
                    chosen: _seed,
                    onSeed: _tapSeed,
                    onCancel: choosing ? _clear : null,
                  ),
          ),
        ],
      ),
    );
  }
}

/// A spinner that turns into an offline message when the server is silent.
class _Loading extends StatefulWidget {
  const _Loading({required this.onRetry});

  final VoidCallback onRetry;

  @override
  State<_Loading> createState() => _LoadingState();
}

class _LoadingState extends State<_Loading> {
  static const Duration _patience = Duration(seconds: 5);

  late Timer _timer;
  bool _late = false;

  @override
  void initState() {
    super.initState();
    _wait();
  }

  void _wait() => _timer = Timer(_patience, () => setState(() => _late = true));

  void _retry() {
    setState(() => _late = false);
    _wait();
    widget.onRetry();
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Center(
    child: _late
        ? ErrorDisplay(
            message: AppLocalizations.of(context).errorNetwork,
            onRetry: _retry,
          )
        : const CircularProgressIndicator(),
  );
}
