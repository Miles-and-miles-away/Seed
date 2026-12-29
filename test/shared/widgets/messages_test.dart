import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/core/theme/app_theme.dart';
import 'package:seed_app/shared/widgets/messages.dart';

import '../../helpers/test_helpers.dart';

void main() {
  Future<ScaffoldMessengerState> pumpPage(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    Locale locale = const Locale('en'),
  }) async {
    await tester.pumpWidget(
      createTestWidget(
        locale: locale,
        theme: appTheme(brightness),
        scaffold: true,
        child: const Text('page'),
      ),
    );
    return ScaffoldMessenger.of(tester.element(find.text('page')));
  }

  Future<void> run(WidgetTester tester, Duration time) async {
    await tester.pump(time);
    await tester.pumpAndSettle();
  }

  Color? ink(WidgetTester tester, String text) =>
      DefaultTextStyle.of(tester.element(find.text(text))).style.color;

  for (final (brightness, fill, problemInk) in [
    (Brightness.light, Colors.white, AppColors.neutral900),
    (Brightness.dark, AppColors.neutral800, AppColors.neutral50),
  ]) {
    testWidgets('only a problem is plain in ${brightness.name} mode', (
      tester,
    ) async {
      final messenger = await pumpPage(tester, brightness: brightness);
      final scheme = appTheme(brightness).colorScheme;
      SnackBar bar() => tester.widget(find.byType(SnackBar));

      showMessage(messenger, 'Done');
      await tester.pumpAndSettle();
      expect(bar().backgroundColor, scheme.primary);
      expect(ink(tester, 'Done'), scheme.onPrimary);
      await run(tester, const Duration(seconds: 4));
      expect(find.byType(SnackBar), findsNothing);

      showMessage(messenger, 'Failed', problem: true);
      await tester.pumpAndSettle();
      expect(bar().backgroundColor, fill);
      expect(ink(tester, 'Failed'), problemInk);
      await run(tester, const Duration(seconds: 6));
      expect(find.byType(SnackBar), findsOneWidget);
      await run(tester, const Duration(seconds: 2));
      expect(find.byType(SnackBar), findsNothing);
    });
  }

  testWidgets('a button acts once, and its message still times out', (
    tester,
  ) async {
    final messenger = await pumpPage(tester);
    var taps = 0;
    final action = (label: 'Retry', onPressed: () => taps++);

    final closed = showMessage(messenger, 'Failed', action: action).closed;
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Retry')).dy,
      greaterThan(tester.getBottomLeft(find.text('Failed')).dy),
    );
    await tester.tap(find.text('Retry'));
    await tester.pump(const Duration(milliseconds: 20));
    await tester.tap(find.text('Retry'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(await closed, SnackBarClosedReason.action);

    showMessage(messenger, 'Failed', action: action);
    await tester.pumpAndSettle();
    await run(tester, const Duration(seconds: 8));
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a lasting message stays until the user closes it', (
    tester,
  ) async {
    final messenger = await pumpPage(tester);
    final closed = showMessage(messenger, 'One\nTwo', lasting: true).closed;
    await tester.pumpAndSettle();
    await run(tester, const Duration(minutes: 5));
    expect(findMessage('One\nTwo'), findsOneWidget);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    expect(await closed, SnackBarClosedReason.dismiss);
  });

  testWidgets('a Japanese message keeps its lines and fits a small phone', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final messenger = await pumpPage(tester, locale: const Locale('ja'));
    showMessage(messenger, '記録しました！\nこの端末に保存しました。', lasting: true);
    await tester.pumpAndSettle();

    expect(find.text('記録しました！\nこの端末に保存しました。'), findsOneWidget);
    expect(find.text('閉じる'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final draggable in [true, false]) {
    testWidgets(
      'a message shows on a ${draggable ? 'draggable' : 'fitted'} sheet',
      (tester) async {
        await pumpPage(tester);
        const key = Key('sheet');
        var taps = 0;
        Widget content(BuildContext context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final label in ['top', 'middle'])
              TextButton(onPressed: () => taps++, child: Text(label)),
            const SizedBox(height: 200),
          ],
        );
        Widget sheet() => draggable
            ? DraggableScrollableSheet(
                expand: false,
                initialChildSize: 0.6,
                builder: (context, controller) => SingleChildScrollView(
                  key: key,
                  controller: controller,
                  child: content(context),
                ),
              )
            : Builder(key: key, builder: content);

        Future<Size> open({required bool wrapped}) async {
          final page = tester.element(find.text('page'));
          final done = showModalBottomSheet<void>(
            context: page,
            isScrollControlled: true,
            builder: (_) => wrapped ? SheetMessages(child: sheet()) : sheet(),
          );
          await tester.pumpAndSettle();
          final size = tester.getSize(find.byType(BottomSheet));
          if (!wrapped) {
            Navigator.of(page).pop();
            await tester.pumpAndSettle();
            await done;
          }
          return size;
        }

        final plain = await open(wrapped: false);
        expect(await open(wrapped: true), plain);

        showMessage(
          ScaffoldMessenger.of(tester.element(find.text('top'))),
          'Failed',
          problem: true,
          lasting: true,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('top'));
        await tester.tap(find.text('middle'));
        expect(taps, 2);
        expect(find.byKey(key), findsOneWidget);
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();
        expect(find.byType(SnackBar), findsNothing);
        expect(find.byKey(key), findsOneWidget);
      },
    );
  }

  testWidgets('a level message shows after a queued one was cleared', (
    tester,
  ) async {
    await tester.pumpWidget(
      createTestWidget(
        locale: const Locale('en'),
        child: const Scaffold(body: Text('page')),
      ),
    );
    final context = tester.element(find.text('page'));
    final messenger = ScaffoldMessenger.of(context)
      ..showSnackBar(const SnackBar(content: Text('first')));
    showLevelReached(context, 4);
    await tester.pumpAndSettle();
    clearMessages(messenger);
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);

    showLevelReached(context, 5);
    await tester.pumpAndSettle();

    expect(find.text('You reached Level 5!'), findsOneWidget);
  });
}
