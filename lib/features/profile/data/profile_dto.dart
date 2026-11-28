import 'package:fitkarma/features/profile/domain/user_profile.dart';

/// Maps [UserProfile] to and from the `public.profiles` Supabase schema.
class ProfileDto {
  const ProfileDto._();

  static Map<String, dynamic> toRow(UserProfile profile) {
    return {
      'user_id': profile.userId,
      'display_name': profile.displayName,
      'locale': profile.languageCode,
      'metadata': {
        'age_years': profile.ageYears,
        'sex': profile.sex.name,
        'height_cm': profile.heightCm,
        'weight_kg': profile.weightKg,
        'goals': profile.goals.map((g) => g.name).toList(growable: false),
        'activity_level': profile.activityLevel.name,
        'dietary_identity': profile.dietaryIdentity.name,
        if (profile.doshaPreference != null)
          'dosha_preference': profile.doshaPreference!.name,
        'health_sync_enabled': profile.healthSyncEnabled,
        if (profile.consentAcceptedAt != null)
          'consent_accepted_at':
              profile.consentAcceptedAt!.toUtc().toIso8601String(),
        'nutrition_preferences': {
          'calorie_target_kcal': profile.nutritionPreferences.calorieTargetKcal,
          'protein_target_g': profile.nutritionPreferences.proteinTargetG,
          'carbs_target_g': profile.nutritionPreferences.carbsTargetG,
          'fat_target_g': profile.nutritionPreferences.fatTargetG,
          'fasting_enabled': profile.nutritionPreferences.fastingEnabled,
          'allergies': profile.nutritionPreferences.allergies,
          'avoided_ingredients':
              profile.nutritionPreferences.avoidedIngredients,
        },
        'notification_preferences': {
          'meal_reminders': profile.notificationPreferences.mealReminders,
          'hydration_reminders':
              profile.notificationPreferences.hydrationReminders,
          'workout_reminders': profile.notificationPreferences.workoutReminders,
          'medication_reminders':
              profile.notificationPreferences.medicationReminders,
          'weekly_summary': profile.notificationPreferences.weeklySummary,
          'quiet_hours_start_hour':
              profile.notificationPreferences.quietHoursStartHour,
          'quiet_hours_end_hour':
              profile.notificationPreferences.quietHoursEndHour,
        },
      },
      'updated_at': profile.updatedAt.toUtc().toIso8601String(),
    };
  }

  static UserProfile fromRow(
    Map<String, dynamic> row, {
    bool isSynced = true,
  }) {
    final metadata = _asMap(row['metadata']);
    final np = _asMap(metadata['nutrition_preferences']);
    final notif = _asMap(metadata['notification_preferences']);

    final rawGoals = metadata['goals'];
    final goals = rawGoals is List
        ? rawGoals
              .whereType<String>()
              .map(FitnessGoal.tryParse)
              .whereType<FitnessGoal>()
              .toList(growable: false)
        : const <FitnessGoal>[];

    final updatedRaw = row['updated_at'] as String?;
    final updatedAt = updatedRaw != null
        ? (DateTime.tryParse(updatedRaw)?.toUtc() ?? DateTime.now().toUtc())
        : DateTime.now().toUtc();

    return UserProfile(
      userId: (row['user_id'] as String?) ?? '',
      displayName: row['display_name'] as String?,
      ageYears: (metadata['age_years'] as num?)?.toInt() ?? 25,
      sex: BiologicalSex.fromName(metadata['sex'] as String?),
      heightCm: (metadata['height_cm'] as num?)?.toDouble() ?? 165.0,
      weightKg: (metadata['weight_kg'] as num?)?.toDouble() ?? 65.0,
      goals: goals.isEmpty ? const [FitnessGoal.maintenance] : goals,
      activityLevel: ActivityLevel.fromName(
        metadata['activity_level'] as String?,
      ),
      languageCode: (row['locale'] as String?) ?? 'en',
      dietaryIdentity: DietaryIdentity.fromName(
        metadata['dietary_identity'] as String?,
      ),
      doshaPreference: DoshaPreference.tryParse(
        metadata['dosha_preference'] as String?,
      ),
      healthSyncEnabled: (metadata['health_sync_enabled'] as bool?) ?? false,
      consentAcceptedAt: metadata['consent_accepted_at'] is String
          ? DateTime.tryParse(metadata['consent_accepted_at'] as String)?.toUtc()
          : null,
      nutritionPreferences: NutritionPreferences(
        calorieTargetKcal: (np['calorie_target_kcal'] as num?)?.toInt(),
        proteinTargetG: (np['protein_target_g'] as num?)?.toDouble(),
        carbsTargetG: (np['carbs_target_g'] as num?)?.toDouble(),
        fatTargetG: (np['fat_target_g'] as num?)?.toDouble(),
        fastingEnabled: (np['fasting_enabled'] as bool?) ?? false,
        allergies: _asStringList(np['allergies']),
        avoidedIngredients: _asStringList(np['avoided_ingredients']),
      ),
      notificationPreferences: NotificationPreferences(
        mealReminders: (notif['meal_reminders'] as bool?) ?? true,
        hydrationReminders: (notif['hydration_reminders'] as bool?) ?? true,
        workoutReminders: (notif['workout_reminders'] as bool?) ?? true,
        medicationReminders:
            (notif['medication_reminders'] as bool?) ?? false,
        weeklySummary: (notif['weekly_summary'] as bool?) ?? true,
        quietHoursStartHour: (notif['quiet_hours_start_hour'] as num?)?.toInt(),
        quietHoursEndHour: (notif['quiet_hours_end_hour'] as num?)?.toInt(),
      ),
      updatedAt: updatedAt,
      isSynced: isSynced,
    );
  }

  static Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    return const {};
  }

  static List<String> _asStringList(dynamic value) {
    if (value is List) {
      return value.whereType<String>().toList(growable: false);
    }
    return const [];
  }
}
