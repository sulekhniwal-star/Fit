import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:fitkarma/core/database/app_database.dart';
import 'package:fitkarma/core/database/daos/profile_dao.dart';
import 'package:fitkarma/features/profile/data/profile_local_store.dart';
import 'package:fitkarma/features/profile/domain/user_profile.dart';

/// [ProfileLocalStore] backed by Drift's [ProfileDao] and SQLCipher.
class DriftProfileLocalStore implements ProfileLocalStore {
  final ProfileDao _dao;

  const DriftProfileLocalStore(this._dao);

  @override
  Future<UserProfile?> read(String userId) async {
    final row = await _dao.getProfileByUserId(userId);
    if (row == null) return null;
    return _fromRow(row);
  }

  Stream<UserProfile?> watch(String userId) {
    return _dao.watchProfileByUserId(userId).map(
      (row) => row == null ? null : _fromRow(row),
    );
  }

  @override
  Future<void> write(UserProfile profile) {
    return _dao.upsertProfile(
      LocalProfilesCompanion(
        userId: Value(profile.userId),
        displayName: Value(profile.displayName),
        ageYears: Value(profile.ageYears),
        sex: Value(profile.sex.name),
        heightCm: Value(profile.heightCm),
        weightKg: Value(profile.weightKg),
        goalsJson: Value(
          jsonEncode(profile.goals.map((g) => g.name).toList(growable: false)),
        ),
        activityLevel: Value(profile.activityLevel.name),
        nutritionPreferencesJson: Value(
          jsonEncode({
            'calorieTargetKcal': profile.nutritionPreferences.calorieTargetKcal,
            'proteinTargetG': profile.nutritionPreferences.proteinTargetG,
            'carbsTargetG': profile.nutritionPreferences.carbsTargetG,
            'fatTargetG': profile.nutritionPreferences.fatTargetG,
            'fastingEnabled': profile.nutritionPreferences.fastingEnabled,
            'allergies': profile.nutritionPreferences.allergies,
            'avoidedIngredients':
                profile.nutritionPreferences.avoidedIngredients,
          }),
        ),
        languageCode: Value(profile.languageCode),
        dietaryIdentity: Value(profile.dietaryIdentity.name),
        notificationPreferencesJson: Value(
          jsonEncode({
            'mealReminders': profile.notificationPreferences.mealReminders,
            'hydrationReminders':
                profile.notificationPreferences.hydrationReminders,
            'workoutReminders':
                profile.notificationPreferences.workoutReminders,
            'medicationReminders':
                profile.notificationPreferences.medicationReminders,
            'weeklySummary': profile.notificationPreferences.weeklySummary,
            'quietHoursStartHour':
                profile.notificationPreferences.quietHoursStartHour,
            'quietHoursEndHour':
                profile.notificationPreferences.quietHoursEndHour,
          }),
        ),
        doshaPreference: Value(profile.doshaPreference?.name),
        healthSyncEnabled: Value(profile.healthSyncEnabled),
        consentAcceptedAt: Value(profile.consentAcceptedAt),
        isSynced: Value(profile.isSynced),
        updatedAt: Value(profile.updatedAt.toUtc()),
      ),
    );
  }

  @override
  Future<void> delete(String userId) async {
    await _dao.deleteProfileByUserId(userId);
  }

  UserProfile _fromRow(LocalProfile row) {
    final goalsRaw = jsonDecode(row.goalsJson) as List<dynamic>;
    final goals = goalsRaw
        .whereType<String>()
        .map(FitnessGoal.tryParse)
        .whereType<FitnessGoal>()
        .toList(growable: false);

    final np = jsonDecode(row.nutritionPreferencesJson) as Map<String, dynamic>;
    final notif =
        jsonDecode(row.notificationPreferencesJson) as Map<String, dynamic>;

    return UserProfile(
      userId: row.userId,
      displayName: row.displayName,
      ageYears: row.ageYears,
      sex: BiologicalSex.fromName(row.sex),
      heightCm: row.heightCm,
      weightKg: row.weightKg,
      goals: goals.isEmpty ? const [FitnessGoal.maintenance] : goals,
      activityLevel: ActivityLevel.fromName(row.activityLevel),
      nutritionPreferences: NutritionPreferences(
        calorieTargetKcal: (np['calorieTargetKcal'] as num?)?.toInt(),
        proteinTargetG: (np['proteinTargetG'] as num?)?.toDouble(),
        carbsTargetG: (np['carbsTargetG'] as num?)?.toDouble(),
        fatTargetG: (np['fatTargetG'] as num?)?.toDouble(),
        fastingEnabled: (np['fastingEnabled'] as bool?) ?? false,
        allergies: (np['allergies'] as List<dynamic>? ?? const [])
            .whereType<String>()
            .toList(growable: false),
        avoidedIngredients:
            (np['avoidedIngredients'] as List<dynamic>? ?? const [])
                .whereType<String>()
                .toList(growable: false),
      ),
      languageCode: row.languageCode,
      dietaryIdentity: DietaryIdentity.fromName(row.dietaryIdentity),
      notificationPreferences: NotificationPreferences(
        mealReminders: (notif['mealReminders'] as bool?) ?? true,
        hydrationReminders: (notif['hydrationReminders'] as bool?) ?? true,
        workoutReminders: (notif['workoutReminders'] as bool?) ?? true,
        medicationReminders: (notif['medicationReminders'] as bool?) ?? false,
        weeklySummary: (notif['weeklySummary'] as bool?) ?? true,
        quietHoursStartHour: (notif['quietHoursStartHour'] as num?)?.toInt(),
        quietHoursEndHour: (notif['quietHoursEndHour'] as num?)?.toInt(),
      ),
      doshaPreference: DoshaPreference.tryParse(row.doshaPreference),
      healthSyncEnabled: row.healthSyncEnabled,
      consentAcceptedAt: row.consentAcceptedAt?.toUtc(),
      isSynced: row.isSynced,
      updatedAt: row.updatedAt.toUtc(),
    );
  }
}
