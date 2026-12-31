import 'package:flutter/widgets.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';

/// Stored in `settings.walkthroughFound` when the user skips the tour. The
/// Eco-Dex entry for the full tour then stays closed.
const walkthroughSkipped = 'skipped';

/// What the mascot introduces. [name] is the id stored in the user's
/// `settings.walkthroughFound` list, so a released name never changes.
///
/// To announce a new feature, add a value here with its step, button label
/// and route. Put the texts in all three ARB files and run
/// `flutter gen-l10n`. A part of Home that no step lights up yet needs a
/// [WalkthroughTarget], with its key on the widget. Users who already had the
/// tour see it once after the update, or only the newest one if they missed
/// some updates. New users do not, so name the feature in a step of the tour
/// too.
enum WalkthroughItem {
  /// The short tour for new users.
  tour,
  garden;

  /// The features added after the first tour, oldest first.
  static final List<WalkthroughItem> features = values
      .where((item) => item != tour)
      .toList(growable: false);

  /// The first step of the tour in older releases, stored on its own.
  static const _olderTour = 'intro';

  /// Whether a user who has seen [found] took or skipped a tour.
  static bool hasToured(Iterable<String> found) =>
      found.contains(tour.name) ||
      found.contains(_olderTour) ||
      found.contains(walkthroughSkipped);

  /// What to show next to a user who has seen [found], or null for nothing.
  static WalkthroughItem? next(Set<String> found) => hasToured(found)
      ? features.where((item) => !found.contains(item.name)).lastOrNull
      : tour;

  List<WalkthroughStep> steps(
    AppLocalizations l10n, {
    required String mascotName,
  }) => switch (this) {
    tour => [
      WalkthroughStep(
        l10n.walkthroughIntroTitle(mascotName),
        l10n.walkthroughIntroText,
        WalkthroughTarget.mascot,
      ),
      WalkthroughStep(
        l10n.walkthroughActionTitle,
        l10n.walkthroughActionText,
        WalkthroughTarget.action,
      ),
      WalkthroughStep(
        l10n.walkthroughChallengeTitle,
        l10n.walkthroughChallengeText,
        WalkthroughTarget.challenge,
      ),
      WalkthroughStep(
        l10n.walkthroughExploreTitle,
        l10n.walkthroughExploreText,
        WalkthroughTarget.explore,
      ),
    ],
    garden => [
      WalkthroughStep(
        l10n.walkthroughGardenTitle,
        l10n.walkthroughGardenText,
        WalkthroughTarget.explore,
      ),
    ],
  };

  /// The button that opens the feature, or null for the tour.
  String? openLabel(AppLocalizations l10n) => switch (this) {
    tour => null,
    garden => l10n.walkthroughGardenOpen,
  };

  String? get route => switch (this) {
    tour => null,
    garden => appRoutes.garden,
  };
}

/// One card of the walkthrough, and what it lights up on Home.
class WalkthroughStep {
  const WalkthroughStep(this.title, this.text, this.target);

  final String title;
  final String text;
  final WalkthroughTarget target;
}

/// The parts of Home and its bottom bar that a step can light up.
enum WalkthroughTarget {
  mascot,
  action,
  challenge,
  explore;

  /// Whether it scrolls with Home. The others are in the bottom bar.
  bool get isOnHome => this == mascot || this == challenge;

  /// Goes on the one widget that shows this part.
  GlobalKey get key => GlobalObjectKey(this);
}
