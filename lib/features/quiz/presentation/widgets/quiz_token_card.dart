import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/text_styles.dart';
import 'package:seed_app/features/quiz/presentation/quiz_cards.dart';
import 'package:seed_app/features/quiz/presentation/widgets/quiz_token_pair.dart';
import 'package:seed_app/shared/domain/quiz_deck.dart';
import 'package:seed_app/shared/widgets/info_affordance.dart';
import 'package:seed_app/shared/widgets/no_word_break.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

const _cardMargin = 4.0;
const _cardPadding = spacingSm;
const _cardInset = _cardMargin + _cardPadding;

/// The width a token's texts lay out at, for a token [width] wide.
double quizTokenTextWidth(double width, {bool revealed = false}) =>
    width -
    2 * (revealed ? _cardMargin + kMinInteractiveDimension : _cardInset);

/// A token's content for each [QuizTokenFace]. The info button is at the
/// foot, or at the side once revealed, where the token is wide.
/// Its texts leave semantics to the token's label.
class QuizTokenCard extends StatelessWidget {
  const QuizTokenCard({
    required this.card,
    required this.domain,
    required this.face,
    required this.onInfo,
    required this.width,
    this.onInfoHeld,
    this.lifted = false,
    super.key,
  });

  /// The width [face] settles at, card margin included.
  final double width;
  final QuizCard card;
  final QuizDomain domain;
  final QuizTokenFace face;
  final VoidCallback onInfo;

  /// A finger landed on the info button rather than on the token, or left it.
  final ValueChanged<bool>? onInfoHeld;

  /// Raised while the finger is on it.
  final bool lifted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final revealed = face == QuizTokenFace.revealed;
    final textWidth = quizTokenTextWidth(width, revealed: revealed);
    Widget text(String data, TextStyle? style) => NoWordBreak(
      child: PhraseText(
        data,
        textAlign: TextAlign.center,
        minLineWidth: textWidth,
        style: style,
      ),
    );
    final noteStyle = theme.caption;
    final texts = ExcludeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          text(
            card.title,
            theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          if (face != QuizTokenFace.name && card.subtitle.isNotEmpty)
            text(card.subtitle, noteStyle),
          if (revealed) ...[
            const SizedBox(height: spacingXs),
            text(
              card.revealText,
              theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: domain.ink(theme.brightness, large: true),
              ),
            ),
            if (card.revealDetail.isNotEmpty)
              text(card.revealDetail, noteStyle),
          ],
        ],
      ),
    );
    final info = Listener(
      onPointerDown: (_) => onInfoHeld?.call(true),
      onPointerUp: (_) => onInfoHeld?.call(false),
      onPointerCancel: (_) => onInfoHeld?.call(false),
      child: InfoIconButton(
        tooltip: l10n.quizItemInfoTooltip(card.title),
        onPressed: onInfo,
      ),
    );
    final contentWidth = width - 2 * _cardMargin;
    return Card(
      margin: const EdgeInsets.all(_cardMargin),
      semanticContainer: false,
      clipBehavior: Clip.antiAlias,
      elevation: lifted ? 8 : null,
      // Opaque, so the lifted token hides the one it passes over.
      color: Color.alphaBlend(
        domain.color.withValues(alpha: opacityLight),
        theme.colorScheme.surface,
      ),
      // The settled size throughout, so a resize clips and never rewraps.
      child: OverflowBox(
        minWidth: contentWidth,
        maxWidth: contentWidth,
        maxHeight: double.infinity,
        fit: OverflowBoxFit.deferToChild,
        child: switch (face) {
          QuizTokenFace.full => Padding(
            // No bottom inset: the info button's 48dp target brings its own.
            padding: const EdgeInsets.fromLTRB(
              _cardPadding,
              spacingMd,
              _cardPadding,
              0,
            ),
            // After an empty child: texts centred, the button at the foot.
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [const SizedBox.shrink(), texts, info],
            ),
          ),
          QuizTokenFace.name => Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: _cardPadding,
              vertical: spacingXs,
            ),
            child: Center(heightFactor: 1, child: texts),
          ),
          QuizTokenFace.revealed => Stack(
            alignment: Alignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: kMinInteractiveDimension,
                  vertical: _cardPadding,
                ),
                child: texts,
              ),
              PositionedDirectional(end: 0, child: info),
            ],
          ),
        },
      ),
    );
  }
}
