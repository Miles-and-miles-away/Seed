/// Daily and multi-day challenge template definitions.
library;

import 'package:seed_app/core/utils/localized.dart';

/// A single-day challenge naming one library action.
class DailyChallengeTemplate {
  const DailyChallengeTemplate({
    required this.actionId,
    required this.category,
  });

  factory DailyChallengeTemplate.fromJson(Map<String, dynamic> json) =>
      DailyChallengeTemplate(
        actionId: json['actionId'] as String,
        category: json['category'] as String,
      );

  final String actionId;

  /// Any action in this category completes the challenge.
  final String category;

  /// The id stored in `recentChallengeIds`.
  String get id => actionId;
}

/// A multi-day challenge spanning several consecutive days.
class MultiDayChallengeTemplate {
  const MultiDayChallengeTemplate({
    required this.id,
    required this.category,
    required this.targetDays,
    required this.titleEn,
    required this.titleEs,
    required this.titleJa,
    required this.descriptionEn,
    required this.descriptionEs,
    required this.descriptionJa,
    this.actionIds,
  });

  factory MultiDayChallengeTemplate.fromJson(Map<String, dynamic> json) {
    return MultiDayChallengeTemplate(
      id: json['id'] as String,
      category: json['category'] as String?,
      actionIds: (json['actionIds'] as List<dynamic>?)?.cast<String>().toSet(),
      targetDays: json['targetDays'] as int,
      titleEn: json['titleEn'] as String,
      titleEs: json['titleEs'] as String,
      titleJa: json['titleJa'] as String,
      descriptionEn: json['descriptionEn'] as String,
      descriptionEs: json['descriptionEs'] as String,
      descriptionJa: json['descriptionJa'] as String,
    );
  }

  final String id;
  final String? category;

  /// When set, only these actions count, not the whole [category].
  final Set<String>? actionIds;
  final int targetDays;

  bool counts(String actionId, String actionCategory) =>
      actionIds?.contains(actionId) ??
      (category == null || category == actionCategory);
  final String titleEn;
  final String titleEs;
  final String titleJa;
  final String descriptionEn;
  final String descriptionEs;
  final String descriptionJa;

  String title(String locale) =>
      localized(locale, en: titleEn, ja: titleJa, es: titleEs);

  String description(String locale) => localized(
    locale,
    en: descriptionEn,
    ja: descriptionJa,
    es: descriptionEs,
  );
}

/// Loaded challenge template data.
class ChallengeTemplateData {
  const ChallengeTemplateData({required this.daily, required this.multiDay});

  final List<DailyChallengeTemplate> daily;
  final List<MultiDayChallengeTemplate> multiDay;
}
