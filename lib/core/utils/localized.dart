/// The text for [locale], or [en] when that translation is empty.
String localized(
  String locale, {
  required String en,
  required String ja,
  required String es,
}) => switch (locale) {
  'ja' when ja.isNotEmpty => ja,
  'es' when es.isNotEmpty => es,
  _ => en,
};

/// The text for [locale], or null when it is empty: no fallback to [en].
String? localizedOrNull(
  String locale, {
  required String en,
  required String ja,
  required String es,
}) {
  final text = switch (locale) {
    'ja' => ja,
    'es' => es,
    _ => en,
  };
  return text.isEmpty ? null : text;
}
