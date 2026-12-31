import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:seed_app/features/eco_dex/presentation/providers/eco_dex_providers.dart';
import 'package:vector_graphics/vector_graphics_compat.dart'
    show RenderingStrategy;

/// Displays the SVG for an Eco-Dex entry when available, or a blank
/// white placeholder when the asset has not yet been produced.
class EcoDexEntryImage extends ConsumerWidget {
  const EcoDexEntryImage({
    required this.iconName,
    required this.size,
    this.renderingStrategy = RenderingStrategy.picture,
    super.key,
  });

  final String iconName;
  final double size;

  /// Raster draws the paths once, but blurs when an animation scales it.
  final RenderingStrategy renderingStrategy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final icons = ref.watch(ecoDexAvailableIconsProvider).value;
    if (icons == null) return SizedBox.square(dimension: size);

    if (icons.contains(iconName)) {
      return SvgPicture.asset(
        '$ecoDexAssetPrefix$iconName$ecoDexAssetExt',
        width: size,
        height: size,
        renderingStrategy: renderingStrategy,
      );
    }

    return Container(width: size, height: size, color: Colors.white);
  }
}
