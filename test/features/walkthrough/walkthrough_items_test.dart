import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';

void main() {
  group('WalkthroughItem.next', () {
    // Released versions stored these ids for the parts of the older tour.
    const oldTour = {'intro', 'logAction', 'sdg', 'quiz', 'progress'};

    for (final (who, found, item) in const [
      ('a new user', <String>{}, WalkthroughItem.tour),
      ('a user of the older tour', oldTour, WalkthroughItem.garden),
      ('a user of the tour', {'tour'}, WalkthroughItem.garden),
      ('a user who skipped', {walkthroughSkipped}, WalkthroughItem.garden),
      ('a user who knows the garden', {...oldTour, 'garden'}, null),
      ('a skip that covers the garden', {walkthroughSkipped, 'garden'}, null),
      ('a user on the hunt', {'welcome', 'action'}, null),
      (
        'a user who found all',
        {'action', 'challenge', 'explore'},
        WalkthroughItem.garden,
      ),
      ('half an older tour', {'sdg', 'garden'}, WalkthroughItem.tour),
    ]) {
      test('shows ${item?.name} to $who', () {
        expect(WalkthroughItem.next(found), item);
      });
    }
  });

  group('WalkthroughItem.hunt', () {
    for (final (who, found, left) in const [
      ('a new user', <String>{}, null),
      ('a user just welcomed', {'welcome'}, WalkthroughItem.finds),
      (
        'a user who found one',
        {'welcome', 'challenge'},
        [WalkthroughItem.action, WalkthroughItem.explore],
      ),
      ('a user who found all', {'welcome', 'tour'}, null),
      ('a user who skipped', {'welcome', walkthroughSkipped}, null),
      ('a user of the older tour', {'intro'}, null),
    ]) {
      test('leaves $left to $who', () {
        expect(WalkthroughItem.hunt(found), left);
      });
    }
  });

  for (final locale in AppLocalizations.supportedLocales) {
    test('every item is complete in $locale', () {
      final l10n = lookupAppLocalizations(locale);
      for (final item in WalkthroughItem.values) {
        final steps = item.steps(l10n, mascotName: 'Pip');
        expect(steps, isNotEmpty, reason: item.name);
        expect(item.doneLabel(l10n), isNotEmpty);
        expect(item.clue(l10n) != null, WalkthroughItem.finds.contains(item));
      }
      for (final item in WalkthroughItem.features) {
        expect(item.steps(l10n, mascotName: 'Pip'), hasLength(1));
        expect(item.route, isNotNull);
      }
    });
  }
}
