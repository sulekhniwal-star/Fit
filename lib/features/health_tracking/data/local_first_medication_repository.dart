import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';
import 'package:fitkarma/core/sync/outbox_queue_contract.dart';
import 'package:fitkarma/core/sync/repository/conflict_strategy.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/repository/synced_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/medications/medication_access_guard.dart';
import 'package:fitkarma/features/health_tracking/domain/medications/medication_record.dart';
import 'package:fitkarma/features/health_tracking/domain/medications/medication_reminder_gateway.dart';
import 'package:fitkarma/features/health_tracking/domain/medications/medication_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/medications/medication_validator.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';

/// Encrypted, access-controlled local-first [MedicationRepository] (TASK 031).
class LocalFirstMedicationRepository implements MedicationRepository {
  final ILocalSyncDataSource<MedicationRecord> _local;
  final IOutboxQueue _outboxQueue;
  final SyncedRepository<MedicationRecord> _syncedRepo;
  final MedicationAccessGuard _accessGuard;
  final MedicationReminderGateway _reminderGateway;
  final DateTime Function() _nowUtc;
  int _idCounter = 0;

  LocalFirstMedicationRepository({
    required this._local,
    required IRemoteSyncDataSource<MedicationRecord> remote,
    required this._outboxQueue,
    this._accessGuard = const MedicationAccessGuard(),
    MedicationReminderGateway? reminderGateway,
    DateTime Function()? nowUtc,
  }) : _reminderGateway =
           reminderGateway ?? InMemoryMedicationReminderGateway(),
       _nowUtc = nowUtc ?? (() => DateTime.now().toUtc()),
       _syncedRepo = SyncedRepository<MedicationRecord>(
         entityType: 'medications',
         local: _local,
         remote: remote,
         outboxQueue: _outboxQueue,
         conflictStrategy: const TimestampLastWriteWinsStrategy(),
         nowUtc: nowUtc,
       );

  SyncedRepository<MedicationRecord> get syncedRepository => _syncedRepo;

  String _nextId(String prefix) {
    _idCounter++;
    return '$prefix-${_nowUtc().microsecondsSinceEpoch}-$_idCounter';
  }

  static List<MedicationRecord> _filterAndSort(
    List<MedicationRecord> all,
    String ownerUserId,
  ) {
    final filtered = all
        .where((e) => !e.isDeleted && e.userId == ownerUserId)
        .toList(growable: false);
    filtered.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return filtered;
  }

  @override
  Future<Result<MedicationRecord>> addMedication({
    required String actingUserId,
    required String ownerUserId,
    required String name,
    required String dosage,
    required String frequency,
    String? instructions,
    List<MedicationScheduleSlot> scheduleSlots = const [],
    String? idempotencyKey,
  }) async {
    final auth = _accessGuard.assertCanWrite(
      actingUserId: actingUserId,
      ownerUserId: ownerUserId,
    );
    if (auth.isFailure) return Result.failure(auth.failureOrNull!);

    final validation = MedicationValidator.validate(
      userId: ownerUserId,
      name: name,
      dosage: dosage,
      frequency: frequency,
      instructions: instructions,
      scheduleSlots: scheduleSlots,
    );
    if (validation.isFailure) {
      return Result.failure(validation.failureOrNull!);
    }
    final validated = validation.getOrThrow();

    if (idempotencyKey != null && idempotencyKey.trim().isNotEmpty) {
      final existingOp = await _outboxQueue.getByIdempotencyKey(
        idempotencyKey.trim(),
      );
      if (existingOp != null) {
        final existing = await _local.getById(existingOp.entityId);
        if (existing != null && !existing.isDeleted) {
          return Result.success(existing);
        }
        return const Result.failure(
          ConflictFailure(message: 'Duplicate medication request already queued.'),
        );
      }
    }

    final now = _nowUtc();
    final record = MedicationRecord(
      id: _nextId('med'),
      userId: ownerUserId.trim(),
      name: validated.name,
      dosage: validated.dosage,
      frequency: validated.frequency,
      instructions: validated.instructions,
      isActive: true,
      status: MedicationStatus.active,
      scheduleSlots: validated.scheduleSlots,
      isSynced: false,
      updatedAt: now,
    );

    final enqueueRes = await _syncedRepo.saveMutation(
      entity: record,
      operationType: OutboxOperationType.create,
      idempotencyKey: idempotencyKey?.trim(),
    );
    if (enqueueRes.isFailure) {
      return Result.failure(enqueueRes.failureOrNull!);
    }

    await _reminderGateway.scheduleReminders(record);
    return Result.success(record);
  }

  @override
  Future<Result<MedicationRecord>> updateStatus({
    required String actingUserId,
    required String id,
    required MedicationStatus status,
  }) async {
    final existing = await _local.getById(id);
    if (existing == null || existing.isDeleted) {
      return const Result.failure(
        ValidationFailure(message: 'Medication record not found.'),
      );
    }

    final auth = _accessGuard.assertCanWrite(
      actingUserId: actingUserId,
      ownerUserId: existing.userId,
    );
    if (auth.isFailure) return Result.failure(auth.failureOrNull!);

    final now = _nowUtc();
    final updated = existing.copyWith(
      status: status,
      isActive: status == MedicationStatus.active,
      syncVersion: existing.syncVersion + 1,
      isSynced: false,
      updatedAt: now,
    );

    final res = await _syncedRepo.saveMutation(
      entity: updated,
      operationType: OutboxOperationType.update,
    );
    if (res.isFailure) return Result.failure(res.failureOrNull!);

    if (updated.isActive) {
      await _reminderGateway.scheduleReminders(updated);
    } else {
      await _reminderGateway.cancelReminders(updated.id);
    }
    return Result.success(updated);
  }

  @override
  Future<Result<MedicationRecord>> logDoseStatus({
    required String actingUserId,
    required String id,
    required MedicationDoseStatus doseStatus,
    DateTime? loggedAt,
  }) async {
    final existing = await _local.getById(id);
    if (existing == null || existing.isDeleted) {
      return const Result.failure(
        ValidationFailure(message: 'Medication record not found.'),
      );
    }

    final auth = _accessGuard.assertCanWrite(
      actingUserId: actingUserId,
      ownerUserId: existing.userId,
    );
    if (auth.isFailure) return Result.failure(auth.failureOrNull!);

    final now = _nowUtc();
    final effectiveLogged = (loggedAt ?? now).toUtc();
    final doseLog = MedicationDoseLog(
      id: _nextId('dose'),
      medicationId: existing.id,
      userId: existing.userId,
      status: doseStatus,
      loggedAt: HealthTimestamp(
        utcTime: effectiveLogged,
        timezoneOffsetMinutes: (loggedAt ?? now).timeZoneOffset.inMinutes,
      ),
    );

    final updated = existing.copyWith(
      doseHistory: [doseLog, ...existing.doseHistory],
      syncVersion: existing.syncVersion + 1,
      isSynced: false,
      updatedAt: now,
    );

    final res = await _syncedRepo.saveMutation(
      entity: updated,
      operationType: OutboxOperationType.update,
    );
    if (res.isFailure) return Result.failure(res.failureOrNull!);
    return Result.success(updated);
  }

  @override
  Future<Result<void>> deleteMedication({
    required String actingUserId,
    required String id,
  }) async {
    final existing = await _local.getById(id);
    if (existing == null || existing.isDeleted) {
      return const Result.failure(
        ValidationFailure(message: 'Medication record not found.'),
      );
    }

    final auth = _accessGuard.assertCanWrite(
      actingUserId: actingUserId,
      ownerUserId: existing.userId,
    );
    if (auth.isFailure) return Result.failure(auth.failureOrNull!);

    final now = _nowUtc();
    // Scrub sensitive medication details on tombstone deletion.
    final tombstone = existing.copyWith(
      name: '[DELETED]',
      dosage: '',
      clearInstructions: true,
      isActive: false,
      status: MedicationStatus.discontinued,
      scheduleSlots: const [],
      doseHistory: const [],
      isDeleted: true,
      syncVersion: existing.syncVersion + 1,
      isSynced: false,
      updatedAt: now,
    );

    await _local.upsertLocal(tombstone, isSynced: false);
    final res = await _outboxQueue.enqueue(
      OutboxOperation(
        id: 'op_del_${tombstone.id}_${now.microsecondsSinceEpoch}',
        entityType: 'medications',
        entityId: tombstone.id,
        operation: OutboxOperationType.delete,
        payload: tombstone.toSyncJson(),
        idempotencyKey: 'del_${tombstone.id}_${now.microsecondsSinceEpoch}',
        createdAt: now,
        updatedAt: now,
      ),
    );
    if (res.isFailure) return Result.failure(res.failureOrNull!);

    await _reminderGateway.cancelReminders(existing.id);
    return const Result.success(null);
  }

  @override
  Future<Result<List<MedicationRecord>>> getMedications({
    required String actingUserId,
    required String ownerUserId,
    bool hasExplicitDelegatedReadConsent = false,
  }) async {
    final auth = _accessGuard.assertCanRead(
      actingUserId: actingUserId,
      ownerUserId: ownerUserId,
      hasExplicitDelegatedReadConsent: hasExplicitDelegatedReadConsent,
    );
    if (auth.isFailure) return Result.failure(auth.failureOrNull!);

    final all = await _local.getAll();
    return Result.success(_filterAndSort(all, ownerUserId));
  }

  @override
  Stream<List<MedicationRecord>> watchMedications({
    required String actingUserId,
    required String ownerUserId,
    bool hasExplicitDelegatedReadConsent = false,
  }) {
    final auth = _accessGuard.assertCanRead(
      actingUserId: actingUserId,
      ownerUserId: ownerUserId,
      hasExplicitDelegatedReadConsent: hasExplicitDelegatedReadConsent,
    );
    if (auth.isFailure) {
      return Stream<List<MedicationRecord>>.value(const []);
    }
    return _local.watchAll().map((all) => _filterAndSort(all, ownerUserId));
  }

  @override
  Future<Result<MergeReport>> syncFromServer({
    required String actingUserId,
    required String ownerUserId,
  }) async {
    final auth = _accessGuard.assertCanWrite(
      actingUserId: actingUserId,
      ownerUserId: ownerUserId,
    );
    if (auth.isFailure) return Result.failure(auth.failureOrNull!);
    return _syncedRepo.fetchAndMerge();
  }
}
