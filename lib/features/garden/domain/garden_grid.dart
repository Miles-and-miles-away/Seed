import 'dart:collection';
import 'dart:math' as math;

typedef GardenTile = ({int x, int y});

/// Tiles per side. Odd rows cross odd columns in a flowerbed; every other
/// tile is path, so a path runs along every side of every bed.
const int gardenSize = 7;

final List<GardenTile> gardenBeds = [
  for (var y = 1; y < gardenSize; y += 2)
    for (var x = 1; x < gardenSize; x += 2) (x: x, y: y),
];

final List<GardenTile> gardenPaths = [
  for (var y = 0; y < gardenSize; y++)
    for (var x = 0; x < gardenSize; x++)
      if (x.isEven || y.isEven) (x: x, y: y),
];

bool isGardenPath(GardenTile tile) =>
    tile.x >= 0 &&
    tile.y >= 0 &&
    tile.x < gardenSize &&
    tile.y < gardenSize &&
    (tile.x.isEven || tile.y.isEven);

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

/// The tiles to step on after [from], up to and including [to], along one
/// of the shortest ways over the paths. [random] varies the choice.
List<GardenTile> gardenRoute(
  GardenTile from,
  GardenTile to,
  math.Random random,
) {
  assert(isGardenPath(from) && isGardenPath(to), 'a route joins two paths');
  final cameFrom = <GardenTile, GardenTile>{from: from};
  final queue = Queue.of([from]);
  while (queue.isNotEmpty && !cameFrom.containsKey(to)) {
    final tile = queue.removeFirst();
    for (final step in [..._steps]..shuffle(random)) {
      final next = (x: tile.x + step.x, y: tile.y + step.y);
      if (!isGardenPath(next) || cameFrom.containsKey(next)) continue;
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
