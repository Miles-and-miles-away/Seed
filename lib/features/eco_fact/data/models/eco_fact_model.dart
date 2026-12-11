/// Immutable model for a single daily eco-fact.
class EcoFact {
  const EcoFact({
    required this.dayOfYear,
    required this.category,
    required this.factEn,
    required this.sourceEn,
    this.nameEn = '',
    this.nameJa = '',
    this.nameEs = '',
    this.factJa = '',
    this.factEs = '',
    this.headlineEn = '',
    this.headlineJa = '',
    this.headlineEs = '',
    this.teaserEn = '',
    this.teaserJa = '',
    this.teaserEs = '',
    this.sourceQuote = '',
    this.sourceJa = '',
    this.sourceEs = '',
    this.sourceUrl = '',
    this.relatedSdgs = const [],
    this.unWorldDay,
    this.keyFigureEn = '',
    this.keyFigureJa = '',
    this.keyFigureEs = '',
    this.clueEn = '',
    this.clueJa = '',
    this.clueEs = '',
  });

  factory EcoFact.fromJson(Map<String, dynamic> json) {
    return EcoFact(
      dayOfYear: json['dayOfYear'] as int,
      category: json['category'] as String,
      nameEn: json['nameEn'] as String? ?? '',
      nameJa: json['nameJa'] as String? ?? '',
      nameEs: json['nameEs'] as String? ?? '',
      factEn: json['factEn'] as String,
      sourceEn: json['sourceEn'] as String,
      factJa: json['factJa'] as String? ?? '',
      factEs: json['factEs'] as String? ?? '',
      headlineEn: json['headlineEn'] as String? ?? '',
      headlineJa: json['headlineJa'] as String? ?? '',
      headlineEs: json['headlineEs'] as String? ?? '',
      teaserEn: json['teaserEn'] as String? ?? '',
      teaserJa: json['teaserJa'] as String? ?? '',
      teaserEs: json['teaserEs'] as String? ?? '',
      sourceQuote: json['sourceQuote'] as String? ?? '',
      sourceJa: json['sourceJa'] as String? ?? '',
      sourceEs: json['sourceEs'] as String? ?? '',
      sourceUrl: json['sourceUrl'] as String? ?? '',
      relatedSdgs:
          (json['relatedSdgs'] as List<dynamic>?)
              ?.map((e) => e as int)
              .toList() ??
          const [],
      unWorldDay: json['unWorldDay'] as String?,
      keyFigureEn: json['keyFigureEn'] as String? ?? '',
      keyFigureJa: json['keyFigureJa'] as String? ?? '',
      keyFigureEs: json['keyFigureEs'] as String? ?? '',
      clueEn: json['clueEn'] as String? ?? '',
      clueJa: json['clueJa'] as String? ?? '',
      clueEs: json['clueEs'] as String? ?? '',
    );
  }

  final int dayOfYear;
  final String category;
  final String nameEn;
  final String nameJa;
  final String nameEs;
  final String factEn;
  final String factJa;
  final String factEs;

  /// One punchy sentence shown in bold before the fact; all set or all empty.
  final String headlineEn;
  final String headlineJa;
  final String headlineEs;

  /// A question the fact answers, for the reminder; all set or all empty.
  final String teaserEn;
  final String teaserJa;
  final String teaserEs;

  /// Verbatim from the source, in the source's language.
  final String sourceQuote;
  final String sourceEn;
  final String sourceJa;
  final String sourceEs;
  final String sourceUrl;
  final List<int> relatedSdgs;
  final String? unWorldDay;

  /// Headline figure, verbatim in each language's fact; all set or all empty.
  final String keyFigureEn;
  final String keyFigureJa;
  final String keyFigureEs;

  /// What the key figure measures, short enough for a Fact pairs card.
  final String clueEn;
  final String clueJa;
  final String clueEs;

  String name(String locale) => switch (locale) {
    'ja' when nameJa.isNotEmpty => nameJa,
    'es' when nameEs.isNotEmpty => nameEs,
    _ => nameEn,
  };

  String headline(String locale) => switch (locale) {
    'ja' when headlineJa.isNotEmpty => headlineJa,
    'es' when headlineEs.isNotEmpty => headlineEs,
    _ => headlineEn,
  };

  String teaser(String locale) => switch (locale) {
    'ja' when teaserJa.isNotEmpty => teaserJa,
    'es' when teaserEs.isNotEmpty => teaserEs,
    _ => teaserEn,
  };

  /// The text after the headline.
  String body(String locale) => switch (locale) {
    'ja' when factJa.isNotEmpty => factJa,
    'es' when factEs.isNotEmpty => factEs,
    _ => factEn,
  };

  /// The whole fact: the headline, when set, then the body.
  String fact(String locale) {
    final headline = this.headline(locale);
    if (headline.isEmpty) return body(locale);
    final gap = headline.endsWith('。') ? '' : ' ';
    return '$headline$gap${body(locale)}';
  }

  String source(String locale) => switch (locale) {
    'ja' when sourceJa.isNotEmpty => sourceJa,
    'es' when sourceEs.isNotEmpty => sourceEs,
    _ => sourceEn,
  };

  String clue(String locale) => switch (locale) {
    'ja' when clueJa.isNotEmpty => clueJa,
    'es' when clueEs.isNotEmpty => clueEs,
    _ => clueEn,
  };

  /// A blank figure in JA or ES stays unset rather than falling back to EN.
  String? keyFigure(String locale) {
    final figure = switch (locale) {
      'ja' => keyFigureJa,
      'es' => keyFigureEs,
      _ => keyFigureEn,
    };
    return figure.isEmpty ? null : figure;
  }

  bool get isPlayable => keyFigureEn.isNotEmpty;
}
