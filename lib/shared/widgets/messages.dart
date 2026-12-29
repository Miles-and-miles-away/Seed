import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/shared/widgets/balanced_text.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

const _shortTime = Duration(seconds: 4);
const _longTime = Duration(seconds: 8);

/// Material's side inset around a floating [SnackBar].
const _sideInset = 15.0;

/// Shows [text] at the bottom of the screen, after the messages before it.
///
/// A message in the theme colour says that the app works as it should. A
/// [problem] is plain: something failed, or the user must fix something. A
/// [lasting] message stays until the user closes it. [duration] is only for
/// a message that the code closes itself.
///
/// Takes a messenger, not a context, as a message can outlive its screen.
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showMessage(
  ScaffoldMessengerState messenger,
  String text, {
  bool problem = false,
  ({String label, VoidCallback onPressed})? action,
  bool lasting = false,
  Duration? duration,
}) => _show(
  messenger,
  _MessageText(text),
  problem: problem,
  action: action,
  lasting: lasting,
  duration: duration,
);

ScaffoldFeatureController<SnackBar, SnackBarClosedReason> _show(
  ScaffoldMessengerState messenger,
  Widget text, {
  bool problem = false,
  ({String label, VoidCallback onPressed})? action,
  bool lasting = false,
  Duration? duration,
}) {
  final scheme = Theme.of(messenger.context).colorScheme;
  final dark = scheme.brightness == Brightness.dark;
  final (fill, ink, buttonInk) = switch ((problem, dark)) {
    (false, _) => (scheme.primary, scheme.onPrimary, scheme.onPrimary),
    (true, false) => (Colors.white, AppColors.neutral900, scheme.primary),
    (true, true) => (AppColors.neutral800, AppColors.neutral50, scheme.primary),
  };

  var pressed = false;
  Widget button(
    String label,
    SnackBarClosedReason reason, [
    VoidCallback? onPressed,
  ]) => TextButton(
    style: TextButton.styleFrom(foregroundColor: buttonInk),
    onPressed: () {
      // The message still takes taps while it slides away.
      if (pressed) return;
      pressed = true;
      messenger.hideCurrentSnackBar(reason: reason);
      onPressed?.call();
    },
    child: Text(label, textAlign: TextAlign.center),
  );

  final hasButton = lasting || action != null;
  return messenger.showSnackBar(
    SnackBar(
      // A SnackBarAction would squeeze the text beside it.
      content: MetaData(
        metaData: _messageArea,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            spacingLg,
            spacingMd,
            spacingLg,
            hasButton ? spacingXs : spacingMd,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DefaultTextStyle.merge(
                style: TextStyle(color: ink),
                textAlign: TextAlign.center,
                child: text,
              ),
              if (hasButton)
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    if (lasting)
                      button(
                        AppLocalizations.of(messenger.context).buttonClose,
                        SnackBarClosedReason.dismiss,
                      ),
                    if (action != null)
                      button(
                        action.label,
                        SnackBarClosedReason.action,
                        action.onPressed,
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
      padding: EdgeInsets.zero,
      backgroundColor: fill,
      shape: problem
          ? RoundedRectangleBorder(
              borderRadius: borderRadiusMd,
              side: BorderSide(color: scheme.outlineVariant),
            )
          : null,
      duration: duration ?? (problem || hasButton ? _longTime : _shortTime),
      persist: lasting,
    ),
  );
}

/// Centred lines that wrap evenly, and between phrases in Japanese.
class _MessageText extends StatelessWidget {
  const _MessageText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    if (Localizations.localeOf(context).languageCode == 'ja') {
      return PhraseText(
        text,
        minLineWidth: phraseNarrowestScreenWidth - 2 * (_sideInset + spacingLg),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [for (final line in text.split('\n')) BalancedText(line)],
    );
  }
}

// The level that each messenger's waiting or visible level message shows.
final _levels = Expando<ValueNotifier<int>>();

/// Says that the user reached [level]. A level message that still waits or
/// shows changes to [level], so quick logs do not queue one each.
void showLevelReached(BuildContext context, int level) {
  final messenger = ScaffoldMessenger.of(context);
  final open = _levels[messenger];
  if (open != null) {
    open.value = level;
    return;
  }
  final shown = _levels[messenger] = ValueNotifier(level);
  unawaited(
    _show(
      messenger,
      ValueListenableBuilder(
        valueListenable: shown,
        builder: (context, level, _) =>
            _MessageText(AppLocalizations.of(context).levelReached(level)),
      ),
    ).closed.whenComplete(() {
      if (_levels[messenger] == shown) _levels[messenger] = null;
    }),
  );
}

/// Clears [messenger]'s messages. Use it instead of `clearSnackBars`, which
/// never completes the `closed` future of a queued level message.
void clearMessages(ScaffoldMessengerState messenger) {
  messenger.clearSnackBars();
  _levels[messenger] = null;
}

/// Shows the messages of [child], a bottom sheet, on top of the sheet. On the
/// page's own messenger they would stay hidden behind it.
class SheetMessages extends StatelessWidget {
  const SheetMessages({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => ScaffoldMessenger(
    child: Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        const Positioned.fill(
          child: _MessageTouchesOnly(
            child: Scaffold(backgroundColor: Colors.transparent),
          ),
        ),
      ],
    ),
  );
}

const _messageArea = #messageArea;

/// Lets touches through to the sheet, except on a message. A [Scaffold]
/// takes them all, even when it is transparent.
class _MessageTouchesOnly extends SingleChildRenderObjectWidget {
  const _MessageTouchesOnly({super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMessageTouchesOnly();
}

class _RenderMessageTouchesOnly extends RenderProxyBox {
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    final probe = BoxHitTestResult();
    super.hitTest(probe, position: position);
    final onMessage = probe.path.any(
      (entry) => switch (entry.target) {
        RenderMetaData(:final metaData) => metaData == _messageArea,
        _ => false,
      },
    );
    return onMessage && super.hitTest(result, position: position);
  }
}
