import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/repository/syncable_entity.dart';
import 'package:fitkarma/core/sync/repository/synced_repository.dart';
import 'package:fitkarma/core/sync/sync_worker.dart';

/// Entity-specific push handler routed by [RepositorySyncWorker].
abstract interface class RepositoryEntitySyncHandler {
  String get entityType;
  Future<SyncDispatchResult> handlePush(OutboxOperation operation);
}

class GenericEntitySyncHandler<TEntity extends SyncableEntity>
    implements RepositoryEntitySyncHandler {
  @override
  final String entityType;
  final IRemoteSyncDataSource<TEntity> _remote;
  final SyncedRepository<TEntity> _repository;

  const GenericEntitySyncHandler({
    required this.entityType,
    required this._remote,
    required this._repository,
  });

  @override
  Future<SyncDispatchResult> handlePush(OutboxOperation operation) async {
    final pushRes = await _remote.pushMutation(operation);

    if (pushRes.isSuccess) {
      await _repository.acknowledgePush(
        acknowledgedEntity: pushRes.getOrThrow(),
        operationId: operation.id,
      );
      return const SyncDispatchResult.success();
    }

    final failure = pushRes.failureOrNull!;
    if (failure is ConflictFailure) {
      return SyncDispatchResult.conflict(
        errorMessage: failure.message,
        errorCode: failure.code,
        conflictDetails: {
          'entityType': entityType,
          'entityId': operation.entityId,
          'localPayload': operation.payload,
        },
      );
    }

    if (failure.retryable) {
      return SyncDispatchResult.transientFailure(
        errorMessage: failure.message,
        errorCode: failure.code,
      );
    }

    return SyncDispatchResult.permanentFailure(
      errorMessage: failure.message,
      errorCode: failure.code,
    );
  }
}

/// [ISyncWorker] routing outbox operations by `entityType` to registered
/// [RepositoryEntitySyncHandler] instances (ADR-030).
class RepositorySyncWorker implements ISyncWorker {
  final Map<String, RepositoryEntitySyncHandler> _handlers = {};

  void registerHandler(RepositoryEntitySyncHandler handler) {
    _handlers[handler.entityType] = handler;
  }

  @override
  Future<SyncDispatchResult> dispatch(OutboxOperation operation) async {
    final handler = _handlers[operation.entityType];
    if (handler == null) {
      return SyncDispatchResult.permanentFailure(
        errorMessage:
            'No sync handler registered for entityType "${operation.entityType}".',
        errorCode: FailureCodes.validation,
      );
    }
    return handler.handlePush(operation);
  }
}
