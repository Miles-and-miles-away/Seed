import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/features/eco_fact/data/models/eco_fact_model.dart';

void main() {
  group('EcoFact', () {
    const fullJson = {
      'dayOfYear': 42,
      'category': 'mythBuster',
      'factEn': 'English fact',
      'factJa': 'Japanese fact',
      'factEs': 'Spanish fact',
      'sourceEn': 'English source',
      'sourceJa': 'Japanese source',
      'sourceEs': 'Spanish source',
      'sourceUrl': 'https://example.com',
      'relatedSdgs': [7, 13],
      'unWorldDay': 'Earth Day',
    };

    const minimalJson = {
      'dayOfYear': 1,
      'category': 'comparison',
      'factEn': 'A fact',
      'sourceEn': 'A source',
    };

    group('fromJson', () {
      test('parses full JSON correctly', () {
        final fact = EcoFact.fromJson(fullJson);

        expect(fact.dayOfYear, 42);
        expect(fact.category, 'mythBuster');
        expect(fact.factEn, 'English fact');
        expect(fact.factJa, 'Japanese fact');
        expect(fact.factEs, 'Spanish fact');
        expect(fact.sourceEn, 'English source');
        expect(fact.sourceJa, 'Japanese source');
        expect(fact.sourceEs, 'Spanish source');
        expect(fact.sourceUrl, 'https://example.com');
        expect(fact.relatedSdgs, [7, 13]);
        expect(fact.unWorldDay, 'Earth Day');
      });

      test('handles minimal JSON with defaults', () {
        final fact = EcoFact.fromJson(minimalJson);

        expect(fact.dayOfYear, 1);
        expect(fact.category, 'comparison');
        expect(fact.factEn, 'A fact');
        expect(fact.factJa, '');
        expect(fact.factEs, '');
        expect(fact.sourceJa, '');
        expect(fact.sourceEs, '');
        expect(fact.sourceUrl, '');
        expect(fact.relatedSdgs, isEmpty);
        expect(fact.unWorldDay, isNull);
      });

      test('handles null relatedSdgs', () {
        final json = {...minimalJson, 'relatedSdgs': null};
        final fact = EcoFact.fromJson(json);
        expect(fact.relatedSdgs, isEmpty);
      });
    });

    group('fact', () {
      test('returns English for en locale', () {
        final fact = EcoFact.fromJson(fullJson);
        expect(fact.fact('en'), 'English fact');
      });

      test('returns Japanese for ja locale', () {
        final fact = EcoFact.fromJson(fullJson);
        expect(fact.fact('ja'), 'Japanese fact');
      });

      test('returns Spanish for es locale', () {
        final fact = EcoFact.fromJson(fullJson);
        expect(fact.fact('es'), 'Spanish fact');
      });

      test('falls back to English for ja when empty', () {
        final fact = EcoFact.fromJson(minimalJson);
        expect(fact.fact('ja'), 'A fact');
      });

      test('puts the headline before the body', () {
        const fact = EcoFact(
          dayOfYear: 1,
          category: 'comparison',
          factEn: 'More follows.',
          factJa: '続きです。',
          sourceEn: 'Source',
          headlineEn: 'Lead.',
          headlineJa: '見出しです。',
        );
        expect(fact.fact('en'), 'Lead. More follows.');
        expect(fact.fact('ja'), '見出しです。続きです。');
      });

      test('falls back to English for unknown locale', () {
        final fact = EcoFact.fromJson(fullJson);
        expect(fact.fact('fr'), 'English fact');
      });
    });

    group('source', () {
      test('returns locale-specific source', () {
        final fact = EcoFact.fromJson(fullJson);
        expect(fact.source('ja'), 'Japanese source');
      });

      test('falls back to English when empty', () {
        final fact = EcoFact.fromJson(minimalJson);
        expect(fact.source('es'), 'A source');
      });
    });

    group('keyFigure', () {
      const withFigures = {
        ...minimalJson,
        'keyFigureEn': '1,300 times',
        'keyFigureJa': '1,300倍',
        'keyFigureEs': '1.300 veces',
      };

      test('returns the figure for each locale', () {
        final fact = EcoFact.fromJson(withFigures);
        expect(fact.keyFigure('en'), '1,300 times');
        expect(fact.keyFigure('ja'), '1,300倍');
        expect(fact.keyFigure('es'), '1.300 veces');
        expect(fact.isPlayable, isTrue);
      });

      test('is null when absent', () {
        final fact = EcoFact.fromJson(minimalJson);
        expect(fact.keyFigureEn, '');
        expect(fact.keyFigure('en'), isNull);
        expect(fact.keyFigure('ja'), isNull);
        expect(fact.isPlayable, isFalse);
      });

      test('does not fall back to English', () {
        final fact = EcoFact.fromJson({...minimalJson, 'keyFigureEn': '40%'});
        expect(fact.keyFigure('en'), '40%');
        expect(fact.keyFigure('ja'), isNull);
        expect(fact.keyFigure('es'), isNull);
      });
    });

    test('construction with named params', () {
      const fact = EcoFact(
        dayOfYear: 100,
        category: 'positiveNews',
        factEn: 'Good news',
        sourceEn: 'A source',
      );

      expect(fact.dayOfYear, 100);
      expect(fact.category, 'positiveNews');
      expect(fact.factJa, '');
      expect(fact.relatedSdgs, isEmpty);
    });
  });
}
