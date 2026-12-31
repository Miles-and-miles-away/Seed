import 'dart:collection';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'package:seed_app/features/fact_games/domain/fact_games_pool.dart';
import 'package:seed_app/features/fact_games/domain/game_fact.dart';

/// Pairs on a full board; smaller pools get [factGamesMinFacts] pairs.
const factPairsMaxPairs = 6;

/// A fact Fact pairs can deal: not recall-only, and with a clue face.
bool pairable(GameFact fact) => !fact.recallOnly && fact.clue.isNotEmpty;

/// One face of a card: a fact's clue or its figure.
enum FactFace { clue, figure }

@immutable
class FactCard {
  const FactCard({required this.fact, required this.face, required this.text});

  final GameFact fact;
  final FactFace face;
  final String text;

  /// Two cards pair when this matches.
  String get factId => fact.id;
}

enum FlipResult { ignored, first, match, miss }

/// A dealt board and its play state. Its facts are resolved for one
/// locale, so a board belongs to that locale.
class FactPairsBoard {
  FactPairsBoard._(this.cards);

  /// Deals up to [factPairsMaxPairs] facts with distinct figures from
  /// [pool], kinds in turn, cut to [factGamesMinFacts] when fewer were
  /// found, so every row of the grid is full. Only [pairable] facts
  /// deal.
  factory FactPairsBoard.deal(List<GameFact> pool, Random random) {
    final figures = <String>{};
    final dealt = dealInTurn(
      pool,
      count: factPairsMaxPairs,
      random: random,
      accept: (fact) => pairable(fact) && figures.add(fact.figureEn),
    );
    assert(
      dealt.length >= factGamesMinFacts,
      'Deal only from a pool with $factGamesMinFacts distinct figures',
    );
    final pairs = dealt.length < factPairsMaxPairs
        ? dealt.take(factGamesMinFacts)
        : dealt;
    return FactPairsBoard._(
      [
        for (final fact in pairs) ...[
          FactCard(fact: fact, face: FactFace.clue, text: fact.clue),
          FactCard(fact: fact, face: FactFace.figure, text: fact.figure),
        ],
      ]..shuffle(random),
    );
  }

  final List<FactCard> cards;
  final _matched = <int>{};
  final _seen = <int>{};
  int? _faceUp;
  int _moves = 0;

  /// The one unmatched card showing, which the next flip is compared with.
  int? get faceUp => _faceUp;

  Set<int> get matched => UnmodifiableSetView(_matched);

  /// The place in solving order of the pair holding [index], from 1, or
  /// null while it is unmatched.
  int? pairNumber(int index) => _matched.contains(index)
      ? _matched.toList().indexOf(index) ~/ 2 + 1
      : null;

  /// Every card turned at least once.
  Set<int> get seen => UnmodifiableSetView(_seen);

  int get moves => _moves;

  int get pairCount => cards.length ~/ 2;

  int get matchedPairs => _matched.length ~/ 2;

  bool get finished => _matched.length == cards.length;

  /// Turns [index] face up and compares it with the card showing. A miss
  /// covers that card and leaves [index] showing in its place. Ignored
  /// when [index] is matched or already showing.
  FlipResult flip(int index) {
    if (_matched.contains(index) || _faceUp == index) {
      return FlipResult.ignored;
    }
    _seen.add(index);
    final previous = _faceUp;
    _faceUp = index;
    if (previous == null) return FlipResult.first;
    _moves += 1;
    if (cards[previous].factId != cards[index].factId) return FlipResult.miss;
    _faceUp = null;
    _matched.addAll([previous, index]);
    return FlipResult.match;
  }
}
