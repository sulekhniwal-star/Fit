import 'package:fitkarma/features/nutrition/domain/models/nutrition_portion.dart';
import 'package:fitkarma/features/nutrition/domain/models/nutrition_provenance.dart';
import 'package:fitkarma/features/nutrition/domain/models/nutrition_values.dart';

/// Ingredient within a structured Indian recipe (`recipe_ingredients`).
class RecipeIngredient {
  final String id;
  final String foodItemId;
  final String foodName;
  final double quantity;
  final NutritionUnit unit;
  final double baseGramsOrMl;
  final CookingState cookingState;
  final PreparationMethod preparationMethod;
  final NutritionValues nutritionPer100g;

  const RecipeIngredient({
    required this.id,
    required this.foodItemId,
    required this.foodName,
    required this.quantity,
    required this.unit,
    required this.baseGramsOrMl,
    this.cookingState = CookingState.raw,
    this.preparationMethod = PreparationMethod.homemade,
    required this.nutritionPer100g,
  });

  NutritionValues computeNutrition() {
    return nutritionPer100g.scale(baseGramsOrMl / 100.0);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'food_item_id': foodItemId,
    'food_name': foodName,
    'quantity': quantity,
    'unit': unit.name,
    'base_grams_or_ml': baseGramsOrMl,
    'cooking_state': cookingState.name,
    'preparation_method': preparationMethod.name,
    'nutrition_per_100g': nutritionPer100g.toJson(),
  };

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) {
    return RecipeIngredient(
      id: json['id'] as String,
      foodItemId: json['food_item_id'] as String,
      foodName: json['food_name'] as String,
      quantity: (json['quantity'] as num).toDouble(),
      unit: NutritionUnit.fromName(json['unit'] as String?),
      baseGramsOrMl: (json['base_grams_or_ml'] as num).toDouble(),
      cookingState: CookingState.fromName(json['cooking_state'] as String?),
      preparationMethod: PreparationMethod.fromName(
        json['preparation_method'] as String?,
      ),
      nutritionPer100g: NutritionValues.fromJson(
        json['nutrition_per_100g'] as Map<String, dynamic>,
      ),
    );
  }
}

/// Structured Indian recipe with per-serving and family-percentage scaling (`recipes`).
class IndianRecipe {
  final String id;
  final String name;
  final IndianFoodCategory category;
  final String? regionTag;
  final int servingsCount;
  final String servingLabel;
  final PreparationMethod preparationMethod;
  final List<RecipeIngredient> ingredients;
  final NutritionProvenance provenance;
  final NutritionConfidence confidence;

  const IndianRecipe({
    required this.id,
    required this.name,
    required this.category,
    this.regionTag,
    this.servingsCount = 1,
    this.servingLabel = '1 serving',
    this.preparationMethod = PreparationMethod.homemade,
    required this.ingredients,
    required this.provenance,
    required this.confidence,
  });

  NutritionValues get totalNutrition {
    return ingredients.fold<NutritionValues>(
      NutritionValues.zero,
      (sum, ing) => sum + ing.computeNutrition(),
    );
  }

  NutritionValues get nutritionPerServing {
    final divisor = servingsCount <= 0 ? 1 : servingsCount;
    return totalNutrition.scale(1.0 / divisor);
  }

  /// Supports `Family Recipe Log -> consumed_percentage -> user Food Log`.
  NutritionValues nutritionForConsumedPercentage(double percentage) {
    final clamped = percentage.clamp(0.0, 100.0);
    return totalNutrition.scale(clamped / 100.0);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category.name,
    if (regionTag != null) 'region_tag': regionTag,
    'servings_count': servingsCount,
    'serving_label': servingLabel,
    'preparation_method': preparationMethod.name,
    'ingredients': ingredients.map((i) => i.toJson()).toList(),
    'provenance': provenance.toJson(),
    'confidence': confidence.toJson(),
  };

  factory IndianRecipe.fromJson(Map<String, dynamic> json) {
    final ingRaw = (json['ingredients'] as List<dynamic>?) ?? const [];
    return IndianRecipe(
      id: json['id'] as String,
      name: json['name'] as String,
      category: IndianFoodCategory.fromName(json['category'] as String?),
      regionTag: json['region_tag'] as String?,
      servingsCount: (json['servings_count'] as num?)?.toInt() ?? 1,
      servingLabel: (json['serving_label'] as String?) ?? '1 serving',
      preparationMethod: PreparationMethod.fromName(
        json['preparation_method'] as String?,
      ),
      ingredients: ingRaw
          .map((e) => RecipeIngredient.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      provenance: NutritionProvenance.fromJson(
        json['provenance'] as Map<String, dynamic>,
      ),
      confidence: NutritionConfidence.fromJson(
        json['confidence'] as Map<String, dynamic>,
      ),
    );
  }
}
