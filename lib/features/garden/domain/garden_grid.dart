import 'dart:collection';
import 'dart:math' as math;

typedef GardenTile = ({int x, int y});

/// Beds of a biome in each of its two outward directions.
typedef BiomeSize = ({int cols, int rows});

/// The quadrants round the centre tile (0, 0), as directions on the grid.
/// The names are stored in Firestore; do not rename them.
enum Biome {
  meadow(1, 1),
  coast(-1, 1),
  forest(1, -1);

  const Biome(this.xSign, this.ySign);

  final int xSign;
  final int ySign;
}

const BiomeSize meadowStartSize = (cols: 3, rows: 3);
const BiomeSize newBiomeSize = (cols: 2, rows: 2);

/// Most columns or rows of one biome.
const int maxBiomeSide = 5;

/// The size of every biome: those [stored], and the free meadow.
Map<Biome, BiomeSize> biomeSizes(Map<Biome, BiomeSize> stored) => {
  Biome.meadow: meadowStartSize,
  ...stored,
};

/// The tile of a bed, counted from the centre outwards.
GardenTile bedTile(Biome biome, int col, int row) =>
    (x: biome.xSign * (2 * col + 1), y: biome.ySign * (2 * row + 1));

/// The stored name of the bed at [bed], such as `meadow_0_2`.
String bedId(GardenTile bed) {
  final biome = Biome.values.firstWhere(
    (biome) => bed.x.sign == biome.xSign && bed.y.sign == biome.ySign,
  );
  return '${biome.name}_${bed.x.abs() ~/ 2}_${bed.y.abs() ~/ 2}';
}

final Map<String, GardenTile> _bedsById = {
  for (final biome in Biome.values)
    for (var row = 0; row < maxBiomeSide; row++)
      for (var col = 0; col < maxBiomeSide; col++)
        '${biome.name}_${col}_$row': bedTile(biome, col, row),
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

Biome biomeOf(GardenTile bed) => Biome.values.firstWhere(
  (biome) => biome.xSign == bed.x.sign && biome.ySign == bed.y.sign,
);

/// The ground of the garden: biomes that share the paths along the axes.
/// Odd rows cross odd columns in a flowerbed. Every other tile is path.
class GardenWorld {
  GardenWorld([Map<Biome, BiomeSize> stored = const {}])
    : sizes = biomeSizes(stored);

  final Map<Biome, BiomeSize> sizes;

  late final List<GardenTile> beds = [
    for (final MapEntry(key: biome, value: size) in sizes.entries)
      for (var row = 0; row < size.rows; row++)
        for (var col = 0; col < size.cols; col++) bedTile(biome, col, row),
  ];

  late final List<GardenTile> paths = [
    for (final tile in {
      for (final MapEntry(key: biome, value: size) in sizes.entries)
        for (var y = 0; y <= 2 * size.rows; y++)
          for (var x = 0; x <= 2 * size.cols; x++)
            (x: biome.xSign * x, y: biome.ySign * y),
    })
      if (isPath(tile)) tile,
  ];

  bool contains(GardenTile tile) => sizes.entries.any((entry) {
    final MapEntry(key: biome, value: size) = entry;
    final x = tile.x * biome.xSign;
    final y = tile.y * biome.ySign;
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
