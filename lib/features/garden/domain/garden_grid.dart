import 'dart:collection';
import 'dart:math' as math;

typedef GardenTile = ({int x, int y});

/// A theme for the ground.
enum Biome { meadow, coast, forest }

/// The first ground of the user whose first mascot is of [speciesId].
Biome homeBiomeOf(String? speciesId) => switch (speciesId) {
  'coral' => Biome.coast,
  'fungi' => Biome.forest,
  _ => Biome.meadow,
};

/// The ground at [place] in a garden that starts on [home]. The home ground
/// trades places with the meadow.
Biome biomeAt(GardenPlace place, Biome home) => switch (place) {
  GardenPlace.home => home,
  GardenPlace.left => home == Biome.coast ? Biome.meadow : Biome.coast,
  GardenPlace.right => home == Biome.forest ? Biome.meadow : Biome.forest,
};

/// Beds of a place in each of its two outward directions.
typedef BiomeSize = ({int cols, int rows});

/// The quadrants round the centre tile (0, 0), as directions on the grid.
/// The names are stored in Firestore; do not rename them.
enum GardenPlace {
  home(1, 1),
  left(-1, 1),
  right(1, -1);

  const GardenPlace(this.xSign, this.ySign);

  final int xSign;
  final int ySign;
}

const BiomeSize homeStartSize = (cols: 3, rows: 3);
const BiomeSize newBiomeSize = (cols: 2, rows: 2);

/// Most columns or rows of one biome.
const int maxBiomeSide = 5;

/// The size of every place: those [stored], and the free home.
Map<GardenPlace, BiomeSize> biomeSizes(Map<GardenPlace, BiomeSize> stored) => {
  GardenPlace.home: homeStartSize,
  ...stored,
};

/// The tile of a bed, counted from the centre outwards.
GardenTile bedTile(GardenPlace place, int col, int row) =>
    (x: place.xSign * (2 * col + 1), y: place.ySign * (2 * row + 1));

/// The stored name of the bed at [bed], such as `home_0_2`.
String bedId(GardenTile bed) {
  return '${placeOf(bed).name}_${bed.x.abs() ~/ 2}_${bed.y.abs() ~/ 2}';
}

final Map<String, GardenTile> _bedsById = {
  for (final place in GardenPlace.values)
    for (var row = 0; row < maxBiomeSide; row++)
      for (var col = 0; col < maxBiomeSide; col++)
        '${place.name}_${col}_$row': bedTile(place, col, row),
};

/// The bed that [id] names, or null for no possible bed.
GardenTile? bedOfId(String id) => _bedsById[id];

const List<GardenTile> _steps = [
  (x: 1, y: 0),
  (x: 0, y: 1),
  (x: -1, y: 0),
  (x: 0, y: -1),
];

/// The crossings beside the left and right corners of [bed] on the screen,
/// where whoever tends it and the plant leave each other in full view.
List<GardenTile> tendingTiles(GardenTile bed) => [
  (x: bed.x - 1, y: bed.y + 1),
  (x: bed.x + 1, y: bed.y - 1),
];

/// How far in front of a bed whoever stands there still hides its plant.
const int _hidingTiles = 3;

/// Whether someone at [spot] stands in front of the plant in [bed].
bool hidesBed(GardenTile spot, GardenTile bed) {
  final dx = spot.x - bed.x;
  final dy = spot.y - bed.y;
  return dx >= 0 && dy >= 0 && dx + dy <= _hidingTiles && (dx - dy).abs() <= 1;
}

GardenPlace placeOf(GardenTile bed) => GardenPlace.values.firstWhere(
  (place) => place.xSign == bed.x.sign && place.ySign == bed.y.sign,
);

/// The ground of the garden: biomes that share the paths along the axes.
/// Odd rows cross odd columns in a flowerbed. Every other tile is path.
class GardenWorld {
  GardenWorld([
    Map<GardenPlace, BiomeSize> stored = const {},
    this.home = Biome.meadow,
  ]) : sizes = biomeSizes(stored);

  final Biome home;

  final Map<GardenPlace, BiomeSize> sizes;

  late final List<GardenTile> beds = [
    for (final MapEntry(key: place, value: size) in sizes.entries)
      for (var row = 0; row < size.rows; row++)
        for (var col = 0; col < size.cols; col++) bedTile(place, col, row),
  ];

  late final List<GardenTile> paths = [
    for (final tile in {
      for (final MapEntry(key: place, value: size) in sizes.entries)
        for (var y = 0; y <= 2 * size.rows; y++)
          for (var x = 0; x <= 2 * size.cols; x++)
            (x: place.xSign * x, y: place.ySign * y),
    })
      if (isPath(tile)) tile,
  ];

  Biome biomeOf(GardenTile bed) => biomeAt(placeOf(bed), home);

  bool contains(GardenTile tile) => sizes.entries.any((entry) {
    final MapEntry(key: place, value: size) = entry;
    final x = tile.x * place.xSign;
    final y = tile.y * place.ySign;
    return x >= 0 && y >= 0 && x <= 2 * size.cols && y <= 2 * size.rows;
  });

  bool isPath(GardenTile tile) =>
      (tile.x.isEven || tile.y.isEven) && contains(tile);

  bool isBed(GardenTile tile) => tile.x.isOdd && tile.y.isOdd && contains(tile);

  /// The tiles to step on after [from], up to and including [to], along one
  /// of the shortest ways over the paths. [random] varies the choice.
  List<GardenTile> route(GardenTile from, GardenTile to, math.Random random) {
    assert(isPath(from) && isPath(to), 'a route joins two paths');
    final cameFrom = <GardenTile, GardenTile>{from: from};
    final queue = Queue.of([from]);
    while (queue.isNotEmpty && !cameFrom.containsKey(to)) {
      final tile = queue.removeFirst();
      for (final step in [..._steps]..shuffle(random)) {
        final next = (x: tile.x + step.x, y: tile.y + step.y);
        if (cameFrom.containsKey(next) || !isPath(next)) continue;
        cameFrom[next] = tile;
        queue.add(next);
      }
    }
    final route = <GardenTile>[];
    for (var tile = to; tile != from; tile = cameFrom[tile]!) {
      route.add(tile);
    }
    return route.reversed.toList();
  }
}
