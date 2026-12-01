import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/sync/repository/syncable_entity.dart';

enum ConflictResolutionOutcome {
  keepLocal,
  acceptRemote,
  requireManualResolution,
}

class ConflictResolutionResult<TEntity extends SyncableEntity> {
  final ConflictResolutionOutcome outcome;
  final TEntity resolvedEntity;
  final ConflictFailure? conflictFailure;

  const ConflictResolutionResult.keepLocal(this.resolvedEntity)
    : outcome = ConflictResolutionOutcome.keepLocal,
      conflictFailure = null;

  const ConflictResolutionResult.acceptRemote(this.resolvedEntity)
    : outcome = ConflictResolutionOutcome.acceptRemote,
      conflictFailure = null;

  const ConflictResolutionResult.manual({
    required TEntity retainedLocal,
    required ConflictFailure this.conflictFailure,
  }) : outcome = ConflictResolutionOutcome.requireManualResolution,
       resolvedEntity = retainedLocal;
}

/// Pluggable conflict resolution strategy per ADR-030.
abstract interface class ConflictResolutionStrategy<
  TEntity extends SyncableEntity
> {
  ConflictResolutionResult<TEntity> resolve({
    required TEntity local,
    required TEntity remote,
  });
}

/// Timestamp-based Last-Write-Wins strategy comparing [SyncableEntity.syncUpdatedAt].
class TimestampLastWriteWinsStrategy<TEntity extends SyncableEntity>
    implements ConflictResolutionStrategy<TEntity> {
  const TimestampLastWriteWinsStrategy();

  @override
  ConflictResolutionResult<TEntity> resolve({
    required TEntity local,
    required TEntity remote,
  }) {
    if (remote.syncUpdatedAt.isAfter(local.syncUpdatedAt)) {
      return ConflictResolutionResult.acceptRemote(remote);
    }
    return ConflictResolutionResult.keepLocal(local);
  }
}

/// Monotonic version/etag strategy; falls back to timestamp on equal versions.
class VersionConflictStrategy<TEntity extends SyncableEntity>
    implements ConflictResolutionStrategy<TEntity> {
  const VersionConflictStrategy();

  @override
  ConflictResolutionResult<TEntity> resolve({
    required TEntity local,
    required TEntity remote,
  }) {
    if (remote.syncVersion > local.syncVersion) {
      return ConflictResolutionResult.acceptRemote(remote);
    }
    if (local.syncVersion > remote.syncVersion) {
      return ConflictResolutionResult.keepLocal(local);
    }
    if (remote.syncUpdatedAt.isAfter(local.syncUpdatedAt)) {
      return ConflictResolutionResult.acceptRemote(remote);
    }
    return ConflictResolutionResult.keepLocal(local);
  }
}

class ClientWinsStrategy<TEntity extends SyncableEntity>
    implements ConflictResolutionStrategy<TEntity> {
  const ClientWinsStrategy();

  @override
  ConflictResolutionResult<TEntity> resolve({
    required TEntity local,
    required TEntity remote,
  }) {
    return ConflictResolutionResult.keepLocal(local);
  }
}

class ServerWinsStrategy<TEntity extends SyncableEntity>
    implements ConflictResolutionStrategy<TEntity> {
  const ServerWinsStrategy();

  @override
  ConflictResolutionResult<TEntity> resolve({
    required TEntity local,
    required TEntity remote,
  }) {
    return ConflictResolutionResult.acceptRemote(remote);
  }
}

/// Retains local data without silent overwrite and surfaces FK-3003 for UI reconciliation.
class ManualConflictStrategy<TEntity extends SyncableEntity>
    implements ConflictResolutionStrategy<TEntity> {
  const ManualConflictStrategy();

  @override
  ConflictResolutionResult<TEntity> resolve({
    required TEntity local,
    required TEntity remote,
  }) {
    return ConflictResolutionResult.manual(
      retainedLocal: local,
      conflictFailure: ConflictFailure(
        message:
            'Concurrent update detected for ${local.syncEntityId}. Reconciliation required.',
      ),
    );
  }
}
