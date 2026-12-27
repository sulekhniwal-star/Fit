import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';

/// Domain validation for blood pressure and glucose logging (`FK-2001`).
class VitalsValidator {
  const VitalsValidator._();

  static Result<BloodPressureQuantity> validateBloodPressure({
    required String userId,
    required double systolicMmHg,
    required double diastolicMmHg,
    int? pulseBpm,
    DateTime? recordedAtUtc,
    DateTime? nowUtc,
  }) {
    if (userId.trim().isEmpty) {
      return const Result.failure(
        ValidationFailure(message: 'User identifier is required.'),
      );
    }

    if (!systolicMmHg.isFinite ||
        !diastolicMmHg.isFinite ||
        systolicMmHg < 50 ||
        systolicMmHg > 300 ||
        diastolicMmHg < 30 ||
        diastolicMmHg > 200) {
      return const Result.failure(
        ValidationFailure(
          message:
              'Enter valid blood pressure values (systolic 50-300, diastolic 30-200 mmHg).',
        ),
      );
    }

    if (systolicMmHg < diastolicMmHg) {
      return const Result.failure(
        ValidationFailure(
          message: 'Systolic pressure must be greater than or equal to diastolic.',
        ),
      );
    }

    if (pulseBpm != null && (pulseBpm < 25 || pulseBpm > 250)) {
      return const Result.failure(
        ValidationFailure(
          message: 'Pulse must be between 25 and 250 bpm.',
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

    return Result.success(
      BloodPressureQuantity(
        systolicMmHg: systolicMmHg,
        diastolicMmHg: diastolicMmHg,
      ),
    );
  }

  static Result<GlucoseQuantity> validateGlucose({
    required String userId,
    required double value,
    required HealthUnit unit,
    GlucoseMealContext mealContext = GlucoseMealContext.unspecified,
    DateTime? recordedAtUtc,
    DateTime? nowUtc,
  }) {
    if (userId.trim().isEmpty) {
      return const Result.failure(
        ValidationFailure(message: 'User identifier is required.'),
      );
    }

    if (unit != HealthUnit.mgPerDl && unit != HealthUnit.mmolPerL) {
      return const Result.failure(
        ValidationFailure(message: 'Glucose unit must be mg/dL or mmol/L.'),
      );
    }

    if (!value.isFinite || value <= 0) {
      return const Result.failure(
        ValidationFailure(message: 'Enter a positive glucose value.'),
      );
    }

    final mgDl = HealthQuantity(
      value: value,
      unit: unit,
    ).convertTo(HealthUnit.mgPerDl).value;

    if (mgDl < 20.0 || mgDl > 1000.0) {
      return const Result.failure(
        ValidationFailure(
          message: 'Glucose must be between 20 and 1000 mg/dL.',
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

    return Result.success(
      GlucoseQuantity(
        value: double.parse(mgDl.toStringAsFixed(1)),
        unit: HealthUnit.mgPerDl,
        mealContext: mealContext,
      ),
    );
  }
}
