import 'dart:math' as math;

import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';
import 'package:fitkarma/core/sync/outbox_queue_contract.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/repository/syncable_entity.dart';
import 'package:fitkarma/core/sync/repository/synced_repository.dart';

enum ConflictUserChoice { keepMine, keepServer, merge }

class SyncConflictRecord<TEntity extends SyncableEntity> {
  final String entityType;
  final String entityId;
  final TEntity localEntity;
  final TEntity remoteEntity;
  final Map<String, dynamic> localFields;
  final Map<String, dynamic> remoteFields;
  final bool canMerge;
  final DateTime detectedAt;

  const SyncConflictRecord({
    required this.entityType,
    required this.entityId,
    required this.localEntity,
    required this.remoteEntity,
    required this.localFields,
    required this.remoteFields,
    this.canMerge = true,
    required this.detectedAt,
  });
}

typedef MergeEntityFn<TEntity> = TEntity Function(TEntity local, TEntity remote);
typedef BumpVersionFn<TEntity> =
    TEntity Function(TEntity entity, int nextVersion, DateTime updatedAt);

/// Resolves user-facing FK-3003 conflicts without silent data loss (ADR-033).
class ConflictResolutionService<TEntity extends SyncableEntity> {
  final ILocalSyncDataSource<TEntity> _localDataSource;
  final IOutboxQueue _outboxQueue;
  final DateTime Function() _nowUtc;

  ConflictResolutionService({
    required this._localDataSource,
    required this._outboxQueue,
    DateTime Function()? nowUtc,
  }) : _nowUtc = nowUtc ?? (() => DateTime.now().toUtc());

  Future<Result<TEntity>> resolveConflict({
    required SyncConflictRecord<TEntity> conflict,
    required ConflictUserChoice choice,
    required SyncedRepository<TEntity> repository,
    required BumpVersionFn<TEntity> bumpVersion,
    MergeEntityFn<TEntity>? mergeFn,
    String? conflictingOutboxOpId,
  }) async {
    final now = _nowUtc();
    final nextVersion =
        math.max(
          conflict.localEntity.syncVersion,
          conflict.remoteEntity.syncVersion,
        ) +
        1;

    switch (choice) {
      case ConflictUserChoice.keepMine:
        final updated = bumpVersion(conflict.localEntity, nextVersion, now);
        final saveRes = await repository.saveMutation(
          entity: updated,
          operationType: OutboxOperationType.upsert,
        );
        return saveRes.map((_) => updated);

      case ConflictUserChoice.keepServer:
        await _localDataSource.upsertLocal(
          conflict.remoteEntity,
          isSynced: true,
          lastSyncedAt: now,
        );
        if (conflictingOutboxOpId != null) {
          await _outboxQueue.markCompleted(conflictingOutboxOpId);
        }
        return Result.success(conflict.remoteEntity);

      case ConflictUserChoice.merge:
        if (mergeFn == null) {
          return const Result.failure(
            ValidationFailure(
              message: 'Automatic merge is not available for this item.',
            ),
          );
        }
        final merged = bumpVersion(
          mergeFn(conflict.localEntity, conflict.remoteEntity),
          nextVersion,
          now,
        );
        final saveRes = await repository.saveMutation(
          entity: merged,
          operationType: OutboxOperationType.upsert,
        );
        return saveRes.map((_) => merged);
    }
  }
}
