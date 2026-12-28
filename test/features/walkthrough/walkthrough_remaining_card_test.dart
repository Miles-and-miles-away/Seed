import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/features/settings/data/models/user_settings_model.dart';
import 'package:seed_app/features/walkthrough/walkthrough.dart';

import '../../helpers/test_helpers.dart';
import 'walkthrough_test_support.dart';

void main() {
  Widget build(
    Stream<UserSettingsModel> settings, {
    Locale locale = const Locale('en'),
    ThemeData? theme,
  }) => createTestWidget(
    scaffold: true,
    locale: locale,
    theme: theme,
    overrides: walkthroughOverrides(settings: settings),
    child: const WalkthroughRemainingCard(),
  );

  testWidgets('lists only what is left, and shrinks as items are found', (
    tester,
  ) async {
    final settings = StreamController<UserSettingsModel>();
    addTearDown(settings.close);
    await tester.pumpWidget(build(settings.stream));

    settings.add(settingsWith([WalkthroughItem.intro]));
    await tester.pumpAndSettle();
    expect(find.text('THINGS TO FIND'), findsOneWidget);
    expect(find.text('0/7'), findsOneWidget);
    expect(find.byIcon(Icons.radio_button_unchecked), findsNWidgets(7));

    settings.add(settingsWith([WalkthroughItem.intro, WalkthroughItem.quiz]));
    await tester.pumpAndSettle();
    expect(find.text('1/7'), findsOneWidget);
    expect(find.text('Play Higher or lower'), findsNothing);
    expect(find.text('Track your progress'), findsOneWidget);

    settings.add(settingsWith(WalkthroughItem.values));
    await tester.pumpAndSettle();
    expect(find.byType(Card), findsNothing);
  });

  for (final (name, settings) in [
    ('before the intro', const UserSettingsModel()),
    (
      'after a skip',
      UserSettingsModel(
        walkthroughFound: [WalkthroughItem.intro.name, walkthroughSkipped],
      ),
    ),
  ]) {
    testWidgets('is hidden $name', (tester) async {
      await tester.pumpWidget(build(Stream.value(settings)));
      await tester.pumpAndSettle();
      expect(find.byType(Card), findsNothing);
    });
  }

  stressWidthLayoutTests(
    (locale, theme) => build(
      Stream.value(settingsWith([WalkthroughItem.intro])),
      locale: locale,
      theme: theme,
    ),
    act: (_, _) async => expect(find.text('0/7'), findsOneWidget),
  );
}
