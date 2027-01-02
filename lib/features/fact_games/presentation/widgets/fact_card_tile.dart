import 'dart:math';

import 'package:flutter/material.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/app_theme.dart';
import 'package:seed_app/core/utils/ja_phrase.dart';
import 'package:seed_app/core/utils/reduce_motion.dart';
import 'package:seed_app/features/fact_games/domain/fact_pairs_board.dart';
import 'package:seed_app/shared/widgets/no_word_break.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

const _perspective = 0.001;

/// Grid columns at text scale 1.0; larger text gets
/// [factCardWideColumns] taller faces so titles keep the user's size.
const factCardColumns = 3;
const factCardWideColumns = 2;
const factCardAspect = 0.92;
const factCardWideAspect = 0.66;

enum FactCardState { faceDown, faceUp, matched }

/// One Fact pairs card. Text wraps at the face's width but never inside a
/// word; a word wider than the face, or text taller than it, scales the
/// face down instead.
class FactCardTile extends StatelessWidget {
  const FactCardTile({
    required this.card,
    required this.state,
    required this.index,
    required this.total,
    this.seen = false,
    this.pairNumber,
    this.onTap,
    super.key,
  });

  final FactCard card;
  final FactCardState state;

  /// Position on the board, for the face-down label.
  final int index;
  final int total;

  /// Whether the card was turned before, which fades its back.
  final bool seen;

  /// Shown on a matched card, so a pair can be found again.
  final int? pairNumber;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final animate = !reduceMotionOf(context);
    final face = KeyedSubtree(key: ValueKey(state), child: _face(context));
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: switch (state) {
        FactCardState.faceDown => l10n.factPairsCardHidden(
          index + 1,
          total,
          card.face.name,
          '$seen',
        ),
        FactCardState.faceUp => card.text,
        FactCardState.matched => l10n.factPairsCardMatched(
          card.text,
          pairNumber ?? 0,
        ),
      },
      onTap: onTap,
      excludeSemantics: true,
      child: animate
          ? AnimatedSwitcher(
              duration: durationNormal,
              // Out face turns edge-on in the first half, in face after.
              switchInCurve: const Interval(0.5, 1),
              switchOutCurve: const Interval(0.5, 1),
              transitionBuilder: _flip,
              child: face,
            )
          : face,
    );
  }

  static Widget _flip(Widget child, Animation<double> animation) =>
      AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) => Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, _perspective)
            ..rotateY((1 - animation.value) * pi / 2),
          child: child,
        ),
      );

  Widget _face(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isClue = card.face == FactFace.clue;
    final (background, foreground) = switch (state) {
      FactCardState.faceDown => switch ((isClue, seen)) {
        (true, false) => (scheme.primary, scheme.onPrimary),
        (true, true) => (scheme.primaryContainer, scheme.onPrimaryContainer),
        (false, false) => (scheme.tertiary, scheme.onTertiary),
        (false, true) => (scheme.tertiaryContainer, scheme.onTertiaryContainer),
      },
      FactCardState.faceUp => (
        scheme.surfaceContainerHigh,
        isClue ? scheme.onSurface : scheme.tertiary,
      ),
      FactCardState.matched => (scheme.surfaceContainerLow, scheme.outline),
    };
    final numberSize = MediaQuery.textScalerOf(context).scale(fontSizeSmall);
    return Card(
      margin: EdgeInsets.zero,
      color: background,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Positioned.fill(
              child: state == FactCardState.faceDown
                  ? Center(
                      child: Text(
                        isClue ? '?' : '!',
                        textScaler: TextScaler.noScaling,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: foreground,
                        ),
                      ),
                    )
                  : Padding(
                      // Every face leaves the number's row free.
                      padding: EdgeInsets.fromLTRB(
                        spacingSm,
                        spacingXs + numberSize,
                        spacingSm,
                        spacingSm,
                      ),
                      child: _text(context, theme, foreground),
                    ),
            ),
            if (state == FactCardState.matched)
              PositionedDirectional(
                top: spacingXs,
                end: spacingSm,
                child: Text(
                  '$pairNumber',
                  style: theme.textTheme.labelSmall?.copyWith(
                    height: 1,
                    color: foreground,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _text(BuildContext context, ThemeData theme, Color color) {
    final isClue = card.face == FactFace.clue;
    final style = isClue
        ? theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: color,
          )
        : theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          );
    final figure = jaFigureWrap(
      card.text,
      locale: Localizations.localeOf(context),
    );
    return LayoutBuilder(
      builder: (context, constraints) => Center(
        child: NoWordBreak(
          child: isClue
              ? PhraseText(
                  card.text,
                  minLineWidth: constraints.maxWidth,
                  textAlign: TextAlign.center,
                  style: style,
                )
              : Text.rich(
                  TextSpan(
                    text: figure,
                    semanticsLabel: figure == card.text ? null : card.text,
                  ),
                  textAlign: TextAlign.center,
                  style: style,
                ),
        ),
      ),
    );
  }
}
