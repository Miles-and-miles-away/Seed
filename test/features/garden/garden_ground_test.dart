import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mocktail/mocktail.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_decor.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ground_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_hut.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';

const BiomeSize _small = (cols: 3, rows: 3);
const BiomeSize _large = (cols: 5, rows: 5);
const BiomeSize _tall = (cols: 2, rows: 5);
const BiomeSize _wide = (cols: 5, rows: 2);

const Map<String, Map<GardenPlace, BiomeSize>> _worlds = {
  'a small home': {GardenPlace.home: _small},
  'a large home': {GardenPlace.home: _large},
  'a left place alone': {GardenPlace.left: _large},
  'a right place alone': {GardenPlace.right: _large},
  'a home and a left place': {
    GardenPlace.home: _small,
    GardenPlace.left: _small,
  },
  'a home and a right place': {
    GardenPlace.home: _small,
    GardenPlace.right: _small,
  },
  'three large places': {
    GardenPlace.home: _large,
    GardenPlace.left: _large,
    GardenPlace.right: _large,
  },
  'uneven places': {
    GardenPlace.home: _tall,
    GardenPlace.left: _wide,
    GardenPlace.right: _tall,
  },
  'other uneven places': {
    GardenPlace.home: _wide,
    GardenPlace.left: _tall,
    GardenPlace.right: _wide,
  },
};

GardenGroundPainter _painterOf(
  Map<GardenPlace, BiomeSize> sizes, {
  Biome home = Biome.meadow,
  bool dark = false,
}) => GardenGroundPainter(
  view: GardenView.fit(const Size(900, 760), GardenWorld(sizes, home)),
  dark: dark,
);

class _MockCanvas extends Mock implements Canvas {}

void main() {
  group('things on the ground', () {
    for (final (name, sizes, home) in [
      for (final MapEntry(:key, :value) in _worlds.entries)
        for (final home in Biome.values)
          ('$key with a home on the ${home.name}', value, home),
    ]) {
      test('keep their distance in $name', () {
        final painter = _painterOf(sizes, home: home);
        final items = painter.items;
        final gap = groundItemGap * painter.view.designScale;
        expect(items, isNotEmpty);
        expect([
          for (final (index, item) in items.indexed)
            for (final other in items.skip(index + 1))
              if ((item.centre - other.centre).distance <
                  item.radius + other.radius + gap - precisionErrorTolerance)
                (item, other),
        ], isEmpty);
      });

      test('lie on open ground in $name', () {
        final painter = _painterOf(sizes, home: home);
        final view = painter.view;
        final raise = Offset(0, -view.tileWidth * 0.07);
        final beds = [
          for (final bed in view.world.beds) ...[
            view.bedOutline(bed),
            view.bedOutline(bed).shift(raise),
          ],
        ];
        final hut = shopHutRect(view);
        bool isCut(GroundItem item) => [
          item.centre,
          for (var turn = 0; turn < 24; turn++)
            item.centre +
                Offset.fromDirection(turn * math.pi / 12, item.radius),
        ].any((at) => beds.any((bed) => bed.contains(at)));
        expect(painter.items.where(isCut), isEmpty);
        // Trees stand behind the hut, and it hides them.
        expect(
          painter.items.where(
            (item) => item.decor != Decor.tree && hut.contains(item.centre),
          ),
          isEmpty,
        );
        expect(
          painter.items.where(
            (item) => !view.floor.contains(view.project(item.foot)),
          ),
          isEmpty,
        );
      });
    }

    test('shells lie on the paths of a coast', () {
      final shells = _painterOf(
        _worlds['three large places']!,
      ).items.where((item) => pathShells.contains(item.decor));
      expect(shells.length, greaterThan(60));
    });

    for (final home in Biome.values) {
      test('plants grow on the meadow paths of a ${home.name} home', () {
        final painter = _painterOf(_worlds['three large places']!, home: home);
        final place = GardenPlace.values.firstWhere(
          (place) => biomeAt(place, home) == Biome.meadow,
        );
        final paths = painter.view.grounds
            .firstWhere((ground) => ground.place == place)
            .rect
            .inflate(0.4);
        final plants = painter.items.where(
          (item) =>
              pathFlowers.contains(item.decor) && paths.contains(item.foot),
        );
        expect(plants.length, greaterThan(60));
      });
    }
  });

  test('the ground paints again only for another world, home or theme', () {
    final painter = _painterOf({GardenPlace.home: _small});
    expect(
      painter.shouldRepaint(
        _painterOf({GardenPlace.home: _small}, home: Biome.coast),
      ),
      isTrue,
    );
    expect(
      painter.shouldRepaint(_painterOf({GardenPlace.home: _small})),
      isFalse,
    );
    expect(
      painter.shouldRepaint(_painterOf({GardenPlace.home: _large})),
      isTrue,
    );
    expect(
      painter.shouldRepaint(_painterOf({GardenPlace.home: _small}, dark: true)),
      isTrue,
    );
  });

  test('a canvas with no size stays empty', () {
    for (final dark in [false, true]) {
      final canvas = _MockCanvas();
      _painterOf(const {}, dark: dark).paint(canvas, const Size(0, 300));
      verifyZeroInteractions(canvas);
    }
  });
}
