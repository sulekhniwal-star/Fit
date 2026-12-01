import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';
import 'package:fitkarma/core/sync/outbox_queue_contract.dart';
import 'package:fitkarma/core/sync/realtime/realtime_models.dart';
import 'package:fitkarma/core/sync/repository/conflict_strategy.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/repository/syncable_entity.dart';

class MergeReport {
  final int mergedCount;
  final int skippedLocalDirtyCount;
  final List<ConflictFailure> conflicts;

  const MergeReport({
    required this.mergedCount,
    required this.skippedLocalDirtyCount,
    required this.conflicts,
  });

  bool get hasConflicts => conflicts.isNotEmpty;
}

/// Reusable local-first repository synchronization framework bridging
/// Drift ([ILocalSyncDataSource]) and Supabase ([IRemoteSyncDataSource])
/// via [IOutboxQueue] (ADR-030).
class SyncedRepository<TEntity extends SyncableEntity> {
  final String entityType;
  final ILocalSyncDataSource<TEntity> _local;
  final IRemoteSyncDataSource<TEntity> _remote;
  final IOutboxQueue _outboxQueue;
  final ConflictResolutionStrategy<TEntity> _conflictStrategy;
  final DateTime Function() _nowUtc;

  SyncedRepository({
    required this.entityType,
    required this._local,
    required this._remote,
    required this._outboxQueue,
    this._conflictStrategy = const TimestampLastWriteWinsStrategy(),
    DateTime Function()? nowUtc,
  }) : _nowUtc = nowUtc ?? (() => DateTime.now().toUtc());

  // --- Local Source of Truth ---
  Future<TEntity?> getById(String id) => _local.getById(id);
  Future<List<TEntity>> getAll() => _local.getAll();
  Stream<TEntity?> watchById(String id) => _local.watchById(id);
  Stream<List<TEntity>> watchAll() => _local.watchAll();

  /// Optimistically writes locally with `isSynced = false` and enqueues
  /// an idempotent [OutboxOperation] for background push.
  Future<Result<OutboxEnqueueResult>> saveMutation({
    required TEntity entity,
    OutboxOperationType operationType = OutboxOperationType.upsert,
    String? idempotencyKey,
    Map<String, dynamic> metadata = const {},
  }) async {
    final now = _nowUtc();
    if (operationType == OutboxOperationType.delete) {
      await _local.deleteLocal(entity.syncEntityId);
    } else {
      await _local.upsertLocal(entity, isSynced: false);
    }

    final effectiveIdem =
        idempotencyKey ??
        '${entityType}_${entity.syncEntityId}_${entity.syncUpdatedAt.microsecondsSinceEpoch}';

    return _outboxQueue.enqueue(
      OutboxOperation(
        id: 'op_$effectiveIdem',
        entityType: entityType,
        entityId: entity.syncEntityId,
        operation: operationType,
        payload: entity.toSyncJson(),
        idempotencyKey: effectiveIdem,
        metadata: metadata,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  /// Fetches remote records and merges them into local Drift storage using
  /// the configured [ConflictResolutionStrategy].
  Future<Result<MergeReport>> fetchAndMerge({DateTime? since}) async {
    final remoteRes = await _remote.fetchRemote(since: since);
    if (remoteRes.isFailure) {
      return Result.failure(remoteRes.failureOrNull!);
    }

    final remoteItems = remoteRes.getOrThrow();
    final now = _nowUtc();
    var mergedCount = 0;
    var skippedLocalDirty = 0;
    final conflicts = <ConflictFailure>[];

    for (final remoteEntity in remoteItems) {
      final localEntity = await _local.getById(remoteEntity.syncEntityId);

      // Clean fast-path: absent locally or no unpushed local changes
      if (localEntity == null || localEntity.isSynced) {
        await _local.upsertLocal(
          remoteEntity,
          isSynced: true,
          lastSyncedAt: now,
        );
        mergedCount++;
        continue;
      }

      // Concurrent mutation path: delegate to pluggable strategy
      final resolution = _conflictStrategy.resolve(
        local: localEntity,
        remote: remoteEntity,
      );

      switch (resolution.outcome) {
        case ConflictResolutionOutcome.acceptRemote:
          await _local.upsertLocal(
            resolution.resolvedEntity,
            isSynced: true,
            lastSyncedAt: now,
          );
          mergedCount++;

        case ConflictResolutionOutcome.keepLocal:
          skippedLocalDirty++;

        case ConflictResolutionOutcome.requireManualResolution:
          skippedLocalDirty++;
          if (resolution.conflictFailure != null) {
            conflicts.add(resolution.conflictFailure!);
          }
      }
    }

    return Result.success(
      MergeReport(
        mergedCount: mergedCount,
        skippedLocalDirtyCount: skippedLocalDirty,
        conflicts: List<ConflictFailure>.unmodifiable(conflicts),
      ),
    );
  }

  /// Marks local entity as synced upon server acknowledgement and completes outbox item.
  Future<void> acknowledgePush({
    required TEntity acknowledgedEntity,
    required String operationId,
  }) async {
    await _local.upsertLocal(
      acknowledgedEntity,
      isSynced: true,
      lastSyncedAt: _nowUtc(),
    );
    await _outboxQueue.markCompleted(operationId);
  }

  /// Merges a Supabase Realtime change event through the same repository
  /// conflict/merge pipeline as pulled data, with outbox self-echo
  /// deduplication and stale/reordered event protection (ADR-031).
  Future<Result<MergeReport>> applyRealtimeEvent({
    required RealtimeChangeEvent event,
    required TEntity Function(Map<String, dynamic> json) fromJson,
  }) async {
    // 1. Outbox self-echo deduplication
    final clientIdem = event.clientIdempotencyKey;
    if (clientIdem != null && clientIdem.isNotEmpty) {
      final outboxItem = await _outboxQueue.getByIdempotencyKey(clientIdem);
      if (outboxItem != null) {
        if (outboxItem.status == OutboxStatus.completed) {
          // Already acknowledged via outbox; ignore duplicate echo.
          return const Result.success(
            MergeReport(
              mergedCount: 0,
              skippedLocalDirtyCount: 0,
              conflicts: [],
            ),
          );
        }
        if (event.newRecord != null &&
            event.eventType != RealtimeEventType.delete) {
          await acknowledgePush(
            acknowledgedEntity: fromJson(event.newRecord!),
            operationId: outboxItem.id,
          );
          return const Result.success(
            MergeReport(
              mergedCount: 1,
              skippedLocalDirtyCount: 0,
              conflicts: [],
            ),
          );
        }
      }
    }

    // 2. Delete events
    if (event.eventType == RealtimeEventType.delete) {
      final localEntity = await _local.getById(event.recordId);
      if (localEntity == null) {
        return const Result.success(
          MergeReport(
            mergedCount: 0,
            skippedLocalDirtyCount: 0,
            conflicts: [],
          ),
        );
      }
      if (!localEntity.isSynced) {
        return const Result.success(
          MergeReport(
            mergedCount: 0,
            skippedLocalDirtyCount: 1,
            conflicts: [],
          ),
        );
      }
      await _local.deleteLocal(event.recordId);
      return const Result.success(
        MergeReport(mergedCount: 1, skippedLocalDirtyCount: 0, conflicts: []),
      );
    }

    if (event.newRecord == null) {
      return const Result.success(
        MergeReport(mergedCount: 0, skippedLocalDirtyCount: 0, conflicts: []),
      );
    }

    final remoteEntity = fromJson(event.newRecord!);
    final localEntity = await _local.getById(remoteEntity.syncEntityId);
    final now = _nowUtc();

    if (localEntity == null) {
      await _local.upsertLocal(remoteEntity, isSynced: true, lastSyncedAt: now);
      return const Result.success(
        MergeReport(mergedCount: 1, skippedLocalDirtyCount: 0, conflicts: []),
      );
    }

    // 3. Clean local state: guard against stale/reordered or duplicate events
    if (localEntity.isSynced) {
      final isOlderTimestamp = remoteEntity.syncUpdatedAt.isBefore(
        localEntity.syncUpdatedAt,
      );
      final isOlderVersion = remoteEntity.syncVersion < localEntity.syncVersion;
      final isDuplicate =
          remoteEntity.syncUpdatedAt == localEntity.syncUpdatedAt &&
          remoteEntity.syncVersion == localEntity.syncVersion;

      if (isOlderTimestamp || isOlderVersion || isDuplicate) {
        return const Result.success(
          MergeReport(
            mergedCount: 0,
            skippedLocalDirtyCount: 0,
            conflicts: [],
          ),
        );
      }

      await _local.upsertLocal(remoteEntity, isSynced: true, lastSyncedAt: now);
      return const Result.success(
        MergeReport(mergedCount: 1, skippedLocalDirtyCount: 0, conflicts: []),
      );
    }

    // 4. Concurrent local dirty state: delegate to pluggable ConflictResolutionStrategy
    final resolution = _conflictStrategy.resolve(
      local: localEntity,
      remote: remoteEntity,
    );

    switch (resolution.outcome) {
      case ConflictResolutionOutcome.acceptRemote:
        await _local.upsertLocal(
          resolution.resolvedEntity,
          isSynced: true,
          lastSyncedAt: now,
        );
        return const Result.success(
          MergeReport(mergedCount: 1, skippedLocalDirtyCount: 0, conflicts: []),
        );

      case ConflictResolutionOutcome.keepLocal:
        return const Result.success(
          MergeReport(mergedCount: 0, skippedLocalDirtyCount: 1, conflicts: []),
        );

      case ConflictResolutionOutcome.requireManualResolution:
        return Result.success(
          MergeReport(
            mergedCount: 0,
            skippedLocalDirtyCount: 1,
            conflicts: resolution.conflictFailure != null
                ? [resolution.conflictFailure!]
                : const [],
          ),
        );
    }
  }
}
