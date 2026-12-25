import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show PictureRecorder;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ground_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_hut.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_life_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_rain.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';
import 'package:seed_app/features/garden/presentation/garden_animator.dart';

const String _today = '2026-01-02';
const GardenTile _back = (x: 3, y: 3);
const GardenTile _front = (x: 5, y: 5);
const GardenPlant _sunflower = (
  kind: PlantKind.sunflower,
  waterings: 5,
  lastWatered: _today,
);
const GardenPlant _strawberry = (
  kind: PlantKind.strawberry,
  waterings: 5,
  lastWatered: _today,
);
const GardenPlant _thirsty = (
  kind: PlantKind.strawberry,
  waterings: 0,
  lastWatered: '2026-01-01',
);

const Color _dropBlue = Color(0xFF58B9E8);
const Color _rainBlue = Color(0xFF4FB2EA);
const Color _seedBrown = Color(0xFFE9C98A);

final _world = GardenWorld();
const BiomeSize _largest = (cols: maxBiomeSide, rows: maxBiomeSide);
final _fullWorld = GardenWorld({
  for (final biome in Biome.values) biome: _largest,
});

Future<Uint8List> _pixels(CustomPainter painter, Size size) async {
  final recorder = PictureRecorder();
  painter.paint(Canvas(recorder), size);
  final image = await recorder.endRecording().toImage(
    size.width.ceil(),
    size.height.ceil(),
  );
  final bytes = (await image.toByteData())!.buffer.asUint8List();
  image.dispose();
  return bytes;
}

int _count(Uint8List bytes, Color color) {
  final argb = color.toARGB32();
  var count = 0;
  for (var i = 0; i < bytes.length; i += 4) {
    if (bytes[i] == (argb >> 16 & 0xFF) &&
        bytes[i + 1] == (argb >> 8 & 0xFF) &&
        bytes[i + 2] == (argb & 0xFF) &&
        bytes[i + 3] == 0xFF) {
      count++;
    }
  }
  return count;
}

void main() {
  final view = GardenView.fit(const Size(390, 560), _world);
  late GardenAnimator animator;

  setUp(() => animator = GardenAnimator(random: math.Random(1)));
  tearDown(() => animator.dispose());

  Offset above(GardenTile bed, double units) =>
      view.bedCentre(bed) - Offset(0, units * view.designScale);

  ({bool mascot, GardenTile? bed})? hit(Garden garden, Offset point) {
    animator.sync(garden, world: _world, today: _today);
    return GardenLifePainter(
      view: view,
      animator: animator,
      speciesId: 'seed',
      stage: 2,
      today: _today,
      openBeds: const {},
      selected: null,
      dark: false,
    ).hits(point);
  }

  test('a tap on a tall plant means that plant, not the bed behind', () {
    expect(hit({_back: _strawberry, _front: _sunflower}, above(_front, 80)), (
      mascot: false,
      bed: _front,
    ));
  });

  test('a tap on a drop means its plant, even behind a tall one', () {
    expect(hit({_back: _thirsty, _front: _sunflower}, above(_back, 33)), (
      mascot: false,
      bed: _back,
    ));
  });

  test('a tap over a plant with no drop means nothing', () {
    expect(hit({_back: _strawberry}, above(_back, 60)), isNull);
  });

  test('the mascot takes a tap only where no plant shows', () {
    final mascot = view.project(animator.gardener.position);
    final chest = mascot - Offset(0, 20 * view.designScale);
    expect(hit(const {}, chest), (mascot: true, bed: null));
    expect(hit({_front: _sunflower}, above(_front, 20)), (
      mascot: false,
      bed: _front,
    ));
  });

  test('a tap on the mascot makes it wave', () {
    animator
      ..tick(0.05)
      ..greet();
    final still = animator.pose;
    for (var frame = 0; frame < 30; frame++) {
      animator.tick(1 / 60);
    }
    expect(animator.pose, isNot(still));
    expect(animator.pose.smile, greaterThan(still.smile));
  });

  test('a full plant sparkles at every watering', () {
    const before = (
      kind: PlantKind.lavender,
      waterings: 5,
      lastWatered: '2026-01-01',
    );
    animator
      ..sync({_back: before}, world: _world, today: _today)
      ..water(_back)
      ..sync({_back: before.wateredOn(_today)}, world: _world, today: _today);
    for (var i = 0; i < 3600 && animator.sparkleOf(_back) == null; i++) {
      animator.tick(1 / 60);
    }
    expect(animator.sparkleOf(_back), isNotNull);
  });

  GardenLifePainter fullPainter(
    GardenView view, {
    Rect? visible,
    bool dark = false,
  }) => GardenLifePainter(
    view: view,
    animator: animator,
    speciesId: 'seed',
    stage: 2,
    today: _today,
    openBeds: const {},
    selected: null,
    dark: dark,
    visible: visible == null ? null : AlwaysStoppedAnimation(visible),
  );

  test('taps find every kind and its drop in a world of three biomes', () {
    final view = GardenView.fit(const Size(1200, 1200), _fullWorld);
    for (final (index, bed) in _fullWorld.beds.indexed) {
      final kind = PlantKind.values[index % PlantKind.values.length];
      for (final day in const [_today, '2026-01-01', '2025-12-30']) {
        final plant = (kind: kind, waterings: 5, lastWatered: day);
        animator.sync({bed: plant}, world: _fullWorld, today: _today);
        final top = plantTop(kind, plant.healthOn(_today));
        final soil = view.bedCentre(bed) - Offset(0, view.tileWidth * 0.07);
        final painter = fullPainter(view);
        final found = (mascot: false, bed: bed);
        expect(painter.hits(soil + top * 0.5 * view.designScale), found);
        final drop = painter.dropCentre(bed);
        expect(painter.hits(drop) == found, day != _today, reason: '$plant');
      }
    }
  });

  test('a new seed lies on the soil until the mascot comes', () async {
    animator.sync(const {}, world: _world, today: _today);
    const size = Size(390, 560);
    final painter = fullPainter(view);
    expect(_count(await _pixels(painter, size), _seedBrown), 0);
    animator.plant(_front);
    expect(_count(await _pixels(painter, size), _seedBrown), isPositive);
  });

  test('a plant takes the tap beside the drop of its neighbour', () {
    animator.sync(
      {_back: _thirsty, _front: _sunflower},
      world: _world,
      today: _today,
    );
    final painter = fullPainter(view);
    final head = above(_front, 88);
    final drop = painter.dropCentre(_back);
    expect((head - drop).distance, lessThan(kMinInteractiveDimension / 2));
    expect(painter.hits(drop)?.bed, _back);
    expect(painter.hits(head)?.bed, _front);
    final beside = drop - Offset(kMinInteractiveDimension * 0.45, 0);
    expect(painter.hits(beside)?.bed, _back);
  });

  test('no thirst drop lies on the shop hut', () {
    for (final kind in PlantKind.values) {
      final plant = (kind: kind, waterings: 9, lastWatered: '2026-01-01');
      animator.sync(
        {for (final bed in _world.beds) bed: plant},
        world: _world,
        today: _today,
      );
      final painter = fullPainter(view);
      for (final bed in _world.beds) {
        final drop = painter.dropCentre(bed);
        expect(shopHutRect(view).contains(drop), isFalse, reason: kind.name);
      }
    }
  });

  test('few plants fade to show the mascot, and none at once', () {
    final beds = _fullWorld.beds;
    final garden = {
      for (final (index, bed) in beds.indexed)
        bed: (
          kind: PlantKind.values[index % PlantKind.values.length],
          waterings: 9,
          lastWatered: _today,
        ),
    };
    final view = GardenView.fit(const Size(1200, 1200), _fullWorld);
    animator.sync(garden, world: _fullWorld, today: _today);
    final painter = fullPainter(view);
    var before = {for (final bed in beds) bed: painter.opacityOf(bed)};
    var least = 1.0;
    for (var frame = 0; frame < 60 * 120; frame++) {
      animator.tick(1 / 60);
      final now = {for (final bed in beds) bed: painter.opacityOf(bed)};
      expect(now.values.where((o) => o < 1).length, lessThanOrEqualTo(2));
      for (final bed in beds) {
        expect(now[bed], closeTo(before[bed]!, 0.2), reason: '$bed');
        least = math.min(least, now[bed]!);
      }
      before = now;
    }
    expect(least, closeTo(0.4, 0.01));
  });

  test('a tall plant shows while its bed is just out of view', () async {
    animator.sync({_front: _sunflower}, world: _world, today: _today);
    final soil = view.bedCentre(_front).dy;
    final visible = Rect.fromLTRB(
      0,
      0,
      view.size.width,
      soil - view.tileWidth * 0.6,
    );
    int petals(Uint8List bytes) => _count(bytes, const Color(0xFFFFC933));
    final all = await _pixels(fullPainter(view), view.size);
    final part = await _pixels(fullPainter(view, visible: visible), view.size);
    expect(petals(all), greaterThan(0));
    expect(petals(part), petals(all));
  });

  test('a thirsty plant shows a drop', () async {
    Future<int> drops(String lastWatered) async {
      final plant = (
        kind: PlantKind.strawberry,
        waterings: 0,
        lastWatered: lastWatered,
      );
      animator.sync({_back: plant}, world: _world, today: _today);
      final bytes = await _pixels(fullPainter(view), view.size);
      return _count(bytes, _dropBlue);
    }

    expect(await drops(_today), 0);
    expect(await drops('2026-01-01'), greaterThan(0));
  });

  test('rain draws drops and ends with a rainbow', () async {
    animator
      ..sync(const {}, world: _world, today: _today)
      ..rain();
    Future<(int, bool)> at(double share) async {
      while (animator.raining! < share) {
        animator.tick(1 / 60);
      }
      final rain = await _pixels(fullPainter(view), view.size);
      final bow = await _pixels(
        RainbowPainter(view: view, animator: animator),
        view.size,
      );
      return (_count(rain, _rainBlue), bow.any((byte) => byte != 0));
    }

    final (early, noBow) = await at(0.05);
    expect((early, noBow), (0, false));
    final (drops, stillNoBow) = await at(0.4);
    expect(drops, greaterThan(100));
    expect(stillNoBow, isFalse);
    final (late, bow) = await at(0.85);
    expect((late, bow), (0, true));
  });

  test('night changes the sky, the ground and the plants', () async {
    animator.sync({_back: _sunflower}, world: _world, today: _today);
    for (final painter in <CustomPainter Function({required bool dark})>[
      ({required dark}) => GardenSkyPainter(view: view, dark: dark),
      ({required dark}) => GardenGroundPainter(view: view, dark: dark),
      ({required dark}) => fullPainter(view, dark: dark),
    ]) {
      final day = await _pixels(painter(dark: false), view.size);
      final night = await _pixels(painter(dark: true), view.size);
      expect(night, isNot(day));
    }
  });

  test('without motion a plant rests, whenever motion ended', () async {
    const dewdrop = (
      kind: PlantKind.dewdrop,
      waterings: 9,
      lastWatered: _today,
    );
    const left = (x: 1, y: 5);
    animator.sync({left: dewdrop}, world: _world, today: _today);
    final frames = <Uint8List>[];
    for (var i = 0; i < 4; i++) {
      animator
        ..setReduceMotion(enabled: false)
        ..tick(0.9)
        ..setReduceMotion(enabled: true);
      frames.add(
        await _pixels(
          fullPainter(view),
          Size(view.bedCentre(left).dx * 1.5, view.size.height),
        ),
      );
    }
    for (final frame in frames) {
      expect(frame, frames.first);
    }
  });

  test('plants beyond the visible part cost nothing', () {
    final view = GardenView.fit(const Size(1200, 1200), _fullWorld);
    animator.sync(
      {
        for (final bed in _fullWorld.beds)
          bed: (kind: PlantKind.gourd, waterings: 5, lastWatered: _today),
      },
      world: _fullWorld,
      today: _today,
    );
    int bytesOf(Rect? visible) {
      final recorder = PictureRecorder();
      fullPainter(view, visible: visible).paint(Canvas(recorder), view.size);
      return recorder.endRecording().approximateBytesUsed;
    }

    final all = bytesOf(null);
    expect(bytesOf(Offset.zero & view.size), all);
    final corner = Rect.fromCircle(
      center: view.bedCentre(_fullWorld.beds.first),
      radius: view.tileWidth,
    );
    expect(bytesOf(corner), lessThan(all / 4));
  });

  test('the shop hut stands on the clearing and off the beds', () {
    for (final world in [
      _world,
      _fullWorld,
      GardenWorld(const {Biome.coast: newBiomeSize}),
      GardenWorld(const {Biome.forest: newBiomeSize}),
      GardenWorld(const {Biome.meadow: _largest}),
    ]) {
      const size = Size(390, 560);
      final view = GardenView.fit(size, world);
      final hut = shopHutRect(view);
      expect((Offset.zero & size).expandToInclude(hut), Offset.zero & size);
      for (final bed in world.beds) {
        expect(hut.contains(view.bedCentre(bed)), isFalse);
      }
    }
  });

  test('the largest world fits on the screen', () {
    const size = Size(390, 560);
    final view = GardenView.fit(size, _fullWorld);
    for (final tile in _fullWorld.paths) {
      final at = view.project(Offset(tile.x.toDouble(), tile.y.toDouble()));
      expect((Offset.zero & size).contains(at), isTrue);
    }
  });
}
