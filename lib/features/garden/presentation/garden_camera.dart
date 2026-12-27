import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_hut.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';

/// What the screen shows of the garden: all of it while the plants are large
/// enough that way. Otherwise it follows the mascot until the user looks
/// round, and comes back to it. Its value is the part of the scene on
/// screen.
///
/// It keeps its place in tiles, so a new size of the picture does not move it.
class GardenCamera extends ChangeNotifier implements ValueListenable<Rect> {
  /// The mascot may need this long to come to the place in view.
  static const Duration idleTime = Duration(seconds: 10);
  static const Duration scrollIdleTime = Duration(seconds: 4);

  /// Height on screen of the smallest full-grown plant while following.
  static const double fullGrownPixels = 47;

  /// Height on screen that an average plant needs for the whole world to show.
  static const double readablePixels = 43;

  static const double _closest = 1.8;
  static const double _easeRate = 3.2;
  static const double _easeInSeconds = 0.6;
  static const double _eyeHeight = 34;
  static const double _plantHeight = 60;
  static const double _margin = 0.1;
  static const double _stillPixels = 0.05;

  static final List<double> _heights = [
    for (final kind in PlantKind.values)
      plantArt(kind).heights.last * gardenScaleOf(kind),
  ]..sort();
  static final double _shortest = _heights.first;
  static final double _average = _heights[_heights.length ~/ 2];

  final ValueNotifier<bool> _following = ValueNotifier(true);
  final ValueNotifier<bool> _showsShop = ValueNotifier(true);
  GardenView? _view;
  late Rect _bounds;
  Offset _centre = Offset.zero;
  double _tileWidth = 0;
  Offset _mascot = Offset.zero;
  Offset? _lookedAt;
  double _eased = 0;
  Timer? _idle;
  int _fingers = 0;
  bool _isDisposed = false;
  bool _isFrozen = false;
  Offset? _details;

  /// Whether to jump where the camera would glide.
  bool reduceMotion = false;

  /// Whether the camera keeps the whole garden in the picture.
  bool showsAll = false;

  ValueListenable<bool> get following => _following;

  /// Whether the whole shop hut is in the picture.
  ValueListenable<bool> get showsShop => _showsShop;

  double get zoom => switch (_view) {
    null => 1,
    final view => _tileWidth / view.tileWidth,
  };

  @override
  Rect get value {
    final view = _view;
    if (view == null) return Rect.zero;
    return Rect.fromCenter(
      center: view.project(_centre),
      width: view.size.width / zoom,
      height: view.size.height / zoom,
    );
  }

  /// The shop hut in the picture, or null when part of it is outside.
  Rect? get shopOnScreen {
    final view = _view;
    if (view == null) return null;
    final hut = shopHutRect(view);
    return value.intersect(hut) == hut
        ? MatrixUtils.transformRect(transform, hut)
        : null;
  }

  @override
  void notifyListeners() {
    _showsShop.value = shopOnScreen != null;
    super.notifyListeners();
  }

  Matrix4 get transform {
    final corner = value.topLeft;
    return Matrix4.diagonal3Values(zoom, zoom, 1)
      ..translateByDouble(-corner.dx, -corner.dy, 0, 1);
  }

  Offset toScene(Offset point) => value.topLeft + point / zoom;

  /// Does not notify, since the layout calls it.
  void show(
    GardenView view, {
    required Offset mascot,
    Set<GardenTile> thirsty = const {},
  }) {
    if (view.size.isEmpty) return;
    final before = _view;
    if (before?.size == view.size && before?.world == view.world) return;
    final details = _details;
    final showed = details != null && wayTo(details) == null;
    _view = view;
    _mascot = mascot;
    _bounds = view.groundBounds
        .expandToInclude(shopHutRect(view))
        .inflate(_margin * view.tileWidth)
        .intersect(Offset.zero & view.size);
    if (before == null) {
      final (centre, tileWidth) = _goal;
      _centre = centre;
      _tileWidth = tileWidth;
      _startAt(thirsty);
    } else {
      _tileWidth = _widthWithin(_tileWidth);
      _centre = _centreWithin(_centre, _tileWidth);
      if (showed && !_following.value && wayTo(details) != null) {
        _lookedAt = details;
        _centre = _goal.$1;
      }
    }
    // The buttons that listen cannot change during a layout.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_isDisposed) _showsShop.value = shopOnScreen != null;
    });
  }

  void _startAt(Set<GardenTile> thirsty) {
    final ways = {
      for (final (:x, :y) in thirsty)
        Offset(1.0 * x, 1.0 * y): wayTo(Offset(1.0 * x, 1.0 * y))?.distance,
    };
    if (ways.isEmpty || ways.containsValue(null)) return;
    _lookedAt = ways.keys.reduce((a, b) => ways[b]! < ways[a]! ? b : a);
    _centre = _goal.$1;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_lookedAt == null || _isDisposed) return;
      _following.value = false;
      _awaitIdle();
    });
  }

  void advance(double seconds, {required Offset mascot}) {
    _mascot = mascot;
    if (_view == null || _isFrozen) return;
    if (!_following.value && _lookedAt == null) return;
    _eased += seconds;
    final rate = _easeRate * math.min(1, _eased / _easeInSeconds);
    final share = reduceMotion ? 1.0 : 1 - math.exp(-rate * seconds);
    final (centre, tileWidth) = _goal;
    final view = _view!;
    final away = (view.project(centre) - view.project(_centre)).distance;
    if (away * zoom < _stillPixels &&
        (tileWidth - _tileWidth).abs() < _stillPixels) {
      return;
    }
    _centre = Offset.lerp(_centre, centre, share)!;
    _tileWidth += (tileWidth - _tileWidth) * share;
    notifyListeners();
  }

  /// Follows the fingers: [delta] and [zoom] since the last call, [at] the
  /// point between them.
  void drag(Offset delta, {required Offset at, double zoom = 1}) {
    final view = _view;
    if (view == null || zoom == 1 && !_hasRoom) return;
    final held = toScene(at - delta);
    _tileWidth = _widthWithin(_tileWidth * zoom);
    final centre = held - (at - view.size.center(Offset.zero)) / this.zoom;
    _centre = _centreWithin(view.unproject(centre), _tileWidth);
    _lookedAt = null;
    _following.value = false;
    _awaitIdle();
    notifyListeners();
  }

  void lookAt(Offset tile) {
    if (tile != _details) _details = null;
    if (_view == null || _isWhole) return follow();
    _lookedAt = tile;
    _following.value = false;
    _begin();
    _awaitIdle();
  }

  /// Stays at the plant at [tile] while its details are open, until the user
  /// goes to another place. A plant outside the picture first comes into view.
  /// Null when the details close.
  void showDetails(Offset? tile) {
    if (tile == _details) return;
    _details = tile;
    if (tile != null && _view != null && _hasRoom) {
      _following.value = false;
      if (_lookedAt != tile) {
        _lookedAt = wayTo(tile) == null ? null : tile;
        _begin();
      }
    }
    _awaitIdle();
  }

  /// Follows the mascot, unless the user has looked away from [tile].
  void followFrom(Offset tile) {
    if (_lookedAt == tile) follow();
  }

  /// Frozen, the camera stays where it is, whatever the mascot does.
  void setFrozen({required bool enabled}) {
    _isFrozen = enabled;
    if (!enabled) _begin();
  }

  /// The way across the screen to the plant at [tile], or null in view.
  Offset? wayTo(Offset tile) {
    final view = _view;
    if (view == null) return null;
    final foot = view.project(tile);
    final top = foot - Offset(0, _plantHeight * view.designScale);
    return value.contains(foot) && value.contains(top)
        ? null
        : foot - value.center;
  }

  void follow() {
    _idle?.cancel();
    _lookedAt = null;
    _following.value = true;
    _begin();
  }

  /// A finger is down, so the user is not idle.
  void hold() {
    _fingers++;
    _idle?.cancel();
  }

  void release() {
    _fingers--;
    _awaitIdle();
  }

  /// Some time after the last touch, the camera returns to the mascot.
  void _awaitIdle() {
    _idle?.cancel();
    if (_isDisposed || _following.value) return;
    if (_fingers > 0 || _details != null) return;
    _idle = Timer(_lookedAt == null ? scrollIdleTime : idleTime, follow);
  }

  void _begin() {
    _eased = 0;
    if (reduceMotion) advance(0, mascot: _mascot);
  }

  bool get _isWhole =>
      showsAll || _average * _view!.designScale >= readablePixels;

  double get _nearWidth {
    final view = _view!;
    final needed = fullGrownPixels / (_shortest * view.designScale);
    return view.tileWidth * math.max(1, needed);
  }

  (Offset, double) get _goal {
    final view = _view!;
    final foot = view.project(_lookedAt ?? _mascot);
    final eyes = foot - Offset(0, _eyeHeight * view.designScale);
    final tileWidth = _isWhole ? view.tileWidth : _nearWidth;
    return (_centreWithin(view.unproject(eyes), tileWidth), tileWidth);
  }

  double _widthWithin(double tileWidth) =>
      tileWidth.clamp(_view!.tileWidth, _nearWidth * _closest);

  bool get _hasRoom =>
      _bounds.width > value.width + _stillPixels ||
      _bounds.height > value.height + _stillPixels;

  Offset _centreWithin(Offset tile, double tileWidth) {
    final view = _view!;
    final half = view.size / (2 * tileWidth / view.tileWidth);
    final middle = view.size.center(Offset.zero);
    final at = view.project(tile);
    return view.unproject(
      Offset(
        _within(at.dx, _bounds.left, _bounds.right, half.width, middle.dx),
        _within(at.dy, _bounds.top, _bounds.bottom, half.height, middle.dy),
      ),
    );
  }

  /// Where the ground is smaller than the picture, it stays near [middle].
  static double _within(
    double at,
    double from,
    double to,
    double half,
    double middle,
  ) => to - from > 2 * half
      ? at.clamp(from + half, to - half)
      : middle.clamp(to - half, from + half);

  @override
  void dispose() {
    _isDisposed = true;
    _idle?.cancel();
    _following.dispose();
    _showsShop.dispose();
    super.dispose();
  }
}
