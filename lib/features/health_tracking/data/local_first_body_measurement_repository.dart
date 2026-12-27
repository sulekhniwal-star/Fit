import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';
import 'package:fitkarma/core/sync/outbox_queue_contract.dart';
import 'package:fitkarma/core/sync/repository/conflict_strategy.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/repository/synced_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/body_measurements/body_measurement_entry.dart';
import 'package:fitkarma/features/health_tracking/domain/body_measurements/body_measurement_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/body_measurements/body_measurement_validator.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';

/// Local-first [BodyMeasurementRepository] backed by [SyncedRepository] and [IOutboxQueue].
class LocalFirstBodyMeasurementRepository implements BodyMeasurementRepository {
  final ILocalSyncDataSource<BodyMeasurementEntry> _local;
  final IOutboxQueue _outboxQueue;
  final SyncedRepository<BodyMeasurementEntry> _syncedRepo;
  final DateTime Function() _nowUtc;
  int _idCounter = 0;

  LocalFirstBodyMeasurementRepository({
    required this._local,
    required IRemoteSyncDataSource<BodyMeasurementEntry> remote,
    required this._outboxQueue,
    DateTime Function()? nowUtc,
  }) : _nowUtc = nowUtc ?? (() => DateTime.now().toUtc()),
       _syncedRepo = SyncedRepository<BodyMeasurementEntry>(
         entityType: 'health_body_measurements',
         local: _local,
         remote: remote,
         outboxQueue: _outboxQueue,
         conflictStrategy: const TimestampLastWriteWinsStrategy(),
         nowUtc: nowUtc,
       );

  SyncedRepository<BodyMeasurementEntry> get syncedRepository => _syncedRepo;

  String _nextId() {
    _idCounter++;
    return 'bm-${_nowUtc().microsecondsSinceEpoch}-$_idCounter';
  }

  static List<BodyMeasurementEntry> _filterAndSort(
    List<BodyMeasurementEntry> all,
    String userId,
  ) {
    final filtered = all
        .where((e) => !e.isDeleted && e.userId == userId)
        .toList(growable: false);
    filtered.sort(
      (a, b) => b.recordedAt.utcTime.compareTo(a.recordedAt.utcTime),
    );
    return filtered;
  }

  @override
  Future<Result<BodyMeasurementEntry>> logMeasurement({
    required String userId,
    LengthUnit unit = LengthUnit.cm,
    double? waist,
    double? hip,
    double? chest,
    double? arm,
    double? thigh,
    double? bodyFatPercent,
    DateTime? recordedAt,
    String? note,
    String? idempotencyKey,
  }) async {
    final now = _nowUtc();
    final effectiveRecorded = (recordedAt ?? now).toUtc();

    final validation = BodyMeasurementValidator.normalizeAndValidate(
      userId: userId,
      unit: unit,
      waist: waist,
      hip: hip,
      chest: chest,
      arm: arm,
      thigh: thigh,
      bodyFatPercent: bodyFatPercent,
      recordedAtUtc: effectiveRecorded,
      nowUtc: now,
    );
    if (validation.isFailure) {
      return Result.failure(validation.failureOrNull!);
    }
    final v = validation.getOrThrow();

    if (idempotencyKey != null && idempotencyKey.trim().isNotEmpty) {
      final existingOp = await _outboxQueue.getByIdempotencyKey(
        idempotencyKey.trim(),
      );
      if (existingOp != null) {
        final existingEntry = await _local.getById(existingOp.entityId);
        if (existingEntry != null && !existingEntry.isDeleted) {
          return Result.success(existingEntry);
        }
        return const Result.failure(
          ConflictFailure(
            message: 'Duplicate body measurement request already queued.',
          ),
        );
      }
    }

    final trimmedNote = note?.trim();
    final entry = BodyMeasurementEntry(
      id: _nextId(),
      userId: userId.trim(),
      waistCm: v.waistCm,
      hipCm: v.hipCm,
      chestCm: v.chestCm,
      armCm: v.armCm,
      thighCm: v.thighCm,
      bodyFatPercent: v.bodyFatPercent,
      originalUnit: unit,
      recordedAt: HealthTimestamp(
        utcTime: effectiveRecorded,
        timezoneOffsetMinutes: (recordedAt ?? now).timeZoneOffset.inMinutes,
      ),
      note: (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
      isSynced: false,
      updatedAt: now,
    );

    final res = await _syncedRepo.saveMutation(
      entity: entry,
      operationType: OutboxOperationType.create,
      idempotencyKey: idempotencyKey?.trim(),
    );
    if (res.isFailure) return Result.failure(res.failureOrNull!);
    return Result.success(entry);
  }

  @override
  Future<Result<BodyMeasurementEntry>> updateMeasurement({
    required String id,
    LengthUnit unit = LengthUnit.cm,
    double? waist,
    double? hip,
    double? chest,
    double? arm,
    double? thigh,
    double? bodyFatPercent,
    DateTime? recordedAt,
    String? note,
  }) async {
    final existing = await _local.getById(id);
    if (existing == null || existing.isDeleted) {
      return const Result.failure(
        ValidationFailure(message: 'Body measurement entry not found.'),
      );
    }

    final now = _nowUtc();
    final effectiveRecorded = (recordedAt ?? existing.recordedAt.utcTime).toUtc();

    final validation = BodyMeasurementValidator.normalizeAndValidate(
      userId: existing.userId,
      unit: unit,
      waist: waist,
      hip: hip,
      chest: chest,
      arm: arm,
      thigh: thigh,
      bodyFatPercent: bodyFatPercent,
      recordedAtUtc: effectiveRecorded,
      nowUtc: now,
    );
    if (validation.isFailure) {
      return Result.failure(validation.failureOrNull!);
    }
    final v = validation.getOrThrow();

    final trimmedNote = note?.trim();
    final updated = existing.copyWith(
      waistCm: v.waistCm,
      clearWaist: v.waistCm == null,
      hipCm: v.hipCm,
      clearHip: v.hipCm == null,
      chestCm: v.chestCm,
      clearChest: v.chestCm == null,
      armCm: v.armCm,
      clearArm: v.armCm == null,
      thighCm: v.thighCm,
      clearThigh: v.thighCm == null,
      bodyFatPercent: v.bodyFatPercent,
      clearBodyFat: v.bodyFatPercent == null,
      originalUnit: unit,
      recordedAt: recordedAt != null
          ? HealthTimestamp.fromDateTime(recordedAt)
          : existing.recordedAt,
      note: trimmedNote,
      clearNote: note != null && trimmedNote!.isEmpty,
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
  Future<Result<void>> deleteMeasurement(String id) async {
    final existing = await _local.getById(id);
    if (existing == null || existing.isDeleted) {
      return const Result.failure(
        ValidationFailure(message: 'Body measurement entry not found.'),
      );
    }

    final now = _nowUtc();
    final tombstone = existing.copyWith(
      isDeleted: true,
      syncVersion: existing.syncVersion + 1,
      isSynced: false,
      updatedAt: now,
    );

    await _local.upsertLocal(tombstone, isSynced: false);
    final res = await _outboxQueue.enqueue(
      OutboxOperation(
        id: 'op_del_${tombstone.id}_${now.microsecondsSinceEpoch}',
        entityType: 'health_body_measurements',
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
  Future<Result<List<BodyMeasurementEntry>>> getHistory(
    String userId, {
    int limit = 50,
  }) async {
    final all = await _local.getAll();
    final sorted = _filterAndSort(all, userId);
    if (sorted.length > limit) {
      return Result.success(sorted.sublist(0, limit));
    }
    return Result.success(sorted);
  }

  @override
  Stream<List<BodyMeasurementEntry>> watchHistory(String userId) {
    return _local.watchAll().map((all) => _filterAndSort(all, userId));
  }

  @override
  Future<Result<MergeReport>> syncFromServer(String userId) {
    return _syncedRepo.fetchAndMerge();
  }
}
