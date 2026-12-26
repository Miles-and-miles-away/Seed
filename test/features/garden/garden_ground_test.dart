import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_decor.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ground_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_hut.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';

const BiomeSize _small = (cols: 3, rows: 3);
const BiomeSize _large = (cols: 5, rows: 5);
const BiomeSize _tall = (cols: 2, rows: 5);
const BiomeSize _wide = (cols: 5, rows: 2);

const Map<String, Map<Biome, BiomeSize>> _worlds = {
  'a small meadow': {Biome.meadow: _small},
  'a large meadow': {Biome.meadow: _large},
  'a coast alone': {Biome.coast: _large},
  'a forest alone': {Biome.forest: _large},
  'a meadow and a coast': {Biome.meadow: _small, Biome.coast: _small},
  'a meadow and a forest': {Biome.meadow: _small, Biome.forest: _small},
  'three large biomes': {
    Biome.meadow: _large,
    Biome.coast: _large,
    Biome.forest: _large,
  },
  'uneven biomes': {
    Biome.meadow: _tall,
    Biome.coast: _wide,
    Biome.forest: _tall,
  },
  'other uneven biomes': {
    Biome.meadow: _wide,
    Biome.coast: _tall,
    Biome.forest: _wide,
  },
};

GardenGroundPainter _painterOf(
  Map<Biome, BiomeSize> sizes, {
  bool dark = false,
}) => GardenGroundPainter(
  view: GardenView.fit(const Size(900, 760), GardenWorld(sizes)),
  dark: dark,
);

void main() {
  group('things on the ground', () {
    for (final MapEntry(key: name, value: sizes) in _worlds.entries) {
      test('keep their distance in $name', () {
        final painter = _painterOf(sizes);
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
        final painter = _painterOf(sizes);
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
        _worlds['three large biomes']!,
      ).items.where((item) => pathShells.contains(item.decor));
      expect(shells.length, greaterThan(60));
    });
  });

  test('the ground paints again only for another world or theme', () {
    final painter = _painterOf({Biome.meadow: _small});
    expect(painter.shouldRepaint(_painterOf({Biome.meadow: _small})), isFalse);
    expect(painter.shouldRepaint(_painterOf({Biome.meadow: _large})), isTrue);
    expect(
      painter.shouldRepaint(_painterOf({Biome.meadow: _small}, dark: true)),
      isTrue,
    );
  });
}
