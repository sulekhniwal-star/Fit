import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';
import 'package:fitkarma/core/sync/outbox_queue_contract.dart';
import 'package:fitkarma/core/sync/repository/conflict_strategy.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/repository/synced_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';
import 'package:fitkarma/features/health_tracking/domain/weight/weight_entry.dart';
import 'package:fitkarma/features/health_tracking/domain/weight/weight_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/weight/weight_validator.dart';

/// Local-first [WeightRepository] backed by [SyncedRepository] and [IOutboxQueue].
class LocalFirstWeightRepository implements WeightRepository {
  final ILocalSyncDataSource<WeightEntry> _local;
  final IOutboxQueue _outboxQueue;
  final SyncedRepository<WeightEntry> _syncedRepo;
  final DateTime Function() _nowUtc;
  int _idCounter = 0;

  LocalFirstWeightRepository({
    required this._local,
    required IRemoteSyncDataSource<WeightEntry> remote,
    required this._outboxQueue,
    DateTime Function()? nowUtc,
  }) : _nowUtc = nowUtc ?? (() => DateTime.now().toUtc()),
       _syncedRepo = SyncedRepository<WeightEntry>(
         entityType: 'health_weight',
         local: _local,
         remote: remote,
         outboxQueue: _outboxQueue,
         conflictStrategy: const TimestampLastWriteWinsStrategy(),
         nowUtc: nowUtc,
       );

  SyncedRepository<WeightEntry> get syncedRepository => _syncedRepo;

  String _nextId() {
    _idCounter++;
    return 'wt-${_nowUtc().microsecondsSinceEpoch}-$_idCounter';
  }

  @override
  Future<Result<WeightEntry>> logWeight({
    required String userId,
    required double value,
    required HealthUnit unit,
    DateTime? recordedAt,
    String? note,
    String? idempotencyKey,
  }) async {
    final now = _nowUtc();
    final effectiveRecorded = (recordedAt ?? now).toUtc();

    final normalizedRes = WeightValidator.normalizeAndValidate(
      userId: userId,
      value: value,
      unit: unit,
      recordedAtUtc: effectiveRecorded,
      nowUtc: now,
    );
    if (normalizedRes.isFailure) {
      return Result.failure(normalizedRes.failureOrNull!);
    }
    final weightKg = normalizedRes.getOrThrow();

    // 1. Idempotency-key duplicate guard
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
            message: 'Duplicate weight entry request already queued.',
          ),
        );
      }
    }

    // 2. Timestamp + value duplicate guard (prevents double-tap duplicates)
    final allLocal = await _local.getAll();
    final hasDuplicate = allLocal.any(
      (e) =>
          !e.isDeleted &&
          e.userId == userId.trim() &&
          (e.recordedAt.utcTime.difference(effectiveRecorded).inSeconds.abs() <=
              1) &&
          (e.weightKg - weightKg).abs() < 0.01,
    );
    if (hasDuplicate) {
      return const Result.failure(
        ConflictFailure(
          message: 'A matching weight entry already exists for this timestamp.',
        ),
      );
    }

    final entry = WeightEntry(
      id: _nextId(),
      userId: userId.trim(),
      weightKg: weightKg,
      originalValue: value,
      originalUnit: unit,
      recordedAt: HealthTimestamp(
        utcTime: effectiveRecorded,
        timezoneOffsetMinutes: (recordedAt ?? now).timeZoneOffset.inMinutes,
      ),
      note: note?.trim().isEmpty == true ? null : note?.trim(),
      isSynced: false,
      updatedAt: now,
    );

    final enqueueRes = await _syncedRepo.saveMutation(
      entity: entry,
      operationType: OutboxOperationType.create,
      idempotencyKey: idempotencyKey?.trim(),
    );
    if (enqueueRes.isFailure) {
      return Result.failure(enqueueRes.failureOrNull!);
    }

    return Result.success(entry);
  }

  @override
  Future<Result<WeightEntry>> updateWeight({
    required String id,
    required double value,
    required HealthUnit unit,
    DateTime? recordedAt,
    String? note,
  }) async {
    final existing = await _local.getById(id);
    if (existing == null || existing.isDeleted) {
      return const Result.failure(
        ValidationFailure(message: 'Weight entry not found.'),
      );
    }

    final now = _nowUtc();
    final effectiveRecorded = (recordedAt ?? existing.recordedAt.utcTime).toUtc();

    final normalizedRes = WeightValidator.normalizeAndValidate(
      userId: existing.userId,
      value: value,
      unit: unit,
      recordedAtUtc: effectiveRecorded,
      nowUtc: now,
    );
    if (normalizedRes.isFailure) {
      return Result.failure(normalizedRes.failureOrNull!);
    }

    final updated = existing.copyWith(
      weightKg: normalizedRes.getOrThrow(),
      originalValue: value,
      originalUnit: unit,
      recordedAt: recordedAt != null
          ? HealthTimestamp.fromDateTime(recordedAt)
          : existing.recordedAt,
      note: note?.trim(),
      clearNote: note != null && note.trim().isEmpty,
      syncVersion: existing.syncVersion + 1,
      isSynced: false,
      updatedAt: now,
    );

    final enqueueRes = await _syncedRepo.saveMutation(
      entity: updated,
      operationType: OutboxOperationType.update,
    );
    if (enqueueRes.isFailure) {
      return Result.failure(enqueueRes.failureOrNull!);
    }

    return Result.success(updated);
  }

  @override
  Future<Result<void>> deleteWeight(String id) async {
    final existing = await _local.getById(id);
    if (existing == null || existing.isDeleted) {
      return const Result.failure(
        ValidationFailure(message: 'Weight entry not found.'),
      );
    }

    final now = _nowUtc();
    final tombstone = existing.copyWith(
      isDeleted: true,
      syncVersion: existing.syncVersion + 1,
      isSynced: false,
      updatedAt: now,
    );

    // Tombstone write locally + outbox delete so offline deletions sync safely.
    await _local.upsertLocal(tombstone, isSynced: false);
    final enqueueRes = await _outboxQueue.enqueue(
      OutboxOperation(
        id: 'op_del_${tombstone.id}_${now.microsecondsSinceEpoch}',
        entityType: 'health_weight',
        entityId: tombstone.id,
        operation: OutboxOperationType.delete,
        payload: tombstone.toSyncJson(),
        idempotencyKey: 'del_${tombstone.id}_${now.microsecondsSinceEpoch}',
        createdAt: now,
        updatedAt: now,
      ),
    );
    if (enqueueRes.isFailure) {
      return Result.failure(enqueueRes.failureOrNull!);
    }
    return const Result.success(null);
  }

  @override
  Future<Result<List<WeightEntry>>> getHistory(String userId) async {
    final all = await _local.getAll();
    return Result.success(_filterAndSort(all, userId));
  }

  @override
  Stream<List<WeightEntry>> watchHistory(String userId) {
    return _local.watchAll().map((all) => _filterAndSort(all, userId));
  }

  @override
  Future<Result<MergeReport>> syncFromServer(String userId) {
    return _syncedRepo.fetchAndMerge();
  }

  static List<WeightEntry> _filterAndSort(
    List<WeightEntry> all,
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
}
