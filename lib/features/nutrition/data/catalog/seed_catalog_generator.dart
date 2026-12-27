import 'package:fitkarma/features/nutrition/data/seed/indian_nutrition_seed_data.dart';
import 'package:fitkarma/features/nutrition/domain/catalog/catalog_models.dart';
import 'package:fitkarma/features/nutrition/domain/models/nutrition_portion.dart';
import 'package:fitkarma/features/nutrition/domain/models/nutrition_values.dart';
import 'package:fitkarma/features/nutrition/domain/models/recipe.dart';

/// Generates a 500+ entry clearly-marked seed catalog bundle for local Drift
/// caching & testing until authoritative IFCT/licensed datasets are connected.
class SeedCatalogGenerator {
  const SeedCatalogGenerator._();

  static const List<String> _regions = [
    'North Indian',
    'South Indian',
    'West Indian',
    'East Indian',
    'Pan-Indian',
  ];

  static const List<({String label, IndianFoodCategory category, PreparationMethod prep, double yieldMultiplier})>
      _adaptations = [
    (
      label: 'Homemade',
      category: IndianFoodCategory.homemadeMeals,
      prep: PreparationMethod.homemade,
      yieldMultiplier: 1.0,
    ),
    (
      label: 'Street Style',
      category: IndianFoodCategory.streetFood,
      prep: PreparationMethod.streetStyle,
      yieldMultiplier: 1.1,
    ),
    (
      label: 'Festival Adaptation',
      category: IndianFoodCategory.sweetsAndFestival,
      prep: PreparationMethod.tadka,
      yieldMultiplier: 1.15,
    ),
    (
      label: 'Veg Protein-Optimized',
      category: IndianFoodCategory.dalsAndLegumes,
      prep: PreparationMethod.pressureCooked,
      yieldMultiplier: 1.25,
    ),
    (
      label: 'Regional Classic',
      category: IndianFoodCategory.regional,
      prep: PreparationMethod.steamed,
      yieldMultiplier: 1.0,
    ),
    (
      label: 'Restaurant Style',
      category: IndianFoodCategory.restaurantMeals,
      prep: PreparationMethod.restaurantStyle,
      yieldMultiplier: 1.2,
    ),
    (
      label: 'Tawa / Low-Oil',
      category: IndianFoodCategory.homemadeMeals,
      prep: PreparationMethod.tawaRoasted,
      yieldMultiplier: 0.95,
    ),
  ];

  static CatalogDeltaBundle buildInitial500PlusBundle({
    String version = '2026.12.seed-1',
  }) {
    final envelopes = <CatalogRecordEnvelope>[];

    // 1. Base seed food items
    for (final item in SeedIndianNutritionCatalog.items) {
      envelopes.add(
        CatalogRecordEnvelope.food(
          foodItem: item,
          sourceTier: CatalogSourceTier.seedMockData,
          attribution: item.provenance.sourceName,
          catalogVersion: version,
          reviewStatus: CatalogReviewStatus.seedPlaceholder,
        ),
      );
    }

    // 2. Base homemade thali recipe
    final baseThali = SeedIndianNutritionCatalog.homemadeDalChawalThali;
    envelopes.add(
      CatalogRecordEnvelope.recipe(
        recipe: baseThali,
        sourceTier: CatalogSourceTier.seedMockData,
        attribution: baseThali.provenance.sourceName,
        catalogVersion: version,
        reviewStatus: CatalogReviewStatus.seedPlaceholder,
      ),
    );

    // 3. Generate 500+ regional recipe & vegetarian protein-optimized adaptations
    // 16 base items * 5 regions * 7 adaptations = 560 recipes (all clearly marked seed).
    var recipeIndex = 0;
    for (final baseItem in SeedIndianNutritionCatalog.items) {
      final defaultPortion = baseItem.defaultPortion;
      final baseGrams = defaultPortion?.baseGramsOrMl ?? 100.0;
      final baseUnit = defaultPortion?.unit ?? NutritionUnit.serving;

      for (final region in _regions) {
        for (final adapt in _adaptations) {
          recipeIndex++;
          final recipeId = 'seed_rec_${recipeIndex.toString().padLeft(4, '0')}';
          final adjustedGrams =
              double.parse((baseGrams * adapt.yieldMultiplier).toStringAsFixed(1));

          final ingredients = <RecipeIngredient>[
            RecipeIngredient(
              id: '${recipeId}_ing_1',
              foodItemId: baseItem.id,
              foodName: baseItem.name,
              quantity: 1,
              unit: baseUnit,
              baseGramsOrMl: adjustedGrams,
              cookingState: baseItem.defaultState,
              preparationMethod: adapt.prep,
              nutritionPer100g: baseItem.nutritionPer100g,
            ),
            if (adapt.label == 'Veg Protein-Optimized')
              const RecipeIngredient(
                id: 'protein_boost',
                foodItemId: 'seed_dal',
                foodName: 'Sprouted Moong / Paneer Boost (Seed)',
                quantity: 1,
                unit: NutritionUnit.katori,
                baseGramsOrMl: 75,
                cookingState: CookingState.cooked,
                preparationMethod: PreparationMethod.steamed,
                nutritionPer100g: NutritionValues(
                  caloriesKcal: 120,
                  proteinGrams: 11.0,
                  carbsGrams: 12.0,
                  fatGrams: 2.5,
                  fiberGrams: 3.5,
                ),
              ),
          ];

          final recipe = IndianRecipe(
            id: recipeId,
            name: '$region ${baseItem.name} (${adapt.label})',
            category: adapt.category,
            regionTag: region,
            servingsCount: 1,
            servingLabel: defaultPortion?.label ?? '1 serving',
            preparationMethod: adapt.prep,
            ingredients: ingredients,
            provenance: SeedIndianNutritionCatalog.seedProvenance,
            confidence: SeedIndianNutritionCatalog.seedConfidence,
          );

          envelopes.add(
            CatalogRecordEnvelope.recipe(
              recipe: recipe,
              sourceTier: CatalogSourceTier.seedMockData,
              attribution: SeedIndianNutritionCatalog.seedProvenance.sourceName,
              catalogVersion: version,
              reviewStatus: CatalogReviewStatus.seedPlaceholder,
            ),
          );
        }
      }
    }

    return CatalogDeltaBundle(
      version: version,
      upserts: envelopes,
    );
  }
}
