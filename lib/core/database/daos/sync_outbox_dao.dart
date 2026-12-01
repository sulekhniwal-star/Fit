import 'package:drift/drift.dart';
import 'package:fitkarma/core/database/app_database.dart';
import 'package:fitkarma/core/database/tables/sync_outbox_table.dart';

part 'sync_outbox_dao.g.dart';

@DriftAccessor(tables: [LocalSyncOutbox])
class SyncOutboxDao extends DatabaseAccessor<AppDatabase>
    with _$SyncOutboxDaoMixin {
  SyncOutboxDao(super.attachedDatabase);

  Future<void> enqueueOperation(LocalSyncOutboxCompanion entry) {
    return into(localSyncOutbox).insert(entry, mode: InsertMode.insertOrIgnore);
  }

  Future<LocalSyncOutboxData?> getById(String id) {
    return (select(localSyncOutbox)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<LocalSyncOutboxData?> getByIdempotencyKey(String idempotencyKey) {
    return (select(localSyncOutbox)
          ..where((t) => t.idempotencyKey.equals(idempotencyKey)))
        .getSingleOrNull();
  }

  Future<List<LocalSyncOutboxData>> getEligibleRows({
    required DateTime nowUtc,
    int limit = 50,
  }) {
    return (select(localSyncOutbox)
          ..where(
            (t) =>
                t.status.equals('pending') |
                (t.status.equals('failed') &
                    (t.nextRetryAt.isNull() |
                        t.nextRetryAt.isSmallerOrEqualValue(nowUtc))),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)])
          ..limit(limit))
        .get();
  }

  Future<void> updateOperation(String id, LocalSyncOutboxCompanion patch) {
    return (update(localSyncOutbox)..where((t) => t.id.equals(id))).write(patch);
  }

  Future<List<LocalSyncOutboxData>> getPendingOperations({int limit = 50}) {
    return (select(localSyncOutbox)
          ..where((t) => t.status.equals('pending'))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)])
          ..limit(limit))
        .get();
  }

  Future<int> markStatus({
    required String id,
    required String status,
    String? lastError,
    String? lastErrorCode,
    int? retryCount,
  }) {
    return (update(localSyncOutbox)..where((t) => t.id.equals(id))).write(
      LocalSyncOutboxCompanion(
        status: Value(status),
        lastError: Value(lastError),
        lastErrorCode: Value(lastErrorCode),
        retryCount: retryCount != null ? Value(retryCount) : const Value.absent(),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<int> deleteCompleted() {
    return (delete(localSyncOutbox)
      ..where((t) => t.status.equals('completed'))).go();
  }

  Future<int> resetInterruptedProcessing(DateTime nowUtc) {
    return (update(localSyncOutbox)
          ..where((t) => t.status.equals('processing')))
        .write(
          LocalSyncOutboxCompanion(
            status: const Value('pending'),
            updatedAt: Value(nowUtc),
          ),
        );
  }
}
