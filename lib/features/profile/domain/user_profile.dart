/// Biological sex used strictly where required by physiological calculations
/// (e.g., BMR / TDEE estimation).
enum BiologicalSex {
  female,
  male,
  other,
  preferNotToSay;

  static BiologicalSex fromName(String? value) {
    return BiologicalSex.values.firstWhere(
      (e) => e.name == value,
      orElse: () => BiologicalSex.preferNotToSay,
    );
  }
}

enum FitnessGoal {
  fatLoss,
  muscleGain,
  maintenance,
  metabolicHealth,
  endurance,
  flexibility;

  static FitnessGoal? tryParse(String? value) {
    for (final goal in FitnessGoal.values) {
      if (goal.name == value) return goal;
    }
    return null;
  }
}

enum ActivityLevel {
  sedentary,
  lightlyActive,
  moderatelyActive,
  veryActive,
  athlete;

  static ActivityLevel fromName(String? value) {
    return ActivityLevel.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ActivityLevel.moderatelyActive,
    );
  }
}

enum DietaryIdentity {
  vegetarian,
  eggetarian,
  nonVegetarian,
  vegan,
  jain,
  pescatarian;

  static DietaryIdentity fromName(String? value) {
    return DietaryIdentity.values.firstWhere(
      (e) => e.name == value,
      orElse: () => DietaryIdentity.vegetarian,
    );
  }
}

/// Optional Ayurveda/Dosha lifestyle preference (non-medical wellness personalization).
enum DoshaPreference {
  vata,
  pitta,
  kapha,
  balanced;

  static DoshaPreference? tryParse(String? value) {
    for (final d in DoshaPreference.values) {
      if (d.name == value) return d;
    }
    return null;
  }
}

class NutritionPreferences {
  final int? calorieTargetKcal;
  final double? proteinTargetG;
  final double? carbsTargetG;
  final double? fatTargetG;
  final bool fastingEnabled;
  final List<String> allergies;
  final List<String> avoidedIngredients;

  const NutritionPreferences({
    this.calorieTargetKcal,
    this.proteinTargetG,
    this.carbsTargetG,
    this.fatTargetG,
    this.fastingEnabled = false,
    this.allergies = const [],
    this.avoidedIngredients = const [],
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NutritionPreferences &&
          runtimeType == other.runtimeType &&
          calorieTargetKcal == other.calorieTargetKcal &&
          proteinTargetG == other.proteinTargetG &&
          carbsTargetG == other.carbsTargetG &&
          fatTargetG == other.fatTargetG &&
          fastingEnabled == other.fastingEnabled &&
          _listEquals(allergies, other.allergies) &&
          _listEquals(avoidedIngredients, other.avoidedIngredients);

  @override
  int get hashCode => Object.hash(
    calorieTargetKcal,
    proteinTargetG,
    carbsTargetG,
    fatTargetG,
    fastingEnabled,
    Object.hashAll(allergies),
    Object.hashAll(avoidedIngredients),
  );
}

class NotificationPreferences {
  final bool mealReminders;
  final bool hydrationReminders;
  final bool workoutReminders;
  final bool medicationReminders;
  final bool weeklySummary;
  final int? quietHoursStartHour;
  final int? quietHoursEndHour;

  const NotificationPreferences({
    this.mealReminders = true,
    this.hydrationReminders = true,
    this.workoutReminders = true,
    this.medicationReminders = false,
    this.weeklySummary = true,
    this.quietHoursStartHour,
    this.quietHoursEndHour,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NotificationPreferences &&
          runtimeType == other.runtimeType &&
          mealReminders == other.mealReminders &&
          hydrationReminders == other.hydrationReminders &&
          workoutReminders == other.workoutReminders &&
          medicationReminders == other.medicationReminders &&
          weeklySummary == other.weeklySummary &&
          quietHoursStartHour == other.quietHoursStartHour &&
          quietHoursEndHour == other.quietHoursEndHour;

  @override
  int get hashCode => Object.hash(
    mealReminders,
    hydrationReminders,
    workoutReminders,
    medicationReminders,
    weeklySummary,
    quietHoursStartHour,
    quietHoursEndHour,
  );
}

/// Canonical FitKarma user profile domain entity.
///
/// Pure Dart with zero UI or persistence SDK dependencies.
class UserProfile {
  final String userId;
  final String? displayName;
  final int ageYears;
  final BiologicalSex sex;
  final double heightCm;
  final double weightKg;
  final List<FitnessGoal> goals;
  final ActivityLevel activityLevel;
  final NutritionPreferences nutritionPreferences;
  final String languageCode;
  final DietaryIdentity dietaryIdentity;
  final NotificationPreferences notificationPreferences;
  final DoshaPreference? doshaPreference;
  final bool healthSyncEnabled;
  final DateTime? consentAcceptedAt;
  final DateTime updatedAt;
  final bool isSynced;

  const UserProfile({
    required this.userId,
    this.displayName,
    required this.ageYears,
    required this.sex,
    required this.heightCm,
    required this.weightKg,
    required this.goals,
    required this.activityLevel,
    this.nutritionPreferences = const NutritionPreferences(),
    this.languageCode = 'en',
    this.dietaryIdentity = DietaryIdentity.vegetarian,
    this.notificationPreferences = const NotificationPreferences(),
    this.doshaPreference,
    this.healthSyncEnabled = false,
    this.consentAcceptedAt,
    required this.updatedAt,
    this.isSynced = false,
  });

  UserProfile copyWith({
    String? userId,
    String? displayName,
    int? ageYears,
    BiologicalSex? sex,
    double? heightCm,
    double? weightKg,
    List<FitnessGoal>? goals,
    ActivityLevel? activityLevel,
    NutritionPreferences? nutritionPreferences,
    String? languageCode,
    DietaryIdentity? dietaryIdentity,
    NotificationPreferences? notificationPreferences,
    DoshaPreference? doshaPreference,
    bool clearDoshaPreference = false,
    bool? healthSyncEnabled,
    DateTime? consentAcceptedAt,
    DateTime? updatedAt,
    bool? isSynced,
  }) {
    return UserProfile(
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      ageYears: ageYears ?? this.ageYears,
      sex: sex ?? this.sex,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      goals: goals ?? this.goals,
      activityLevel: activityLevel ?? this.activityLevel,
      nutritionPreferences: nutritionPreferences ?? this.nutritionPreferences,
      languageCode: languageCode ?? this.languageCode,
      dietaryIdentity: dietaryIdentity ?? this.dietaryIdentity,
      notificationPreferences:
          notificationPreferences ?? this.notificationPreferences,
      doshaPreference: clearDoshaPreference
          ? null
          : (doshaPreference ?? this.doshaPreference),
      healthSyncEnabled: healthSyncEnabled ?? this.healthSyncEnabled,
      consentAcceptedAt: consentAcceptedAt ?? this.consentAcceptedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isSynced: isSynced ?? this.isSynced,
    );
  }

  /// Returns non-sensitive metadata safe for diagnostic logging.
  /// Never includes biometrics (age, sex, height, weight), allergies, or names.
  Map<String, dynamic> toSanitizedDiagnosticMap() {
    return {
      'hasUserId': userId.isNotEmpty,
      'languageCode': languageCode,
      'goalsCount': goals.length,
      'isSynced': isSynced,
      'updatedAt': updatedAt.toUtc().toIso8601String(),
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserProfile &&
          runtimeType == other.runtimeType &&
          userId == other.userId &&
          displayName == other.displayName &&
          ageYears == other.ageYears &&
          sex == other.sex &&
          heightCm == other.heightCm &&
          weightKg == other.weightKg &&
          _listEquals(goals, other.goals) &&
          activityLevel == other.activityLevel &&
          nutritionPreferences == other.nutritionPreferences &&
          languageCode == other.languageCode &&
          dietaryIdentity == other.dietaryIdentity &&
          notificationPreferences == other.notificationPreferences &&
          updatedAt == other.updatedAt &&
          isSynced == other.isSynced;

  @override
  int get hashCode => Object.hash(
    userId,
    displayName,
    ageYears,
    sex,
    heightCm,
    weightKg,
    Object.hashAll(goals),
    activityLevel,
    nutritionPreferences,
    languageCode,
    dietaryIdentity,
    notificationPreferences,
    updatedAt,
    isSynced,
  );
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
