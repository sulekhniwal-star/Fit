import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/features/profile/domain/user_profile.dart';

/// Domain validator for [UserProfile] baseline biometrics and preferences.
class ProfileValidator {
  const ProfileValidator._();

  static const int minAgeYears = 13;
  static const int maxAgeYears = 120;
  static const double minHeightCm = 80.0;
  static const double maxHeightCm = 260.0;
  static const double minWeightKg = 20.0;
  static const double maxWeightKg = 350.0;
  static const int minCalorieTargetKcal = 600;
  static const int maxCalorieTargetKcal = 10000;

  static const Set<String> supportedLanguageCodes = {
    'en',
    'hi',
    'ta',
    'te',
    'gu',
    'bn',
    'mr',
    'pa',
  };

  static Result<UserProfile> validate(UserProfile profile) {
    if (profile.userId.trim().isEmpty) {
      return const Result.failure(
        ValidationFailure(message: 'User identifier is required.'),
      );
    }

    if (profile.ageYears < minAgeYears || profile.ageYears > maxAgeYears) {
      return const Result.failure(
        ValidationFailure(
          message: 'Age must be between $minAgeYears and $maxAgeYears years.',
        ),
      );
    }

    if (!profile.heightCm.isFinite ||
        profile.heightCm < minHeightCm ||
        profile.heightCm > maxHeightCm) {
      return const Result.failure(
        ValidationFailure(
          message:
              'Height must be between $minHeightCm and $maxHeightCm cm.',
        ),
      );
    }

    if (!profile.weightKg.isFinite ||
        profile.weightKg < minWeightKg ||
        profile.weightKg > maxWeightKg) {
      return const Result.failure(
        ValidationFailure(
          message:
              'Weight must be between $minWeightKg and $maxWeightKg kg.',
        ),
      );
    }

    if (profile.goals.isEmpty) {
      return const Result.failure(
        ValidationFailure(message: 'Select at least one fitness goal.'),
      );
    }

    final normalizedLang = profile.languageCode.trim().toLowerCase();
    if (!supportedLanguageCodes.contains(normalizedLang)) {
      return const Result.failure(
        ValidationFailure(message: 'Selected language is not supported.'),
      );
    }

    final np = profile.nutritionPreferences;
    if (np.calorieTargetKcal != null &&
        (np.calorieTargetKcal! < minCalorieTargetKcal ||
            np.calorieTargetKcal! > maxCalorieTargetKcal)) {
      return const Result.failure(
        ValidationFailure(
          message:
              'Daily calorie target must be between $minCalorieTargetKcal and $maxCalorieTargetKcal kcal.',
        ),
      );
    }

    if (_isNegative(np.proteinTargetG) ||
        _isNegative(np.carbsTargetG) ||
        _isNegative(np.fatTargetG)) {
      return const Result.failure(
        ValidationFailure(message: 'Macro targets cannot be negative.'),
      );
    }

    final notif = profile.notificationPreferences;
    if (!_isValidHour(notif.quietHoursStartHour) ||
        !_isValidHour(notif.quietHoursEndHour)) {
      return const Result.failure(
        ValidationFailure(
          message: 'Quiet hours must be valid hours between 0 and 23.',
        ),
      );
    }

    return Result.success(
      profile.copyWith(
        userId: profile.userId.trim(),
        displayName: profile.displayName?.trim(),
        languageCode: normalizedLang,
      ),
    );
  }

  static bool _isNegative(double? value) =>
      value != null && (!value.isFinite || value < 0);

  static bool _isValidHour(int? hour) =>
      hour == null || (hour >= 0 && hour <= 23);
}
