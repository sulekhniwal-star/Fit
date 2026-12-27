import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';
import 'package:fitkarma/core/sync/outbox_queue_contract.dart';
import 'package:fitkarma/core/sync/repository/conflict_strategy.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/repository/synced_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_source.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';
import 'package:fitkarma/features/health_tracking/domain/vitals/vitals_entry.dart';
import 'package:fitkarma/features/health_tracking/domain/vitals/vitals_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/vitals/vitals_validator.dart';

/// Encrypted local-first [VitalsRepository] for blood pressure & glucose (TASK 032B).
class LocalFirstVitalsRepository implements VitalsRepository {
  final ILocalSyncDataSource<BloodPressureEntry> _bpLocal;
  final ILocalSyncDataSource<GlucoseEntry> _glucoseLocal;
  final IOutboxQueue _outboxQueue;
  final SyncedRepository<BloodPressureEntry> _bpSyncedRepo;
  final SyncedRepository<GlucoseEntry> _glucoseSyncedRepo;
  final DateTime Function() _nowUtc;
  int _idCounter = 0;

  LocalFirstVitalsRepository({
    required ILocalSyncDataSource<BloodPressureEntry> bpLocal,
    required IRemoteSyncDataSource<BloodPressureEntry> bpRemote,
    required ILocalSyncDataSource<GlucoseEntry> glucoseLocal,
    required IRemoteSyncDataSource<GlucoseEntry> glucoseRemote,
    required this._outboxQueue,
    DateTime Function()? nowUtc,
  }) : _bpLocal = bpLocal,
       _glucoseLocal = glucoseLocal,
       _nowUtc = nowUtc ?? (() => DateTime.now().toUtc()),
       _bpSyncedRepo = SyncedRepository<BloodPressureEntry>(
         entityType: 'health_blood_pressure',
         local: bpLocal,
         remote: bpRemote,
         outboxQueue: _outboxQueue,
         conflictStrategy: const TimestampLastWriteWinsStrategy(),
         nowUtc: nowUtc,
       ),
       _glucoseSyncedRepo = SyncedRepository<GlucoseEntry>(
         entityType: 'health_glucose',
         local: glucoseLocal,
         remote: glucoseRemote,
         outboxQueue: _outboxQueue,
         conflictStrategy: const TimestampLastWriteWinsStrategy(),
         nowUtc: nowUtc,
       );

  SyncedRepository<BloodPressureEntry> get bpSyncedRepository => _bpSyncedRepo;
  SyncedRepository<GlucoseEntry> get glucoseSyncedRepository =>
      _glucoseSyncedRepo;

  String _nextId(String prefix) {
    _idCounter++;
    return '$prefix-${_nowUtc().microsecondsSinceEpoch}-$_idCounter';
  }

  static List<BloodPressureEntry> _filterSortBp(
    List<BloodPressureEntry> all,
    String userId,
  ) {
    final list = all
        .where((e) => !e.isDeleted && e.userId == userId)
        .toList(growable: false);
    list.sort((a, b) => b.recordedAt.utcTime.compareTo(a.recordedAt.utcTime));
    return list;
  }

  static List<GlucoseEntry> _filterSortGlucose(
    List<GlucoseEntry> all,
    String userId,
  ) {
    final list = all
        .where((e) => !e.isDeleted && e.userId == userId)
        .toList(growable: false);
    list.sort((a, b) => b.recordedAt.utcTime.compareTo(a.recordedAt.utcTime));
    return list;
  }

  @override
  Future<Result<BloodPressureEntry>> logBloodPressure({
    required String userId,
    required double systolicMmHg,
    required double diastolicMmHg,
    int? pulseBpm,
    HealthDataSource? source,
    DateTime? recordedAt,
    String? note,
    String? idempotencyKey,
  }) async {
    final now = _nowUtc();
    final effectiveRecorded = (recordedAt ?? now).toUtc();

    final validation = VitalsValidator.validateBloodPressure(
      userId: userId,
      systolicMmHg: systolicMmHg,
      diastolicMmHg: diastolicMmHg,
      pulseBpm: pulseBpm,
      recordedAtUtc: effectiveRecorded,
      nowUtc: now,
    );
    if (validation.isFailure) {
      return Result.failure(validation.failureOrNull!);
    }

    if (idempotencyKey != null && idempotencyKey.trim().isNotEmpty) {
      final existingOp = await _outboxQueue.getByIdempotencyKey(
        idempotencyKey.trim(),
      );
      if (existingOp != null) {
        final existing = await _bpLocal.getById(existingOp.entityId);
        if (existing != null && !existing.isDeleted) {
          return Result.success(existing);
        }
        return const Result.failure(
          ConflictFailure(message: 'Duplicate blood pressure log queued.'),
        );
      }
    }

    final trimmedNote = note?.trim();
    final entry = BloodPressureEntry(
      id: _nextId('bp'),
      userId: userId.trim(),
      bloodPressure: validation.getOrThrow(),
      pulseBpm: pulseBpm,
      recordedAt: HealthTimestamp(
        utcTime: effectiveRecorded,
        timezoneOffsetMinutes: (recordedAt ?? now).timeZoneOffset.inMinutes,
      ),
      source: source ?? const HealthDataSource.manual(),
      note: (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
      isSynced: false,
      updatedAt: now,
    );

    final res = await _bpSyncedRepo.saveMutation(
      entity: entry,
      operationType: OutboxOperationType.create,
      idempotencyKey: idempotencyKey?.trim(),
    );
    if (res.isFailure) return Result.failure(res.failureOrNull!);
    return Result.success(entry);
  }

  @override
  Future<Result<BloodPressureEntry>> updateBloodPressure({
    required String id,
    required double systolicMmHg,
    required double diastolicMmHg,
    int? pulseBpm,
    String? note,
  }) async {
    final existing = await _bpLocal.getById(id);
    if (existing == null || existing.isDeleted) {
      return const Result.failure(
        ValidationFailure(message: 'Blood pressure entry not found.'),
      );
    }

    final now = _nowUtc();
    final validation = VitalsValidator.validateBloodPressure(
      userId: existing.userId,
      systolicMmHg: systolicMmHg,
      diastolicMmHg: diastolicMmHg,
      pulseBpm: pulseBpm,
      recordedAtUtc: existing.recordedAt.utcTime,
      nowUtc: now,
    );
    if (validation.isFailure) {
      return Result.failure(validation.failureOrNull!);
    }

    final trimmedNote = note?.trim();
    final updated = existing.copyWith(
      bloodPressure: validation.getOrThrow(),
      pulseBpm: pulseBpm,
      clearPulse: pulseBpm == null,
      note: trimmedNote,
      clearNote: note != null && trimmedNote!.isEmpty,
      syncVersion: existing.syncVersion + 1,
      isSynced: false,
      updatedAt: now,
    );

    final res = await _bpSyncedRepo.saveMutation(
      entity: updated,
      operationType: OutboxOperationType.update,
    );
    if (res.isFailure) return Result.failure(res.failureOrNull!);
    return Result.success(updated);
  }

  @override
  Future<Result<void>> deleteBloodPressure(String id) async {
    final existing = await _bpLocal.getById(id);
    if (existing == null || existing.isDeleted) {
      return const Result.failure(
        ValidationFailure(message: 'Blood pressure entry not found.'),
      );
    }

    final now = _nowUtc();
    final tombstone = existing.copyWith(
      clearPulse: true,
      clearNote: true,
      isDeleted: true,
      syncVersion: existing.syncVersion + 1,
      isSynced: false,
      updatedAt: now,
    );

    await _bpLocal.upsertLocal(tombstone, isSynced: false);
    final res = await _outboxQueue.enqueue(
      OutboxOperation(
        id: 'op_del_${tombstone.id}_${now.microsecondsSinceEpoch}',
        entityType: 'health_blood_pressure',
        entityId: tombstone.id,
        operation: OutboxOperationType.delete,
        payload: tombstone.toSyncJson(),
        idempotencyKey: 'del_${tombstone.id}_${now.microsecondsSinceEpoch}',
        createdAt: now,
        updatedAt: now,
      ),
    );
    if (res.isFailure) return Result.failure(res.failureOrNull!);
    return const Result.success(null);
  }

  @override
  Future<Result<List<BloodPressureEntry>>> getBloodPressureHistory(
    String userId,
  ) async {
    final all = await _bpLocal.getAll();
    return Result.success(_filterSortBp(all, userId));
  }

  @override
  Stream<List<BloodPressureEntry>> watchBloodPressureHistory(String userId) {
    return _bpLocal.watchAll().map((all) => _filterSortBp(all, userId));
  }

  @override
  Future<Result<MergeReport>> syncBloodPressureFromServer(String userId) {
    return _bpSyncedRepo.fetchAndMerge();
  }

  @override
  Future<Result<GlucoseEntry>> logGlucose({
    required String userId,
    required double value,
    required HealthUnit unit,
    GlucoseMealContext mealContext = GlucoseMealContext.unspecified,
    HealthDataSource? source,
    DateTime? recordedAt,
    String? note,
    String? idempotencyKey,
  }) async {
    final now = _nowUtc();
    final effectiveRecorded = (recordedAt ?? now).toUtc();

    final validation = VitalsValidator.validateGlucose(
      userId: userId,
      value: value,
      unit: unit,
      mealContext: mealContext,
      recordedAtUtc: effectiveRecorded,
      nowUtc: now,
    );
    if (validation.isFailure) {
      return Result.failure(validation.failureOrNull!);
    }

    if (idempotencyKey != null && idempotencyKey.trim().isNotEmpty) {
      final existingOp = await _outboxQueue.getByIdempotencyKey(
        idempotencyKey.trim(),
      );
      if (existingOp != null) {
        final existing = await _glucoseLocal.getById(existingOp.entityId);
        if (existing != null && !existing.isDeleted) {
          return Result.success(existing);
        }
        return const Result.failure(
          ConflictFailure(message: 'Duplicate glucose log queued.'),
        );
      }
    }

    final trimmedNote = note?.trim();
    final entry = GlucoseEntry(
      id: _nextId('glu'),
      userId: userId.trim(),
      glucose: validation.getOrThrow(),
      originalValue: value,
      originalUnit: unit,
      recordedAt: HealthTimestamp(
        utcTime: effectiveRecorded,
        timezoneOffsetMinutes: (recordedAt ?? now).timeZoneOffset.inMinutes,
      ),
      source: source ?? const HealthDataSource.manual(),
      note: (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
      isSynced: false,
      updatedAt: now,
    );

    final res = await _glucoseSyncedRepo.saveMutation(
      entity: entry,
      operationType: OutboxOperationType.create,
      idempotencyKey: idempotencyKey?.trim(),
    );
    if (res.isFailure) return Result.failure(res.failureOrNull!);
    return Result.success(entry);
  }

  @override
  Future<Result<GlucoseEntry>> updateGlucose({
    required String id,
    required double value,
    required HealthUnit unit,
    GlucoseMealContext mealContext = GlucoseMealContext.unspecified,
    String? note,
  }) async {
    final existing = await _glucoseLocal.getById(id);
    if (existing == null || existing.isDeleted) {
      return const Result.failure(
        ValidationFailure(message: 'Glucose entry not found.'),
      );
    }

    final now = _nowUtc();
    final validation = VitalsValidator.validateGlucose(
      userId: existing.userId,
      value: value,
      unit: unit,
      mealContext: mealContext,
      recordedAtUtc: existing.recordedAt.utcTime,
      nowUtc: now,
    );
    if (validation.isFailure) {
      return Result.failure(validation.failureOrNull!);
    }

    final trimmedNote = note?.trim();
    final updated = existing.copyWith(
      glucose: validation.getOrThrow(),
      originalValue: value,
      originalUnit: unit,
      note: trimmedNote,
      clearNote: note != null && trimmedNote!.isEmpty,
      syncVersion: existing.syncVersion + 1,
      isSynced: false,
      updatedAt: now,
    );

    final res = await _glucoseSyncedRepo.saveMutation(
      entity: updated,
      operationType: OutboxOperationType.update,
    );
    if (res.isFailure) return Result.failure(res.failureOrNull!);
    return Result.success(updated);
  }

  @override
  Future<Result<void>> deleteGlucose(String id) async {
    final existing = await _glucoseLocal.getById(id);
    if (existing == null || existing.isDeleted) {
      return const Result.failure(
        ValidationFailure(message: 'Glucose entry not found.'),
      );
    }

    final now = _nowUtc();
    final tombstone = existing.copyWith(
      clearNote: true,
      isDeleted: true,
      syncVersion: existing.syncVersion + 1,
      isSynced: false,
      updatedAt: now,
    );

    await _glucoseLocal.upsertLocal(tombstone, isSynced: false);
    final res = await _outboxQueue.enqueue(
      OutboxOperation(
        id: 'op_del_${tombstone.id}_${now.microsecondsSinceEpoch}',
        entityType: 'health_glucose',
        entityId: tombstone.id,
        operation: OutboxOperationType.delete,
        payload: tombstone.toSyncJson(),
        idempotencyKey: 'del_${tombstone.id}_${now.microsecondsSinceEpoch}',
        createdAt: now,
        updatedAt: now,
      ),
    );
    if (res.isFailure) return Result.failure(res.failureOrNull!);
    return const Result.success(null);
  }

  @override
  Future<Result<List<GlucoseEntry>>> getGlucoseHistory(String userId) async {
    final all = await _glucoseLocal.getAll();
    return Result.success(_filterSortGlucose(all, userId));
  }

  @override
  Stream<List<GlucoseEntry>> watchGlucoseHistory(String userId) {
    return _glucoseLocal.watchAll().map(
      (all) => _filterSortGlucose(all, userId),
    );
  }

  @override
  Future<Result<MergeReport>> syncGlucoseFromServer(String userId) {
    return _glucoseSyncedRepo.fetchAndMerge();
  }
}
