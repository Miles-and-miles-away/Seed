import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/garden/domain/garden_account.dart';
import 'package:seed_app/features/garden/domain/garden_grid.dart';
import 'package:seed_app/features/garden/domain/garden_shop.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_ground_painter.dart';
import 'package:seed_app/features/garden/presentation/drawn/garden_view.dart';
import 'package:seed_app/features/garden/presentation/garden_labels.dart';
import 'package:seed_app/features/garden/presentation/widgets/shop_offer.dart';

/// The ground at [place] in a garden that starts on [home].
class BiomePreview extends StatelessWidget {
  const BiomePreview({
    required this.place,
    required this.home,
    required this.size,
    required this.width,
    super.key,
  });

  static const double _flatness = 0.75;

  final GardenPlace place;
  final Biome home;
  final BiomeSize size;
  final double width;

  @override
  Widget build(BuildContext context) {
    final area = Size(width, width * _flatness);
    final view = GardenView.fit(area, GardenWorld({place: size}, home));
    final ground = view.grounds.firstWhere((g) => g.place == place).rect;
    final shown = view
        .onGround(Path()..addRect(ground.inflate(GardenView.lawnMargin)))
        .getBounds();
    final zoom = width / shown.width;
    return ClipRRect(
      borderRadius: borderRadiusMd,
      child: RepaintBoundary(
        child: Transform(
          transform: Matrix4.identity()
            ..translateByDouble(area.width / 2, area.height / 2, 0, 1)
            ..scaleByDouble(zoom, zoom, 1, 1)
            ..translateByDouble(-shown.center.dx, -shown.center.dy, 0, 1),
          child: CustomPaint(
            size: area,
            painter: GardenGroundPainter(
              view: view,
              dark: Theme.of(context).brightness == Brightness.dark,
            ),
          ),
        ),
      ),
    );
  }
}

/// A biome that the user has, with a row and a column to add.
class ShopSizeCard extends StatelessWidget {
  const ShopSizeCard({
    required this.place,
    required this.size,
    required this.account,
    required this.onBuy,
    super.key,
  });

  final GardenPlace place;
  final BiomeSize size;
  final GardenAccount account;
  final ValueChanged<ShopItem> onBuy;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lines = [
      for (final line in BedLine.values)
        if (expandedSize(size, line) case final next?) (line, next),
    ];
    return Card(
      margin: const EdgeInsets.only(bottom: spacingSm),
      child: Padding(
        padding: const EdgeInsets.all(spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.biomeName(biomeAt(place, account.home)),
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            ShopNote(l10n.gardenShopSize(size.cols * size.rows)),
            if (lines.isEmpty) ShopNote(l10n.gardenShopLargest),
            for (final (line, next) in lines) ...[
              const SizedBox(height: spacingMd),
              Row(
                children: [
                  ExcludeSemantics(
                    child: CustomPaint(
                      size: const Size.square(shopArtSize),
                      painter: _GrowthPainter(
                        place: place,
                        biome: biomeAt(place, account.home),
                        size: size,
                        next: next,
                        added: Theme.of(context).colorScheme.primary,
                        dark: Theme.of(context).brightness == Brightness.dark,
                      ),
                    ),
                  ),
                  const SizedBox(width: spacingMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.shopItemName(
                            ExpansionItem(place, line),
                            account.home,
                          ),
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        ShopNote(
                          l10n.gardenShopNewBeds(
                            next.cols * next.rows - size.cols * size.rows,
                          ),
                        ),
                        ShopBuyButton(
                          item: ExpansionItem(place, line),
                          account: account,
                          onBuy: onBuy,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A biome that is still to be bought.
class ShopBiomeCard extends StatelessWidget {
  const ShopBiomeCard({
    required this.place,
    required this.account,
    required this.onBuy,
    super.key,
  });

  static const double _previewWidth = 112;

  final GardenPlace place;
  final GardenAccount account;
  final ValueChanged<ShopItem> onBuy;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ShopCard(
      art: BiomePreview(
        place: place,
        home: account.home,
        size: newBiomeSize,
        width: _previewWidth,
      ),
      title: l10n.biomeName(biomeAt(place, account.home)),
      children: [
        ShopNote(
          l10n.gardenShopNewBiome(newBiomeSize.cols * newBiomeSize.rows),
        ),
        const SizedBox(height: spacingSm),
        if (account.balance < biomePrice) ...[
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: account.balance / biomePrice,
              minHeight: spacingSm,
              borderRadius: borderRadiusSm,
            ),
          ),
          const SizedBox(height: spacingXs),
        ],
        ShopBuyButton(item: BiomeItem(place), account: account, onBuy: onBuy),
      ],
    );
  }
}

/// The beds of a biome from above, with the new ones lit.
class _GrowthPainter extends CustomPainter {
  const _GrowthPainter({
    required this.place,
    required this.biome,
    required this.size,
    required this.next,
    required this.added,
    required this.dark,
  });

  static const double _gapShare = 0.16;
  static const double _rimWidth = 1.5;

  final GardenPlace place;
  final Biome biome;
  final BiomeSize size;
  final BiomeSize next;
  final Color added;
  final bool dark;

  Color _lit(Color color) => groundColor(color, dark: dark);

  @override
  void paint(Canvas canvas, Size area) {
    final terrain = terrainOf(biome, dark: dark);
    final cell = area.shortestSide / math.max(next.cols, next.rows);
    final ground = Offset.zero & Size(cell * next.cols, cell * next.rows);
    canvas
      ..translate(
        (area.width - ground.width) / 2,
        (area.height - ground.height) / 2,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(ground, const Radius.circular(radiusXs)),
        Paint()..color = _lit(terrain.top),
      );
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _rimWidth
      ..color = _lit(bedRim);
    for (var col = 0; col < next.cols; col++) {
      for (var row = 0; row < next.rows; row++) {
        final isNew = col >= size.cols || row >= size.rows;
        final at = Offset(
          (place.xSign > 0 ? col : next.cols - 1 - col) * cell,
          (place.ySign > 0 ? row : next.rows - 1 - row) * cell,
        );
        final bed = RRect.fromRectAndRadius(
          (at & Size.square(cell)).deflate(cell * _gapShare),
          const Radius.circular(radiusXs / 2),
        );
        canvas
          ..drawRRect(bed, Paint()..color = isNew ? added : _lit(terrain.soil))
          ..drawRRect(bed, rim);
      }
    }
  }

  @override
  bool shouldRepaint(_GrowthPainter oldDelegate) =>
      oldDelegate.biome != biome ||
      oldDelegate.size != size ||
      oldDelegate.next != next ||
      oldDelegate.added != added ||
      oldDelegate.dark != dark;
}
