import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';
import 'package:fitkarma/core/sync/outbox_queue_contract.dart';
import 'package:fitkarma/core/sync/repository/conflict_strategy.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/repository/synced_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_confidence.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_source.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';
import 'package:fitkarma/features/health_tracking/domain/steps/step_entry.dart';
import 'package:fitkarma/features/health_tracking/domain/steps/step_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/steps/step_validator.dart';

/// Local-first [StepRepository] supporting manual fallback, OS provider import
/// deduplication, daily/historical aggregation, and outbox sync.
class LocalFirstStepRepository implements StepRepository {
  final ILocalSyncDataSource<StepEntry> _local;
  final IOutboxQueue _outboxQueue;
  final SyncedRepository<StepEntry> _syncedRepo;
  final DateTime Function() _nowUtc;
  int _idCounter = 0;

  LocalFirstStepRepository({
    required this._local,
    required IRemoteSyncDataSource<StepEntry> remote,
    required this._outboxQueue,
    DateTime Function()? nowUtc,
  }) : _nowUtc = nowUtc ?? (() => DateTime.now().toUtc()),
       _syncedRepo = SyncedRepository<StepEntry>(
         entityType: 'health_steps',
         local: _local,
         remote: remote,
         outboxQueue: _outboxQueue,
         conflictStrategy: const TimestampLastWriteWinsStrategy(),
         nowUtc: nowUtc,
       );

  SyncedRepository<StepEntry> get syncedRepository => _syncedRepo;

  String _nextId() {
    _idCounter++;
    return 'stp-${_nowUtc().microsecondsSinceEpoch}-$_idCounter';
  }

  @override
  Future<Result<StepEntry>> logManualSteps({
    required String userId,
    required int stepCount,
    DateTime? date,
    String? idempotencyKey,
  }) async {
    final now = _nowUtc();
    final effectiveDate = (date ?? now).toUtc();

    final validation = StepValidator.validate(
      userId: userId,
      stepCount: stepCount,
      date: effectiveDate,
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
        final existingEntry = await _local.getById(existingOp.entityId);
        if (existingEntry != null && !existingEntry.isDeleted) {
          return Result.success(existingEntry);
        }
      }
    }

    final dayStart = DateTime.utc(
      effectiveDate.year,
      effectiveDate.month,
      effectiveDate.day,
    );
    final offsetMin = (date ?? now).timeZoneOffset.inMinutes;
    final entry = StepEntry(
      id: _nextId(),
      userId: userId.trim(),
      localDate: dayStart,
      stepCount: stepCount,
      timeRange: HealthTimeRange(
        start: HealthTimestamp(
          utcTime: dayStart,
          timezoneOffsetMinutes: offsetMin,
        ),
        end: HealthTimestamp(
          utcTime: effectiveDate,
          timezoneOffsetMinutes: offsetMin,
        ),
      ),
      source: const HealthDataSource.manual(),
      confidence: HealthConfidence.high(isUserVerified: true),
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
  Future<Result<List<StepEntry>>> importProviderSteps({
    required String userId,
    required List<StepEntry> entries,
  }) async {
    final existingAll = await _local.getAll();
    final existingExternalIds = existingAll
        .where((e) => !e.isDeleted && e.userId == userId)
        .map((e) => e.source.externalRecordId)
        .whereType<String>()
        .toSet();

    final imported = <StepEntry>[];
    for (final entry in entries) {
      final extId = entry.source.externalRecordId;
      if (extId != null && existingExternalIds.contains(extId)) {
        continue;
      }

      final normalized = entry.copyWith(
        userId: userId.trim(),
        isSynced: false,
        updatedAt: _nowUtc(),
      );
      final saveRes = await _syncedRepo.saveMutation(
        entity: normalized,
        operationType: OutboxOperationType.upsert,
        idempotencyKey: extId != null
            ? 'ext_steps_${userId.trim()}_$extId'
            : null,
      );
      if (saveRes.isFailure) {
        return Result.failure(saveRes.failureOrNull!);
      }
      if (extId != null) {
        existingExternalIds.add(extId);
      }
      imported.add(normalized);
    }

    return Result.success(List<StepEntry>.unmodifiable(imported));
  }

  @override
  Future<Result<void>> deleteStepEntry(String id) async {
    final existing = await _local.getById(id);
    if (existing == null || existing.isDeleted) {
      return const Result.failure(
        ValidationFailure(message: 'Step entry not found.'),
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
    final enqueueRes = await _outboxQueue.enqueue(
      OutboxOperation(
        id: 'op_del_${tombstone.id}_${now.microsecondsSinceEpoch}',
        entityType: 'health_steps',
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
  Future<Result<DailyStepSummary>> getDailySummary(
    String userId,
    DateTime date, {
    int dailyGoal = 8000,
  }) async {
    final normalizedDate = DateTime.utc(date.year, date.month, date.day);
    final all = await _local.getAll();
    final active = all
        .where(
          (e) =>
              !e.isDeleted &&
              e.userId == userId &&
              e.localDate == normalizedDate,
        )
        .toList(growable: false);

    if (active.isEmpty) {
      return Result.success(
        DailyStepSummary(
          localDate: normalizedDate,
          totalSteps: 0,
          dailyGoal: dailyGoal,
          sources: const [],
          entries: const [],
          allSynced: true,
        ),
      );
    }

    return Result.success(
      DailyStepSummary.aggregateByDay(active, dailyGoal: dailyGoal).first,
    );
  }

  @override
  Future<Result<List<DailyStepSummary>>> getHistoricalDays(
    String userId, {
    int days = 7,
    int dailyGoal = 8000,
  }) async {
    final all = await _local.getAll();
    final active = all
        .where((e) => !e.isDeleted && e.userId == userId)
        .toList(growable: false);
    final summaries = DailyStepSummary.aggregateByDay(
      active,
      dailyGoal: dailyGoal,
    );
    return Result.success(summaries.take(days).toList(growable: false));
  }

  @override
  Stream<List<DailyStepSummary>> watchDailySummaries(
    String userId, {
    int dailyGoal = 8000,
  }) {
    return _local.watchAll().map((all) {
      final active = all
          .where((e) => !e.isDeleted && e.userId == userId)
          .toList(growable: false);
      return DailyStepSummary.aggregateByDay(active, dailyGoal: dailyGoal);
    });
  }

  @override
  Future<Result<MergeReport>> syncFromServer(String userId) {
    return _syncedRepo.fetchAndMerge();
  }
}
