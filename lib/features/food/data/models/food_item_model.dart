// Freezed's documented pattern for JSON options puts
// @JsonSerializable on the factory, which trips this lint.
// ignore_for_file: invalid_annotation_target
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:seed_app/features/food/data/models/serving_preset_model.dart';
import 'package:seed_app/shared/models/emission_source_model.dart';

part 'food_item_model.freezed.dart';
part 'food_item_model.g.dart';

/// A food item with its CO2e emission factor and citations (Phase 8.7).
///
/// [kgCo2ePerKg] is kg CO2e per kg of food as-purchased (raw/dry weight),
/// cradle-to-retail incl. land-use change (Poore & Nemecek 2018 means via
/// Our World in Data). Liquids assume density 1.0, so per litre = per kg.
@freezed
abstract class FoodItem with _$FoodItem {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory FoodItem({
    required String id,
    required String group,
    required String nameEn,
    required String nameJa,
    required String nameEs,
    required double kgCo2ePerKg,
    @Default([]) List<ServingPreset> servings,
    @Default([]) List<String> searchTermsEn,
    @Default([]) List<String> searchTermsJa,
    @Default([]) List<String> searchTermsEs,

    /// What a less familiar food is and where it comes from. Empty for
    /// foods that need no introduction.
    @Default('') String about,
    @Default('') String aboutJa,
    @Default('') String aboutEs,
    @Default('') String calculationNotes,
    @Default('') String calculationNotesJa,
    @Default('') String calculationNotesEs,
    @Default([]) List<EmissionSource> sources,
    // The dataset carries more metadata than this (statistic, parent,
    // mass_ratio, spread bounds, category_anchor); those have no reader
    // in the app and are asserted straight from the JSON by the
    // dataset tests instead.
    @Default('as_purchased') String weightBasis,
    @Default('grams') String entryMode,
    @Default('') String defaultServingId,

    /// System boundary of the value: 1 is the dataset's cradle-to-retail
    /// boundary, including values derived from it; 2 is any other.
    @Default(1) int sourceTier,
    String? tieGroup,

    /// This item's mean over its median, from the source or derived from
    /// it. Null when no median is published, which counts as 1.
    ///
    /// The calculator re-totals each meal on medians (mean / ratio) and
    /// names no winner that loses or ties there.
    double? statisticRatio,

    /// The published median itself, for a median of zero or below that
    /// a positive ratio cannot express. Takes precedence over the ratio.
    double? medianKgCo2ePerKg,
  }) = _FoodItem;

  const FoodItem._();

  factory FoodItem.fromJson(Map<String, dynamic> json) =>
      _$FoodItemFromJson(json);

  /// Search aliases: the concrete foods an umbrella item covers, so
  /// "carrots" finds "Root vegetables".
  ///
  /// All three languages always, matching how the names are searched.
  /// Locale is a poor proxy for what someone types -- an English
  /// device gets "zanahoria" from a Spanish speaker, and loanwords
  /// and product names get typed in English everywhere.
  List<String> get searchTerms => [
    ...searchTermsEn,
    ...searchTermsJa,
    ...searchTermsEs,
  ];

  /// Localized display name with English fallback.
  String name(String locale) => switch (locale) {
    'ja' when nameJa.isNotEmpty => nameJa,
    'es' when nameEs.isNotEmpty => nameEs,
    _ => nameEn,
  };

  /// Localized introduction with English fallback; empty when it has none.
  String aboutText(String locale) => switch (locale) {
    'ja' when aboutJa.isNotEmpty => aboutJa,
    'es' when aboutEs.isNotEmpty => aboutEs,
    _ => about,
  };

  /// Localized calculation notes with English fallback.
  String notes(String locale) => switch (locale) {
    'ja' when calculationNotesJa.isNotEmpty => calculationNotesJa,
    'es' when calculationNotesEs.isNotEmpty => calculationNotesEs,
    _ => calculationNotes,
  };

  /// True when a raw grams entry is a trap for this item.
  ///
  /// Coffee, tea, matcha, cocoa and the spoonful items are consumed a
  /// few grams at a time against a large per-kg factor, so "250" typed
  /// into a grams field as if it were millilitres overstates by an
  /// order of magnitude. Those items open on a preset instead.
  bool get isPresetOnly => entryMode == 'preset_only';

  /// The preset the editor selects on open, or null when the dataset
  /// names none (or names one that no longer exists).
  ServingPreset? get defaultServing {
    for (final preset in servings) {
      if (preset.id == defaultServingId) return preset;
    }
    return null;
  }
}
