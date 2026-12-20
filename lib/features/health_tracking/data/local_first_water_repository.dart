import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';
import 'package:fitkarma/core/sync/outbox_queue_contract.dart';
import 'package:fitkarma/core/sync/repository/conflict_strategy.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/repository/synced_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';
import 'package:fitkarma/features/health_tracking/domain/water/water_entry.dart';
import 'package:fitkarma/features/health_tracking/domain/water/water_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/water/water_validator.dart';

/// Local-first [WaterRepository] backed by [SyncedRepository] and [IOutboxQueue].
class LocalFirstWaterRepository implements WaterRepository {
  final ILocalSyncDataSource<WaterEntry> _local;
  final IOutboxQueue _outboxQueue;
  final SyncedRepository<WaterEntry> _syncedRepo;
  final DateTime Function() _nowUtc;
  int _idCounter = 0;

  LocalFirstWaterRepository({
    required this._local,
    required IRemoteSyncDataSource<WaterEntry> remote,
    required this._outboxQueue,
    DateTime Function()? nowUtc,
  }) : _nowUtc = nowUtc ?? (() => DateTime.now().toUtc()),
       _syncedRepo = SyncedRepository<WaterEntry>(
         entityType: 'health_water',
         local: _local,
         remote: remote,
         outboxQueue: _outboxQueue,
         conflictStrategy: const TimestampLastWriteWinsStrategy(),
         nowUtc: nowUtc,
       );

  SyncedRepository<WaterEntry> get syncedRepository => _syncedRepo;

  String _nextId() {
    _idCounter++;
    return 'wat-${_nowUtc().microsecondsSinceEpoch}-$_idCounter';
  }

  static List<WaterEntry> _filterAndSort(List<WaterEntry> all, String userId) {
    final filtered = all
        .where((e) => !e.isDeleted && e.userId == userId)
        .toList(growable: false);
    filtered.sort(
      (a, b) => b.recordedAt.utcTime.compareTo(a.recordedAt.utcTime),
    );
    return filtered;
  }

  @override
  Future<Result<WaterEntry>> logWater({
    required String userId,
    required double amount,
    required HealthUnit unit,
    DateTime? recordedAt,
    String? idempotencyKey,
  }) async {
    final now = _nowUtc();
    final effectiveRecorded = (recordedAt ?? now).toUtc();

    final validation = WaterValidator.validateAndNormalizeToMl(
      userId: userId,
      amount: amount,
      unit: unit,
      recordedAtUtc: effectiveRecorded,
      nowUtc: now,
    );
    if (validation.isFailure) {
      return Result.failure(validation.failureOrNull!);
    }
    final amountMl = validation.getOrThrow();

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
            message: 'Duplicate water entry request already queued.',
          ),
        );
      }
    }

    final entry = WaterEntry(
      id: _nextId(),
      userId: userId.trim(),
      amountMl: amountMl,
      originalAmount: amount,
      originalUnit: unit,
      recordedAt: HealthTimestamp(
        utcTime: effectiveRecorded,
        timezoneOffsetMinutes: (recordedAt ?? now).timeZoneOffset.inMinutes,
      ),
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
  Future<Result<void>> deleteWater(String id) async {
    final existing = await _local.getById(id);
    if (existing == null || existing.isDeleted) {
      return const Result.failure(
        ValidationFailure(message: 'Water entry not found.'),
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
        entityType: 'health_water',
        entityId: tombstone.id,
        operation: OutboxOperationType.delete,
        payload: tombstone.toSyncJson(),
        idempotencyKey: 'del_${tombstone.id}_${now.microsecondsSinceEpoch}',
        createdAt: now,
        updatedAt: now,
      ),
    );
    if (res.isFailure) {
      return Result.failure(res.failureOrNull!);
    }
    return const Result.success(null);
  }

  @override
  Future<Result<DailyWaterSummary>> getDailySummary(
    String userId,
    DateTime date, {
    int goalMl = 2500,
  }) async {
    final all = await _local.getAll();
    final active = _filterAndSort(all, userId);
    final dayKey = DateTime.utc(date.year, date.month, date.day);
    final summaries = DailyWaterSummary.aggregateByDay(active, goalMl: goalMl);
    for (final s in summaries) {
      if (s.localDate == dayKey) return Result.success(s);
    }
    return Result.success(
      DailyWaterSummary(
        localDate: dayKey,
        totalMl: 0,
        goalMl: goalMl,
        entries: const [],
        allSynced: true,
      ),
    );
  }

  @override
  Future<Result<List<WaterEntry>>> getHistory(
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
  Stream<List<WaterEntry>> watchHistory(String userId) {
    return _local.watchAll().map((all) => _filterAndSort(all, userId));
  }

  @override
  Future<Result<MergeReport>> syncFromServer(String userId) {
    return _syncedRepo.fetchAndMerge();
  }
}
