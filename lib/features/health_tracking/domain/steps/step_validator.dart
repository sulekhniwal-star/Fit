import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';

/// Validates step logging inputs.
class StepValidator {
  const StepValidator._();

  static const int minSteps = 1;
  static const int maxStepsPerEntry = 200000;

  static Result<int> validate({
    required String userId,
    required int stepCount,
    DateTime? date,
    DateTime? nowUtc,
  }) {
    if (userId.trim().isEmpty) {
      return const Result.failure(
        ValidationFailure(message: 'User identifier is required.'),
      );
    }

    if (stepCount < minSteps || stepCount > maxStepsPerEntry) {
      return const Result.failure(
        ValidationFailure(
          message: 'Step count must be between $minSteps and $maxStepsPerEntry.',
        ),
      );
    }

    if (date != null) {
      final now = (nowUtc ?? DateTime.now()).toUtc();
      if (date.toUtc().isAfter(now.add(const Duration(days: 1)))) {
        return const Result.failure(
          ValidationFailure(
            message: 'Step date cannot be more than 1 day in the future.',
          ),
        );
      }
    }

    return Result.success(stepCount);
  }
}
