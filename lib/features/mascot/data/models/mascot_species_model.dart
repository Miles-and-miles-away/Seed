import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:seed_app/core/utils/localized.dart';
import 'evolution_stage_model.dart';

part 'mascot_species_model.freezed.dart';
part 'mascot_species_model.g.dart';

/// The drawn sizes that each stage grows through, as shares of the full
/// size. The levels of a stage are split evenly between its sizes.
const List<List<double>> _growthSizes = [
  [0.7, 0.78, 0.86],
  [0.8, 0.87, 0.94],
  [0.92, 1],
];

/// Represents a mascot species definition.
///
/// This is the "template" for mascots. Each species has a name, description,
/// and a set of evolution stages. This data is stored in the `mascotSpecies`
/// Firestore collection and is read-only for users.
@freezed
abstract class MascotSpeciesModel with _$MascotSpeciesModel {
  const factory MascotSpeciesModel({
    /// Unique identifier for the species (e.g., "seed").
    required String id,

    /// English name of the species.
    required String nameEn,

    /// Japanese name of the species.
    required String nameJa,

    /// English description of the species.
    required String descriptionEn,

    /// Japanese description of the species.
    required String descriptionJa,

    /// The evolution stages for this species, ordered by level threshold.
    required List<EvolutionStageModel> evolutionStages,

    /// Spanish name of the species.
    @Default('') String nameEs,

    /// Spanish description of the species.
    @Default('') String descriptionEs,

    /// Availability: 'free', 'premium', or a number (points cost to unlock).
    @Default('free') String availability,
  }) = _MascotSpeciesModel;

  factory MascotSpeciesModel.fromJson(Map<String, dynamic> json) =>
      _$MascotSpeciesModelFromJson(json);
}

/// Extension to provide convenience methods on [MascotSpeciesModel].
extension MascotSpeciesModelX on MascotSpeciesModel {
  /// Gets the localized name based on the given locale.
  String name(String locale) =>
      localized(locale, en: nameEn, ja: nameJa, es: nameEs);

  /// Gets the localized description based on the given locale.
  String description(String locale) => localized(
    locale,
    en: descriptionEn,
    ja: descriptionJa,
    es: descriptionEs,
  );

  /// Gets the evolution stage for a given level.
  EvolutionStageModel getStageForLevel(int level) =>
      evolutionStages[getStageIndexForLevel(level) - 1];

  /// Gets the stage index (1-based) for a given level.
  int getStageIndexForLevel(int level) {
    var index = 1;
    for (var i = 0; i < evolutionStages.length; i++) {
      if (level >= evolutionStages[i].level) {
        index = i + 1;
      } else {
        break;
      }
    }
    return index;
  }

  /// Gets the drawn size at a given level, as a share of the full size.
  double getGrowthForLevel(int level) {
    final stage = getStageIndexForLevel(level);
    if (stage >= evolutionStages.length || stage > _growthSizes.length) {
      return 1;
    }
    final sizes = _growthSizes[stage - 1];
    final first = evolutionStages[stage - 1].level;
    final levels = evolutionStages[stage].level - first;
    return sizes[(level - first) * sizes.length ~/ levels];
  }

  /// Gets the next evolution stage, or null if at max.
  EvolutionStageModel? getNextStage(int currentLevel) {
    for (final stage in evolutionStages) {
      if (stage.level > currentLevel) {
        return stage;
      }
    }
    return null;
  }
}

/// Extension to provide convenience methods on [EvolutionStageModel].
extension EvolutionStageModelX on EvolutionStageModel {
  /// Gets the localized stage name based on the given locale.
  String name(String locale) =>
      localized(locale, en: nameEn, ja: nameJa, es: nameEs);
}
