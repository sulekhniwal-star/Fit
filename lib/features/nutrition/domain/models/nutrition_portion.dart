import 'package:fitkarma/features/nutrition/domain/models/nutrition_provenance.dart';

enum NutritionUnit {
  grams('g'),
  milliliters('mL'),
  katori('katori'),
  bowl('bowl'),
  piece('piece'),
  roti('roti'),
  cup('cup'),
  tablespoon('tbsp'),
  teaspoon('tsp'),
  plate('plate'),
  serving('serving');

  final String symbol;

  const NutritionUnit(this.symbol);

  bool get isWeightOrVolume => this == grams || this == milliliters;

  static NutritionUnit fromName(String? value) {
    return NutritionUnit.values.firstWhere(
      (e) => e.name == value || e.symbol == value,
      orElse: () => NutritionUnit.serving,
    );
  }
}

enum CookingState {
  raw,
  cooked,
  roasted,
  steamed,
  fried,
  fermented,
  unspecified;

  static CookingState fromName(String? value) {
    return CookingState.values.firstWhere(
      (e) => e.name == value,
      orElse: () => CookingState.unspecified,
    );
  }
}

enum PreparationMethod {
  boiled,
  pressureCooked,
  tawaRoasted,
  tandoor,
  deepFried,
  shallowFried,
  steamed,
  tadka,
  baked,
  rawPrep,
  restaurantStyle,
  homemade,
  streetStyle,
  unspecified;

  static PreparationMethod fromName(String? value) {
    return PreparationMethod.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PreparationMethod.unspecified,
    );
  }
}

enum IndianFoodCategory {
  breads,
  riceAndGrains,
  dalsAndLegumes,
  sabziAndCurries,
  breakfast,
  regional,
  streetFood,
  sweetsAndFestival,
  restaurantMeals,
  homemadeMeals,
  beverages,
  dairy;

  static IndianFoodCategory fromName(String? value) {
    return IndianFoodCategory.values.firstWhere(
      (e) => e.name == value,
      orElse: () => IndianFoodCategory.homemadeMeals,
    );
  }
}

/// Canonical portion unit mapping for Indian household & standard measures.
class FoodPortion {
  final String id;
  final String foodId;
  final NutritionUnit unit;
  final String label;
  final double quantity;
  final double baseGramsOrMl;
  final NutritionConfidence confidence;
  final bool isDefault;

  const FoodPortion({
    required this.id,
    required this.foodId,
    required this.unit,
    required this.label,
    this.quantity = 1.0,
    required this.baseGramsOrMl,
    required this.confidence,
    this.isDefault = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'food_id': foodId,
    'unit': unit.name,
    'label': label,
    'quantity': quantity,
    'base_grams_or_ml': baseGramsOrMl,
    'confidence': confidence.toJson(),
    'is_default': isDefault,
  };

  factory FoodPortion.fromJson(Map<String, dynamic> json) {
    return FoodPortion(
      id: json['id'] as String,
      foodId: json['food_id'] as String,
      unit: NutritionUnit.fromName(json['unit'] as String?),
      label: json['label'] as String,
      quantity: (json['quantity'] as num?)?.toDouble() ?? 1.0,
      baseGramsOrMl: (json['base_grams_or_ml'] as num).toDouble(),
      confidence: NutritionConfidence.fromJson(
        json['confidence'] as Map<String, dynamic>,
      ),
      isDefault: (json['is_default'] as bool?) ?? false,
    );
  }
}

/// Selected serving with cooking state, preparation method, and yield multiplier.
class FoodServing {
  final String foodId;
  final FoodPortion portion;
  final double count;
  final CookingState cookingState;
  final PreparationMethod preparationMethod;
  final double cookingYieldMultiplier;

  const FoodServing({
    required this.foodId,
    required this.portion,
    this.count = 1.0,
    this.cookingState = CookingState.cooked,
    this.preparationMethod = PreparationMethod.homemade,
    this.cookingYieldMultiplier = 1.0,
  });

  double get totalBaseGramsOrMl =>
      portion.baseGramsOrMl * count * cookingYieldMultiplier;

  Map<String, dynamic> toJson() => {
    'food_id': foodId,
    'portion': portion.toJson(),
    'count': count,
    'cooking_state': cookingState.name,
    'preparation_method': preparationMethod.name,
    'cooking_yield_multiplier': cookingYieldMultiplier,
  };

  factory FoodServing.fromJson(Map<String, dynamic> json) {
    return FoodServing(
      foodId: json['food_id'] as String,
      portion: FoodPortion.fromJson(json['portion'] as Map<String, dynamic>),
      count: (json['count'] as num?)?.toDouble() ?? 1.0,
      cookingState: CookingState.fromName(json['cooking_state'] as String?),
      preparationMethod: PreparationMethod.fromName(
        json['preparation_method'] as String?,
      ),
      cookingYieldMultiplier:
          (json['cooking_yield_multiplier'] as num?)?.toDouble() ?? 1.0,
    );
  }
}
