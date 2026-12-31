import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/app_theme.dart';
import 'package:seed_app/core/utils/haptics.dart';
import 'package:seed_app/shared/widgets/celebration_overlay.dart';

import '../../helpers/test_helpers.dart';

void main() {
  for (final (scale, shown) in const [(1.0, 1.0), (1.2, 1.2), (2.0, 1.2)]) {
    testWidgets('a title at text scale $scale shows at $shown', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: const CelebrationTitle('Hooray'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final title = tester.widget<RichText>(find.byType(RichText));
      expect(title.textScaler.scale(10), closeTo(10 * shown, 0.01));
    });
  }

  group('on a 320pt screen', () {
    setUpAll(loadTestFonts);

    Future<void> pumpAt(
      WidgetTester tester,
      String lang,
      double scale,
      Widget child,
    ) async {
      sizeViewport(tester, size: const Size(320, 568));
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        createTestWidget(
          locale: Locale(lang),
          theme: appTheme(Brightness.light),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: spacingXxl),
            child: Center(child: child),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    for (final lang in ['en', 'es']) {
      for (final scale in [1.0, 1.5, 3.0]) {
        testWidgets('titles keep their words whole, $lang x$scale', (
          tester,
        ) async {
          final l10n = lookupAppLocalizations(Locale(lang));
          for (final title in [
            l10n.evolutionTitle,
            l10n.eggDiscoveryTitle,
            l10n.eggHatchingTitle,
            l10n.ecoDexDiscoveryTitle,
            l10n.streakMilestoneTitle,
          ]) {
            await pumpAt(tester, lang, scale, CelebrationTitle(title));
            final lines = renderedLines(tester, find.byType(CelebrationTitle));
            expect([
              for (final line in lines) ...line.trim().split(' '),
            ], title.split(' '));
          }
        });
      }
    }

    testWidgets('a Japanese title breaks between phrases', (tester) async {
      final title = lookupAppLocalizations(
        const Locale('ja'),
      ).ecoDexDiscoveryTitle;
      for (final scale in [1.0, 3.0]) {
        await pumpAt(tester, 'ja', scale, CelebrationTitle(title));
        expect(renderedLines(tester, find.byType(CelebrationTitle)), [
          '実績を',
          '達成しました！',
        ]);
      }
    });

    testWidgets('a button label that wraps stays centred', (tester) async {
      await pumpAt(
        tester,
        'en',
        3,
        CelebrationButton(label: 'Got it, thanks', onPressed: () {}),
      );
      final label = find.text('Got it, thanks');
      expect(renderedLines(tester, label).length, greaterThan(1));
      expect(tester.widget<Text>(label).textAlign, TextAlign.center);
    });
  });

  testWidgets('the badge label and icon are dark on gold', (tester) async {
    await tester.pumpWidget(
      createTestWidget(
        child: const CelebrationBadge(
          icon: Icons.star,
          iconSize: 20,
          label: 'Level 2',
          style: TextStyle(),
          delay: Duration.zero,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.widget<Icon>(find.byIcon(Icons.star)).color, Colors.black);
    expect(
      tester.widget<Text>(find.text('Level 2')).style?.color,
      Colors.black,
    );
  });

  testWidgets('two celebrations requested together show one at a time', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );

    final dismissers = <String, VoidCallback>{};
    Widget body(String label, VoidCallback onDismiss) {
      dismissers[label] = onDismiss;
      return Text(label);
    }

    var firstClosed = false;
    unawaited(
      showCelebrationOverlay(
        context,
        (d) => body('first', d),
      ).then((_) => firstClosed = true),
    );
    unawaited(showCelebrationOverlay(context, (d) => body('second', d)));
    await tester.pump();

    expect(find.text('first'), findsOneWidget);
    expect(find.text('second'), findsNothing);

    dismissers['first']!();
    await tester.pump();
    await tester.pump();

    expect(firstClosed, isTrue);
    expect(find.text('first'), findsNothing);
    expect(find.text('second'), findsOneWidget);

    dismissers['second']!();
    await tester.pump();
    expect(find.text('second'), findsNothing);
  });

  testWidgets('closing under a newer page leaves that page', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Text('home')));
    final context = tester.element(find.text('home'));
    late VoidCallback dismiss;
    var closed = false;
    unawaited(
      showCelebrationOverlay(context, (onDismiss) {
        dismiss = onDismiss;
        return const Text('party');
      }).then((_) => closed = true),
    );
    await tester.pump();
    unawaited(
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const Text('page'))),
    );
    await tester.pumpAndSettle();
    dismiss();
    await tester.pumpAndSettle();

    expect(closed, isTrue);
    expect(find.text('page'), findsOneWidget);
    expect(find.text('party', skipOffstage: false), findsNothing);
  });

  testWidgets('a celebration opens with a medium haptic unless turned off', (
    tester,
  ) async {
    final haptics = recordHaptics(tester);
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    final context = tester.element(find.byType(SizedBox));

    late VoidCallback dismiss;
    Widget body(VoidCallback onDismiss) {
      dismiss = onDismiss;
      return const Text('open');
    }

    unawaited(showCelebrationOverlay(context, body, haptic: false));
    await tester.pump();
    expect(find.text('open'), findsOneWidget);
    expect(haptics, isEmpty);
    dismiss();
    await tester.pump();

    unawaited(showCelebrationOverlay(context, body));
    await tester.pump();
    expect(haptics, ['HapticFeedbackType.mediumImpact']);
    dismiss();
    await tester.pump();

    hapticsEnabled = false;
    addTearDown(() => hapticsEnabled = true);
    unawaited(showCelebrationOverlay(context, body));
    await tester.pump();
    expect(haptics, hasLength(1));
    dismiss();
    await tester.pump();
  });
}
