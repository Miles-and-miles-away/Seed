import 'dart:async';
import 'dart:math' as math;

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/app_logger.dart';
import 'package:seed_app/core/utils/haptics.dart';
import 'package:seed_app/core/utils/reduce_motion.dart';
import 'package:seed_app/features/actions/presentation/providers/actions_providers.dart';
import 'package:seed_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:seed_app/features/garden/data/garden_repository.dart';
import 'package:seed_app/features/garden/domain/garden_account.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_life_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';
import 'package:seed_app/features/garden/presentation/garden_animator.dart';
import 'package:seed_app/features/garden/presentation/garden_camera.dart';
import 'package:seed_app/features/garden/presentation/garden_labels.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_providers.dart';
import 'package:seed_app/features/garden/presentation/providers/garden_purchase.dart';
import 'package:seed_app/features/garden/presentation/providers/mascot_sleep.dart';
import 'package:seed_app/features/garden/presentation/widgets/birthday_gift.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_celebration.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_controls.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_map.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_panel.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_scene.dart';
import 'package:seed_app/features/garden/presentation/widgets/thirst_hint.dart';
import 'package:seed_app/features/mascot/mascot.dart';
import 'package:seed_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';
import 'package:seed_app/shared/providers/analytics_providers.dart';
import 'package:seed_app/shared/widgets/error_display.dart';
import 'package:seed_app/shared/widgets/messages.dart';

/// How often a magic drop starts a rain shower.
const double luckyRainChance = 0.1;

@visibleForTesting
math.Random gardenLuckRandom = math.Random();

/// The garden, where the mascot strolls and tends the plants that the
/// user puts in the beds.
class GardenScreen extends ConsumerStatefulWidget {
  const GardenScreen({this.seed, super.key});

  /// A seed to plant. The garden takes it only when it changes.
  final PlantKind? seed;

  @override
  ConsumerState<GardenScreen> createState() => _GardenScreenState();
}

class _GardenScreenState extends ConsumerState<GardenScreen>
    with SingleTickerProviderStateMixin {
  /// The garden keeps this share of the screen, whatever the panel says.
  static const double _sceneShare = 0.55;
  static const double _smallestPanel = 120;

  /// Days without a watering after which the garden greets the user.
  static const int _daysAway = 3;

  /// Drops every second tick of a 120 Hz screen, and none at 60 or 90 Hz.
  static const Duration _shortestFrame = Duration(milliseconds: 10);

  static const int _giftPage = 1;
  static const int _plantPage = 2;
  static const int _shopPage = 4;

  final GardenAnimator _animator = GardenAnimator();
  final GardenCamera _camera = GardenCamera();
  final GlobalKey _panelKey = GlobalKey();
  final GlobalKey _sceneKey = GlobalKey();
  final GlobalKey _shopKey = GlobalKey();
  late final Ticker _ticker = createTicker(_onTick);
  Duration _lastTick = Duration.zero;

  /// The plants in the user's beds, with water that is still to be saved.
  Garden _garden = const {};
  GardenTile? _selected;

  /// The selected plant before its last water, or null without one.
  PlantHealth? _beforeWater;

  /// Whether the selected plant just had its magic drop.
  bool _hadMagic = false;

  /// The bed under a magic drop, if any.
  GardenTile? _magicBed;

  /// The last magic drop without a plant, which gets one save.
  MagicDrop? _lostDrop;
  bool _welcomeAsked = false;
  bool _onScreen = true;

  /// Whether the mascot has greeted the user after this break.
  bool _welcomedBack = false;

  /// Whether a page of the walkthrough is open.
  bool _onTour = false;
  bool? _asleep;
  late final Waterings _waterings;
  late ScaffoldMessengerState _messenger;
  late AppLocalizations _l10n;

  @override
  void initState() {
    super.initState();
    _waterings = ref.read(wateringsProvider.notifier);
    ref
      ..listenManual(gardenProvider, (_, _) => _sync())
      ..listenManual(magicBedProvider, (_, _) => _sync())
      ..listenManual(gardenWorldProvider, (_, _) => _sync())
      ..listenManual(gardenDayProvider, (_, _) => _sync())
      ..listenManual(gardenAccountProvider, (_, _) => _welcome())
      ..listenManual(gardenPurchaseProvider, (_, purchase) {
        if (purchase case (item: RainItem(), outcome: PurchaseOutcome.bought)) {
          _animator.rain();
          if (_animator.reduceMotion) _tell(_l10n.gardenShopRained);
        }
      })
      ..listenManual(
        walkthroughFoundProvider,
        (_, _) => _welcome(),
        fireImmediately: true,
      );
    _sync();
    ref.listenManual(
      mascotAsleepProvider,
      (_, _) => _syncNight(),
      fireImmediately: true,
    );
    ref
      ..listenManual(walkthroughFoundProvider, (_, _) => _syncNight())
      ..listenManual(
        isBedTimeProvider,
        (_, bedTime) => _animator.drowsy = bedTime,
        fireImmediately: true,
      );
  }

  /// A garden that opens at night shows the mascot asleep already.
  void _syncNight() {
    final night = ref.read(mascotAsleepProvider);
    final found = ref.read(walkthroughFoundProvider);
    if (night == null || found == null) return;
    final asleep = night && !_onTour && hasPassedGardenTour(found);
    if (asleep == _asleep) return;
    _animator.setNight(enabled: asleep, atOnce: _asleep == null || !_onScreen);
    _asleep = asleep;
  }

  void _wake() => ref.read(mascotAsleepProvider.notifier).wake();

  void _sync() {
    _garden = ref.read(gardenProvider).value ?? const {};
    _magicBed = ref.read(magicBedProvider);
    _animator.sync(
      _garden,
      world: ref.read(gardenWorldProvider),
      today: ref.read(gardenDayProvider),
      magicBed: _magicBed,
    );
    _forgetLostDrop();
  }

  MagicDrop? get _magicDrop =>
      magicDropOf(ref.read(gardenDocProvider).value ?? const {});

  /// A magic drop whose plant has gone, or is full grown, goes too.
  void _forgetLostDrop() {
    final drop = _magicDrop;
    final uid = ref.read(userIdProvider);
    if (uid == null || drop == null || _magicBed != null) return;
    if (drop == _lostDrop) return;
    _lostDrop = drop;
    unawaited(
      ref
          .read(gardenRepositoryProvider)
          .dropMagicDrop(uid, drop)
          .catchError(
            (Object error) =>
                appLogger.warning('Lost magic drop not cleared: $error'),
          ),
    );
  }

  /// Once the walkthrough that hands it over has passed, the first seed
  /// just arrives.
  void _welcome() {
    if (hasPassedGardenTour(ref.read(walkthroughFoundProvider))) {
      _giveFirstSeed();
    }
  }

  void _giveFirstSeed() {
    final uid = ref.read(userIdProvider);
    final account = ref.read(gardenAccountProvider).value;
    if (uid == null || account == null || account.welcomed || _welcomeAsked) {
      return;
    }
    _welcomeAsked = true;
    unawaited(
      ref
          .read(gardenRepositoryProvider)
          .claimWelcomeSeed(uid)
          // The rules refuse a seed that another device has claimed.
          .onError<FirebaseException>(
            (error, _) => appLogger.info('First seed refused: $error'),
            test: (error) => error.code == 'permission-denied',
          )
          .catchError(_onSaveFailed),
    );
  }

  Rect? _spotlight(int page) {
    Rect? on(GlobalKey key, Rect? Function(RenderBox box) part) {
      final box = key.currentContext?.findRenderObject() as RenderBox?;
      return box == null
          ? null
          : part(box)?.shift(box.localToGlobal(Offset.zero));
    }

    Rect whole(RenderBox box) => Offset.zero & box.size;

    return switch (page) {
      _giftPage || _plantPage => on(_panelKey, whole),
      _shopPage =>
        on(_sceneKey, (_) => _camera.shopOnScreen) ?? on(_shopKey, whole),
      _ => null,
    };
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.of(context);
    _l10n = AppLocalizations.of(context);
    final still = reduceMotionOf(context);
    _camera
      ..reduceMotion = still
      ..showsAll = MediaQuery.accessibleNavigationOf(context);
    _animator.setReduceMotion(enabled: still);
    final onScreen = TickerMode.valuesOf(context).enabled;
    if (!onScreen && _onScreen && _selected == null) _camera.follow();
    // A refused first seed gets one more try with each visit.
    if (onScreen && !_onScreen) {
      _welcomeAsked = false;
      _welcome();
    }
    _onScreen = onScreen;
    if (still) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _lastTick = Duration.zero;
      unawaited(_ticker.start());
    }
  }

  @override
  void didUpdateWidget(GardenScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final seed = widget.seed;
    if (seed == null || seed == oldWidget.seed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
      unawaited(_plantSeed(seed));
    });
  }

  @override
  void dispose() {
    _waterings.save();
    _ticker.dispose();
    _animator.dispose();
    _camera.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final frame = elapsed - _lastTick;
    if (frame < _shortestFrame) return;
    _lastTick = elapsed;
    _animator.tick(frame.inMicroseconds / Duration.microsecondsPerSecond);
  }

  void _reload() => reloadGarden(ref);

  void _clear() => _select(null);

  void _select(GardenTile? bed) {
    setState(() => _selected = bed);
    _camera.showDetails(bed == null ? null : _placeOf(bed));
  }

  Map<PlantKind, int> get _seeds =>
      ref.read(gardenAccountProvider).value?.seeds ?? const {};

  bool _isPending(GardenTile bed) =>
      _animator.picture.value.pending.contains(bed);

  bool _isFree(GardenTile bed) => !_garden.containsKey(bed) && !_isPending(bed);

  Set<GardenTile> get _freeBeds =>
      ref.read(gardenWorldProvider).beds.where(_isFree).toSet();

  void _tapBed(GardenTile? bed) {
    if (bed == null || bed == _selected && !_garden.containsKey(bed)) {
      _clear();
    } else {
      if (bed != _selected) {
        _beforeWater = null;
        _hadMagic = false;
      }
      _water(bed);
      _select(bed);
    }
  }

  /// Plants in the chosen bed, or in one that the user picks on the map.
  Future<void> _plantSeed(PlantKind kind) async {
    if (!_seeds.containsKey(kind)) return;
    final chosen = _selected;
    if (chosen != null && _isFree(chosen)) return _plant(chosen, kind);
    final free = _freeBeds;
    final bed = await _openMap(
      title: free.isEmpty ? _l10n.gardenNoFreeBed : _l10n.gardenChooseBed,
      liveBeds: free,
    );
    if (bed != null && mounted) _plant(bed, kind);
  }

  void _plant(GardenTile bed, PlantKind kind) {
    if (_isFree(bed) && _seeds.containsKey(kind)) {
      _animator.plant(bed);
      _save((garden, uid) => garden.plant(uid, bed, kind));
      unawaited(
        ref
            .read(analyticsServiceProvider)
            .logSeedPlanted(kind: kind.name)
            .catchError(
              (Object error) =>
                  appLogger.warning('Planting event not logged: $error'),
            ),
      );
      _camera.follow();
    } else {
      _tell(_l10n.gardenPlantGone, problem: true);
    }
    _clear();
  }

  Future<GardenTile?> _openMap({
    required String title,
    required Set<GardenTile> liveBeds,
    bool showsShop = false,
  }) async {
    final mascotPath = ref.read(activeMascotAssetPathProvider);
    if (mascotPath == null) return null;
    return showGardenMap(
      context,
      title: title,
      world: ref.read(gardenWorldProvider),
      garden: _garden,
      today: ref.read(gardenDayProvider),
      magicBed: _magicBed,
      liveBeds: liveBeds,
      mascotPath: mascotPath,
      mascotAt: _animator.gardener.position,
      onShop: showsShop || liveBeds.isEmpty ? _openShop : null,
    );
  }

  Future<void> _lookAround() async {
    final world = ref.read(gardenWorldProvider);
    final bed = await _openMap(
      title: _l10n.gardenMapTitle,
      liveBeds: world.beds.toSet(),
      showsShop: true,
    );
    if (bed == null || !mounted) return;
    if (!ref.read(gardenWorldProvider).contains(bed)) return;
    _lookAt(bed);
    _animator.visit(bed, onStart: () => _camera.followFrom(_placeOf(bed)));
  }

  static Offset _placeOf(GardenTile bed) =>
      Offset(bed.x.toDouble(), bed.y.toDouble());

  void _lookAt(GardenTile bed) => _camera.lookAt(_placeOf(bed));

  Future<void> _openShop() async {
    final item = await context.push<ShopItem>(appRoutes.gardenShop);
    if (!mounted) return;
    switch (item) {
      case SeedItem(:final kind):
        await _plantSeed(kind);
      case ExpansionItem(:final place) || BiomeItem(:final place):
        _lookAt(
          ref
              .read(gardenWorldProvider)
              .beds
              .lastWhere((bed) => placeOf(bed) == place),
        );
      case RainItem() || null:
        break;
    }
  }

  Future<void> _openGift() async {
    final uid = ref.read(userIdProvider);
    final account = ref.read(gardenAccountProvider).value;
    final due = ref.read(birthdaySeedsProvider);
    if (uid == null || account == null || due < 1) return;
    _save((garden, uid) => garden.claimBirthdaySeeds(uid, account, due));
    final plants = await showGardenCelebration(
      context,
      title: _l10n.gardenGiftOpened(
        due,
        ref.read(birthdayMascotNameProvider) ?? _l10n.gardenYourMascot,
      ),
      art: const CustomPaint(
        size: Size.square(celebrationArtSize),
        painter: SeedPortrait(PlantKind.lavender),
      ),
      actionLabel: _l10n.gardenShopPlantNow,
      laterLabel: _l10n.gardenGiftLater,
    );
    if (plants && mounted) await _plantSeed(PlantKind.lavender);
  }

  /// Takes the magic drop on the plant in the selected [bed], or else waters
  /// the plant if it wants water.
  void _water(GardenTile bed) {
    final plant = _garden[bed];
    final today = ref.read(gardenDayProvider);
    final drop = _magicDrop;
    if (plant != null && drop != null && bed == _magicBed) {
      _beforeWater = null;
      _hadMagic = true;
      _animator.water(bed);
      _waterings.save();
      final lastDay = ref.read(gardenAccountProvider).value?.wateredOn ?? '';
      _save(
        (garden, uid) => garden.claimMagicDrop(
          uid,
          drop,
          _garden,
          lastDay: lastDay,
          today: today,
        ),
      );
      final lucky = gardenLuckRandom.nextDouble() < luckyRainChance;
      appLogger.debug('Magic drop: lucky rain roll gave $lucky');
      if (lucky) _luckyRain(bed, today);
      return;
    }
    if (plant == null || !plant.thirstyOn(today)) return;
    _beforeWater = plant.healthOn(today);
    _hadMagic = false;
    _animator.water(bed);
    hapticLight();
    _waterings.water(bed, plant.wateredOn(today), onError: _onWaterFailed);
  }

  /// Rain on every thirsty plant but the one in [from], which had the drop.
  void _luckyRain(GardenTile from, GardenDay today) {
    final thirsty = {
      for (final MapEntry(key: bed, value: plant) in _garden.entries)
        if (bed != from && plant.thirstyOn(today)) bed: plant.wateredOn(today),
    };
    if (thirsty.isEmpty) return;
    for (final MapEntry(key: bed, value: plant) in thirsty.entries) {
      _waterings.water(bed, plant, onError: _onWaterFailed);
    }
    _animator.rain();
    _tell(_l10n.gardenLuckyRain);
  }

  Future<void> _move(GardenTile from) async {
    final kind = _garden[from]?.kind;
    if (kind == null) return;
    final free = _freeBeds;
    final to = await _openMap(
      title: free.isEmpty
          ? _l10n.gardenNoFreeBed
          : _l10n.gardenChooseMoveBed(_l10n.plantName(kind).toLowerCase()),
      liveBeds: free,
    );
    if (to == null || !mounted) return;
    final plant = _garden[from];
    if (plant != null && plant.kind == kind && _isFree(to)) {
      _animator.move(from, to);
      _waterings.save();
      _save((garden, uid) => garden.move(uid, from, to, plant));
      _camera.follow();
    } else {
      _tell(_l10n.gardenPlantGone, problem: true);
    }
    _clear();
  }

  /// Offline, the write ends only with the next connection, so the garden
  /// goes on without it.
  void _save(Future<void> Function(GardenRepository garden, String uid) write) {
    final uid = ref.read(userIdProvider);
    if (uid == null) return;
    hapticLight();
    unawaited(
      write(ref.read(gardenRepositoryProvider), uid).catchError(_onSaveFailed),
    );
  }

  /// Reports also when the user has left the garden meanwhile.
  void _onSaveFailed(Object error) {
    appLogger.warning('Garden write failed: $error');
    _tell(_l10n.errorGeneric, problem: true);
  }

  void _onWaterFailed(Object error) {
    appLogger.warning('Garden water failed: $error');
    _tell(_l10n.gardenWaterNotSaved, problem: true);
  }

  void _tell(String message, {bool problem = false}) {
    _messenger.hideCurrentSnackBar();
    showMessage(_messenger, message, problem: problem);
  }

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(gardenDayProvider);
    final stored = ref.watch(gardenProvider);
    final account = ref.watch(gardenAccountProvider);
    final world = ref.watch(gardenWorldProvider);
    final logged = ref.watch(todayActionsProvider).value?.length;
    final assetPath = ref.watch(activeMascotAssetPathProvider);
    final mascot = assetPath == null ? null : drawnMascotStage(assetPath);
    final loaded = stored.hasValue && account.hasValue;
    final welcomed = account.value?.welcomed ?? false;
    final hasGift = ref.watch(birthdaySeedsProvider) > 0;
    final passedTour = hasPassedGardenTour(ref.watch(walkthroughFoundProvider));
    _animator.speciesId = mascot?.speciesId;
    _animator.growth = ref.watch(activeMascotGrowthProvider);
    if (mascot != null) _animator.gardener.mascotStage = mascot.stage;
    if (loaded && mascot != null) _welcomeBack(today);
    return Scaffold(
      appBar: AppBar(title: Text(_l10n.gardenTitle), centerTitle: true),
      body: WalkthroughTrigger(
        item: WalkthroughItem.garden,
        enabled: loaded && mascot != null,
        spotlight: _spotlight,
        onPage: (page) {
          _camera.setFrozen(enabled: page != null);
          final toured = _onTour && page == null;
          _onTour = page != null;
          if (toured) _wake();
          _syncNight();
          if (page != 0) _giveFirstSeed();
        },
        skipPages: {
          if (welcomed) _giftPage,
          if (welcomed && _garden.isNotEmpty) _plantPage,
        },
        child: !loaded && (stored.hasError || account.hasError)
            ? Center(child: ErrorDisplay(onRetry: _reload))
            : ref.watch(allMascotsProvider).value?.isEmpty ?? false
            ? const _NoMascot()
            : !loaded || mascot == null
            ? _Loading(onRetry: _reload)
            : Listener(
                onPointerDown: (_) => _camera.hold(),
                onPointerUp: (_) => _camera.release(),
                onPointerCancel: (_) => _camera.release(),
                child: ValueListenableBuilder(
                  valueListenable: _animator.picture,
                  builder: (_, picture, _) => _buildGarden(
                    today,
                    world,
                    picture,
                    mascot,
                    logged,
                    hasGift: hasGift,
                    passedTour: passedTour,
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildGarden(
    GardenDay today,
    GardenWorld world,
    GardenPicture picture,
    ({String speciesId, int stage}) mascot,
    int? logged, {
    required bool hasGift,
    required bool passedTour,
  }) {
    final free = _freeBeds;
    final name = ref.watch(activeMascotProvider).value?.name;
    final asleep = ref.watch(mascotAsleepProvider) ?? false;
    final sleeper = asleep && name != null ? (name: name, onWake: _wake) : null;
    return LayoutBuilder(
      builder: (_, constraints) => Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                GardenScene(
                  key: _sceneKey,
                  animator: _animator,
                  camera: _camera,
                  mascot: mascot,
                  world: world,
                  garden: _garden,
                  today: today,
                  openBeds: _seeds.isEmpty ? const {} : free,
                  liveBeds: {...free, ..._garden.keys},
                  selected: _selected,
                  onBed: _tapBed,
                  onShop: _openShop,
                  butterflies: logged ?? 0,
                  sleeper: sleeper,
                ),
                Positioned(
                  left: spacingSm,
                  right: spacingSm,
                  bottom: spacingSm,
                  child: GardenControls(
                    shopKey: _shopKey,
                    showsShop: _camera.showsShop,
                    following: _camera.following,
                    onFollow: _camera.follow,
                    onMap: _lookAround,
                    onShop: _openShop,
                  ),
                ),
                if (hasGift)
                  Align(
                    alignment: Alignment.topLeft,
                    child: BirthdayGift(onOpen: _openGift),
                  ),
              ],
            ),
          ),
          GardenPanel(
            key: _panelKey,
            maxHeight: math.max(
              _smallestPanel,
              constraints.maxHeight -
                  MediaQuery.heightOf(context) * _sceneShare,
            ),
            child: _buildPanel(today, picture, logged, passedTour: passedTour),
          ),
        ],
      ),
    );
  }

  Widget _buildPanel(
    GardenDay today,
    GardenPicture picture,
    int? logged, {
    required bool passedTour,
  }) {
    final garden = _garden;
    final account = ref.read(gardenAccountProvider).value;
    final seeds = _seeds;
    final selected = _selected;
    final plant = garden[selected];
    if (selected != null && plant != null) {
      final shown = picture.garden[selected] ?? plant;
      final pending = picture.pending.contains(selected);
      final kind = shown.kind;
      if (kind == null) {
        return PlantHeader(
          painter: const PlantPortrait(null),
          about: _l10n.gardenMysteryAbout,
          onClose: _clear,
        );
      }
      return PlantDetails(
        kind: kind,
        plant: shown,
        beforeWater: _beforeWater,
        hadMagic: _hadMagic,
        today: today,
        logged: account?.actionCounts[kind.category] ?? 0,
        onWater: selected == _magicBed || plant.thirstyOn(today)
            ? () => _water(selected)
            : null,
        onMove: pending ? null : () => _move(selected),
        onClose: _clear,
      );
    }
    final thirsty = [
      for (final MapEntry(key: bed, value: plant) in garden.entries)
        if (bed == _magicBed || plant.thirstyOn(today)) bed,
    ];
    ThirstHint thirstHint() => ThirstHint(
      camera: _camera,
      thirsty: thirsty,
      welcomeBack: _wasAway(today),
      onGo: _lookAt,
    );
    // Offers no seed to buy while the walkthrough still brings the first.
    if (seeds.isEmpty &&
        garden.isEmpty &&
        account?.welcomed == false &&
        !passedTour) {
      return const SizedBox.shrink();
    }
    if (seeds.isEmpty && (garden.isEmpty || selected != null)) {
      // The sunflower has no lock, so the price alone decides.
      final affordable = (account?.balance ?? 0) >= seedPrice;
      final hint = garden.isEmpty
          ? _l10n.gardenNothingYet
          : _l10n.gardenBagEmpty;
      final close = selected == null ? null : CloseButton(onPressed: _clear);
      return MediaQuery.withClampedTextScaling(
        maxScaleFactor: largestPanelHintScale,
        child: GardenNextStep(
          hint: hint,
          trailing: close,
          note: affordable ? _l10n.gardenBuySeed : _l10n.gardenEarnSeed,
          label: affordable ? _l10n.gardenShopTitle : _l10n.homeLogAction,
          icon: affordable ? Icons.storefront : Icons.add,
          onPressed: affordable
              ? _openShop
              : () => context.push(appRoutes.actionLog),
        ),
      );
    }
    if (seeds.isEmpty) {
      final plants = garden.values.where((plant) => plant.kind != null);
      if (thirsty.isNotEmpty) {
        return GardenAtRest(
          hint: thirstHint(),
          notes: _thirstNotes(plants, today),
        );
      }
      final [first, ...notes] = _restLines(plants, today, logged, account);
      return GardenAtRest(hint: PanelHint(first), notes: notes);
    }
    return SeedTray(
      hint: switch (null) {
        _ when selected != null => PanelHint(
          _l10n.gardenChooseSeedForBed,
          trailing: TextButton(
            onPressed: _clear,
            child: Text(_l10n.buttonCancel),
          ),
        ),
        _ when thirsty.isNotEmpty => thirstHint(),
        _ when garden.isEmpty && !passedTour => const SizedBox.shrink(),
        _ when garden.isEmpty => PanelHint(_l10n.gardenFirstSeed),
        _ when _freeBeds.isEmpty => PanelHint(_l10n.gardenNoFreeBed),
        _ => PanelHint(_l10n.gardenChooseSeed),
      },
      seeds: seeds,
      onSeed: _plantSeed,
    );
  }

  /// The mascot greets once after each break.
  void _welcomeBack(GardenDay today) {
    if (!_onScreen || _onTour) return;
    final away = _wasAway(today);
    if (away && !_welcomedBack) _animator.welcomeBack();
    _welcomedBack = away;
  }

  /// Whether the garden has had no water and no action for some days.
  bool _wasAway(GardenDay today) {
    final days = _garden.values.map((plant) => plant.lastWatered);
    final last = days.fold('', (a, b) => a.compareTo(b) > 0 ? a : b);
    return last.isNotEmpty && today.daysSinceCare(last) >= _daysAway;
  }

  List<String> _thirstNotes(Iterable<GardenPlant> plants, GardenDay today) {
    final growing = plants
        .where((plant) => plant.healthOn(today).wateringsToGrow == 1)
        .firstOrNull;
    return [
      if (plants.any((plant) => plant.healthOn(today).dry)) _l10n.gardenDryHint,
      if (growing != null)
        _l10n.gardenGrowsTomorrow(_l10n.plantName(growing.kind).toLowerCase()),
    ];
  }

  /// The eco action comes first, and the water after it.
  List<String> _restLines(
    Iterable<GardenPlant> plants,
    GardenDay today,
    int? logged,
    GardenAccount? account,
  ) {
    final next = account == null ? null : nearestUnlock(account);
    return [
      if (logged == 0)
        _l10n.gardenInviteButterfly
      else if (logged != null)
        _l10n.gardenButterflies(math.min(logged, maxButterflies)),
      if (plants.any((plant) => plant.hadWaterOn(today.date)))
        _l10n.gardenAllWatered
      else
        _l10n.gardenNoWaterToday,
      if (next != null && logged != 0)
        _l10n.gardenNearestUnlock(
          next.missing,
          next.kind.category!.name,
          _l10n.plantName(next.kind).toLowerCase(),
        ),
    ];
  }
}

class _NoMascot extends StatelessWidget {
  const _NoMascot();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(spacingXl),
        child: GardenNextStep(
          hint: l10n.mascotSelectionTitle,
          note: l10n.mascotSelectionSubtitle,
          label: l10n.mascotSelectionConfirm,
          icon: Icons.pets,
          onPressed: () => context.push(appRoutes.mascotSelection),
        ),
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
            message: AppLocalizations.of(context).gardenOffline,
            onRetry: _retry,
          )
        : const CircularProgressIndicator(),
  );
}
