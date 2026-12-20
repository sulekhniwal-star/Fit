import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';
import 'package:fitkarma/core/sync/outbox_queue_contract.dart';
import 'package:fitkarma/core/sync/repository/conflict_strategy.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/repository/synced_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';
import 'package:fitkarma/features/health_tracking/domain/mood/mood_entry.dart';
import 'package:fitkarma/features/health_tracking/domain/mood/mood_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/mood/mood_validator.dart';

/// Local-first [MoodRepository] backed by [SyncedRepository] and [IOutboxQueue].
class LocalFirstMoodRepository implements MoodRepository {
  final ILocalSyncDataSource<MoodEntry> _local;
  final IOutboxQueue _outboxQueue;
  final SyncedRepository<MoodEntry> _syncedRepo;
  final DateTime Function() _nowUtc;
  int _idCounter = 0;

  LocalFirstMoodRepository({
    required this._local,
    required IRemoteSyncDataSource<MoodEntry> remote,
    required this._outboxQueue,
    DateTime Function()? nowUtc,
  }) : _nowUtc = nowUtc ?? (() => DateTime.now().toUtc()),
       _syncedRepo = SyncedRepository<MoodEntry>(
         entityType: 'health_mood',
         local: _local,
         remote: remote,
         outboxQueue: _outboxQueue,
         conflictStrategy: const TimestampLastWriteWinsStrategy(),
         nowUtc: nowUtc,
       );

  SyncedRepository<MoodEntry> get syncedRepository => _syncedRepo;

  String _nextId() {
    _idCounter++;
    return 'mood-${_nowUtc().microsecondsSinceEpoch}-$_idCounter';
  }

  static List<MoodEntry> _filterAndSort(List<MoodEntry> all, String userId) {
    final filtered = all
        .where((e) => !e.isDeleted && e.userId == userId)
        .toList(growable: false);
    filtered.sort(
      (a, b) => b.recordedAt.utcTime.compareTo(a.recordedAt.utcTime),
    );
    return filtered;
  }

  @override
  Future<Result<MoodEntry>> logMood({
    required String userId,
    required MoodLevel mood,
    String? note,
    DateTime? recordedAt,
    String? idempotencyKey,
  }) async {
    final now = _nowUtc();
    final effectiveRecorded = (recordedAt ?? now).toUtc();

    final validation = MoodValidator.validate(
      userId: userId,
      mood: mood,
      note: note,
      recordedAtUtc: effectiveRecorded,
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
            message: 'Duplicate mood entry request already queued.',
          ),
        );
      }
    }

    final entry = MoodEntry(
      id: _nextId(),
      userId: userId.trim(),
      mood: validated.mood,
      note: validated.note,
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
  Future<Result<void>> deleteMood(String id) async {
    final existing = await _local.getById(id);
    if (existing == null || existing.isDeleted) {
      return const Result.failure(
        ValidationFailure(message: 'Mood entry not found.'),
      );
    }

    final now = _nowUtc();
    final tombstone = existing.copyWith(
      isDeleted: true,
      clearNote: true,
      syncVersion: existing.syncVersion + 1,
      isSynced: false,
      updatedAt: now,
    );

    await _local.upsertLocal(tombstone, isSynced: false);
    final res = await _outboxQueue.enqueue(
      OutboxOperation(
        id: 'op_del_${tombstone.id}_${now.microsecondsSinceEpoch}',
        entityType: 'health_mood',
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
  Future<Result<List<MoodEntry>>> getHistory(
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
  Stream<List<MoodEntry>> watchHistory(String userId) {
    return _local.watchAll().map((all) => _filterAndSort(all, userId));
  }

  @override
  Future<Result<MergeReport>> syncFromServer(String userId) {
    return _syncedRepo.fetchAndMerge();
  }
}
