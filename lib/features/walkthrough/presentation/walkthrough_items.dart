import 'package:flutter/widgets.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';

/// Stored in `settings.walkthroughFound` when the user skips the tour. The
/// Eco-Dex entry for the full tour then stays closed.
const walkthroughSkipped = 'skipped';

/// Stored once the mascot has said hello, so the hunt is on.
const walkthroughWelcomed = 'welcome';

/// What the mascot introduces. [name] is the id stored in the user's
/// `settings.walkthroughFound` list, so a released name never changes.
///
/// To announce a new feature, add a value here with its step, button label
/// and route. Put the texts in all three ARB files and run
/// `flutter gen-l10n`. A part of the app that no step lights up yet needs a
/// [WalkthroughTarget], with its key on the widget. Users who already had the
/// tour see it once. If they missed some updates, they see one feature at each
/// start of the app, the oldest first. New users do not, so add the feature to
/// the [finds] too.
enum WalkthroughItem {
  /// The hello to a new user. Stored once all of the [finds] are found.
  tour(WalkthroughTarget.mascot),
  action(WalkthroughTarget.action),
  challenge(WalkthroughTarget.challenge),
  explore(WalkthroughTarget.explore),
  garden(WalkthroughTarget.garden),

  /// The garden for users from before it.
  gardenNews(WalkthroughTarget.explore);

  const WalkthroughItem(this.target);

  /// What its card lights up.
  final WalkthroughTarget target;

  /// What a new user looks for, in the order of the clues.
  static const finds = [action, challenge, explore, garden];

  /// The features added after the first tour, oldest first.
  static final List<WalkthroughItem> features = values
      .where((item) => item.route != null)
      .toList(growable: false);

  /// The first step of the tour in older releases, stored on its own.
  static const _olderTour = 'intro';

  /// Whether a user who has seen [found] finished or skipped the tour.
  static bool hasToured(Iterable<String> found) =>
      found.contains(tour.name) ||
      found.contains(_olderTour) ||
      found.contains(walkthroughSkipped) ||
      finds.every((item) => found.contains(item.name));

  /// What is left to find for a user who has seen [found], or null while no
  /// hunt is on.
  static List<WalkthroughItem>? hunt(Set<String> found) =>
      found.contains(walkthroughWelcomed) && !hasToured(found)
      ? finds.where((item) => !found.contains(item.name)).toList()
      : null;

  /// What to show next to a user who has seen [found], or null for nothing.
  static WalkthroughItem? next(
    Set<String> found, {
    List<WalkthroughItem>? news,
  }) => hasToured(found)
      ? (news ?? features)
            .where((item) => !found.contains(item.name))
            .firstOrNull
      : found.contains(walkthroughWelcomed)
      ? null
      : tour;

  List<WalkthroughStep> steps(
    AppLocalizations l10n, {
    required String mascotName,
  }) => switch (this) {
    tour => [
      WalkthroughStep(
        l10n.walkthroughIntroTitle(mascotName),
        l10n.walkthroughIntroText,
      ),
      WalkthroughStep(
        l10n.walkthroughHuntTitle(finds.length),
        l10n.walkthroughHuntText,
        list: [
          for (final item in finds)
            item.steps(l10n, mascotName: mascotName).single.title,
        ],
      ),
    ],
    action => [
      WalkthroughStep(l10n.walkthroughActionTitle, l10n.walkthroughActionText),
    ],
    challenge => [
      WalkthroughStep(
        l10n.walkthroughChallengeTitle,
        l10n.walkthroughChallengeText,
      ),
    ],
    explore => [
      WalkthroughStep(
        l10n.walkthroughExploreTitle,
        l10n.walkthroughExploreText,
      ),
    ],
    garden => [
      WalkthroughStep(l10n.walkthroughGardenTitle, l10n.walkthroughGardenText),
    ],
    gardenNews => [
      WalkthroughStep(
        l10n.walkthroughGardenNewsTitle,
        l10n.walkthroughGardenNewsText,
      ),
    ],
  };

  /// The button that ends the last step.
  String doneLabel(AppLocalizations l10n) => switch (this) {
    tour => l10n.walkthroughStart,
    action || challenge || explore || garden => l10n.walkthroughGotIt,
    gardenNews => l10n.walkthroughGardenNewsOpen,
  };

  /// The button that goes without, or null where there is nothing to skip.
  String? skipLabel(AppLocalizations l10n) => switch (this) {
    tour => l10n.buttonSkip,
    action || challenge || explore || garden => null,
    gardenNews => l10n.walkthroughNoThanks,
  };

  /// Where the mascot tells a new user to look, or null outside the hunt.
  String? clue(AppLocalizations l10n) => switch (this) {
    action => l10n.walkthroughActionClue,
    challenge => l10n.walkthroughChallengeClue,
    explore => l10n.walkthroughExploreClue,
    garden => l10n.walkthroughGardenClue,
    tour || gardenNews => null,
  };

  /// The page of a new feature.
  String? get route => switch (this) {
    gardenNews => appRoutes.garden,
    _ => null,
  };
}

/// One card of the walkthrough.
class WalkthroughStep {
  const WalkthroughStep(this.title, this.text, {this.list = const []});

  final String title;
  final String text;

  /// Short lines under [text].
  final List<String> list;
}

/// The parts of Home, its bottom bar and Explore that a step can light up.
enum WalkthroughTarget {
  mascot,
  action,
  challenge,
  explore,
  garden;

  /// Whether it is in the bottom bar. The others scroll with their page.
  bool get isInBar => this == action || this == explore;

  /// Goes on the one widget that shows this part.
  GlobalKey get key => GlobalObjectKey(this);
}
