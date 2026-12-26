import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/helpers.dart';
import 'package:seed_app/features/actions/domain/enums/action_category.dart';
import 'package:seed_app/features/actions/presentation/providers/actions_providers.dart';
import 'package:seed_app/features/actions/presentation/utils/handle_action_tap.dart';
import 'package:seed_app/features/food/data/models/food_item_model.dart';
import 'package:seed_app/features/food/data/models/meal_ingredient_model.dart';
import 'package:seed_app/features/food/domain/services/food_calculator.dart';
import 'package:seed_app/features/food/presentation/providers/food_choice_providers.dart';
import 'package:seed_app/features/food/presentation/providers/food_providers.dart';
import 'package:seed_app/features/food/presentation/screens/food_methodology_screen.dart';
import 'package:seed_app/features/food/presentation/widgets/food_display.dart';
import 'package:seed_app/features/food/presentation/widgets/food_item_picker.dart';
import 'package:seed_app/features/food/presentation/widgets/food_science_sheet.dart';
import 'package:seed_app/features/food/presentation/widgets/ingredient_editor_sheet.dart';
import 'package:seed_app/features/progress/domain/entities/impact_equivalency.dart';
import 'package:seed_app/features/progress/domain/services/impact_equivalencies.dart';
import 'package:seed_app/features/progress/presentation/providers/progress_providers.dart';
import 'package:seed_app/shared/domain/carbon_comparison.dart';
import 'package:seed_app/shared/providers/analytics_providers.dart';
import 'package:seed_app/shared/widgets/bank_and_report.dart';
import 'package:seed_app/shared/widgets/explainer_dialog.dart';
import 'package:seed_app/shared/widgets/widgets.dart';

/// Side-by-side meal comparison (Phase 8.8/8.9).
///
/// Mirrors the transport calculator: two option columns built at once
/// and totalled live, with the delta, its equivalency and the banking
/// action folded in underneath. Simpler -- no occupancy, no cities.
///
/// The calculator itself awards nothing; only the explicit "I chose X"
/// action banks anything (No Fake Points, Phase 8 plan).
class FoodCalculatorScreen extends ConsumerStatefulWidget {
  const FoodCalculatorScreen({super.key});

  @override
  ConsumerState<FoodCalculatorScreen> createState() =>
      _FoodCalculatorScreenState();
}

class _FoodCalculatorScreenState extends ConsumerState<FoodCalculatorScreen> {
  @override
  void initState() {
    super.initState();
    ref.read(analyticsServiceProvider).logFoodCalculatorOpened();
  }

  /// Opens the quantity editor for a new ingredient, or for [edit]'s
  /// entry when given. A null [option] means the sheet asks which
  /// column to add to.
  Future<void> _openEditor(
    FoodItem item,
    int? option, {
    ({int index, MealIngredient existing})? edit,
  }) async {
    final result = await IngredientEditorSheet.show(
      context,
      item: item,
      initialIngredient: edit?.existing,
      fixedOption: option,
    );
    if (result == null || !mounted) return;
    final notifier = ref.read(mealOptionsProvider.notifier);
    if (edit == null) {
      notifier.addIngredient(result.option, result.ingredient);
    } else {
      notifier.updateIngredient(result.option, edit.index, result.ingredient);
    }
  }

  /// Opens the picker for [option]'s column. The column is known from
  /// the button that was tapped, so the editor does not ask again.
  Future<void> _browseAll(List<FoodItem> items, int option) async {
    final locale = Localizations.localeOf(context).languageCode;
    final item = await showModalBottomSheet<FoodItem>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: sheetShape,
      builder: (sheetContext) => SafeArea(
        // Bounded so the picker's own lazy list does the scrolling.
        // Leaves the keyboard room: the search field is the first
        // thing most users reach for.
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.8,
            ),
            child: FoodItemPicker(
              items: items,
              recentIds: ref.read(recentFoodItemIdsProvider),
              onSelected: (item) => Navigator.pop(sheetContext, item),
              onInfo: (item) => showFoodScienceSheet(
                sheetContext,
                item: item,
                languageCode: locale,
              ),
            ),
          ),
        ),
      ),
    );
    if (item == null || !mounted) return;
    ref.read(recentFoodItemIdsProvider.notifier).record(item.id);
    await _openEditor(item, option);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final itemsAsync = ref.watch(foodItemsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.foodCalculatorTitle),
        actions: [
          methodologyAction(
            context,
            tooltip: l10n.foodMethodologyTitle,
            builder: (_) => const FoodMethodologyScreen(),
          ),
        ],
      ),
      body: itemsAsync.when(
        data: _buildBody,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: ErrorDisplay()),
      ),
    );
  }

  Widget _buildBody(List<FoodItem> items) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final itemsById = FoodCalculator.byId(items);
    final options = ref.watch(mealOptionsProvider);
    final totals = [
      for (final ingredients in options)
        FoodCalculator.mealCo2eGrams(itemsById, ingredients),
    ];
    final summary = options.every((i) => i.any((x) => x.grams > 0))
        ? compareTotals(totals)
        : null;
    // Marking a column "best" is a verdict in its own right, so it
    // answers to the same gate as the headline copy.
    final check = summary == null
        ? null
        : FoodCalculator.checkVerdict(summary, itemsById, options);
    final showVerdict = check?.block == VerdictBlock.none;

    return ComparisonScaffold(
      accentColor: ActionCategory.food.color,
      totals: totals,
      entries: [
        for (var option = 0; option < optionCount; option++)
          [
            for (var i = 0; i < options[option].length; i++)
              _ingredientCard(
                l10n,
                locale,
                itemsById,
                option,
                i,
                options[option][i],
              ),
          ],
      ],
      emptyHint: l10n.foodColumnEmptyHint,
      addLabel: l10n.foodAddIngredient,
      onAdd: (option) => _browseAll(items, option),
      bestIndex: showVerdict ? summary?.bestIndex : null,
      result: _buildResult(l10n, locale, itemsById, options, summary, check),
    );
  }

  Widget _ingredientCard(
    AppLocalizations l10n,
    String locale,
    Map<String, FoodItem> itemsById,
    int option,
    int index,
    MealIngredient ingredient,
  ) {
    final item = itemsById[ingredient.itemId]!;
    return OptionEntryCard(
      accentColor: ActionCategory.food.color,
      icon: foodGroupIcon(item.group),
      name: item.name(locale),
      detail: l10n.foodGramsValue(
        formatDecimal(ingredient.grams, locale, maxDigits: 0),
      ),
      grams: FoodCalculator.ingredientCo2eGrams(item, ingredient),
      removeTooltip: l10n.calculatorRemoveEntry,
      onTap: () =>
          _openEditor(item, option, edit: (index: index, existing: ingredient)),
      onRemove: () => ref
          .read(mealOptionsProvider.notifier)
          .removeIngredient(option, index),
    );
  }

  /// The delta, its equivalency and the banking action -- everything
  /// the old comparison screen carried.
  Widget _buildResult(
    AppLocalizations l10n,
    String locale,
    Map<String, FoodItem> itemsById,
    List<List<MealIngredient>> options,
    ComparisonSummary? summary,
    VerdictCheck? check,
  ) {
    if (summary == null || check == null) {
      return CalculatorHint(l10n.calculatorNeedBothOptions);
    }
    // Below the bar there is no winner to name and nothing honest to
    // bank -- but the user is owed the reason, not just a refusal, so
    // the explanation is one tap away rather than buried in the
    // methodology page.
    if (check.block != VerdictBlock.none) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CalculatorHint(switch (check.block) {
            VerdictBlock.tooClose => l10n.foodComparisonTooClose,
            VerdictBlock.chocolatePair => l10n.foodVerdictChocolatePairTitle,
            _ => l10n.foodVerdictBlockedTitle,
          }),
          TextButton(
            onPressed: () => _explainNoVerdict(l10n, locale, check),
            child: Text(l10n.foodVerdictWhyCta),
          ),
        ],
      );
    }
    // On screen the options are the column names; naming a single
    // ingredient read as an arbitrary pick from the list. The banked
    // action still gets the full meal description.
    final bestLabel = optionLabel(l10n, summary.bestIndex);
    final worstLabel = optionLabel(l10n, summary.worstIndex);
    final carKm = ref
        .watch(impactEquivalenciesDataProvider)
        .whenOrNull(
          data: (metadata) => computeImpactEquivalencies(
            summary.deltaGrams.round(),
            metadata,
          ).where((e) => e.type == EquivalencyType.carKm).firstOrNull?.value,
        );
    final busy = ref.watch(foodChoiceLoggerProvider).isLoading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ComparisonDeltaCard(
          accentColor: ActionCategory.food.color,
          headline: l10n.foodComparisonDelta(
            bestLabel,
            formatCO2Compact(summary.deltaGrams.round(), l10n.localeName),
            worstLabel,
            summary.deltaPercent.round(),
          ),
          equivalencyText: (carKm != null && carKm >= 1)
              ? l10n.foodComparisonCarKmEquiv(carKm.round())
              : null,
        ),
        const SizedBox(height: spacingSm),
        FilledButton.icon(
          onPressed: busy
              ? null
              : () => _logChoice(
                  l10n,
                  mealSummaryLabel(
                    options[summary.bestIndex],
                    itemsById,
                    locale,
                  ),
                  mealSummaryLabel(
                    options[summary.worstIndex],
                    itemsById,
                    locale,
                  ),
                  summary.deltaGrams,
                  [for (final e in options[summary.bestIndex]) e.itemId],
                  [for (final e in options[summary.worstIndex]) e.itemId],
                ),
          icon: const Icon(Icons.eco),
          label: Text(l10n.foodLogChoiceCta(bestLabel)),
        ),
      ],
    );
  }

  /// Explains why the comparison declined to name a winner.
  ///
  /// Six different reasons, and they are not interchangeable: two
  /// close meals, two incompatible sources, one ingredient whose own
  /// evidence is too wide to rank on (or whose midpoint is below zero),
  /// a gap that rests on items sharing a derivation, a winner that
  /// swaps when that derivation is held to one value, or milk chocolate
  /// against dark chocolate.
  void _explainNoVerdict(
    AppLocalizations l10n,
    String locale,
    VerdictCheck check,
  ) {
    final percent = check.requiredPercent.round();
    final body = switch (check.block) {
      VerdictBlock.crossSource => l10n.foodVerdictCrossSource(percent),
      VerdictBlock.tiedBasis => l10n.foodVerdictTiedBasis(percent),
      VerdictBlock.tiedBasisFlips => l10n.foodVerdictTiedBasisFlips,
      VerdictBlock.chocolatePair => l10n.foodVerdictChocolatePair,
      VerdictBlock.uncertainItem
          when (check.item?.medianKgCo2ePerKg ?? 1) <= 0 =>
        l10n.foodVerdictMidpointBelowZero(check.item!.name(locale)),
      VerdictBlock.uncertainItem => l10n.foodVerdictUncertainItem(
        check.item?.name(locale) ?? '',
        switch (check.item?.statisticRatio) {
          final ratio? => formatDecimal(
            ratio,
            l10n.localeName,
            minDigits: 1,
            maxDigits: 1,
          ),
          null => '',
        },
        percent,
      ),
      _ => l10n.foodVerdictTooClose(percent),
    };
    showExplainerDialog(
      context,
      title: check.block == VerdictBlock.chocolatePair
          ? l10n.foodVerdictChocolatePairTitle
          : l10n.foodVerdictBlockedTitle,
      body: body,
    );
  }

  /// Banks the avoided emissions (worse meal minus the one eaten) as a
  /// real food action (8.12), then clears both columns.
  Future<void> _logChoice(
    AppLocalizations l10n,
    String chosenLabel,
    String baselineLabel,
    double deltaGrams,
    List<String> chosenIds,
    List<String> baselineIds,
  ) => bankAndReport(
    context,
    log: () => ref
        .read(foodChoiceLoggerProvider.notifier)
        .logChoice(
          name: l10n.foodCustomActionName(chosenLabel, baselineLabel),
          co2Grams: deltaGrams.round(),
          chosenIds: chosenIds,
          baselineIds: baselineIds,
        ),
    successMessage: () => withLogNews(
      l10n,
      l10n.foodChoiceLoggedMessage(
        formatCO2Compact(deltaGrams.round(), l10n.localeName),
        choicePoints(deltaGrams.round()),
      ),
      ref.read(actionLogProvider).value,
    ),
    onSuccess: () {
      final result = ref.read(actionLogProvider).value;
      if (result != null) {
        unawaited(reportLogNews(context, ref, result, alwaysCheer: true));
      }
      ref.read(mealOptionsProvider.notifier).clear();
    },
  );
}
