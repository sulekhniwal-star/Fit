import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/features/health_tracking/domain/medications/medication_record.dart';

class ValidatedMedicationInput {
  final String name;
  final String dosage;
  final String frequency;
  final String? instructions;
  final List<MedicationScheduleSlot> scheduleSlots;

  const ValidatedMedicationInput({
    required this.name,
    required this.dosage,
    required this.frequency,
    this.instructions,
    this.scheduleSlots = const [],
  });
}

/// Domain validation for medication records (`FK-2001`).
class MedicationValidator {
  const MedicationValidator._();

  static const int maxNameLength = 120;
  static const int maxDosageLength = 60;
  static const int maxFrequencyLength = 80;
  static const int maxInstructionsLength = 500;

  static Result<ValidatedMedicationInput> validate({
    required String userId,
    required String name,
    required String dosage,
    required String frequency,
    String? instructions,
    List<MedicationScheduleSlot> scheduleSlots = const [],
  }) {
    if (userId.trim().isEmpty) {
      return const Result.failure(
        ValidationFailure(message: 'User identifier is required.'),
      );
    }

    final cleanName = name.trim();
    if (cleanName.isEmpty || cleanName.length > maxNameLength) {
      return const Result.failure(
        ValidationFailure(
          message: 'Medication name must be between 1 and 120 characters.',
        ),
      );
    }

    final cleanDosage = dosage.trim();
    if (cleanDosage.isEmpty || cleanDosage.length > maxDosageLength) {
      return const Result.failure(
        ValidationFailure(
          message: 'Dosage must be between 1 and 60 characters.',
        ),
      );
    }

    final cleanFreq = frequency.trim();
    if (cleanFreq.isEmpty || cleanFreq.length > maxFrequencyLength) {
      return const Result.failure(
        ValidationFailure(
          message: 'Frequency must be between 1 and 80 characters.',
        ),
      );
    }

    final cleanInst = instructions?.trim();
    if (cleanInst != null && cleanInst.length > maxInstructionsLength) {
      return const Result.failure(
        ValidationFailure(
          message: 'Instructions cannot exceed 500 characters.',
        ),
      );
    }

    for (final slot in scheduleSlots) {
      if (slot.hour < 0 || slot.hour > 23 || slot.minute < 0 || slot.minute > 59) {
        return const Result.failure(
          ValidationFailure(message: 'Invalid medication schedule time.'),
        );
      }
    }

    return Result.success(
      ValidatedMedicationInput(
        name: cleanName,
        dosage: cleanDosage,
        frequency: cleanFreq,
        instructions:
            (cleanInst == null || cleanInst.isEmpty) ? null : cleanInst,
        scheduleSlots: List<MedicationScheduleSlot>.unmodifiable(scheduleSlots),
      ),
    );
  }
}
