import 'package:flutter/material.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/app_colors.dart';

/// One destination on the Explore screen.
class ExploreEntry {
  const ExploreEntry({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.route,
    required this.color,
  });

  final IconData icon;
  final String Function(AppLocalizations l10n) title;
  final String Function(AppLocalizations l10n) subtitle;
  final String route;

  /// Fills the disc and tints the tile, the same under every mascot theme.
  final Color color;
}

final gardenEntry = ExploreEntry(
  icon: Icons.local_florist,
  color: AppColors.success,
  title: (l10n) => l10n.gardenTitle,
  subtitle: (l10n) => l10n.gardenCardSubtitle,
  route: appRoutes.garden,
);

/// Transport, food and home energy.
final calculatorEntries = [
  ExploreEntry(
    icon: Icons.commute,
    color: AppColors.categoryTransport,
    title: (l10n) => l10n.categoryTransport,
    subtitle: (l10n) => l10n.exploreTransportSubtitle,
    route: appRoutes.transportCalculator,
  ),
  ExploreEntry(
    icon: Icons.restaurant,
    color: AppColors.categoryFood,
    title: (l10n) => l10n.categoryFood,
    subtitle: (l10n) => l10n.exploreFoodSubtitle,
    route: appRoutes.foodCalculator,
  ),
  ExploreEntry(
    icon: Icons.bolt,
    color: AppColors.categoryEnergy,
    title: (l10n) => l10n.calculatorHomeEnergy,
    subtitle: (l10n) => l10n.exploreEnergySubtitle,
    route: appRoutes.energyCalculator,
  ),
];

/// A chart rather than the bolt, which already marks the energy calculator.
final energyRankedEntry = ExploreEntry(
  icon: Icons.bar_chart,
  color: AppColors.categoryEnergy,
  title: (l10n) => l10n.energyRankedTitle,
  subtitle: (l10n) => l10n.exploreEnergyRankedSubtitle,
  route: appRoutes.energyExplore,
);

/// Domain-neutral: the game rotates between all three datasets.
final quizEntry = ExploreEntry(
  icon: Icons.quiz_outlined,
  color: AppColors.success,
  title: (l10n) => l10n.quizTitle,
  subtitle: (l10n) => l10n.exploreQuizSubtitle,
  route: appRoutes.quiz,
);

final factPairsEntry = ExploreEntry(
  icon: Icons.style,
  color: AppColors.categoryWater,
  title: (l10n) => l10n.factPairsTitle,
  subtitle: (l10n) => l10n.factPairsSubtitle,
  route: appRoutes.factPairs,
);

final factRecallEntry = ExploreEntry(
  icon: Icons.psychology_outlined,
  color: AppColors.categoryAdvocacy,
  title: (l10n) => l10n.factRecallTitle,
  subtitle: (l10n) => l10n.factRecallSubtitle,
  route: appRoutes.factRecall,
);
