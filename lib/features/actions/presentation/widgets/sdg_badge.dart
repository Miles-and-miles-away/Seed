import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/features/sdg/presentation/providers/sdg_providers.dart';

/// The valid SDG numbers, ascending; anything else is dropped.
List<int> parsedSdgNumbers(List<String> sdgNumbers) =>
    sdgNumbers
        .map(int.tryParse)
        .whereType<int>()
        .where(
          (n) => n >= AppConstants.sdgMinGoal && n <= AppConstants.sdgMaxGoal,
        )
        .toList()
      ..sort();

/// A numbered circle in the goal's colour.
class SdgNumberBadge extends StatelessWidget {
  const SdgNumberBadge(this.label, this.color, {this.diameter = 22, super.key});

  final String label;
  final Color color;
  final double diameter;

  @override
  Widget build(BuildContext context) => Container(
    width: diameter,
    height: diameter,
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    // Shrinks only when "+14" or large accessibility text overfills it.
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: inkOnFill(color),
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  );
}

/// A row of small badges for the goals an action supports; past four
/// goals it shows three and a "+n" badge.
class SdgBadgeRow extends ConsumerWidget {
  const SdgBadgeRow(this.sdgNumbers, {super.key});

  final List<String> sdgNumbers;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalMap = ref.watch(sdgGoalsDataProvider).value?.goalMap ?? {};
    final parsedNumbers = parsedSdgNumbers(sdgNumbers);
    final visibleCount = parsedNumbers.length > 4 ? 3 : parsedNumbers.length;
    final remainingCount = parsedNumbers.length - visibleCount;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < visibleCount; i++) ...[
          if (i > 0) const SizedBox(width: 3),
          SdgNumberBadge(
            '${parsedNumbers[i]}',
            goalMap[parsedNumbers[i]]?.color ?? Colors.grey,
          ),
        ],
        if (remainingCount > 0) ...[
          const SizedBox(width: 3),
          SdgNumberBadge('+$remainingCount', Colors.grey.shade400),
        ],
      ],
    );
  }
}
