import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/features/health_tracking/domain/body_measurements/body_measurement_entry.dart';

class ValidatedBodyMeasurement {
  final double? waistCm;
  final double? hipCm;
  final double? chestCm;
  final double? armCm;
  final double? thighCm;
  final double? bodyFatPercent;

  const ValidatedBodyMeasurement({
    this.waistCm,
    this.hipCm,
    this.chestCm,
    this.armCm,
    this.thighCm,
    this.bodyFatPercent,
  });
}

/// Deterministic unit normalization & validation for body measurements (`FK-2001`).
class BodyMeasurementValidator {
  const BodyMeasurementValidator._();

  static Result<ValidatedBodyMeasurement> normalizeAndValidate({
    required String userId,
    required LengthUnit unit,
    double? waist,
    double? hip,
    double? chest,
    double? arm,
    double? thigh,
    double? bodyFatPercent,
    DateTime? recordedAtUtc,
    DateTime? nowUtc,
  }) {
    if (userId.trim().isEmpty) {
      return const Result.failure(
        ValidationFailure(message: 'User identifier is required.'),
      );
    }

    if (waist == null &&
        hip == null &&
        chest == null &&
        arm == null &&
        thigh == null &&
        bodyFatPercent == null) {
      return const Result.failure(
        ValidationFailure(
          message: 'Enter at least one measurement or body-fat estimate.',
        ),
      );
    }

    final waistCm = _normalizeCheck(waist, unit, 'Waist', 30.0, 250.0);
    if (waistCm.isFailure) return Result.failure(waistCm.failureOrNull!);

    final hipCm = _normalizeCheck(hip, unit, 'Hip', 40.0, 250.0);
    if (hipCm.isFailure) return Result.failure(hipCm.failureOrNull!);

    final chestCm = _normalizeCheck(chest, unit, 'Chest', 40.0, 250.0);
    if (chestCm.isFailure) return Result.failure(chestCm.failureOrNull!);

    final armCm = _normalizeCheck(arm, unit, 'Arm', 10.0, 100.0);
    if (armCm.isFailure) return Result.failure(armCm.failureOrNull!);

    final thighCm = _normalizeCheck(thigh, unit, 'Thigh', 20.0, 150.0);
    if (thighCm.isFailure) return Result.failure(thighCm.failureOrNull!);

    if (bodyFatPercent != null) {
      if (!bodyFatPercent.isFinite ||
          bodyFatPercent < 2.0 ||
          bodyFatPercent > 70.0) {
        return const Result.failure(
          ValidationFailure(
            message: 'Body-fat estimate must be between 2% and 70%.',
          ),
        );
      }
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
      ValidatedBodyMeasurement(
        waistCm: waistCm.getOrThrow(),
        hipCm: hipCm.getOrThrow(),
        chestCm: chestCm.getOrThrow(),
        armCm: armCm.getOrThrow(),
        thighCm: thighCm.getOrThrow(),
        bodyFatPercent: bodyFatPercent == null
            ? null
            : double.parse(bodyFatPercent.toStringAsFixed(1)),
      ),
    );
  }

  static Result<double?> _normalizeCheck(
    double? raw,
    LengthUnit unit,
    String label,
    double minCm,
    double maxCm,
  ) {
    if (raw == null) return const Result.success(null);
    if (!raw.isFinite || raw <= 0) {
      return Result.failure(
        ValidationFailure(message: '$label must be a positive number.'),
      );
    }
    final cm = double.parse(unit.toCm(raw).toStringAsFixed(2));
    if (cm < minCm || cm > maxCm) {
      return Result.failure(
        ValidationFailure(
          message: '$label must be between $minCm cm and $maxCm cm.',
        ),
      );
    }
    return Result.success(cm);
  }
}
