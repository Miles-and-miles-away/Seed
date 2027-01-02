import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/ja_phrase.dart';
import 'package:seed_app/features/eco_dex/data/models/eco_dex_entry_model.dart';
import 'package:seed_app/features/eco_fact/data/models/eco_fact_model.dart';
import 'package:seed_app/features/fact_games/domain/fact_pairs_board.dart';
import 'package:seed_app/features/fact_games/domain/game_fact.dart';
import 'package:seed_app/features/fact_games/presentation/widgets/fact_card_tile.dart';
import 'package:seed_app/features/sdg/data/sdg_data.dart';
import 'package:seed_app/shared/widgets/no_word_break.dart';

import '../../../../helpers/test_helpers.dart';

final _latinAlnum = RegExp('[A-Za-z0-9À-ÿ]');

/// Clean-text offsets at which [lines] break.
List<int> _breaks(List<String> lines) {
  final offsets = <int>[];
  var offset = 0;
  for (final line in lines.take(lines.length - 1)) {
    offsets.add(offset += line.length);
  }
  return offsets;
}

/// Clean-text offsets where [wrapped] carries no joiner.
Set<int> _unjoined(String wrapped) {
  final free = <int>{};
  var offset = 0;
  var joined = false;
  for (final unit in wrapped.split('')) {
    if (unit == wordJoiner) {
      joined = true;
      continue;
    }
    if (!joined) free.add(offset);
    joined = false;
    offset++;
  }
  return free;
}

/// Offsets inside [title] where a JA line may break: between phrases,
/// and anywhere inside a phrase too long to be joined at [cap].
Set<int> _jaTitleBreaks(String title, int cap) {
  final allowed = <int>{};
  var offset = 0;
  for (final phrase in jaPhrases(title)) {
    if (phrase.length > cap) {
      for (var i = 1; i < phrase.length; i++) {
        allowed.add(offset + i);
      }
    }
    allowed.add(offset += phrase.length);
  }
  return allowed;
}

void main() {
  late List<EcoFact> playable;
  late List<SdgGoal> goals;
  late List<EcoDexEntry> entries;

  dynamic readJson(String path) => jsonDecode(File(path).readAsStringSync());

  setUpAll(() async {
    await loadTestFonts();
    playable = [
      for (final e in readJson('data/app/eco_facts.json') as List<dynamic>)
        if (EcoFact.fromJson(e as Map<String, dynamic>) case final fact
            when fact.isPlayable)
          fact,
    ];
    goals = [
      for (final e in readJson('data/app/sdg_goals.json') as List<dynamic>)
        SdgGoal.fromJson(e as Map<String, dynamic>),
    ];
    entries = [
      for (final e
          in (readJson('data/app/eco_dex_entries.json')
                  as Map<String, dynamic>)['entries']
              as List<dynamic>)
        EcoDexEntry.fromJson(e as Map<String, dynamic>),
    ];
  });

  group('every playable face breaks only between words', () {
    for (final (language, widths) in [
      ('en', [320.0, 360.0]),
      ('es', [320.0, 360.0]),
      ('ja', [320.0, 360.0]),
    ]) {
      for (final width in widths) {
        for (final scale in [1.0, 2.0]) {
          testWidgets('$language at ${width.round()}pt, text scale $scale', (
            tester,
          ) async {
            final columns = scale > 1 ? factCardWideColumns : factCardColumns;
            final aspect = scale > 1 ? factCardWideAspect : factCardAspect;
            final faceWidth =
                (width - 2 * spacingXxl - (columns - 1) * spacingSm) / columns;
            final cards = [
              for (final fact in [
                ...ecoGameFacts(playable, language),
                ...sdgGameFacts(goals, language),
                ...ecoDexGameFacts(entries, language),
              ].where(pairable)) ...[
                FactCard(fact: fact, face: FactFace.clue, text: fact.clue),
                FactCard(fact: fact, face: FactFace.figure, text: fact.figure),
              ],
            ];
            sizeViewport(tester, size: Size(width, 800));
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            await tester.pumpWidget(
              MaterialApp(
                locale: Locale(language),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: language == 'ja'
                    ? ThemeData(fontFamily: 'FlutterTest')
                    : null,
                home: Material(
                  child: SingleChildScrollView(
                    child: Wrap(
                      children: [
                        for (final (i, card) in cards.indexed)
                          SizedBox(
                            key: ValueKey(i),
                            width: faceWidth,
                            height: faceWidth / aspect,
                            child: FactCardTile(
                              card: card,
                              state: FactCardState.faceUp,
                              index: i,
                              total: cards.length,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            final context = tester.element(find.byType(Wrap));
            final title = Theme.of(context).textTheme.labelMedium!;
            final cap = phraseCap(
              faceWidth - 2 * spacingSm,
              scale * title.fontSize! + (title.letterSpacing ?? 0),
            );
            final tiles = tester
                .renderObjectList(find.byType(FactCardTile))
                .toList();
            expect(tiles, hasLength(cards.length));
            for (final (i, card) in cards.indexed) {
              final lines = paragraphLines(
                renderObjectsIn<RenderParagraph>(tiles[i]).first,
              );
              expect(lines.join(), card.text);
              for (var l = 1; l < lines.length; l++) {
                final before = lines[l - 1].characters.last;
                final after = lines[l].characters.first;
                expect(
                  _latinAlnum.hasMatch(before) && _latinAlnum.hasMatch(after),
                  isFalse,
                  reason: '$lines',
                );
              }
              if (language != 'ja') continue;
              final allowed = card.face == FactFace.figure
                  ? _unjoined(
                      jaFigureWrap(card.text, locale: const Locale('ja')),
                    )
                  : _jaTitleBreaks(card.text, cap);
              expect(
                allowed.containsAll(_breaks(lines)),
                isTrue,
                reason: '$lines',
              );
            }
          });
        }
      }
    }
  });

  group('a face', () {
    Future<ColorScheme> pumpFace(
      WidgetTester tester,
      FactCardState state, {
      FactFace face = FactFace.clue,
      bool seen = false,
    }) async {
      final fact = ecoGameFacts(playable, 'en').firstWhere(pairable);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Center(
            child: SizedBox.square(
              dimension: 120,
              child: FactCardTile(
                card: FactCard(fact: fact, face: face, text: fact.figure),
                state: state,
                seen: seen,
                pairNumber: state == FactCardState.matched ? 1 : null,
                index: 0,
                total: 12,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return Theme.of(tester.element(find.byType(Card))).colorScheme;
    }

    Color? colour(WidgetTester tester) =>
        tester.widget<Card>(find.byType(Card)).color;

    testWidgets('fades its back once seen, in the colour of its kind', (
      tester,
    ) async {
      for (final (face, fresh, seen) in [
        (
          FactFace.clue,
          (ColorScheme s) => s.primary,
          (ColorScheme s) => s.primaryContainer,
        ),
        (
          FactFace.figure,
          (ColorScheme s) => s.tertiary,
          (ColorScheme s) => s.tertiaryContainer,
        ),
      ]) {
        const down = FactCardState.faceDown;
        var scheme = await pumpFace(tester, down, face: face);
        expect(colour(tester), fresh(scheme));
        scheme = await pumpFace(tester, down, face: face, seen: true);
        expect(colour(tester), seen(scheme));
      }
    });

    testWidgets('goes quiet once solved', (tester) async {
      var scheme = await pumpFace(tester, FactCardState.faceUp);
      expect(colour(tester), scheme.surfaceContainerHigh);
      scheme = await pumpFace(tester, FactCardState.matched);
      expect(colour(tester), scheme.surfaceContainerLow);
      expect(tester.widget<Text>(find.text('1')).style?.color, scheme.outline);
    });

    testWidgets('keeps the text in place under the number', (tester) async {
      await pumpFace(tester, FactCardState.faceUp);
      final open = tester.getRect(find.byType(NoWordBreak));
      await pumpFace(tester, FactCardState.matched);
      expect(tester.getRect(find.byType(NoWordBreak)), open);
      final area = find.ancestor(
        of: find.byType(NoWordBreak),
        matching: find.byType(LayoutBuilder),
      );
      expect(
        tester.getRect(area.first).top,
        greaterThanOrEqualTo(tester.getRect(find.text('1')).bottom),
      );
    });
  });
}
