import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';

/// Validates weight logging inputs and normalizes pounds/kilograms to kg.
class WeightValidator {
  const WeightValidator._();

  static const double minWeightKg = 20.0;
  static const double maxWeightKg = 350.0;

  static Result<double> normalizeAndValidate({
    required String userId,
    required double value,
    required HealthUnit unit,
    DateTime? recordedAtUtc,
    DateTime? nowUtc,
  }) {
    if (userId.trim().isEmpty) {
      return const Result.failure(
        ValidationFailure(message: 'User identifier is required.'),
      );
    }

    if (unit != HealthUnit.kilograms && unit != HealthUnit.pounds) {
      return const Result.failure(
        ValidationFailure(message: 'Weight unit must be kg or lb.'),
      );
    }

    if (!value.isFinite || value <= 0) {
      return const Result.failure(
        ValidationFailure(message: 'Enter a valid positive weight value.'),
      );
    }

    final normalizedKg = HealthQuantity(
      value: value,
      unit: unit,
    ).convertTo(HealthUnit.kilograms).value;

    if (normalizedKg < minWeightKg || normalizedKg > maxWeightKg) {
      return const Result.failure(
        ValidationFailure(
          message: 'Weight must be between 20 kg and 350 kg.',
        ),
      );
    }

    if (recordedAtUtc != null) {
      final now = (nowUtc ?? DateTime.now()).toUtc();
      if (recordedAtUtc.toUtc().isAfter(now.add(const Duration(days: 1)))) {
        return const Result.failure(
          ValidationFailure(
            message: 'Recorded timestamp cannot be more than 1 day in the future.',
          ),
        );
      }
    }

    return Result.success(normalizedKg);
  }
}
