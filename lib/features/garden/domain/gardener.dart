import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:seed_app/features/garden/domain/garden_grid.dart';

/// What the mascot is doing right now.
enum GardenerActivity { rest, walk, admire, plant, water, cheer, sleep }

/// Strolling speed at each evolution stage of the mascot.
const List<double> gardenerTilesPerSecond = [1.7, 2.0, 2.3, 2.6];

/// The mascot hurries on a long way, to end the walk in about this time.
const double maxWalkSeconds = 4;

/// The legs cannot show a faster walk, so a long queue takes longer.
const double maxTilesPerSecond = 8;
const double _maxWorkPace = 5;
const double cheerSeconds = 1.3;

/// The mascot works faster on a queue, to end a short one in this time.
const double maxQueueSeconds = 18;

/// Length of each task, and the share of it after which the bed changes.
const Map<GardenerActivity, ({double seconds, double reveal})> taskTimings = {
  GardenerActivity.plant: (seconds: 2.4, reveal: 0.62),
  GardenerActivity.water: (seconds: 2.6, reveal: 0.95),
};

const double _minRestSeconds = 1.2;
const double _maxRestSeconds = 3.4;
const double _admireSeconds = 2.6;
const double _admireChance = 0.55;

/// Where the mascot sleeps: on the cobbles beside the shop hut. Between two
/// biomes it lies further back, clear of the plants in front.
Offset sleepSpotOf(GardenWorld world) =>
    switch ((world.sizes[GardenPlace.left], world.sizes[GardenPlace.right])) {
      (null, _?) => const Offset(-2.04, -0.06),
      (_?, _?) => const Offset(-0.6, -3),
      _ => const Offset(-0.06, -2.04),
    };

/// One thing to do at a bed. [onStart] runs as the mascot sets off, and
/// [onReveal] when the bed should change.
class GardenerTask {
  const GardenerTask(this.activity, this.bed, {this.onStart, this.onReveal});

  final GardenerActivity activity;
  final GardenTile bed;
  final void Function()? onStart;
  final void Function()? onReveal;
}

/// The mascot's life in the garden: it strolls along the paths by itself
/// and leaves the stroll for the tasks it is given, in order.
class Gardener {
  Gardener({
    required math.Random random,
    GardenTile start = _home,
    GardenWorld? world,
  }) : _random = random,
       _tile = start,
       _world = world ?? GardenWorld();

  /// A path of the home, which every garden has, beside the beds.
  static const GardenTile _home = (x: 3, y: 6);

  /// The crossroads, which every garden has in front of the shop hut.
  static const GardenTile _crossroads = (x: 0, y: 0);

  final math.Random _random;
  final List<GardenerTask> _tasks = [];
  final List<GardenTile> _route = [];

  /// Beds worth a stop, kept current by the owner.
  Set<GardenTile> planted = const {};

  /// Beds that ask for water, which a stroll does not end in front of.
  Set<GardenTile> thirsty = const {};

  /// The evolution stage of the mascot, from 1.
  int mascotStage = 1;

  /// Whether the mascot sleeps when it has nothing to do.
  bool night = false;

  /// How far the mascot has gone from the crossroads to its sleep spot.
  double _bedShare = 0;

  GardenWorld _world;
  GardenTile _tile;
  double _speed = gardenerTilesPerSecond.first;
  GardenerTask? _pacedFor;
  double _workPace = 1;
  double _timeLeft = 0;
  double _stepShare = 0;
  double _restFor = 1;
  bool _revealed = false;
  GardenTile? _focus;

  GardenerActivity activity = GardenerActivity.rest;

  /// Seconds since [activity] began.
  double seconds = 0;

  bool facingLeft = false;

  /// Walking up the screen. At every stop and every task it faces the user.
  bool get facingAway {
    if (_route.isEmpty) return activity == GardenerActivity.walk && _isBedtime;
    final next = _route.first;
    return next.x < _tile.x || next.y < _tile.y;
  }

  bool get _isBedtime => night && _tasks.isEmpty;

  /// The bed the mascot works at or looks at, if any.
  GardenTile? get focus => _focus;

  /// The task under way or being walked to.
  GardenerTask? get task => _tasks.firstOrNull;

  /// The current task's bed has changed and the mascot is finishing.
  bool get revealed => _revealed;

  Offset get position {
    final from = Offset(_tile.x.toDouble(), _tile.y.toDouble());
    if (_bedShare > 0) return sleepSpotOf(_world) * _bedShare;
    if (_route.isEmpty) return from;
    final next = _route.first;
    final to = Offset(next.x.toDouble(), next.y.toDouble());
    return Offset.lerp(from, to, _stepShare)!;
  }

  GardenWorld get world => _world;

  /// The ground to walk on. The mascot goes home from ground that is gone.
  set world(GardenWorld next) {
    final used = [_tile, ..._route, for (final task in _tasks) task.bed];
    if (!used.every(next.contains)) {
      finishTasks();
      _route.clear();
      _stepShare = 0;
      _tile = _home;
      _begin(GardenerActivity.rest);
    }
    _world = next;
    if (activity == GardenerActivity.sleep) _faceSpot(toBed: true);
  }

  double get _strollSpeed => gardenerTilesPerSecond[mascotStage - 1];

  /// Tiles per second of the walk under way.
  double get speed => _speed;

  /// A visit gives way to any later task, so a new one replaces it.
  void addTask(GardenerTask task) {
    _tasks
      ..removeWhere((task) => task.activity == GardenerActivity.admire)
      ..add(task);
    _timeLeft = maxQueueSeconds;
  }

  /// Forgets the tasks at [bed], bar one that has already changed it.
  void dropTasks(GardenTile bed) {
    final current = task;
    _tasks.removeWhere(
      (task) => task.bed == bed && !(_revealed && task == current),
    );
    if (task != current && activity != GardenerActivity.walk) _next();
  }

  /// Does every task at once, for people who prefer no motion.
  void finishTasks() {
    if (_tasks.isEmpty) return;
    _bedShare = 0;
    while (_tasks.isNotEmpty) {
      final task = _tasks.removeAt(0);
      _route.clear();
      _stepShare = 0;
      _tile = _wayTo(task.bed).lastOrNull ?? _tile;
      _face(task.bed);
      if (!_revealed) task.onReveal?.call();
      _revealed = false;
    }
    _focus = null;
    _begin(GardenerActivity.rest);
  }

  /// Puts the mascot asleep at its spot by night, or on its feet by day.
  void settleNight() {
    if (night == (activity == GardenerActivity.sleep)) return;
    if (!night && _bedShare == 0) return;
    _route.clear();
    _stepShare = 0;
    _focus = null;
    _tile = _crossroads;
    _bedShare = night ? 1 : 0;
    _faceSpot(toBed: night);
    _begin(night ? GardenerActivity.sleep : GardenerActivity.rest);
  }

  /// Makes a rest or a look at a plant last for [seconds] or more.
  void restAtLeast(double seconds) => _restFor = math.max(_restFor, seconds);

  void update(double dt) {
    _timeLeft -= dt;
    seconds += taskTimings.containsKey(activity) ? dt * _workPace : dt;
    switch (activity) {
      case GardenerActivity.walk:
        _walk(dt);
      case GardenerActivity.rest || GardenerActivity.admire:
        if (_tasks.isNotEmpty || seconds >= _restFor) _next();
      case GardenerActivity.cheer:
        if (seconds >= cheerSeconds) _next();
      case GardenerActivity.plant || GardenerActivity.water:
        _work();
      case GardenerActivity.sleep:
        if (!_isBedtime) _next();
    }
  }

  void _begin(GardenerActivity next) {
    activity = next;
    seconds = 0;
  }

  void _next() {
    _focus = null;
    if (_bedShare > 0) {
      _speed = _strollSpeed;
      _begin(GardenerActivity.walk);
      return;
    }
    final task = _tasks.firstOrNull;
    if (task != null) {
      _headFor(task);
      return;
    }
    if (night) {
      if (activity == GardenerActivity.cheer) {
        _rest();
      } else {
        _goToBed();
      }
      return;
    }
    final spots = [
      for (final bed in planted) ...tendingTiles(bed).where(_isClear),
    ];
    final paths = _world.paths.where(_isClear).toList();
    final stops = spots.isNotEmpty && _random.nextDouble() < _admireChance
        ? spots
        : paths;
    final target = stops[_random.nextInt(stops.length)];
    _speed = _strollSpeed;
    final way = _world.route(_tile, target, _random);
    final reach = (_speed * maxWalkSeconds).floor();
    var stop = way.take(reach).toList().lastIndexWhere(_isClear);
    if (stop < 0) stop = way.indexWhere(_isClear);
    _route
      ..clear()
      ..addAll(way.take(stop + 1));
    if (_route.isEmpty) {
      _arrive();
    } else {
      _step();
    }
  }

  void _goToBed() {
    final way = _world.route(_tile, _crossroads, _random);
    _speed = math.max(_strollSpeed, way.length / maxWalkSeconds);
    _route
      ..clear()
      ..addAll(way);
    if (_route.isEmpty) {
      _begin(GardenerActivity.walk);
    } else {
      _step();
    }
  }

  bool _isClear(GardenTile spot) => !thirsty.any((bed) => hidesBed(spot, bed));

  void _headFor(GardenerTask task) {
    final way = _wayTo(task.bed);
    if (!identical(task, _pacedFor)) {
      _pacedFor = task;
      task.onStart?.call();
      final speed = math.max(_strollSpeed, way.length / maxWalkSeconds);
      final needed =
          way.length / speed + (taskTimings[task.activity]?.seconds ?? 0);
      final share = math.max(_timeLeft, 1) / _tasks.length;
      final pace = math.max(1, needed / share);
      _speed = math.min(speed * pace, maxTilesPerSecond);
      _workPace = math.min(pace.toDouble(), _maxWorkPace);
    }
    _route
      ..clear()
      ..addAll(way);
    if (_route.isEmpty) {
      _arrive();
    } else {
      _step();
    }
  }

  /// The way to the nearer work spot of [bed].
  List<GardenTile> _wayTo(GardenTile bed) {
    final [a, b] = [
      for (final spot in tendingTiles(bed)) _world.route(_tile, spot, _random),
    ];
    return b.length < a.length ? b : a;
  }

  void _step() {
    if (activity != GardenerActivity.walk) _begin(GardenerActivity.walk);
    _face(_route.first);
  }

  void _face(GardenTile to) => facingLeft = to.x < _tile.x || to.y > _tile.y;

  void _faceSpot({required bool toBed}) {
    final Offset(:dx, :dy) = sleepSpotOf(_world);
    facingLeft = (dx < dy) == toBed;
  }

  /// Between the crossroads and the sleep spot, where there is no path.
  void _walkToSpot(double dt) {
    final toBed = _isBedtime;
    final step = dt * _speed / sleepSpotOf(_world).distance;
    _bedShare = (_bedShare + (toBed ? step : -step)).clamp(0, 1);
    _faceSpot(toBed: toBed);
    if (toBed && _bedShare == 1) _begin(GardenerActivity.sleep);
    if (!toBed && _bedShare == 0) _next();
  }

  void _walk(double dt) {
    if (_route.isEmpty) return _walkToSpot(dt);
    _stepShare += dt * _speed;
    while (_stepShare >= 1) {
      _stepShare -= 1;
      _tile = _route.removeAt(0);
      final task = _tasks.firstOrNull;
      if (task != null) {
        final share = _stepShare;
        _headFor(task);
        _stepShare = _route.isEmpty ? 0 : share;
      }
      if (activity != GardenerActivity.walk) return;
      if (_route.isEmpty) {
        _stepShare = 0;
        if (!_isBedtime || _tile != _crossroads) _arrive();
        return;
      }
      _face(_route.first);
    }
  }

  void _arrive() {
    _stepShare = 0;
    final task = _tasks.firstOrNull;
    if (task != null && tendingTiles(task.bed).contains(_tile)) {
      _focus = task.bed;
      _face(task.bed);
      _revealed = false;
      _begin(task.activity);
      if (task.activity == GardenerActivity.admire) {
        _tasks.removeAt(0);
        _restFor = _admireSeconds;
      }
      return;
    }
    final beds = planted.where((bed) => tendingTiles(bed).contains(_tile));
    if (beds.isEmpty) return _rest();
    _focus = beds.first;
    _face(beds.first);
    _restFor = _admireSeconds;
    _begin(GardenerActivity.admire);
  }

  void _rest() {
    _restFor =
        _minRestSeconds +
        _random.nextDouble() * (_maxRestSeconds - _minRestSeconds);
    _begin(GardenerActivity.rest);
  }

  void _work() {
    final timing = taskTimings[activity]!;
    final task = _tasks.first;
    if (!_revealed && seconds >= timing.seconds * timing.reveal) {
      _revealed = true;
      task.onReveal?.call();
    }
    if (seconds < timing.seconds) return;
    _tasks.removeAt(0);
    _revealed = false;
    if (_tasks.isNotEmpty) {
      _next();
    } else {
      _begin(GardenerActivity.cheer);
    }
  }
}
