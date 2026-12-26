import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show PictureRecorder;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/gardener.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ground_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_hut.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_life_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_rain.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_tools.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';
import 'package:seed_app/features/garden/presentation/garden_animator.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart';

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
const Color _canBlue = Color(0xFF5DB7C9);
const Color _roseBlue = Color(0xFF8AD3DF);
const Color _grain = Color(0xFF6B4A2B);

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

/// Where [color] shows in a picture [width] pixels wide.
List<Offset> _spots(Uint8List bytes, Color color, double width) {
  final argb = color.toARGB32();
  return [
    for (var i = 0; i < bytes.length; i += 4)
      if (bytes[i] == argb >> 16 & 0xFF &&
          bytes[i + 1] == argb >> 8 & 0xFF &&
          bytes[i + 2] == argb & 0xFF &&
          bytes[i + 3] == 0xFF)
        Offset(i ~/ 4 % width, (i ~/ 4 ~/ width).toDouble()),
  ];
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

  test('the sweep crosses a golden drop and no other', () async {
    animator.setReduceMotion(enabled: false);
    Future<int> blueAt(double seconds, {required bool golden}) async {
      animator
        ..sync(
          {_front: _thirsty},
          world: _world,
          today: _day,
          goldenBed: golden ? _front : null,
        )
        ..seconds = seconds;
      return _count(await _pixels(fullPainter(view), view.size), _dropBlue);
    }

    for (final (golden, swept) in const [(true, true), (false, false)]) {
      final during = await blueAt(0.5, golden: golden);
      final between = await blueAt(1.5, golden: golden);
      expect(during < between * 0.8, swept, reason: 'golden: $golden');
    }
    animator.setReduceMotion(enabled: true);
    expect(
      await blueAt(0.5, golden: true),
      closeTo(await blueAt(1.5, golden: true), 10),
    );
  });

  test('a golden drop shows on a plant that had water', () {
    const plant = (kind: PlantKind.pinwheel, waterings: 2, lastWatered: _today);
    animator.sync({_back: plant}, world: _world, today: _day);
    expect(fullPainter(view).thirstyBeds, isEmpty);
    animator.sync({_back: plant}, world: _world, today: _day, goldenBed: _back);
    expect(fullPainter(view).thirstyBeds, [_back]);
    expect(animator.gardener.thirsty, {_back});
  });

  test('two waters in a row grow the plant one step each', () {
    const seedling = (kind: PlantKind.pinwheel, waterings: 0, lastWatered: '');
    final fed = seedling.fed;
    final watered = (
      kind: PlantKind.pinwheel,
      waterings: 3,
      lastWatered: _today,
    );
    animator
      ..sync({_back: seedling}, world: _world, today: _day)
      ..water(_back)
      ..sync({_back: fed}, world: _world, today: _day)
      ..water(_back)
      ..sync({_back: watered}, world: _world, today: _day);
    final stages = <int>{};
    for (var i = 0; i < 3600; i++) {
      stages.add(animator.picture.value.health[_back]!.stage);
      animator.tick(1 / 60);
    }
    expect(stages, {
      for (final plant in [seedling, fed, watered]) plant.healthOn(_day).stage,
    });
    expect(animator.picture.value.health[_back], watered.healthOn(_day));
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

  test('the mascot sleeps clear of the hut, the beds and the drops', () {
    const sizes = [null, newBiomeSize, _largest];
    var drops = 0;
    for (final meadow in [meadowStartSize, _largest]) {
      for (final coast in sizes) {
        for (final forest in sizes) {
          final world = GardenWorld({
            Biome.meadow: meadow,
            Biome.coast: ?coast,
            Biome.forest: ?forest,
          });
          final view = GardenView.fit(const Size(1200, 1600), world);
          final reason = '$meadow $coast $forest';
          for (final (kind, waterings) in [
            for (final kind in PlantKind.values) (kind, 60),
            (PlantKind.gourd, 1),
          ]) {
            animator
              ..sync(
                {
                  for (final bed in world.beds)
                    bed: (
                      kind: kind,
                      waterings: waterings,
                      lastWatered: '2026-01-01',
                    ),
                },
                world: world,
                today: _day,
              )
              ..setNight(enabled: true, atOnce: true);
            final spot = view.project(sleepSpotOf(world));
            expect(animator.gardener.position, sleepSpotOf(world));
            for (final stage in [1, 4]) {
              final life = GardenLifePainter(
                view: view,
                animator: animator,
                speciesId: 'seed',
                stage: stage,
                today: _day,
                openBeds: const {},
                selected: null,
                dark: false,
              );
              expect(life.hits(spot - Offset(0, 14 * view.designScale)), (
                mascot: true,
                bed: null,
              ), reason: '$reason ${kind.name} covers the mascot');
              expect(
                life.hits(shopHutRect(view).center),
                isNull,
                reason: '$reason hut',
              );
              drops += life.thirstyBeds.length;
              for (final bed in life.thirstyBeds) {
                expect(life.hits(life.dropCentre(bed))?.bed, bed);
              }
              for (final bed in world.beds) {
                expect(
                  life.hits(view.bedCentre(bed))?.mascot,
                  isNot(isTrue),
                  reason: '$reason $bed',
                );
              }
            }
          }
        }
      }
    }
    expect(drops, greaterThan(0));
  });

  group('a mascot with no arms', () {
    final view = GardenView.fit(const Size(900, 1170), _world);
    final unit = view.designScale * 0.85;

    GardenLifePainter painterOf(String speciesId) => GardenLifePainter(
      view: view,
      animator: animator,
      speciesId: speciesId,
      stage: 1,
      today: _day,
      openBeds: const {},
      selected: null,
      dark: false,
    );

    void start(GardenTile bed, {required bool can}) {
      final thirsty = {bed: _thirsty};
      final sown = {
        bed: (kind: PlantKind.pinwheel, waterings: 0, lastWatered: ''),
      };
      animator.sync(can ? thirsty : const {}, world: _world, today: _day);
      can ? animator.water(bed) : animator.plant(bed);
      animator.sync(
        can ? {bed: _thirsty.wateredOn(_day)} : sown,
        world: _world,
        today: _day,
      );
    }

    bool holding() => switch (animator.gardener.task?.activity) {
      GardenerActivity.water || GardenerActivity.plant => true,
      _ => false,
    };

    test('keeps the can at its mouth and above the ground', () async {
      for (final id in drawnSpeciesIds) {
        start(_mascotBed, can: true);
        var seen = 0;
        for (var frame = 0; holding(); frame++) {
          animator.tick(1 / 60);
          if (!holding() || animator.pose.away) continue;
          final life = painterOf(id);
          final mascot = life.mascot;
          if (animator.taskProgress case final progress?) {
            final place = GardenLifePainter.inMouth(
              mascot,
              pourTilt(progress),
              can: true,
            );
            final base = MatrixUtils.transformRect(
              place,
              canBody.deflate(canCorner),
            ).bottom;
            expect(base + canCorner * 0.75, lessThan(96), reason: '$id $frame');
          }
          if (frame % 8 != 0) continue;
          final ground = view.project(animator.gardener.position);
          final mouth = MatrixUtils.transformPoint(
            mascot.bodyTransform,
            Offset(
              50 + mascot.pose.slide * mascot.body.halfWidth,
              mascot.mouthLine,
            ),
          );
          final can = _spots(await _pixels(life, view.size), _canBlue, 900);
          final middle = can.reduce((a, b) => a + b) / can.length.toDouble();
          final aside = (middle.dx - ground.dx) / unit * animator.turn;
          expect(aside, closeTo(mouth.dx - 50, 6), reason: '$id $frame');
          final low = can.map((spot) => spot.dy).reduce(math.max);
          expect(low, lessThanOrEqualTo(ground.dy), reason: '$id $frame');
          if (animator.taskProgress != null) {
            final height = (middle.dy - ground.dy) / unit;
            expect(height, closeTo(mouth.dy - 89, 5), reason: '$id $frame');
          }
          seen++;
        }
        expect(seen, greaterThan(10));
      }
    });

    test('hides the can behind its back', () async {
      start(_mascotBed, can: true);
      while (!animator.pose.away || animator.pose.slide != 0) {
        animator.tick(1 / 60);
      }
      expect(holding(), isTrue);
      for (final id in drawnSpeciesIds) {
        final bytes = await _pixels(painterOf(id), view.size);
        expect(_count(bytes, _canBlue), 0, reason: id);
        expect(_count(bytes, _roseBlue), 0, reason: id);
      }
    });

    test('lets water and seeds out of the tool on both sides', () async {
      for (final (can, progress, opening, falling) in const [
        (true, 0.5, Offset(17, 2), _dropBlue),
        (false, 0.25, Offset(0, -10), _grain),
      ]) {
        final turns = <double>{};
        for (final bed in _world.beds) {
          start(bed, can: can);
          while ((animator.taskProgress ?? 0) < progress) {
            animator.tick(1 / 60);
          }
          final turn = animator.turn;
          turns.add(turn);
          final life = painterOf('coral');
          final out = MatrixUtils.transformPoint(
            GardenLifePainter.inMouth(
              life.mascot,
              pourTilt(animator.taskProgress!),
              can: can,
            ),
            opening,
          );
          final from =
              view.project(animator.gardener.position) +
              (out - const Offset(50, 96)).scale(unit * turn, unit);
          final fall = _spots(await _pixels(life, view.size), falling, 900);
          final gap = fall.map((spot) => (spot - from).distance);
          expect(gap.reduce(math.min) / unit, lessThan(4), reason: '$bed');
          for (final spot in fall) {
            expect((spot.dx - from.dx) * turn / unit, greaterThan(-4));
          }
          while (holding()) {
            animator.tick(1 / 60);
          }
        }
        expect(turns, {1, -1});
      }
    });

    test('turns its face to the bed and back without a jump', () {
      double face() =>
          animator.mouthPose.slide *
          animator.turn *
          (animator.pose.away ? -1 : 1);
      start(_mascotBed, can: true);
      var last = face();
      var most = 0.0;
      for (var frame = 0; frame < 60 * 60; frame++) {
        animator.tick(1 / 60);
        expect(face(), closeTo(last, 0.3), reason: 'frame $frame');
        last = face();
        if (holding() && (animator.taskProgress ?? 0) > 0.5) {
          most = math.max(most, animator.mouthPose.slide);
        }
      }
      expect(most, closeTo(0.52, 1e-9));
      start(_front, can: true);
      while (animator.mouthPose.slide < 0.5) {
        animator.tick(1 / 60);
      }
      animator.setReduceMotion(enabled: true);
      expect(animator.mouthPose.slide, 0);
      expect(animator.mouthPose.gaze, Offset.zero);
    });
  });
}
