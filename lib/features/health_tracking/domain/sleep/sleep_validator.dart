import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';

class ValidatedSleepInput {
  final HealthTimeRange bedtimeRange;
  final SleepQuantity sleep;
  final int? recoveryScore;
  final int? qualityRating;

  const ValidatedSleepInput({
    required this.bedtimeRange,
    required this.sleep,
    this.recoveryScore,
    this.qualityRating,
  });
}

/// Domain validation for sleep logging (`FK-2001`).
class SleepValidator {
  SleepValidator._();

  static const int minDurationMinutes = 1;
  static const int maxDurationMinutes = 24 * 60; // 1440 min

  static Result<ValidatedSleepInput> validate({
    required String userId,
    required HealthTimestamp bedtime,
    required HealthTimestamp wakeTime,
    double deepMinutes = 0,
    double remMinutes = 0,
    double lightMinutes = 0,
    double awakeMinutes = 0,
    double? sleepScore,
    int? recoveryScore,
    int? qualityRating,
    DateTime? nowUtc,
  }) {
    if (userId.trim().isEmpty) {
      return Result.failure(
        ValidationFailure(
          message: 'User ID is required to log sleep.',
        ),
      );
    }

    if (!wakeTime.utcTime.isAfter(bedtime.utcTime)) {
      return Result.failure(
        ValidationFailure(
          message: 'Wake time must be after bedtime.',
        ),
      );
    }

    final durationMin =
        wakeTime.utcTime.difference(bedtime.utcTime).inMinutes.toDouble();
    if (durationMin < minDurationMinutes || durationMin > maxDurationMinutes) {
      return Result.failure(
        ValidationFailure(
          message: 'Sleep duration must be between 1 minute and 24 hours.',
        ),
      );
    }

    final referenceNow = (nowUtc ?? DateTime.now()).toUtc();
    if (wakeTime.utcTime.isAfter(referenceNow.add(const Duration(days: 1)))) {
      return Result.failure(
        ValidationFailure(
          message: 'Wake time cannot be more than 1 day in the future.',
        ),
      );
    }

    if (deepMinutes < 0 ||
        remMinutes < 0 ||
        lightMinutes < 0 ||
        awakeMinutes < 0) {
      return Result.failure(
        ValidationFailure(
          message: 'Sleep stage durations cannot be negative.',
        ),
      );
    }

    final stageSum = deepMinutes + remMinutes + lightMinutes + awakeMinutes;
    if (stageSum > durationMin + 1.0) {
      return Result.failure(
        ValidationFailure(
          message: 'Sum of sleep stages cannot exceed total sleep duration.',
        ),
      );
    }

    if (sleepScore != null && (sleepScore < 0 || sleepScore > 100)) {
      return Result.failure(
        ValidationFailure(
          message: 'Sleep score must be between 0 and 100.',
        ),
      );
    }

    if (recoveryScore != null && (recoveryScore < 0 || recoveryScore > 100)) {
      return Result.failure(
        ValidationFailure(
          message: 'Recovery score must be between 0 and 100.',
        ),
      );
    }

    if (qualityRating != null && (qualityRating < 1 || qualityRating > 5)) {
      return Result.failure(
        ValidationFailure(
          message: 'Sleep quality rating must be between 1 and 5.',
        ),
      );
    }

    return Result.success(
      ValidatedSleepInput(
        bedtimeRange: HealthTimeRange(start: bedtime, end: wakeTime),
        sleep: SleepQuantity(
          totalMinutes: durationMin,
          deepMinutes: deepMinutes,
          remMinutes: remMinutes,
          lightMinutes: lightMinutes,
          awakeMinutes: awakeMinutes,
          sleepScore: sleepScore,
        ),
        recoveryScore: recoveryScore,
        qualityRating: qualityRating,
      ),
    );
  }
}
