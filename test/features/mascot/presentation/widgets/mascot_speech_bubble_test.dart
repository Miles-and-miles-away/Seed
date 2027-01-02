import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/app_theme.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_housing.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_image.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_speech_bubble.dart';
import 'package:seed_app/shared/widgets/goal_picker_sheet.dart';

import '../../../../helpers/test_helpers.dart';

const _size = 160.0;
const _mascotKey = Key('mascot');

/// The height of the name, the stage badge and the stats on Home.
const _detailsHeight = 131.0;

const _goals = {
  'en':
      'Cycle to the office on every dry morning and bring my own lunch in '
      'a reusable box',
  'es':
      'Ir en bicicleta al trabajo todas las mañanas sin lluvia y llevar mi '
      'comida de casa',
  'ja': '雨の日以外は毎朝自転車で会社に通い、お昼ごはんは自分で作ったお弁当を持っていき、週末は家族と過ごす',
};

Widget _card(String species, int stage, String language) => MaterialApp(
  theme: appTheme(Brightness.light),
  locale: Locale(language),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: true),
    child: child!,
  ),
  home: Scaffold(
    body: Padding(
      padding: const EdgeInsets.all(spacingXxl),
      child: Align(
        child: MascotHousing(
          child: Builder(
            builder: (context) {
              final l10n = AppLocalizations.of(context);
              final goal = _goals[language]!;
              return MascotWithBubble(
                assetPath: drawnMascotPath(species, stage),
                size: _size,
                mascot: const SizedBox.square(
                  key: _mascotKey,
                  dimension: _size,
                ),
                details: const SizedBox(height: _detailsHeight),
                bubble: (tail) => SpeechBubble(
                  tail: tail,
                  title: l10n.mascotGreetingWelcome,
                  maxTextHeight: goalTextHeight,
                  text: l10n.mascotRemembersGoal(
                    goal.substring(0, maxCustomGoalTextLength(l10n)),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    ),
  ),
);

void main() {
  setUpAll(loadTestFonts);

  testWidgets('the tail ends at the mouth of a small lifted mascot', (
    tester,
  ) async {
    const growth = 0.7;
    const lift = 0.1;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 400,
            child: MascotWithBubble(
              assetPath: drawnMascotPath('seed', 1),
              size: _size,
              growth: growth,
              lift: lift,
              mascot: const SizedBox.square(key: _mascotKey, dimension: _size),
              bubble: (tail) => SpeechBubble(tail: tail, text: 'Hi'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final box = tester.getRect(find.byKey(_mascotKey));
    final bubble = tester.widget<SpeechBubble>(find.byType(SpeechBubble));
    final tip =
        tester.getRect(find.byType(SpeechBubble)).bottomLeft + bubble.tail!;
    final speech = drawnMascotPainter('seed', 1).speechPoint / 100 * _size;
    const feet = Offset(_size * 0.5, _size * 0.96);
    final mouth =
        box.topLeft +
        feet +
        (speech - feet) * growth -
        const Offset(0, lift * _size);
    expect(tip.dx, closeTo(mouth.dx, 0.01));
    expect(tip.dy, closeTo(mouth.dy, 0.01));
    final head = drawnMascotPainter('seed', 1).headRight / 100 * _size;
    final gap =
        tester.getRect(find.byType(SpeechBubble)).left -
        (box.left + feet.dx + (head - feet.dx) * growth);
    expect(gap, closeTo(spacingXs, 0.01));
  });

  for (final language in _goals.keys) {
    testWidgets('the longest goal in $language fits beside every head', (
      tester,
    ) async {
      for (final width in [320.0, 360.0, 402.0]) {
        sizeViewport(tester, size: Size(width, 800));
        for (final (species, stage) in [
          ('seed', 3),
          ('seed', 4),
          ('coral', 4),
          ('fungi', 4),
        ]) {
          final reason = '$species $stage at $width';
          await tester.pumpWidget(_card(species, stage, language));
          await tester.pump();

          final bubble = find.byType(SpeechBubble);
          final words = tester.getRect(bubble);
          final mascot = tester.getRect(find.byKey(_mascotKey));
          final head = drawnMascotPainter(species, stage).headRight / 100;
          final card = tester.getRect(find.byType(MascotHousing));
          expect(
            words.left,
            greaterThan(mascot.left + mascot.width * head),
            reason: reason,
          );
          expect(words.right, lessThanOrEqualTo(card.right), reason: reason);
          expect(words.top, greaterThan(card.top), reason: reason);
          expect(
            tester
                .renderObjectList<RenderParagraph>(
                  find.descendant(of: bubble, matching: find.byType(RichText)),
                )
                .any((text) => text.didExceedMaxLines),
            isFalse,
            reason: reason,
          );
        }
      }
    });
  }
}
