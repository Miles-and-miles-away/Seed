import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:seed_app/features/garden/domain/garden_grid.dart';

/// What the mascot is doing right now.
enum GardenerActivity { rest, walk, admire, plant, water, lift, cheer }

const double gardenerTilesPerSecond = 1.7;
const double cheerSeconds = 1.3;

/// Length of each task, and the share of it after which the bed changes.
const Map<GardenerActivity, ({double seconds, double reveal})> taskTimings = {
  GardenerActivity.plant: (seconds: 2.4, reveal: 0.62),
  GardenerActivity.water: (seconds: 2.6, reveal: 0.95),
  GardenerActivity.lift: (seconds: 1.2, reveal: 0.5),
};

const double _minRestSeconds = 1.2;
const double _maxRestSeconds = 3.4;
const double _admireSeconds = 2.6;
const double _admireChance = 0.55;

/// One thing to do at a bed. [onReveal] runs when the bed should change.
class GardenerTask {
  const GardenerTask(this.activity, this.bed, {this.onReveal});

  final GardenerActivity activity;
  final GardenTile bed;
  final void Function()? onReveal;
}

/// The mascot's life in the garden: it strolls along the paths by itself
/// and leaves the stroll for the tasks it is given, in order.
class Gardener {
  Gardener({required math.Random random, GardenTile start = (x: 4, y: 6)})
    : _random = random,
      _tile = start;

  final math.Random _random;
  final List<GardenerTask> _tasks = [];
  final List<GardenTile> _route = [];

  /// Beds worth a stop, kept current by the owner.
  Set<GardenTile> planted = const {};

  GardenTile _tile;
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
    if (_route.isEmpty) return false;
    final next = _route.first;
    return next.x < _tile.x || next.y < _tile.y;
  }

  /// The bed the mascot works at or looks at, if any.
  GardenTile? get focus => _focus;

  /// The task under way or being walked to.
  GardenerTask? get task => _tasks.firstOrNull;

  /// The current task's bed has changed and the mascot is finishing.
  bool get revealed => _revealed;

  Offset get position {
    final from = Offset(_tile.x.toDouble(), _tile.y.toDouble());
    if (_route.isEmpty) return from;
    final next = _route.first;
    final to = Offset(next.x.toDouble(), next.y.toDouble());
    return Offset.lerp(from, to, _stepShare)!;
  }

  void addTask(GardenerTask task) => _tasks.add(task);

  /// Does every task at once, for people who prefer no motion.
  void finishTasks() {
    if (_tasks.isEmpty) return;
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

  void update(double dt) {
    seconds += dt;
    switch (activity) {
      case GardenerActivity.walk:
        _walk(dt);
      case GardenerActivity.rest || GardenerActivity.admire:
        if (_tasks.isNotEmpty || seconds >= _restFor) _next();
      case GardenerActivity.cheer:
        if (seconds >= cheerSeconds) _next();
      case GardenerActivity.plant ||
          GardenerActivity.water ||
          GardenerActivity.lift:
        _work();
    }
  }

  void _begin(GardenerActivity next) {
    activity = next;
    seconds = 0;
  }

  void _next() {
    _focus = null;
    final task = _tasks.firstOrNull;
    if (task != null) {
      _headFor(task);
      return;
    }
    final spots = [for (final bed in planted) ...tendingTiles(bed)];
    final stops = spots.isNotEmpty && _random.nextDouble() < _admireChance
        ? spots
        : gardenPaths;
    final target = stops[_random.nextInt(stops.length)];
    _route
      ..clear()
      ..addAll(gardenRoute(_tile, target, _random));
    if (_route.isEmpty) {
      _arrive();
    } else {
      _step();
    }
  }

  void _headFor(GardenerTask task) {
    final way = _wayTo(task.bed);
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
      for (final spot in tendingTiles(bed)) gardenRoute(_tile, spot, _random),
    ];
    return b.length < a.length ? b : a;
  }

  void _step() {
    if (activity != GardenerActivity.walk) _begin(GardenerActivity.walk);
    _face(_route.first);
  }

  void _face(GardenTile to) => facingLeft = to.x < _tile.x || to.y > _tile.y;

  void _walk(double dt) {
    _stepShare += dt * gardenerTilesPerSecond;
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
        _arrive();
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
      return;
    }
    final beds = planted.where((bed) => tendingTiles(bed).contains(_tile));
    if (beds.isEmpty) {
      _restFor =
          _minRestSeconds +
          _random.nextDouble() * (_maxRestSeconds - _minRestSeconds);
      _begin(GardenerActivity.rest);
      return;
    }
    _focus = beds.first;
    _face(beds.first);
    _restFor = _admireSeconds;
    _begin(GardenerActivity.admire);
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
