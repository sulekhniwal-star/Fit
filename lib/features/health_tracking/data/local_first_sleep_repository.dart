import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';
import 'package:fitkarma/core/sync/outbox_queue_contract.dart';
import 'package:fitkarma/core/sync/repository/conflict_strategy.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/repository/synced_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_source.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';
import 'package:fitkarma/features/health_tracking/domain/sleep/sleep_entry.dart';
import 'package:fitkarma/features/health_tracking/domain/sleep/sleep_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/sleep/sleep_validator.dart';

/// Local-first [SleepRepository] backed by [SyncedRepository] and [IOutboxQueue].
class LocalFirstSleepRepository implements SleepRepository {
  final ILocalSyncDataSource<SleepEntry> _local;
  final IOutboxQueue _outboxQueue;
  final SyncedRepository<SleepEntry> _syncedRepo;
  final DateTime Function() _nowUtc;
  int _idCounter = 0;

  LocalFirstSleepRepository({
    required this._local,
    required IRemoteSyncDataSource<SleepEntry> remote,
    required this._outboxQueue,
    DateTime Function()? nowUtc,
  }) : _nowUtc = nowUtc ?? (() => DateTime.now().toUtc()),
       _syncedRepo = SyncedRepository<SleepEntry>(
         entityType: 'sleep_recovery_logs',
         local: _local,
         remote: remote,
         outboxQueue: _outboxQueue,
         conflictStrategy: const TimestampLastWriteWinsStrategy(),
         nowUtc: nowUtc,
       );

  SyncedRepository<SleepEntry> get syncedRepository => _syncedRepo;

  String _nextId() {
    _idCounter++;
    return 'slp-${_nowUtc().microsecondsSinceEpoch}-$_idCounter';
  }

  List<SleepEntry> _filterAndSort(List<SleepEntry> all, String userId) {
    final items = all
        .where((e) => e.userId == userId && !e.isDeleted)
        .toList(growable: false);
    items.sort((a, b) {
      final byDate = b.sleepDate.compareTo(a.sleepDate);
      if (byDate != 0) return byDate;
      return b.bedtimeRange.end.utcTime.compareTo(a.bedtimeRange.end.utcTime);
    });
    return items;
  }

  @override
  Future<Result<SleepEntry>> logSleep({
    required String userId,
    required HealthTimestamp bedtime,
    required HealthTimestamp wakeTime,
    double deepMinutes = 0,
    double remMinutes = 0,
    double lightMinutes = 0,
    double awakeMinutes = 0,
    double? sleepScore,
    int? recoveryScore,
    int? qualityRating,
    String? note,
    HealthDataSource? source,
    String? idempotencyKey,
  }) async {
    final now = _nowUtc();
    final validation = SleepValidator.validate(
      userId: userId,
      bedtime: bedtime,
      wakeTime: wakeTime,
      deepMinutes: deepMinutes,
      remMinutes: remMinutes,
      lightMinutes: lightMinutes,
      awakeMinutes: awakeMinutes,
      sleepScore: sleepScore,
      recoveryScore: recoveryScore,
      qualityRating: qualityRating,
      nowUtc: now,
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
        final existingEntry = await _local.getById(existingOp.entityId);
        if (existingEntry != null && !existingEntry.isDeleted) {
          return Result.success(existingEntry);
        }
        return const Result.failure(
          ConflictFailure(
            message: 'Duplicate sleep log request already queued.',
          ),
        );
      }
    }

    final trimmedNote = note?.trim();
    final entry = SleepEntry(
      id: _nextId(),
      userId: userId.trim(),
      bedtimeRange: validated.bedtimeRange,
      sleep: validated.sleep,
      recoveryScore: validated.recoveryScore,
      qualityRating: validated.qualityRating,
      note: (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
      source: source ?? const HealthDataSource.manual(),
      updatedAt: now,
      isSynced: false,
    );

    final savedRes = await _syncedRepo.saveMutation(
      entity: entry,
      operationType: OutboxOperationType.create,
      idempotencyKey: idempotencyKey?.trim(),
    );
    if (savedRes.isFailure) {
      return Result.failure(savedRes.failureOrNull!);
    }
    return Result.success(entry);
  }

  @override
  Future<Result<SleepEntry>> updateSleep({
    required String id,
    required HealthTimestamp bedtime,
    required HealthTimestamp wakeTime,
    double deepMinutes = 0,
    double remMinutes = 0,
    double lightMinutes = 0,
    double awakeMinutes = 0,
    double? sleepScore,
    int? recoveryScore,
    int? qualityRating,
    String? note,
  }) async {
    final existing = await _local.getById(id);
    if (existing == null || existing.isDeleted) {
      return const Result.failure(
        ValidationFailure(message: 'Sleep entry not found.'),
      );
    }

    final now = _nowUtc();
    final validation = SleepValidator.validate(
      userId: existing.userId,
      bedtime: bedtime,
      wakeTime: wakeTime,
      deepMinutes: deepMinutes,
      remMinutes: remMinutes,
      lightMinutes: lightMinutes,
      awakeMinutes: awakeMinutes,
      sleepScore: sleepScore,
      recoveryScore: recoveryScore,
      qualityRating: qualityRating,
      nowUtc: now,
    );
    if (validation.isFailure) {
      return Result.failure(validation.failureOrNull!);
    }
    final validated = validation.getOrThrow();

    final trimmedNote = note?.trim();
    final updated = existing.copyWith(
      sleepDate: DateTime.utc(
        validated.bedtimeRange.end.toLocalWallClock().year,
        validated.bedtimeRange.end.toLocalWallClock().month,
        validated.bedtimeRange.end.toLocalWallClock().day,
      ),
      bedtimeRange: validated.bedtimeRange,
      sleep: validated.sleep,
      recoveryScore: validated.recoveryScore,
      clearRecoveryScore: validated.recoveryScore == null,
      qualityRating: validated.qualityRating,
      clearQualityRating: validated.qualityRating == null,
      note: (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
      clearNote: trimmedNote == null || trimmedNote.isEmpty,
      syncVersion: existing.syncVersion + 1,
      isSynced: false,
      updatedAt: now,
    );

    final savedRes = await _syncedRepo.saveMutation(
      entity: updated,
      operationType: OutboxOperationType.update,
    );
    if (savedRes.isFailure) {
      return Result.failure(savedRes.failureOrNull!);
    }
    return Result.success(updated);
  }

  @override
  Future<Result<void>> deleteSleep(String id) async {
    final existing = await _local.getById(id);
    if (existing == null || existing.isDeleted) {
      return const Result.failure(
        ValidationFailure(message: 'Sleep entry not found.'),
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
        entityType: 'sleep_recovery_logs',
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
  Future<Result<List<SleepEntry>>> getNightlyHistory(
    String userId, {
    int limit = 30,
  }) async {
    final all = await _local.getAll();
    final sorted = _filterAndSort(all, userId);
    if (sorted.length > limit) {
      return Result.success(sorted.sublist(0, limit));
    }
    return Result.success(sorted);
  }

  @override
  Stream<List<SleepEntry>> watchNightlyHistory(String userId) {
    return _local.watchAll().map((all) => _filterAndSort(all, userId));
  }

  @override
  Future<Result<MergeReport>> syncFromServer(String userId) {
    return _syncedRepo.fetchAndMerge();
  }
}
