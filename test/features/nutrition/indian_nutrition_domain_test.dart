import 'package:fitkarma/features/nutrition/data/seed/indian_nutrition_seed_data.dart';
import 'package:fitkarma/features/nutrition/domain/models/food_item.dart';
import 'package:fitkarma/features/nutrition/domain/models/nutrition_portion.dart';
import 'package:fitkarma/features/nutrition/domain/models/nutrition_provenance.dart';
import 'package:fitkarma/features/nutrition/domain/models/recipe.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Core Indian Nutrition Domain (NUT-001)', () {
    test('computes deterministic serving nutrition with cooking yield multiplier', () {
      final roti = SeedIndianNutritionCatalog.items.firstWhere(
        (i) => i.id == 'seed_roti',
      );
      final portion = roti.defaultPortion!;
      expect(portion.unit, NutritionUnit.roti);
      expect(portion.baseGramsOrMl, 35);

      final serving = FoodServing(
        foodId: roti.id,
        portion: portion,
        count: 2,
        cookingState: CookingState.roasted,
        preparationMethod: PreparationMethod.tawaRoasted,
      );

      final macros = roti.computeNutritionForServing(serving);
      expect(macros.caloriesKcal, closeTo(184.8, 0.01));
      expect(macros.proteinGrams, closeTo(5.95, 0.01));
      expect(macros.carbsGrams, closeTo(36.4, 0.01));
      expect(macros.fatGrams, closeTo(1.54, 0.01));
    });

    test('computes IndianRecipe totals, per-serving, and consumed_percentage', () {
      final thali = SeedIndianNutritionCatalog.homemadeDalChawalThali;
      final total = thali.totalNutrition;
      // 150g dal (177) + 150g rice (195) + 70g roti (184.8) = 556.8 kcal
      expect(total.caloriesKcal, closeTo(556.8, 0.1));
      expect(thali.nutritionPerServing.caloriesKcal, closeTo(556.8, 0.1));

      final halfPortion = thali.nutritionForConsumedPercentage(50.0);
      expect(halfPortion.caloriesKcal, closeTo(278.4, 0.1));
    });

    test('round-trips FoodItem and IndianRecipe JSON serialization', () {
      final dosa = SeedIndianNutritionCatalog.items.firstWhere(
        (i) => i.id == 'seed_dosa',
      );
      final decodedFood = FoodItem.fromJson(dosa.toJson());
      expect(decodedFood.id, dosa.id);
      expect(decodedFood.name, dosa.name);
      expect(decodedFood.nutritionPer100g, dosa.nutritionPer100g);
      expect(decodedFood.portions.length, dosa.portions.length);
      expect(decodedFood.provenance.isSeedData, isTrue);

      final thali = SeedIndianNutritionCatalog.homemadeDalChawalThali;
      final decodedRecipe = IndianRecipe.fromJson(thali.toJson());
      expect(decodedRecipe.id, thali.id);
      expect(decodedRecipe.ingredients.length, 3);
      expect(
        decodedRecipe.totalNutrition.caloriesKcal,
        closeTo(thali.totalNutrition.caloriesKcal, 0.01),
      );
    });

    test('marks all seed items and recipes clearly as non-authoritative seed data', () {
      final ids = SeedIndianNutritionCatalog.items.map((e) => e.id).toSet();
      expect(ids, containsAll([
        'seed_roti',
        'seed_paratha',
        'seed_rice',
        'seed_dal',
        'seed_rajma',
        'seed_chole',
        'seed_sabzi',
        'seed_poha',
        'seed_upma',
        'seed_idli',
        'seed_dosa',
        'seed_sambar',
        'seed_dhokla',
        'seed_pani_puri',
        'seed_gulab_jamun',
        'seed_paneer_butter_masala_rest',
      ]));

      for (final item in SeedIndianNutritionCatalog.items) {
        expect(item.provenance.isSeedData, isTrue);
        expect(item.provenance.origin, NutritionDataOrigin.seedMockData);
        expect(item.provenance.origin, isNot(NutritionDataOrigin.ifct));
        expect(item.confidence.level, ConfidenceLevel.low);
      }

      final thali = SeedIndianNutritionCatalog.homemadeDalChawalThali;
      expect(thali.provenance.isSeedData, isTrue);
      expect(thali.provenance.origin, NutritionDataOrigin.seedMockData);
    });
  });
}
