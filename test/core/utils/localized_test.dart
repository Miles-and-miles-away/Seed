import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/core/utils/localized.dart';

void main() {
  test('localized picks the language and falls back to English', () {
    String pick(String locale, {String ja = 'J', String es = 'S'}) =>
        localized(locale, en: 'E', ja: ja, es: es);

    expect(pick('ja'), 'J');
    expect(pick('es'), 'S');
    expect(pick('en'), 'E');
    expect(pick('fr'), 'E');
    expect(pick('ja', ja: ''), 'E');
    expect(pick('es', es: ''), 'E');
  });

  test('localizedOrNull never falls back to English', () {
    String? pick(String locale, {String ja = 'J', String es = 'S'}) =>
        localizedOrNull(locale, en: 'E', ja: ja, es: es);

    expect(pick('ja'), 'J');
    expect(pick('es'), 'S');
    expect(pick('en'), 'E');
    expect(pick('ja', ja: ''), isNull);
    expect(pick('es', es: ''), isNull);
  });
}
