/// Immutable macro & micro nutrition values (per 100g/100mL or per serving).
class NutritionValues {
  final double caloriesKcal;
  final double proteinGrams;
  final double carbsGrams;
  final double fatGrams;
  final double fiberGrams;
  final double? sugarGrams;
  final double? sodiumMg;

  const NutritionValues({
    required this.caloriesKcal,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
    this.fiberGrams = 0.0,
    this.sugarGrams,
    this.sodiumMg,
  });

  static const NutritionValues zero = NutritionValues(
    caloriesKcal: 0,
    proteinGrams: 0,
    carbsGrams: 0,
    fatGrams: 0,
    fiberGrams: 0,
  );

  NutritionValues scale(double factor) {
    return NutritionValues(
      caloriesKcal: _round(caloriesKcal * factor),
      proteinGrams: _round(proteinGrams * factor),
      carbsGrams: _round(carbsGrams * factor),
      fatGrams: _round(fatGrams * factor),
      fiberGrams: _round(fiberGrams * factor),
      sugarGrams: sugarGrams == null ? null : _round(sugarGrams! * factor),
      sodiumMg: sodiumMg == null ? null : _round(sodiumMg! * factor),
    );
  }

  NutritionValues operator +(NutritionValues other) {
    return NutritionValues(
      caloriesKcal: _round(caloriesKcal + other.caloriesKcal),
      proteinGrams: _round(proteinGrams + other.proteinGrams),
      carbsGrams: _round(carbsGrams + other.carbsGrams),
      fatGrams: _round(fatGrams + other.fatGrams),
      fiberGrams: _round(fiberGrams + other.fiberGrams),
      sugarGrams: (sugarGrams == null && other.sugarGrams == null)
          ? null
          : _round((sugarGrams ?? 0) + (other.sugarGrams ?? 0)),
      sodiumMg: (sodiumMg == null && other.sodiumMg == null)
          ? null
          : _round((sodiumMg ?? 0) + (other.sodiumMg ?? 0)),
    );
  }

  static double _round(double v) => double.parse(v.toStringAsFixed(2));

  Map<String, dynamic> toJson() => {
    'calories_kcal': caloriesKcal,
    'protein_grams': proteinGrams,
    'carbs_grams': carbsGrams,
    'fat_grams': fatGrams,
    'fiber_grams': fiberGrams,
    if (sugarGrams != null) 'sugar_grams': sugarGrams,
    if (sodiumMg != null) 'sodium_mg': sodiumMg,
  };

  factory NutritionValues.fromJson(Map<String, dynamic> json) {
    return NutritionValues(
      caloriesKcal: (json['calories_kcal'] as num).toDouble(),
      proteinGrams: (json['protein_grams'] as num).toDouble(),
      carbsGrams: (json['carbs_grams'] as num).toDouble(),
      fatGrams: (json['fat_grams'] as num).toDouble(),
      fiberGrams: (json['fiber_grams'] as num?)?.toDouble() ?? 0.0,
      sugarGrams: (json['sugar_grams'] as num?)?.toDouble(),
      sodiumMg: (json['sodium_mg'] as num?)?.toDouble(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NutritionValues &&
          runtimeType == other.runtimeType &&
          caloriesKcal == other.caloriesKcal &&
          proteinGrams == other.proteinGrams &&
          carbsGrams == other.carbsGrams &&
          fatGrams == other.fatGrams &&
          fiberGrams == other.fiberGrams &&
          sugarGrams == other.sugarGrams &&
          sodiumMg == other.sodiumMg;

  @override
  int get hashCode => Object.hash(
    caloriesKcal,
    proteinGrams,
    carbsGrams,
    fatGrams,
    fiberGrams,
    sugarGrams,
    sodiumMg,
  );
}
