import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Image, PictureRecorder;

import 'package:flutter/material.dart' hide Image;
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/domain/gardener.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ground_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_hammock.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_hut.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_life_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_rain.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_sky_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_tools.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/still_images.dart';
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
const Color _paper = Color(0xFFF7E3B5);
const double _hop = 7;

final _world = GardenWorld();
const BiomeSize _largest = (cols: maxBiomeSide, rows: maxBiomeSide);
final _fullWorld = GardenWorld({
  for (final place in GardenPlace.values) place: _largest,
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

class _ImageCanvas extends TestRecordingCanvas {
  @override
  Float64List getTransform() => Matrix4.identity().storage;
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

  test('a small mascot is as easy to tap as a large one', () {
    final foot = view.project(animator.gardener.position);
    final head = foot - Offset(0, 54 * view.designScale);
    for (final growth in [1.0, 0.7]) {
      animator.growth = growth;
      expect(hit(const {}, head), (mascot: true, bed: null));
    }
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
    StillImages? images,
    double pixelRatio = 1,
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
    images: images,
    pixelRatio: pixelRatio,
  );

  List<Image> imagesOf(GardenLifePainter painter) {
    final canvas = _ImageCanvas();
    painter.paint(canvas, view.size);
    return [
      for (final call in canvas.invocations)
        if (call.invocation.memberName == #drawImageRect)
          call.invocation.positionalArguments.first as Image,
    ];
  }

  test('plants and drops keep their images for the next frames', () {
    animator.sync(
      {_back: _thirsty, _front: _sunflower},
      world: _world,
      today: _day,
    );
    final images = StillImages();
    addTearDown(images.dispose);
    final first = imagesOf(fullPainter(view, images: images));
    expect(first, hasLength(3));
    animator.tick(1 / 60);
    expect(imagesOf(fullPainter(view, images: images)), first);
  });

  test('a finer screen and a closer view get finer images', () {
    animator.sync({_front: _sunflower}, world: _world, today: _day);
    final images = StillImages();
    addTearDown(images.dispose);
    final close = Rect.fromCenter(
      center: view.bedCentre(_front),
      width: view.size.width / 3,
      height: view.size.height / 3,
    );
    final plain = imagesOf(fullPainter(view, images: images)).single;
    for (final (ratio, visible, finer) in [
      (3.0, null, 3),
      (1.0, close, 3),
      (3.0, close, 9),
    ]) {
      final painter = fullPainter(
        view,
        images: images,
        pixelRatio: ratio,
        visible: visible,
      );
      final fine = imagesOf(painter).single;
      expect(fine.width / plain.width, closeTo(finer, finer * 0.2));
    }
  });

  test('images of the last view give way to those of a new one', () {
    animator.sync({_front: _sunflower}, world: _world, today: _day);
    final images = StillImages();
    addTearDown(images.dispose);
    final seen = <Image>{};
    for (var ratio = 8.0; ratio < 40; ratio *= 1.2) {
      final painter = fullPainter(view, images: images, pixelRatio: ratio);
      final now = imagesOf(painter);
      if (now.isEmpty) break;
      seen.addAll(now);
    }
    final bytes = seen.fold(0, (sum, it) => sum + it.width * it.height * 4);
    expect(bytes, greaterThan(StillImages.mostBytes));
    expect(seen.first.debugDisposed, isTrue);
    expect(seen.last.debugDisposed, isFalse);
  });

  test('a magic drop stays live, since it glows', () {
    animator.sync(
      {_front: _thirsty},
      world: _world,
      today: _day,
      magicBed: _front,
    );
    final images = StillImages();
    addTearDown(images.dispose);
    expect(imagesOf(fullPainter(view, images: images)), hasLength(1));
  });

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
        final shown = plant.thirstyOn(_day) && painter.dropOpacity(bed) > 0;
        expect(painter.hits(drop) == found, shown, reason: '$plant');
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

  /// The eyes and the mouth on the screen, with the mascot [lift] up.
  Rect faceOf(GardenLifePainter painter, {double lift = 0}) {
    final mascot = painter.mascot;
    final eyes = mascot.eyeBounds.reduce((a, b) => a.expandToInclude(b));
    final face = MatrixUtils.transformRect(
      mascot.bodyTransform,
      eyes.expandToInclude(Offset(50, mascot.mouthLine) & const Size(1, 3)),
    ).translate(-50, -96 - lift);
    final scale = 0.85 * view.designScale;
    final foot = view.project(painter.animator.gardener.position);
    return Rect.fromLTRB(
      foot.dx + face.left * scale,
      foot.dy + face.top * scale,
      foot.dx + face.right * scale,
      foot.dy + face.bottom * scale,
    );
  }

  Rect dropShape(GardenLifePainter painter, GardenTile bed) => waterDropPath(
    painter.dropCentre(bed),
    1.25 * view.designScale,
  ).getBounds();

  test('no drop covers the face of a mascot behind its bed', () {
    for (final id in drawnSpeciesIds) {
      for (var stage = 1; stage <= 4; stage++) {
        final animator = GardenAnimator(random: math.Random(1))
          ..speciesId = id
          ..gardener.mascotStage = stage
          ..sync({_back: _strawberry}, world: _world, today: _day)
          ..water(_back);
        addTearDown(animator.dispose);
        for (var i = 0; animator.taskProgress == null && i < 600; i++) {
          animator.tick(1 / 60);
        }
        final at = animator.gardener.position;
        expect(at, const Offset(2, 4), reason: '$id $stage');
        final painter = GardenLifePainter(
          view: view,
          animator: animator,
          speciesId: id,
          stage: stage,
          today: _day,
          openBeds: const {},
          selected: null,
          dark: false,
        );
        final face = faceOf(painter);
        for (final kind in PlantKind.values) {
          for (var waterings = 0; waterings <= 6; waterings++) {
            final plant = (
              kind: kind,
              waterings: waterings,
              lastWatered: '2025-12-29',
            );
            animator.sync(
              {_back: _strawberry, _mascotBed: plant},
              world: _world,
              today: _day,
            );
            expect(painter.thirstyBeds, contains(_mascotBed));
            if (!dropShape(painter, _mascotBed).overlaps(face)) continue;
            expect(
              painter.dropOpacity(_mascotBed),
              lessThan(0.05),
              reason: '$id $stage ${kind.name} $waterings',
            );
          }
        }
      }
    }
  });

  test('no drop covers the face of a mascot that hops past', () {
    final beds = _world.beds;
    animator.sync(
      {
        for (final (index, bed) in beds.indexed)
          bed: (
            kind: PlantKind.values[index % PlantKind.values.length],
            waterings: index % 6,
            lastWatered: '2026-01-01',
          ),
      },
      world: _world,
      today: _day,
    );
    final painter = GardenLifePainter(
      view: view,
      animator: animator,
      speciesId: 'seed',
      stage: 1,
      today: _day,
      openBeds: const {},
      selected: null,
      dark: false,
    );
    animator.gardener.mascotStage = 1;
    var met = 0;
    for (var frame = 0; frame < 60 * 600; frame++) {
      animator.tick(1 / 60);
      if (animator.gardener.activity != GardenerActivity.walk) continue;
      final lift = strollBounce(animator.walkSeconds) * _hop * animator.stride;
      final face = faceOf(painter, lift: lift);
      for (final bed in beds) {
        if (!dropShape(painter, bed).overlaps(face)) continue;
        met++;
        expect(painter.dropOpacity(bed), lessThan(0.05));
      }
    }
    expect(met, isPositive);
  });

  test('a drop fades and comes back without a jump on a walk past', () {
    const beds = [_back, _front, _mascotBed];
    for (var stage = 1; stage <= 4; stage++) {
      final animator = GardenAnimator(random: math.Random(1))
        ..gardener.mascotStage = stage
        ..sync(
          {for (final bed in beds) bed: _thirsty},
          world: _world,
          today: _day,
        );
      addTearDown(animator.dispose);
      final painter = GardenLifePainter(
        view: view,
        animator: animator,
        speciesId: 'seed',
        stage: stage,
        today: _day,
        openBeds: const {},
        selected: null,
        dark: false,
      );
      final places = beds.map(painter.dropCentre).toList();
      final shown = <double>{};
      var before = beds.map(painter.dropOpacity).toList();
      var at = animator.gardener.position;
      for (var frame = 0; frame < 60 * 120; frame++) {
        animator.tick(1 / 60);
        final now = beds.map(painter.dropOpacity).toList();
        final still = animator.gardener.position == at;
        for (var i = 0; i < beds.length; i++) {
          expect(now[i], closeTo(before[i], still ? 0 : 0.12));
        }
        shown.addAll(now);
        before = now;
        at = animator.gardener.position;
      }
      expect(shown, containsAll([0.0, 1.0]), reason: '$stage');
      expect(beds.map(painter.dropCentre), places);
    }
  });

  test('a drop away from the face shows in full', () {
    final beds = _world.beds;
    animator.sync(
      {for (final bed in beds) bed: _thirsty},
      world: _world,
      today: _day,
    );
    final painter = fullPainter(view);
    var crown = false;
    for (var frame = 0; frame < 60 * 120; frame++) {
      animator.tick(1 / 60);
      final foot = view.project(animator.gardener.position);
      for (final bed in beds) {
        final units = (painter.dropCentre(bed) - foot) / view.designScale;
        if (units.dx.abs() < 50 && units.dy < 25 && units.dy > -75) {
          continue;
        }
        crown |= units.dx.abs() < 12 && units.dy > -85 && units.dy < 0;
        expect(painter.dropOpacity(bed), 1, reason: '$units');
      }
    }
    expect(crown, isTrue);
  });

  Future<void> expectFades(StillImages? images) async {
    animator.sync({_mascotBed: _thirsty}, world: _world, today: _day);
    final painter = fullPainter(view, images: images);
    Future<Uint8List> when(bool Function(double opacity) shows) {
      for (var i = 0; i < 60 * 300; i++) {
        if (shows(painter.dropOpacity(_mascotBed))) break;
        animator.tick(1 / 60);
      }
      expect(shows(painter.dropOpacity(_mascotBed)), isTrue);
      return _pixels(painter, view.size);
    }

    bool drop(Uint8List pixels) => _count(pixels, _dropBlue) > 0;
    bool trace(Uint8List pixels) {
      final at = painter.dropCentre(_mascotBed);
      final index =
          (at.dy.round() * view.size.width.ceil() + at.dx.round()) * 4;
      return pixels[index + 3] > 0;
    }

    expect(drop(await when((opacity) => opacity == 1)), isTrue);
    final pale = await when((opacity) => opacity > 0.3 && opacity < 0.7);
    expect((drop(pale), trace(pale)), (false, true));
    expect(drop(await when((opacity) => opacity == 0)), isFalse);
  }

  test('a faded drop is pale and a hidden drop is not drawn', () async {
    await expectFades(null);
  });

  test('a faded drop from an image is as pale', () async {
    final images = StillImages();
    await expectFades(images);
    images.dispose();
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

  test('a plant shows while any of its ink is in view', () async {
    animator.sync(const {}, world: _world, today: _day);
    final bare = <Uint8List>[];
    for (var second = 0; second < 12; second += 2) {
      animator.seconds = second.toDouble();
      bare.add(await _pixels(fullPainter(view), view.size));
    }
    int inkOf(Rect? visible) {
      final recorder = PictureRecorder();
      fullPainter(view, visible: visible).paint(Canvas(recorder), view.size);
      return recorder.endRecording().approximateBytesUsed;
    }

    final width = view.size.width.ceil();
    for (final kind in PlantKind.values) {
      final plant = (kind: kind, waterings: 9, lastWatered: _today);
      animator.sync({_front: plant}, world: _world, today: _day);
      for (var second = 0; second < 12; second += 2) {
        animator.seconds = second.toDouble();
        final pixels = await _pixels(fullPainter(view), view.size);
        var ink = Rect.fromCenter(
          center: view.bedCentre(_front),
          width: 0,
          height: 0,
        );
        for (var i = 0; i < pixels.length; i += 4) {
          if (pixels[i + 3] == bare[second ~/ 2][i + 3]) continue;
          final at = Offset(i ~/ 4 % width + 0.5, i ~/ 4 ~/ width + 0.5);
          ink = ink.expandToInclude(at & Size.zero);
        }
        final whole = inkOf(null);
        final all = Offset.zero & view.size;
        for (final edge in [
          Rect.fromLTRB(0, 0, ink.left, all.bottom),
          Rect.fromLTRB(ink.right, 0, all.right, all.bottom),
          Rect.fromLTRB(0, 0, all.right, ink.top),
          Rect.fromLTRB(0, ink.bottom, all.right, all.bottom),
        ]) {
          expect(inkOf(edge), whole, reason: '${kind.name} $second $edge');
        }
      }
    }
  });

  test('a plant in front covers the plant behind it', () async {
    const vine = (kind: PlantKind.twinVine, waterings: 9, lastWatered: _today);
    Future<Uint8List> paint(Garden garden) {
      animator.sync(garden, world: _world, today: _day);
      return _pixels(fullPainter(view), view.size);
    }

    int pixel(Uint8List bytes, int i) =>
        bytes.buffer.asByteData().getUint32(i * 4);
    final none = await paint(const {});
    final back = await paint({_back: vine});
    final front = await paint({_front: vine});
    final both = await paint({_front: vine, _back: vine});
    final shared = [
      for (var i = 0; i < none.length ~/ 4; i++)
        if (pixel(back, i) != pixel(none, i) &&
            pixel(front, i) != pixel(none, i) &&
            pixel(front, i) != pixel(back, i) &&
            front[i * 4 + 3] == 0xFF)
          i,
    ];
    expect(shared, hasLength(greaterThan(10)));
    for (final i in shared) {
      expect(pixel(both, i), pixel(front, i));
    }
  });

  test('a seed lies in the soil of its biome', () async {
    const seed = (kind: PlantKind.sunflower, waterings: 0, lastWatered: '');
    final view = GardenView.fit(const Size(1200, 1200), _fullWorld);
    for (final biome in Biome.values) {
      final bed = _fullWorld.beds.firstWhere(
        (bed) => _fullWorld.biomeOf(bed) == biome,
      );
      animator.sync({bed: seed}, world: _fullWorld, today: _day);
      final pixels = await _pixels(fullPainter(view), view.size);
      final PlantSoil(:mound) = terrainOf(biome, dark: false).plantSoil;
      expect(_count(pixels, mound), isPositive, reason: biome.name);
    }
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

  test('the sweep crosses a magic drop and no other', () async {
    animator.setReduceMotion(enabled: false);
    Future<int> blueAt(double seconds, {required bool magic}) async {
      animator
        ..sync(
          {_front: _thirsty},
          world: _world,
          today: _day,
          magicBed: magic ? _front : null,
        )
        ..seconds = seconds;
      return _count(await _pixels(fullPainter(view), view.size), _dropBlue);
    }

    for (final (magic, swept) in const [(true, true), (false, false)]) {
      final during = await blueAt(0.5, magic: magic);
      final between = await blueAt(1.5, magic: magic);
      expect(during < between * 0.8, swept, reason: 'magic: $magic');
    }
    animator.setReduceMotion(enabled: true);
    expect(
      await blueAt(0.5, magic: true),
      closeTo(await blueAt(1.5, magic: true), 10),
    );
  });

  test('a magic drop shows on a plant that had water', () {
    const plant = (kind: PlantKind.pinwheel, waterings: 2, lastWatered: _today);
    animator.sync({_back: plant}, world: _world, today: _day);
    expect(fullPainter(view).thirstyBeds, isEmpty);
    animator.sync({_back: plant}, world: _world, today: _day, magicBed: _back);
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
        if (placeOf(bed) == GardenPlace.left) bed,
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
    int bytesOf(Rect? visible) {
      final recorder = PictureRecorder();
      fullPainter(view, visible: visible).paint(Canvas(recorder), view.size);
      return recorder.endRecording().approximateBytesUsed;
    }

    animator.sync(const {}, world: _fullWorld, today: _day);
    final bare = bytesOf(null);
    animator.sync(
      {
        for (final bed in _fullWorld.beds)
          bed: (kind: PlantKind.gourd, waterings: 6, lastWatered: _today),
      },
      world: _fullWorld,
      today: _day,
    );
    final all = bytesOf(null);
    expect(bytesOf(Offset.zero & view.size), all);
    final corner = Rect.fromCircle(
      center: view.bedCentre(_fullWorld.beds.first),
      radius: view.tileWidth,
    );
    expect(bytesOf(corner) - bare, lessThan((all - bare) / 4));
  });

  test('the shop hut stands on the clearing and off the beds', () {
    for (final world in [
      _world,
      _fullWorld,
      GardenWorld(const {GardenPlace.left: newBiomeSize}),
      GardenWorld(const {GardenPlace.right: newBiomeSize}),
      GardenWorld(const {GardenPlace.home: _largest}),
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
    for (final meadow in [homeStartSize, _largest]) {
      for (final coast in sizes) {
        for (final forest in sizes) {
          final world = GardenWorld({
            GardenPlace.home: meadow,
            GardenPlace.left: ?coast,
            GardenPlace.right: ?forest,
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
            final posts = hammockRect(view).inflate(4 * view.designScale);
            for (final post in [posts.bottomLeft, posts.bottomRight]) {
              expect(
                view.grounds.any(
                  (ground) => RRect.fromRectAndRadius(
                    ground.rect.inflate(GardenView.lawnMargin),
                    const Radius.circular(GardenView.lawnRadius),
                  ).contains(view.unproject(post)),
                ),
                isTrue,
                reason: '$reason a post floats',
              );
            }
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

  test('a wide crown covers the rope end, the body stays behind it', () async {
    const size = Size(900, 1170);
    const rope = Color(0xFFF3E3C0);
    // With land only on the right, the sleeper lies the other way round.
    final worlds = [
      (_world, 1),
      (GardenWorld({GardenPlace.right: _largest}), -1),
    ];
    for (final (world, head) in worlds) {
      final view = GardenView.fit(size, world);
      final foot = view.project(sleepSpotOf(world));
      animator
        ..sync(const {}, world: world, today: _day)
        ..setNight(enabled: true, atOnce: true);
      for (final speciesId in drawnSpeciesIds) {
        Future<({int end, int middle})> ropeAt(int stage) async {
          final life = GardenLifePainter(
            view: view,
            animator: animator,
            speciesId: speciesId,
            stage: stage,
            today: _day,
            openBeds: const {},
            selected: null,
            dark: false,
          );
          final spots = _spots(
            await _pixels(life, size),
            rope,
            size.width,
          ).map((spot) => (spot.dx - foot.dx) * head / view.designScale);
          return (
            end: spots.where((x) => x > 20 && x < 30).length,
            middle: spots.where((x) => x.abs() < 12).length,
          );
        }

        final small = await ropeAt(1);
        final grown = await ropeAt(4);
        final reason = '$speciesId, head $head';
        printOnFailure('$reason: $small, $grown');
        expect(small.middle, greaterThan(0), reason: reason);
        expect(grown.middle, small.middle, reason: reason);
        expect(grown.end, lessThan(small.end * 0.5), reason: reason);
      }
    }
  });

  test('a can in the hand goes behind the body in a turn', () async {
    final view = GardenView.fit(const Size(900, 1170), _world);
    const bed = (x: 1, y: 1);
    animator
      ..sync(const {bed: _thirsty}, world: _world, today: _day)
      ..water(bed)
      ..sync({bed: _thirsty.wateredOn(_day)}, world: _world, today: _day);
    final facing = {for (final id in drawnSpeciesIds) id: <int>[]};
    final leaving = {for (final id in drawnSpeciesIds) id: <int>[]};
    while (animator.gardener.task?.activity == GardenerActivity.water) {
      animator.tick(1 / 60);
      final MascotPose(:slide, :away) = animator.pose;
      if (away ? slide > -0.9 : slide < 0.9) continue;
      for (final id in drawnSpeciesIds) {
        final life = GardenLifePainter(
          view: view,
          animator: animator,
          speciesId: id,
          stage: 3,
          today: _day,
          openBeds: const {},
          selected: null,
          dark: false,
        );
        final can = _count(await _pixels(life, view.size), _canBlue);
        (away ? leaving : facing)[id]!.add(can);
      }
    }
    for (final id in drawnSpeciesIds) {
      final most = leaving[id]!.reduce(math.min) / 2;
      expect(facing[id]!.reduce(math.min), lessThan(most), reason: id);
    }
  });

  test('the mascot spins round to change the side of its tool', () {
    double handSide(String id) {
      final hand = drawnMascotPainter(id, 3, animator.pose).joints.handR;
      return (hand.dx - 50) * animator.toolShift * animator.turn;
    }

    var spins = 0;
    for (final can in const [true, false]) {
      for (final bed in _world.beds) {
        animator.sync({if (can) bed: _thirsty}, world: _world, today: _day);
        can ? animator.water(bed) : animator.plant(bed);
        animator.tick(1 / 60);
        var seen = <bool>[];
        while (animator.gardener.task != null) {
          final before = animator.turn;
          final last = {for (final id in drawnSpeciesIds) id: handSide(id)};
          animator.tick(1 / 60);
          final reason = '$bed can $can';
          final MascotPose(:away, :slide) = animator.pose;
          if (animator.turn != before) {
            for (final id in drawnSpeciesIds) {
              expect(handSide(id), closeTo(last[id]!, 10), reason: reason);
            }
            if (!away) expect(slide.abs(), greaterThan(0.9), reason: reason);
          }
          if ((animator.taskProgress ?? 0) > 0.16) {
            expect((away, slide), (false, 0), reason: reason);
            expect(animator.turn < 0, animator.gardener.facingLeft);
          }
          if (slide == 0 && !away) {
            if (seen.contains(true) && seen.first == false) spins++;
            seen = [];
          }
          seen.add(away);
        }
      }
    }
    expect(spins, greaterThanOrEqualTo(5));
  });

  for (final (growth, size) in const [
    (0.7, Size(1260, 1638)),
    (1.0, Size(900, 1170)),
  ]) {
    group('a mascot with no arms at size $growth', () {
      final view = GardenView.fit(size, _world);
      final full = view.designScale * 0.85;
      final unit = full * growth;

      setUp(() => animator.growth = growth);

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

      test('keeps each tool at its mouth and above the ground', () async {
        var hops = 0;
        for (final id in drawnSpeciesIds) {
          for (final (can, bed, color) in const [
            (true, _front, _canBlue),
            (false, _back, _paper),
          ]) {
            start(bed, can: can);
            var seen = 0;
            for (var frame = 0; holding(); frame++) {
              animator.tick(1 / 60);
              if (!holding() || animator.pose.away || frame % 6 != 0) continue;
              final reason = '$id can $can $frame';
              final life = painterOf(id);
              final mascot = life.mascot;
              final walking =
                  animator.gardener.activity == GardenerActivity.walk;
              final lift = walking
                  ? strollBounce(animator.walkSeconds) * _hop * animator.stride
                  : 0.0;
              final ground = view.project(animator.gardener.position);
              final foot = ground - Offset(0, lift * unit);
              final mouth = MatrixUtils.transformPoint(
                mascot.bodyTransform,
                Offset(
                  50 + mascot.pose.slide * mascot.body.halfWidth,
                  mascot.mouthLine,
                ),
              );
              final at =
                  foot +
                  (mouth - const Offset(50, 96)).scale(
                    unit * animator.turn,
                    unit,
                  );
              final tool = _spots(
                await _pixels(life, view.size),
                color,
                size.width,
              );
              final gap = tool
                  .map((spot) => (spot - at).distance)
                  .reduce(math.min);
              expect(gap / unit, lessThan(3), reason: reason);
              final middle =
                  tool.reduce((a, b) => a + b) / tool.length.toDouble();
              expect(
                (middle - at).distance / unit,
                lessThan(10),
                reason: reason,
              );
              final low = tool.map((spot) => spot.dy).reduce(math.max);
              expect(low, lessThanOrEqualTo(ground.dy), reason: reason);
              seen++;
              if (!can || !walking) continue;
              final place = GardenLifePainter.inMouth(
                mascot,
                0,
                can: true,
                lift: lift,
              );
              final base =
                  MatrixUtils.transformRect(place, canBody).bottom - 96;
              expect(
                (low - foot.dy) / unit - base,
                closeTo(-1.8, 0.8),
                reason: reason,
              );
              hops++;
            }
            expect(seen, greaterThan(10));
          }
        }
        expect(hops, greaterThan(10));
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
            final fall = _spots(
              await _pixels(life, view.size),
              falling,
              size.width,
            );
            final gap = fall.map((spot) => (spot - from).distance);
            expect(gap.reduce(math.min) / full, lessThan(4), reason: '$bed');
            for (final spot in fall) {
              expect((spot.dx - from.dx) * turn / full, greaterThan(-4));
            }
            while (holding()) {
              animator.tick(1 / 60);
            }
          }
          expect(turns, {1, -1});
        }
      });

      test('turns its face to the bed and back without a jump', () {
        final life = painterOf('coral');
        double toolSide() {
          final mascot = life.mascot;
          final hold = MatrixUtils.transformPoint(
            GardenLifePainter.inMouth(mascot, 0, can: true),
            Offset.zero,
          );
          return (hold.dx - 50) / mascot.body.halfWidth * animator.turn;
        }

        var turnedBack = 0;
        for (final (can, bed) in const [
          (true, _mascotBed),
          (false, (x: 1, y: 5)),
          (true, _front),
        ]) {
          start(bed, can: can);
          var last = toolSide();
          var most = 0.0;
          var idle = 0;
          for (var frame = 0; frame < 20 * 60; frame++) {
            animator.tick(1 / 60);
            final reason = '$bed $frame';
            expect(toolSide(), closeTo(last, 0.5), reason: reason);
            last = toolSide();
            idle = holding() ? 0 : idle + 1;
            if (animator.pose.away || animator.pose.slide != 0) continue;
            final MascotPose(:slide, :gaze) = life.mascot.pose;
            if (idle > 20) expect(slide, 0, reason: reason);
            if (animator.taskProgress != null) most = math.max(most, slide);
            if (slide >= 0) continue;
            expect(gaze.dx, lessThan(animator.pose.gaze.dx), reason: reason);
            turnedBack++;
          }
          expect(most, greaterThan(0.4), reason: '$bed');
        }
        expect(turnedBack, greaterThan(0));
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
}
