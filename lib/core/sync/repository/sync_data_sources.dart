import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/supabase/supabase_service_boundary.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';
import 'package:fitkarma/core/sync/repository/syncable_entity.dart';

/// Local source-of-truth contract backed by Drift + SQLCipher.
abstract interface class ILocalSyncDataSource<TEntity extends SyncableEntity> {
  Future<TEntity?> getById(String id);
  Future<List<TEntity>> getAll();
  Stream<TEntity?> watchById(String id);
  Stream<List<TEntity>> watchAll();
  Future<void> upsertLocal(
    TEntity entity, {
    required bool isSynced,
    DateTime? lastSyncedAt,
  });
  Future<void> deleteLocal(String id);
}

/// Remote backend contract for fetching and pushing entity mutations.
abstract interface class IRemoteSyncDataSource<TEntity extends SyncableEntity> {
  Future<Result<List<TEntity>>> fetchRemote({DateTime? since});
  Future<Result<TEntity>> pushMutation(OutboxOperation operation);
}

/// Generic Supabase PostgREST implementation of [IRemoteSyncDataSource].
class SupabaseTableRemoteDataSource<TEntity extends SyncableEntity>
    implements IRemoteSyncDataSource<TEntity> {
  final SupabaseServiceBoundary _boundary;
  final String _table;
  final TEntity Function(Map<String, dynamic> row) _fromJson;

  const SupabaseTableRemoteDataSource({
    required this._boundary,
    required this._table,
    required this._fromJson,
  });

  @override
  Future<Result<List<TEntity>>> fetchRemote({DateTime? since}) {
    return _boundary.selectRows<TEntity>(
      table: _table,
      fromJson: _fromJson,
    );
  }

  @override
  Future<Result<TEntity>> pushMutation(OutboxOperation operation) {
    return _boundary.insertRow<TEntity>(
      table: _table,
      values: operation.payload,
      fromJson: _fromJson,
    );
  }
}
