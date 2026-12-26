import 'package:flutter/material.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';

/// A neutral placeholder bar shown while a value is still loading, so a
/// not-yet-known field renders a skeleton instead of briefly flashing a
/// misleading empty state (e.g. "Not set").
class SkeletonLine extends StatelessWidget {
  const SkeletonLine({this.width = 140, this.height = 16, super.key});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.onSurfaceVariant.withValues(alpha: opacityLight),
        borderRadius: borderRadiusSm,
      ),
    );
  }
}

/// A fixed grid of [SkeletonLine] blocks that holds the shape of a grid
/// while its items load. Pass the delegate of the real grid.
class SkeletonGrid extends StatelessWidget {
  const SkeletonGrid({
    required this.gridDelegate,
    required this.itemCount,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final SliverGridDelegate gridDelegate;
  final int itemCount;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppLocalizations.of(context).loadingLabel,
      child: GridView.builder(
        padding: padding,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: gridDelegate,
        itemCount: itemCount,
        itemBuilder: (_, _) =>
            const SkeletonLine(width: double.infinity, height: double.infinity),
      ),
    );
  }
}
