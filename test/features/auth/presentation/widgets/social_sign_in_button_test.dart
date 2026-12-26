import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/theme/app_theme.dart';
import 'package:seed_app/features/auth/presentation/widgets/social_sign_in_button.dart';

void main() {
  Widget wrap(Widget child, {Brightness brightness = Brightness.light}) =>
      MaterialApp(
        theme: ThemeData(brightness: brightness),
        home: Scaffold(body: Center(child: child)),
      );

  testWidgets('Google variant renders the Google label and icon', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(const SocialSignInButton(provider: SocialProvider.google)),
    );

    expect(find.text('Google'), findsOneWidget);
    expect(find.byIcon(Icons.g_mobiledata), findsOneWidget);
  });

  testWidgets('Apple variant renders the Apple label and icon', (tester) async {
    await tester.pumpWidget(
      wrap(const SocialSignInButton(provider: SocialProvider.apple)),
    );

    expect(find.text('Apple'), findsOneWidget);
    expect(find.byIcon(Icons.apple), findsOneWidget);
  });

  for (final (provider, label, brightness, expected) in [
    (SocialProvider.google, 'Google', Brightness.light, Colors.black87),
    (SocialProvider.google, 'Google', Brightness.dark, Colors.white),
    (SocialProvider.apple, 'Apple', Brightness.light, Colors.white),
    (SocialProvider.apple, 'Apple', Brightness.dark, Colors.black),
  ]) {
    testWidgets('$label label uses the button colour in ${brightness.name}', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(brightness),
          home: Scaffold(
            body: SocialSignInButton(provider: provider, onPressed: () {}),
          ),
        ),
      );

      final paragraph = tester.renderObject<RenderParagraph>(find.text(label));
      expect(paragraph.text.style?.color, expected);
      expect(paragraph.text.style?.fontSize, fontSizeTitle);
    });

    testWidgets('disabled $label label dims the button colour in '
        '${brightness.name}', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(brightness),
          home: Scaffold(body: SocialSignInButton(provider: provider)),
        ),
      );

      final paragraph = tester.renderObject<RenderParagraph>(find.text(label));
      expect(
        paragraph.text.style?.color,
        expected.withValues(alpha: opacityModerate),
      );
    });
  }

  testWidgets('onPressed fires when tapped and not loading', (tester) async {
    var taps = 0;

    await tester.pumpWidget(
      wrap(
        SocialSignInButton(
          provider: SocialProvider.google,
          onPressed: () => taps++,
        ),
      ),
    );
    await tester.tap(find.byType(OutlinedButton));
    await tester.pump();

    expect(taps, 1);
  });

  testWidgets('isLoading shows a spinner and disables the button', (
    tester,
  ) async {
    var taps = 0;

    await tester.pumpWidget(
      wrap(
        SocialSignInButton(
          provider: SocialProvider.google,
          isLoading: true,
          onPressed: () => taps++,
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    // Label should not render in loading mode.
    expect(find.text('Google'), findsNothing);

    await tester.tap(find.byType(OutlinedButton));
    await tester.pump();
    expect(taps, 0);
  });
}
