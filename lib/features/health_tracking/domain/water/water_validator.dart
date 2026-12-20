import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';

/// Domain validation & volume normalization for water tracking (`FK-2001`).
class WaterValidator {
  const WaterValidator._();

  static const int minAmountMl = 1;
  static const int maxAmountMl = 10000;
  static const int minGoalMl = 250;
  static const int maxGoalMl = 10000;

  static Result<int> validateAndNormalizeToMl({
    required String userId,
    required double amount,
    required HealthUnit unit,
    DateTime? recordedAtUtc,
    DateTime? nowUtc,
  }) {
    if (userId.trim().isEmpty) {
      return const Result.failure(
        ValidationFailure(message: 'User identifier is required.'),
      );
    }

    if (unit != HealthUnit.milliliters && unit != HealthUnit.liters) {
      return const Result.failure(
        ValidationFailure(message: 'Water unit must be mL or L.'),
      );
    }

    if (!amount.isFinite || amount <= 0) {
      return const Result.failure(
        ValidationFailure(message: 'Enter a positive water amount.'),
      );
    }

    final normalizedMl = HealthQuantity(
      value: amount,
      unit: unit,
    ).convertTo(HealthUnit.milliliters).value.round();

    if (normalizedMl < minAmountMl || normalizedMl > maxAmountMl) {
      return const Result.failure(
        ValidationFailure(
          message: 'Water amount must be between 1 mL and 10,000 mL.',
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

    return Result.success(normalizedMl);
  }

  static Result<int> validateGoalMl(int goalMl) {
    if (goalMl < minGoalMl || goalMl > maxGoalMl) {
      return const Result.failure(
        ValidationFailure(
          message: 'Daily water goal must be between 250 mL and 10,000 mL.',
        ),
      );
    }
    return Result.success(goalMl);
  }
}
