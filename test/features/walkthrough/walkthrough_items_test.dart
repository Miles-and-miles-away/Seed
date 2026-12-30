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
      ('half an older tour', {'sdg', 'garden'}, WalkthroughItem.tour),
    ]) {
      test('shows ${item?.name} to $who', () {
        expect(WalkthroughItem.next(found), item);
      });
    }
  });

  for (final locale in AppLocalizations.supportedLocales) {
    test('every item is complete in $locale', () {
      final l10n = lookupAppLocalizations(locale);
      for (final item in WalkthroughItem.values) {
        final steps = item.steps(l10n, mascotName: 'Pip');
        expect(steps, isNotEmpty, reason: item.name);
        expect(item.openLabel(l10n) == null, item.route == null);
      }
      for (final item in WalkthroughItem.features) {
        expect(item.steps(l10n, mascotName: 'Pip'), hasLength(1));
        expect(item.route, isNotNull);
      }
    });
  }
}
