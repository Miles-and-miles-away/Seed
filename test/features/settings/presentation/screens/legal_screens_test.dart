import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/features/settings/data/legal_content.dart';
import 'package:seed_app/features/settings/presentation/screens/legal_document_screen.dart';
import 'package:seed_app/features/settings/presentation/screens/privacy_policy_screen.dart';
import 'package:seed_app/features/settings/presentation/screens/terms_of_service_screen.dart';

import '../../../../helpers/test_helpers.dart';

void main() {
  testWidgets('LegalDocumentScreen shows the date and every section', (
    tester,
  ) async {
    sizeViewport(tester);
    await tester.pumpWidget(
      createTestWidget(
        locale: const Locale('en'),
        child: const LegalDocumentScreen(
          title: 'Rules',
          sections: [
            LegalSection(title: 'One', body: 'First body'),
            LegalSection(title: 'Two', body: 'Second body'),
          ],
          lastUpdated: '2026-01-02',
        ),
      ),
    );

    expect(find.widgetWithText(AppBar, 'Rules'), findsOne);
    expect(find.text('Last updated: 2026-01-02'), findsOne);
    for (final text in ['One', 'First body', 'Two', 'Second body']) {
      expect(find.text(text), findsOne);
    }
  });

  final screens = <String, (Widget, LegalDocument, String)>{
    'PrivacyPolicyScreen': (
      const PrivacyPolicyScreen(),
      privacyPolicyContent,
      'Privacy Policy',
    ),
    'TermsOfServiceScreen': (
      const TermsOfServiceScreen(),
      termsOfServiceContent,
      'Terms of Service',
    ),
  };
  for (final MapEntry(key: name, value: (screen, document, title))
      in screens.entries) {
    testWidgets('$name shows its English document', (tester) async {
      await tester.pumpWidget(
        createTestWidget(locale: const Locale('en'), child: screen),
      );

      final first = document.forLocale(const Locale('en')).first;
      expect(find.widgetWithText(AppBar, title), findsOne);
      expect(find.text('Last updated: ${document.lastUpdated}'), findsOne);
      expect(find.text(first.title), findsOne);
      expect(find.text(first.body), findsOne);
    });

    for (final code in ['ja', 'es']) {
      testWidgets('$name shows the $code document', (tester) async {
        final locale = Locale(code);
        await tester.pumpWidget(
          createTestWidget(locale: locale, child: screen),
        );

        expect(find.text(document.forLocale(locale).first.title), findsOne);
      });
    }
  }
}
