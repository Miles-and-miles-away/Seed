import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_plant.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_hut.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/drawn/plant_painter.dart';
import 'package:seed_app/features/garden/presentation/garden_camera.dart';

const _size = Size(390, 576);
const _middle = Offset(195, 288);
const _near = Offset(1, 2);
const _far = Offset(8, 8);
const BiomeSize _largest = (cols: maxBiomeSide, rows: maxBiomeSide);

final _large = GardenWorld({
  for (final place in GardenPlace.values) place: _largest,
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GardenCamera camera;
  late GardenView view;

  void show(GardenWorld world, [Offset mascot = _near]) {
    view = GardenView.fit(_size, world);
    camera.show(view, mascot: mascot);
  }

  void run(double seconds, {Offset mascot = _near}) {
    for (var t = 0.0; t < seconds; t += 1 / 60) {
      camera.advance(1 / 60, mascot: mascot);
    }
  }

  setUp(() {
    camera = GardenCamera();
    addTearDown(camera.dispose);
  });

  group('following', () {
    test('every full-grown plant is tall enough in a large world', () {
      show(_large);
      for (final kind in PlantKind.values) {
        final height =
            plantArt(kind).heights.last *
            gardenScaleOf(kind) *
            view.designScale *
            camera.zoom;
        expect(height, greaterThan(46.9), reason: kind.name);
      }
    });

    for (final cols in const [3, 4]) {
      test('a meadow of $cols by 3 shows whole and stays put', () {
        show(GardenWorld({GardenPlace.home: (cols: cols, rows: 3)}));
        final whole = camera.value;
        expect(camera.zoom, 1);
        run(4, mascot: _far);
        expect(camera.value, whole);
        camera.lookAt(_near);
        run(4);
        expect(camera.value, whole);
        expect(camera.following.value, isTrue);
      });
    }

    test('it shows a large world whole for a screen reader', () {
      camera.showsAll = true;
      show(_large);
      expect(camera.zoom, 1);
      run(4, mascot: _far);
      expect(camera.zoom, 1);
    });

    test('it keeps the walking mascot in view', () {
      show(_large);
      run(4, mascot: _far);
      expect(camera.value.contains(view.project(_far)), isTrue);
    });

    test('it glides, without a jump', () {
      show(_large);
      final from = camera.value.center;
      camera.advance(1 / 60, mascot: _far);
      final first = (camera.value.center - from).distance;
      run(4, mascot: _far);
      expect(first, lessThan((camera.value.center - from).distance * 0.02));
    });

    test('it jumps with reduced motion', () {
      camera.reduceMotion = true;
      show(_large);
      camera.advance(1 / 60, mascot: _far);
      final jumped = camera.value;
      run(4, mascot: _far);
      expect(camera.value, jumped);
    });

    test('it rests when nothing moves', () {
      show(_large);
      run(4);
      var notices = 0;
      camera.addListener(() => notices++);
      run(1);
      expect(notices, 0);
    });
  });

  test('a drag never leaves the ground', () {
    show(_large);
    final ground = view.groundBounds.expandToInclude(shopHutRect(view));
    for (final way in const [
      Offset(9999, 0),
      Offset(-9999, 0),
      Offset(0, 9999),
      Offset(0, -9999),
    ]) {
      camera.drag(way, at: _middle);
      final shown = camera.value;
      expect(shown.overlaps(ground), isTrue);
      expect(shown.left, greaterThanOrEqualTo(-0.01));
      expect(shown.top, greaterThanOrEqualTo(-0.01));
      expect(shown.right, lessThanOrEqualTo(_size.width + 0.01));
      expect(shown.bottom, lessThanOrEqualTo(_size.height + 0.01));
    }
  });

  test('a pinch stops at the whole world and at a close view', () {
    show(_large);
    final follow = camera.zoom;
    camera.drag(Offset.zero, at: _middle, zoom: 0.001);
    expect(camera.zoom, moreOrLessEquals(1));
    camera.drag(Offset.zero, at: _middle, zoom: 1000);
    expect(camera.zoom, greaterThan(follow));
    expect(camera.zoom, lessThan(follow * 2));
  });

  test('the point under the finger stays there', () {
    show(_large);
    camera.drag(Offset.zero, at: _middle, zoom: 1.2);
    const at = Offset(150, 300);
    final held = camera.toScene(at);
    camera.drag(const Offset(12, -9), at: at + const Offset(12, -9));
    final now = camera.toScene(at + const Offset(12, -9));
    expect((now - held).distance, lessThan(0.01));
    expect(
      (MatrixUtils.transformPoint(camera.transform, held) -
              (at + const Offset(12, -9)))
          .distance,
      lessThan(0.01),
    );
  });

  test('a new size of the picture keeps the place', () {
    show(_large);
    camera.drag(const Offset(-60, -40), at: _middle);
    final tile = view.unproject(camera.value.center);
    view = GardenView.fit(const Size(390, 540), _large);
    camera.show(view, mascot: _near);
    final now = view.unproject(camera.value.center);
    expect((now - tile).distance, lessThan(0.6));
    expect(camera.following.value, isFalse);
  });

  group('after a drag', () {
    void drag() => camera
      ..hold()
      ..drag(const Offset(-80, -60), at: _middle)
      ..release();

    test('the mascot no longer moves the camera', () {
      fakeAsync((_) {
        show(_large);
        drag();
        final place = camera.value;
        run(3, mascot: _far);
        expect(camera.following.value, isFalse);
        expect(camera.value, place);
        camera.follow();
      });
    });

    test('follow() glides back', () {
      fakeAsync((_) {
        show(_large);
        final home = camera.value;
        drag();
        camera.follow();
        expect(camera.following.value, isTrue);
        run(5);
        expect((camera.value.center - home.center).distance, lessThan(0.5));
      });
    });

    test('four seconds without a touch bring it back', () {
      fakeAsync((async) {
        show(_large);
        drag();
        async.elapse(const Duration(milliseconds: 3900));
        expect(camera.following.value, isFalse);
        async.elapse(const Duration(milliseconds: 100));
        expect(camera.following.value, isTrue);
      });
    });

    test('a finger that stays down stops the clock', () {
      fakeAsync((async) {
        show(_large);
        drag();
        camera.hold();
        async.elapse(const Duration(minutes: 1));
        expect(camera.following.value, isFalse);
        camera.release();
        async.elapse(GardenCamera.scrollIdleTime);
        expect(camera.following.value, isTrue);
      });
    });
  });

  test('the clock starts when the last finger lifts', () {
    fakeAsync((async) {
      show(_large);
      camera
        ..hold()
        ..hold()
        ..drag(const Offset(-80, -60), at: _middle)
        ..release();
      async.elapse(const Duration(minutes: 1));
      expect(camera.following.value, isFalse);
      camera.release();
      async.elapse(GardenCamera.scrollIdleTime);
      expect(camera.following.value, isTrue);
    });
  });

  test('the clock starts without a finger, as on a trackpad', () {
    fakeAsync((async) {
      show(_large);
      camera.drag(const Offset(-80, -60), at: _middle);
      async.elapse(GardenCamera.scrollIdleTime);
      expect(camera.following.value, isTrue);
    });
  });

  test('it knows the way to a plant out of view', () {
    show(_large);
    run(4);
    expect(camera.wayTo(_near), isNull);
    expect(camera.wayTo(const Offset(7, -7))!.dx, isPositive);
    expect(camera.wayTo(const Offset(-7, 7))!.dx, isNegative);
  });

  test('a look at a bed holds, then returns', () {
    fakeAsync((async) {
      show(_large);
      camera.lookAt(_far);
      run(4);
      expect(camera.value.contains(view.project(_far)), isTrue);
      async.elapse(const Duration(milliseconds: 9900));
      expect(camera.following.value, isFalse);
      async.elapse(GardenCamera.idleTime);
      expect(camera.following.value, isTrue);
    });
  });

  group('with the details of a plant open', () {
    void open() => camera
      ..lookAt(_far)
      ..showDetails(_far);

    test('it stays until they close, then returns', () {
      fakeAsync((async) {
        show(_large);
        open();
        run(4);
        async.elapse(const Duration(minutes: 5));
        expect(camera.following.value, isFalse);
        camera
          ..hold()
          ..drag(const Offset(-20, -20), at: _middle)
          ..release();
        async.elapse(const Duration(minutes: 5));
        expect(camera.following.value, isFalse);
        camera.showDetails(null);
        async.elapse(GardenCamera.scrollIdleTime);
        expect(camera.following.value, isTrue);
      });
    });

    test('a walking mascot does not take the picture away', () {
      show(_large);
      run(4);
      final place = camera.value;
      camera.showDetails(_near);
      run(4, mascot: _far);
      expect(camera.value, place);
      camera.follow();
    });

    test('a plant partly outside the picture comes into view', () {
      show(_large);
      run(4);
      final edge = view.unproject(camera.value.topCenter + const Offset(0, 1));
      expect(camera.wayTo(edge), isNotNull);
      camera.showDetails(edge);
      run(4, mascot: _far);
      expect(camera.wayTo(edge), isNull);
      expect(camera.following.value, isFalse);
      camera.follow();
    });

    test('a look at another place returns as always', () {
      fakeAsync((async) {
        show(_large);
        open();
        camera.lookAt(const Offset(-7, 7));
        async.elapse(GardenCamera.idleTime);
        expect(camera.following.value, isTrue);
      });
    });

    test('a panel that grows does not hide the plant', () {
      show(_large);
      final low = view.unproject(
        camera.value.bottomCenter - const Offset(0, 1),
      );
      camera.showDetails(low);
      view = GardenView.fit(const Size(390, 300), _large);
      camera.show(view, mascot: _near);
      expect(camera.wayTo(low), isNull);
      camera.follow();
    });
  });

  test('without a size it shows nothing and does not fail', () {
    expect(camera.value, Rect.zero);
    expect(camera.zoom, 1);
    expect(camera.shopOnScreen, isNull);
    camera
      ..show(GardenView.fit(const Size(390, 0), _large), mascot: _near)
      ..drag(const Offset(1, 1), at: _middle)
      ..showDetails(_near)
      ..showDetails(null);
    show(_large);
    expect(camera.value.isEmpty, isFalse);
  });

  test('the walk to a bed starts no follow once the user looks away', () {
    fakeAsync((_) {
      show(_large);
      camera
        ..lookAt(_far)
        ..followFrom(_far);
      expect(camera.following.value, isTrue);
      camera
        ..lookAt(_far)
        ..lookAt(_near)
        ..followFrom(_far);
      expect(camera.following.value, isFalse);
      camera.follow();
    });
  });

  test('frozen, it stays until it may follow again', () {
    camera.reduceMotion = true;
    show(_large);
    final place = camera.value;
    camera.setFrozen(enabled: true);
    run(1, mascot: _far);
    expect(camera.value, place);
    camera.setFrozen(enabled: false);
    expect(camera.value.contains(view.project(_far)), isTrue);
  });

  group('the first picture', () {
    void start(Set<GardenTile> thirsty) => camera.show(
      view = GardenView.fit(_size, _large),
      mascot: _near,
      thirsty: thirsty,
    );
    const far = (x: 7, y: 7);
    const farther = (x: 7, y: -7);

    testWidgets('starts at the nearest thirsty plant', (tester) async {
      start({farther, far});
      expect(camera.wayTo(const Offset(7, 7)), isNull);
      expect(camera.wayTo(const Offset(7, -7)), isNotNull);
      tester.binding.scheduleFrame();
      await tester.pump();
      expect(camera.following.value, isFalse);
      run(2);
      expect(camera.wayTo(const Offset(7, 7)), isNull);
      await tester.pump(GardenCamera.idleTime);
      expect(camera.following.value, isTrue);
    });

    testWidgets('stays with the mascot when a thirsty plant shows', (
      tester,
    ) async {
      start({far, (x: 1, y: 3)});
      tester.binding.scheduleFrame();
      await tester.pump();
      expect(camera.following.value, isTrue);
      expect(camera.wayTo(_near), isNull);
    });

    testWidgets('may go before its first frame ends', (tester) async {
      final gone = GardenCamera()
        ..show(view, mascot: _near, thirsty: {far, farther})
        ..dispose();
      tester.binding.scheduleFrame();
      await tester.pump(GardenCamera.idleTime * 2);
      expect(tester.takeException(), isNull);
      expect(() => gone.addListener(() {}), throwsFlutterError);
    });

    testWidgets('stays with the mascot when none is thirsty', (tester) async {
      start(const {});
      tester.binding.scheduleFrame();
      await tester.pump();
      expect(camera.following.value, isTrue);
    });
  });
}
