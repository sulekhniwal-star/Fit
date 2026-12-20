import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/features/health_tracking/domain/mood/mood_entry.dart';

class ValidatedMoodInput {
  final MoodLevel mood;
  final String? note;

  const ValidatedMoodInput({required this.mood, this.note});
}

/// Domain validation for mood logging (`FK-2001`).
class MoodValidator {
  const MoodValidator._();

  static const int maxNoteLength = 1000;

  static Result<ValidatedMoodInput> validate({
    required String userId,
    required MoodLevel? mood,
    String? note,
    DateTime? recordedAtUtc,
    DateTime? nowUtc,
  }) {
    if (userId.trim().isEmpty) {
      return const Result.failure(
        ValidationFailure(message: 'User identifier is required.'),
      );
    }

    if (mood == null) {
      return const Result.failure(
        ValidationFailure(message: 'Please select a mood.'),
      );
    }

    final trimmedNote = note?.trim();
    if (trimmedNote != null && trimmedNote.length > maxNoteLength) {
      return const Result.failure(
        ValidationFailure(
          message: 'Mood note cannot exceed 1000 characters.',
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
      ValidatedMoodInput(
        mood: mood,
        note: (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
      ),
    );
  }
}
