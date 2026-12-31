import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/garden/presentation/drawn/still_images.dart';

const Rect _area = Rect.fromLTRB(-10, -30, 20, 10);

/// One image of this area takes a little over a third of the room.
const Rect _large = Rect.fromLTWH(0, 0, 1750, 1750);

void main() {
  late StillImages images;
  late List<Object> painted;

  setUp(() {
    images = StillImages();
    painted = [];
  });
  tearDown(() => images.dispose());

  /// The image on the canvas, or null for shapes.
  Image? draw(Object key, {double density = 1, Rect area = _area}) {
    final canvas = TestRecordingCanvas();
    images.draw(canvas, key, area, density, (canvas) {
      painted.add(key);
      canvas.drawRect(area, Paint());
    });
    final call = canvas.invocations.single.invocation;
    return call.memberName == #drawImageRect
        ? call.positionalArguments.first as Image
        : null;
  }

  test('one image serves a drawing for sizes that are close', () {
    final image = draw('a', density: 2.9);
    expect(image!.width, inInclusiveRange(30 * 2.9, 30 * 2.9 * 1.2 + 1));
    images.startFrame();
    expect(draw('a', density: 2.95), same(image));
    expect(painted, ['a']);
  });

  test('another drawing and another size each get their own image', () {
    final image = draw('a', density: 2);
    expect(draw('b', density: 2), isNot(same(image)));
    final large = draw('a', density: 4);
    expect(large!.width, greaterThanOrEqualTo(120));
    expect(draw('a', density: 2), same(image));
    expect(painted, ['a', 'b', 'a']);
  });

  test('a frame that needs more than the room keeps what fits', () {
    final kept = [
      for (final key in const ['a', 'b']) draw(key, area: _large),
    ];
    expect(kept, everyElement(isNotNull));
    expect(draw('c', area: _large), isNull);
    images.startFrame();
    for (final (index, key) in const ['a', 'b'].indexed) {
      expect(draw(key, area: _large), same(kept[index]));
    }
    expect(draw('c', area: _large), isNull);
    expect(painted, ['a', 'b', 'c', 'c']);
  });

  test('a new image takes the room of the one that is unused longest', () {
    final a = draw('a', area: _large)!;
    final b = draw('b', area: _large)!;
    images.startFrame();
    draw('a', area: _large);
    images.startFrame();
    expect(draw('c', area: _large), isNotNull);
    expect(a.debugDisposed, isFalse);
    expect(b.debugDisposed, isTrue);
  });

  test('shapes that find no room keep their opacity', () {
    for (final key in const ['a', 'b']) {
      draw(key, area: _large);
    }
    final canvas = TestRecordingCanvas();
    images.draw(
      canvas,
      'c',
      _large,
      1,
      (canvas) => canvas.drawRect(_large, Paint()),
      opacity: 0.5,
    );
    expect(canvas.invocations.map((it) => it.invocation.memberName), [
      #saveLayer,
      #drawRect,
      #restore,
    ]);
  });

  test('it frees its images', () {
    final image = draw('a')!;
    images.dispose();
    expect(image.debugDisposed, isTrue);
  });
}
