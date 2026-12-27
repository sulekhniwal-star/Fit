import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/sync/repository/synced_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/medications/medication_record.dart';

/// Repository contract for encrypted, access-controlled medication logging.
abstract interface class MedicationRepository {
  Future<Result<MedicationRecord>> addMedication({
    required String actingUserId,
    required String ownerUserId,
    required String name,
    required String dosage,
    required String frequency,
    String? instructions,
    List<MedicationScheduleSlot> scheduleSlots = const [],
    String? idempotencyKey,
  });

  Future<Result<MedicationRecord>> updateStatus({
    required String actingUserId,
    required String id,
    required MedicationStatus status,
  });

  Future<Result<MedicationRecord>> logDoseStatus({
    required String actingUserId,
    required String id,
    required MedicationDoseStatus doseStatus,
    DateTime? loggedAt,
  });

  Future<Result<void>> deleteMedication({
    required String actingUserId,
    required String id,
  });

  Future<Result<List<MedicationRecord>>> getMedications({
    required String actingUserId,
    required String ownerUserId,
    bool hasExplicitDelegatedReadConsent = false,
  });

  Stream<List<MedicationRecord>> watchMedications({
    required String actingUserId,
    required String ownerUserId,
    bool hasExplicitDelegatedReadConsent = false,
  });

  Future<Result<MergeReport>> syncFromServer({
    required String actingUserId,
    required String ownerUserId,
  });
}
