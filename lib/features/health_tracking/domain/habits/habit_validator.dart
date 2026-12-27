import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';

class ValidatedHabitInput {
  final String title;
  final double targetValue;
  final String targetUnit;
  final int? reminderHour;
  final int? reminderMinute;

  const ValidatedHabitInput({
    required this.title,
    required this.targetValue,
    required this.targetUnit,
    this.reminderHour,
    this.reminderMinute,
  });
}

/// Domain validation for habit CRUD (`FK-2001`).
class HabitValidator {
  const HabitValidator._();

  static Result<ValidatedHabitInput> validate({
    required String userId,
    required String title,
    required double targetValue,
    required String targetUnit,
    int? reminderHour,
    int? reminderMinute,
  }) {
    if (userId.trim().isEmpty) {
      return const Result.failure(
        ValidationFailure(message: 'User identifier is required.'),
      );
    }

    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty || cleanTitle.length > 100) {
      return const Result.failure(
        ValidationFailure(
          message: 'Habit title must be between 1 and 100 characters.',
        ),
      );
    }

    if (!targetValue.isFinite || targetValue <= 0 || targetValue > 100000) {
      return const Result.failure(
        ValidationFailure(
          message: 'Target value must be greater than 0.',
        ),
      );
    }

    final cleanUnit = targetUnit.trim();
    if (cleanUnit.isEmpty || cleanUnit.length > 30) {
      return const Result.failure(
        ValidationFailure(
          message: 'Target unit must be between 1 and 30 characters.',
        ),
      );
    }

    if ((reminderHour == null) != (reminderMinute == null)) {
      return const Result.failure(
        ValidationFailure(
          message: 'Reminder time requires both hour and minute.',
        ),
      );
    }

    if (reminderHour != null &&
        (reminderHour < 0 ||
            reminderHour > 23 ||
            reminderMinute! < 0 ||
            reminderMinute > 59)) {
      return const Result.failure(
        ValidationFailure(
          message: 'Reminder time must be a valid 24-hour HH:MM time.',
        ),
      );
    }

    return Result.success(
      ValidatedHabitInput(
        title: cleanTitle,
        targetValue: targetValue,
        targetUnit: cleanUnit,
        reminderHour: reminderHour,
        reminderMinute: reminderMinute,
      ),
    );
  }
}
