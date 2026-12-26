import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show PictureRecorder;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/core/theme/app_colors.dart';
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
const GardenDay _day = (date: _today, lastAction: '');
const GardenTile _back = (x: 3, y: 3);
const GardenTile _front = (x: 5, y: 5);
const GardenTile _mascotBed = (x: 3, y: 5);
const GardenPlant _sunflower = (
  kind: PlantKind.sunflower,
  waterings: 6,
  lastWatered: _today,
);
const GardenPlant _strawberry = (
  kind: PlantKind.strawberry,
  waterings: 6,
  lastWatered: _today,
);
const GardenPlant _thirsty = (
  kind: PlantKind.strawberry,
  waterings: 1,
  lastWatered: '2026-01-01',
);

const Color _dropBlue = Color(0xFF58B9E8);
const Color _rainBlue = Color(0xFF4FB2EA);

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

/// Pixels of [color], each channel within [slack].
int _count(Uint8List bytes, Color color, {int slack = 0}) {
  final argb = color.toARGB32();
  var count = 0;
  for (var i = 0; i < bytes.length; i += 4) {
    if ((bytes[i] - (argb >> 16 & 0xFF)).abs() <= slack &&
        (bytes[i + 1] - (argb >> 8 & 0xFF)).abs() <= slack &&
        (bytes[i + 2] - (argb & 0xFF)).abs() <= slack &&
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
    animator.sync(garden, world: _world, today: _day);
    return GardenLifePainter(
      view: view,
      animator: animator,
      speciesId: 'seed',
      stage: 2,
      today: _day,
      openBeds: const {},
      selected: null,
      dark: false,
    ).hits(point);
  }

  test('a tap on a tall plant means that plant, not the bed behind', () {
    expect(hit({_back: _strawberry, _front: _sunflower}, above(_front, 60)), (
      mascot: false,
      bed: _front,
    ));
  });

  test('a tap on a drop means its plant, even behind a tall one', () {
    expect(hit({_back: _thirsty, _front: _sunflower}, above(_back, 30)), (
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
      waterings: 6,
      lastWatered: '2026-01-01',
    );
    animator
      ..sync({_back: before}, world: _world, today: _day)
      ..water(_back)
      ..sync({_back: before.wateredOn(_day)}, world: _world, today: _day);
    for (var i = 0; i < 3600 && animator.sparkleOf(_back) == null; i++) {
      animator.tick(1 / 60);
    }
    expect(animator.sparkleOf(_back), isNotNull);
  });

  GardenLifePainter fullPainter(
    GardenView view, {
    Rect? visible,
    bool dark = false,
    Set<GardenTile> openBeds = const {},
  }) => GardenLifePainter(
    view: view,
    animator: animator,
    speciesId: 'seed',
    stage: 2,
    today: _day,
    openBeds: openBeds,
    selected: null,
    dark: dark,
    visible: visible == null ? null : AlwaysStoppedAnimation(visible),
  );

  test('taps find every kind and its drop in a world of three biomes', () {
    final view = GardenView.fit(const Size(1200, 1200), _fullWorld);
    for (final (index, bed) in _fullWorld.beds.indexed) {
      final kind = PlantKind.values[index % PlantKind.values.length];
      for (final day in const [_today, '2026-01-01', '2025-12-30']) {
        final plant = (kind: kind, waterings: 6, lastWatered: day);
        animator.sync({bed: plant}, world: _fullWorld, today: _day);
        final top = plantTop(kind, plant.healthOn(_day));
        final soil = view.bedCentre(bed) - Offset(0, view.tileWidth * 0.07);
        final painter = fullPainter(view);
        final found = (mascot: false, bed: bed);
        expect(painter.hits(soil + top * 0.5 * view.designScale), found);
        final drop = painter.dropCentre(bed);
        final thirsty = plant.thirstyOn(_day);
        expect(painter.hits(drop) == found, thirsty, reason: '$plant');
      }
    }
  });

  test('a drop and the plant before it both take their taps', () {
    animator.sync(
      {_back: _thirsty, _front: _sunflower},
      world: _world,
      today: _day,
    );
    final painter = fullPainter(view);
    final head = above(_front, 60);
    final drop = painter.dropCentre(_back);
    expect(painter.hits(drop)?.bed, _back);
    expect(painter.hits(head)?.bed, _front);
    final beside = drop - Offset(kMinInteractiveDimension * 0.45, 0);
    expect(painter.hits(beside)?.bed, _back);
  });

  test('a drop stays below the foot of the plant behind', () {
    for (final kind in PlantKind.values) {
      final plant = (kind: kind, waterings: 6, lastWatered: '2025-12-29');
      animator.sync(
        {_back: _sunflower, _front: plant},
        world: _world,
        today: _day,
      );
      final drop = fullPainter(view).dropCentre(_front);
      final foot = above(_back, 0);
      final head = above(_front, 0);
      expect(drop.dy, greaterThan(foot.dy), reason: kind.name);
      expect(drop.dy, lessThan(head.dy), reason: kind.name);
      expect(drop.dx, closeTo(head.dx, 30), reason: kind.name);
    }
  });

  test('a drop takes the taps within 24 pixels at every zoom', () {
    animator.sync({_front: _thirsty}, world: _world, today: _day);
    final painter = fullPainter(view);
    final drop = painter.dropCentre(_front);
    const found = (mascot: false, bed: _front);
    expect(painter.hits(drop - const Offset(23, 0)), found);
    expect(painter.hits(drop - const Offset(25, 0)), isNull);
    expect(painter.hits(drop - const Offset(13, 0), zoom: 2), isNull);
  });

  test('a tap goes to the nearest of several drops', () {
    const beds = [_back, _front, _mascotBed];
    animator.sync(
      {for (final bed in beds) bed: _thirsty},
      world: _world,
      today: _day,
    );
    final painter = fullPainter(view);
    for (final bed in beds) {
      expect(painter.hits(painter.dropCentre(bed))?.bed, bed);
    }
  });

  test('a drop rises as the mascot passes, without a jump', () {
    const beds = [_back, _front, _mascotBed];
    animator.sync(
      {for (final bed in beds) bed: _thirsty},
      world: _world,
      today: _day,
    );
    final painter = fullPainter(view);
    final still = {for (final bed in beds) bed: painter.dropCentre(bed).dy};
    var before = still;
    var highest = 0.0;
    for (var frame = 0; frame < 60 * 120; frame++) {
      animator.tick(1 / 60);
      final now = {for (final bed in beds) bed: painter.dropCentre(bed).dy};
      for (final bed in beds) {
        expect(now[bed], closeTo(before[bed]!, 5));
        highest = math.max(highest, still[bed]! - now[bed]!);
      }
      before = now;
    }
    expect(highest, greaterThan(5));
  });

  test('a drop in front of the mascot wins the tap', () {
    animator.sync({_mascotBed: _thirsty}, world: _world, today: _day);
    final painter = fullPainter(view);
    expect(hidesBed((x: 3, y: 6), _mascotBed), isTrue);
    expect(painter.hits(painter.dropCentre(_mascotBed))?.bed, _mascotBed);
  });

  test('no thirst drop lies on the shop hut', () {
    for (final kind in PlantKind.values) {
      final plant = (kind: kind, waterings: 9, lastWatered: '2026-01-01');
      animator.sync(
        {for (final bed in _world.beds) bed: plant},
        world: _world,
        today: _day,
      );
      final painter = fullPainter(view);
      for (final bed in _world.beds) {
        final drop = painter.dropCentre(bed);
        expect(shopHutRect(view).contains(drop), isFalse, reason: kind.name);
      }
    }
  });

  test('a tall plant shows while its bed is just out of view', () async {
    animator.sync({_front: _sunflower}, world: _world, today: _day);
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
        waterings: 1,
        lastWatered: lastWatered,
      );
      animator.sync({_back: plant}, world: _world, today: _day);
      final bytes = await _pixels(fullPainter(view), view.size);
      return _count(bytes, _dropBlue);
    }

    expect(await drops(_today), 0);
    expect(await drops('2026-01-01'), greaterThan(0));
  });

  test('rain draws drops and ends with a rainbow', () async {
    animator
      ..sync(const {}, world: _world, today: _day)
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
    animator.sync({_back: _sunflower}, world: _world, today: _day);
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

  test('the coast and the forest have their own ground at night', () async {
    final view = GardenView.fit(const Size(900, 760), _fullWorld);
    final night = await _pixels(
      GardenGroundPainter(view: view, dark: true),
      view.size,
    );
    for (final biome in const [Biome.coast, Biome.forest]) {
      final day = terrainOf(biome, dark: false);
      final dark = terrainOf(biome, dark: true);
      for (final (byDay, byNight) in [
        (day.soil, dark.soil),
        (day.path, dark.path),
        (day.top, dark.top),
      ]) {
        int seen(Color color) =>
            _count(night, groundColor(color, dark: true), slack: 1);
        expect(seen(byNight), greaterThan(500), reason: '$biome $byNight');
        expect(seen(byDay), lessThan(50), reason: '$biome $byDay');
      }
    }
  });

  test('a free bed on the coast has a gold line at night', () async {
    final view = GardenView.fit(const Size(900, 760), _fullWorld);
    animator
      ..setReduceMotion(enabled: true)
      ..sync(const {}, world: _fullWorld, today: _day);
    final open = {
      for (final bed in _fullWorld.beds)
        if (biomeOf(bed) == Biome.coast) bed,
    };
    Future<int> gold({required bool dark}) async => _count(
      await _pixels(fullPainter(view, dark: dark, openBeds: open), view.size),
      AppColors.gold,
      slack: 1,
    );
    expect(await gold(dark: false), 0);
    expect(await gold(dark: true), greaterThan(100));
  });

  test('without motion a plant rests, whenever motion ended', () async {
    const dewdrop = (
      kind: PlantKind.dewdrop,
      waterings: 9,
      lastWatered: _today,
    );
    const left = (x: 1, y: 5);
    animator.sync({left: dewdrop}, world: _world, today: _day);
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
          bed: (kind: PlantKind.gourd, waterings: 6, lastWatered: _today),
      },
      world: _fullWorld,
      today: _day,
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
