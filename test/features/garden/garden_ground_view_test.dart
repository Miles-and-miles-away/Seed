import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ground_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/garden_camera.dart';
import 'package:seed_app/features/garden/presentation/widgets/garden_ground_view.dart';

import 'garden_test_support.dart';

class _CountedGround extends GardenGroundPainter {
  _CountedGround(this.paints, {required super.view, required super.dark});

  final List<Size> paints;

  @override
  void paint(Canvas canvas, Size size) {
    paints.add(size);
    super.paint(canvas, size);
  }
}

void main() {
  const size = Size(390, 600);
  const rest = Duration(milliseconds: 100);
  final middle = size.center(Offset.zero);
  final world = GardenWorld({
    for (final place in GardenPlace.values) place: (cols: 5, rows: 5),
  });

  late List<Size> paints;
  late GardenCamera camera;

  Future<void> show(
    WidgetTester tester, {
    bool dark = false,
    double ratio = 3,
    Size size = size,
    GardenWorld? land,
  }) {
    final view = GardenView.fit(size, land ?? world);
    camera.show(view, mascot: Offset.zero);
    return tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(size: size, devicePixelRatio: ratio),
        child: Center(
          child: SizedBox.fromSize(
            size: size,
            child: GardenGroundView(
              painter: _CountedGround(paints, view: view, dark: dark),
              camera: camera,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    camera.dispose();
  }

  ({ui.Image image, Rect area}) drawn(WidgetTester tester) {
    final paint = find.descendant(
      of: find.byType(GardenGroundView),
      matching: find.byType(CustomPaint),
    );
    final canvas = TestRecordingCanvas();
    tester
        .widget<CustomPaint>(paint)
        .painter!
        .paint(canvas, tester.getSize(paint));
    final arguments = canvas.invocations.single.invocation.positionalArguments;
    return (image: arguments[0] as ui.Image, area: arguments[2] as Rect);
  }

  void expectCovers(Rect area) {
    final shown = camera.value.intersect(Offset.zero & size);
    expect(area.inflate(0.01).contains(shown.topLeft), isTrue);
    expect(area.inflate(0.01).contains(shown.bottomRight), isTrue);
  }

  /// Each pixel of the image falls on one pixel of the screen.
  void expectSharp(WidgetTester tester, double ratio) {
    final (:image, :area) = drawn(tester);
    final density = camera.zoom * ratio;
    expect(image.width / area.width, closeTo(density, 0.001));
    expect(image.height / area.height, closeTo(density, 0.001));
    final shown = camera.value.intersect(Offset.zero & size);
    final corner = (shown.topLeft - area.topLeft) * density;
    expect(corner.dx, closeTo(corner.dx.roundToDouble(), 0.02));
    expect(corner.dy, closeTo(corner.dy.roundToDouble(), 0.02));
    expectCovers(area);
    expect(drawn(tester).image, same(image));
  }

  setUp(() {
    paints = [];
    camera = GardenCamera();
  });

  testWidgets('the shapes are painted once, however the camera moves', (
    tester,
  ) async {
    await show(tester);
    final from = camera.value;
    for (var i = 0; i < 40; i++) {
      camera.drag(const Offset(-8, -5), at: middle);
      await tester.pump();
      expectCovers(drawn(tester).area);
    }
    expect(camera.value, isNot(from));
    for (final zoom in const [1.4, 0.4, 1.7]) {
      camera.drag(Offset.zero, at: middle, zoom: zoom);
      await tester.pump();
    }
    await tester.pump(rest);
    await show(tester);
    await show(tester, ratio: 2);
    expect(paints, [size]);
    await close(tester);
  });

  testWidgets('a theme, a size and new land each paint the shapes again', (
    tester,
  ) async {
    await show(tester);
    final old = drawn(tester).image;
    await show(tester, dark: true);
    expect(paints, hasLength(2));
    expect(old.debugDisposed, isTrue);
    await show(tester, dark: true, size: const Size(360, 600));
    expect(paints.last, const Size(360, 600));
    await show(
      tester,
      dark: true,
      size: const Size(360, 600),
      land: GardenWorld(),
    );
    expect(paints, hasLength(4));
    await close(tester);
  });

  testWidgets('a walk of the camera stays on one image', (tester) async {
    await show(tester);
    final image = drawn(tester).image;
    for (var i = 0; i < 5; i++) {
      camera.drag(const Offset(2.3, 1.7), at: middle);
      await tester.pump();
      camera.drag(const Offset(-4.1, -2.9), at: middle);
      await tester.pump();
      expect(drawn(tester).image, same(image));
    }
    await close(tester);
    expect(image.debugDisposed, isTrue);
  });

  testWidgets('the image is near the zoom on the way, and sharp at rest', (
    tester,
  ) async {
    await show(tester);
    expectSharp(tester, 3);
    for (final (move, zoom) in const [
      (Offset(-31.3, -17.7), 1.0),
      (Offset(7.7, -9.1), 1.08),
      (Offset.zero, 1.6),
      (Offset.zero, 0.93),
      (Offset(-60.1, 44.4), 0.55),
    ]) {
      final old = drawn(tester).image;
      camera.drag(move, at: middle, zoom: zoom);
      await tester.pump();
      final (:image, :area) = drawn(tester);
      final finer = image.width / area.width / (camera.zoom * 3);
      expect(finer, inInclusiveRange(0.64, 1.71));
      await tester.pump(rest);
      expectSharp(tester, 3);
      expect(old.debugDisposed, isTrue);
    }
    expect(await newImages(() => show(tester, ratio: 2)), 1);
    expectSharp(tester, 2);
    await close(tester);
  });
}
