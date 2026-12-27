import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/features/health_tracking/domain/medications/medication_record.dart';

/// Platform-neutral reminders interface for medication schedule notifications.
abstract interface class MedicationReminderGateway {
  Future<Result<void>> scheduleReminders(MedicationRecord medication);

  Future<Result<void>> cancelReminders(String medicationId);

  Future<Result<List<String>>> getScheduledReminderIds(String medicationId);
}

/// Default in-memory/no-op implementation when OS notification scheduling
/// is not yet wired.
class InMemoryMedicationReminderGateway implements MedicationReminderGateway {
  final Map<String, List<String>> _scheduled = {};

  @override
  Future<Result<void>> scheduleReminders(MedicationRecord medication) async {
    if (!medication.isActive ||
        medication.status != MedicationStatus.active ||
        medication.isDeleted ||
        medication.scheduleSlots.isEmpty) {
      _scheduled.remove(medication.id);
      return const Result.success(null);
    }
    _scheduled[medication.id] = medication.scheduleSlots
        .map((s) => '${medication.id}@${s.formatHm()}')
        .toList(growable: false);
    return const Result.success(null);
  }

  @override
  Future<Result<void>> cancelReminders(String medicationId) async {
    _scheduled.remove(medicationId);
    return const Result.success(null);
  }

  @override
  Future<Result<List<String>>> getScheduledReminderIds(
    String medicationId,
  ) async {
    return Result.success(_scheduled[medicationId] ?? const []);
  }
}
