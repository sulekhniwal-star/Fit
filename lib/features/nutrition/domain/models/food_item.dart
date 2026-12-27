import 'package:fitkarma/features/nutrition/domain/models/nutrition_portion.dart';
import 'package:fitkarma/features/nutrition/domain/models/nutrition_provenance.dart';
import 'package:fitkarma/features/nutrition/domain/models/nutrition_values.dart';

/// Core Indian nutrition food item entity (NUT-001).
class FoodItem {
  final String id;
  final String name;
  final Map<String, String> localNames;
  final IndianFoodCategory category;
  final String? regionTag;
  final NutritionValues nutritionPer100g;
  final NutritionUnit baseUnit;
  final CookingState defaultState;
  final PreparationMethod defaultPreparation;
  final List<FoodPortion> portions;
  final NutritionProvenance provenance;
  final NutritionConfidence confidence;
  final List<String> tags;

  const FoodItem({
    required this.id,
    required this.name,
    this.localNames = const {},
    required this.category,
    this.regionTag,
    required this.nutritionPer100g,
    this.baseUnit = NutritionUnit.grams,
    this.defaultState = CookingState.cooked,
    this.defaultPreparation = PreparationMethod.homemade,
    this.portions = const [],
    required this.provenance,
    required this.confidence,
    this.tags = const [],
  });

  FoodPortion? get defaultPortion {
    for (final p in portions) {
      if (p.isDefault) return p;
    }
    return portions.isEmpty ? null : portions.first;
  }

  /// Deterministically scales [nutritionPer100g] for the given [serving].
  NutritionValues computeNutritionForServing(FoodServing serving) {
    return nutritionPer100g.scale(serving.totalBaseGramsOrMl / 100.0);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'local_names': localNames,
    'category': category.name,
    if (regionTag != null) 'region_tag': regionTag,
    'nutrition_per_100g': nutritionPer100g.toJson(),
    'base_unit': baseUnit.name,
    'default_state': defaultState.name,
    'default_preparation': defaultPreparation.name,
    'portions': portions.map((p) => p.toJson()).toList(),
    'provenance': provenance.toJson(),
    'confidence': confidence.toJson(),
    'tags': tags,
  };

  factory FoodItem.fromJson(Map<String, dynamic> json) {
    final portionsRaw = (json['portions'] as List<dynamic>?) ?? const [];
    final tagsRaw = (json['tags'] as List<dynamic>?) ?? const [];
    return FoodItem(
      id: json['id'] as String,
      name: json['name'] as String,
      localNames: Map<String, String>.from(
        (json['local_names'] as Map<String, dynamic>?) ?? const {},
      ),
      category: IndianFoodCategory.fromName(json['category'] as String?),
      regionTag: json['region_tag'] as String?,
      nutritionPer100g: NutritionValues.fromJson(
        json['nutrition_per_100g'] as Map<String, dynamic>,
      ),
      baseUnit: NutritionUnit.fromName(json['base_unit'] as String?),
      defaultState: CookingState.fromName(json['default_state'] as String?),
      defaultPreparation: PreparationMethod.fromName(
        json['default_preparation'] as String?,
      ),
      portions: portionsRaw
          .map((e) => FoodPortion.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      provenance: NutritionProvenance.fromJson(
        json['provenance'] as Map<String, dynamic>,
      ),
      confidence: NutritionConfidence.fromJson(
        json['confidence'] as Map<String, dynamic>,
      ),
      tags: tagsRaw.map((e) => e.toString()).toList(growable: false),
    );
  }
}
