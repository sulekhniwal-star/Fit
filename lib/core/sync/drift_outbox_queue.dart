import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:fitkarma/core/database/app_database.dart';
import 'package:fitkarma/core/database/daos/sync_outbox_dao.dart';
import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';
import 'package:fitkarma/core/sync/outbox_queue_contract.dart';

/// Drift-backed [IOutboxQueue] with idempotency deduplication, exponential
/// backoff scheduling, and dependency-aware topological ordering (ADR-028).
class DriftOutboxQueue implements IOutboxQueue {
  final SyncOutboxDao _dao;
  final Duration baseBackoffDelay;
  final Duration maxBackoffDelay;
  final DateTime Function() _nowUtc;

  DriftOutboxQueue(
    this._dao, {
    this.baseBackoffDelay = const Duration(seconds: 2),
    this.maxBackoffDelay = const Duration(minutes: 15),
    DateTime Function()? nowUtc,
  }) : _nowUtc = nowUtc ?? (() => DateTime.now().toUtc());

  /// Computes `min(maxDelay, baseDelay * 2^retryCount)`.
  Duration computeBackoffDelay(int retryCount) {
    final clampedExponent = math.max(0, math.min(retryCount, 20));
    final multiplier = 1 << clampedExponent;
    final rawMs = baseBackoffDelay.inMilliseconds * multiplier;
    final boundedMs = math.min(rawMs, maxBackoffDelay.inMilliseconds);
    return Duration(milliseconds: boundedMs);
  }

  @override
  Future<Result<OutboxEnqueueResult>> enqueue(OutboxOperation operation) async {
    if (operation.id.trim().isEmpty) {
      return const Result.failure(
        ValidationFailure(message: 'Operation ID must not be empty.'),
      );
    }
    if (operation.idempotencyKey.trim().isEmpty) {
      return const Result.failure(
        ValidationFailure(message: 'Idempotency key must not be empty.'),
      );
    }

    final existingRow = await _dao.getByIdempotencyKey(
      operation.idempotencyKey.trim(),
    );
    if (existingRow != null) {
      final existing = _fromRow(existingRow);
      final dupStatus = switch (existing.status) {
        OutboxStatus.pending ||
        OutboxStatus.processing => EnqueueStatus.duplicatePending,
        OutboxStatus.completed => EnqueueStatus.duplicateCompleted,
        OutboxStatus.failed ||
        OutboxStatus.permanentlyFailed => EnqueueStatus.duplicateFailed,
      };
      return Result.success(
        OutboxEnqueueResult(status: dupStatus, operation: existing),
      );
    }

    final normalized = operation.copyWith(
      id: operation.id.trim(),
      idempotencyKey: operation.idempotencyKey.trim(),
      createdAt: operation.createdAt.toUtc(),
      updatedAt: operation.updatedAt.toUtc(),
    );

    await _dao.enqueueOperation(
      LocalSyncOutboxCompanion.insert(
        id: normalized.id,
        entityType: normalized.entityType,
        entityId: normalized.entityId,
        operation: normalized.operation.name,
        payloadJson: jsonEncode(normalized.payload),
        idempotencyKey: normalized.idempotencyKey,
        retryCount: Value(normalized.retryCount),
        maxRetries: Value(normalized.maxRetries),
        status: Value(normalized.status.name),
        lastError: Value(normalized.lastError),
        lastErrorCode: Value(normalized.lastErrorCode),
        metadataJson: Value(
          normalized.metadata.isEmpty ? null : jsonEncode(normalized.metadata),
        ),
        nextRetryAt: Value(normalized.nextRetryAt?.toUtc()),
        createdAt: normalized.createdAt,
        updatedAt: normalized.updatedAt,
      ),
    );

    return Result.success(
      OutboxEnqueueResult(
        status: EnqueueStatus.enqueued,
        operation: normalized,
      ),
    );
  }

  @override
  Future<List<OutboxOperation>> getEligibleOperations({
    int limit = 50,
    DateTime? nowUtc,
  }) async {
    final now = (nowUtc ?? _nowUtc()).toUtc();
    final rows = await _dao.getEligibleRows(nowUtc: now, limit: limit);
    final ops = rows.map(_fromRow).toList(growable: false);
    return _sortByDependencyOrder(ops);
  }

  @override
  Future<OutboxOperation?> getById(String id) async {
    final row = await _dao.getById(id);
    return row == null ? null : _fromRow(row);
  }

  @override
  Future<OutboxOperation?> getByIdempotencyKey(String idempotencyKey) async {
    final row = await _dao.getByIdempotencyKey(idempotencyKey);
    return row == null ? null : _fromRow(row);
  }

  @override
  Future<Result<OutboxOperation>> markProcessing(String operationId) async {
    final existing = await getById(operationId);
    if (existing == null) {
      return const Result.failure(
        ValidationFailure(message: 'Outbox operation not found.'),
      );
    }
    final now = _nowUtc();
    await _dao.updateOperation(
      operationId,
      LocalSyncOutboxCompanion(
        status: Value(OutboxStatus.processing.name),
        updatedAt: Value(now),
      ),
    );
    return Result.success(
      existing.copyWith(status: OutboxStatus.processing, updatedAt: now),
    );
  }

  @override
  Future<Result<OutboxOperation>> markCompleted(String operationId) async {
    final existing = await getById(operationId);
    if (existing == null) {
      return const Result.failure(
        ValidationFailure(message: 'Outbox operation not found.'),
      );
    }
    final now = _nowUtc();
    await _dao.updateOperation(
      operationId,
      LocalSyncOutboxCompanion(
        status: Value(OutboxStatus.completed.name),
        lastError: const Value(null),
        lastErrorCode: const Value(null),
        nextRetryAt: const Value(null),
        updatedAt: Value(now),
      ),
    );
    return Result.success(
      existing.copyWith(
        status: OutboxStatus.completed,
        clearLastError: true,
        clearLastErrorCode: true,
        clearNextRetryAt: true,
        updatedAt: now,
      ),
    );
  }

  @override
  Future<Result<OutboxOperation>> markRetryableFailure(
    String operationId, {
    required String error,
    String? errorCode,
    DateTime? nowUtc,
  }) async {
    final existing = await getById(operationId);
    if (existing == null) {
      return const Result.failure(
        ValidationFailure(message: 'Outbox operation not found.'),
      );
    }

    final now = (nowUtc ?? _nowUtc()).toUtc();
    final nextRetryCount = existing.retryCount + 1;
    final exhausted = nextRetryCount >= existing.maxRetries;

    if (exhausted) {
      await _dao.updateOperation(
        operationId,
        LocalSyncOutboxCompanion(
          retryCount: Value(nextRetryCount),
          status: Value(OutboxStatus.permanentlyFailed.name),
          lastError: Value(error),
          lastErrorCode: Value(errorCode),
          nextRetryAt: const Value(null),
          updatedAt: Value(now),
        ),
      );
      return Result.success(
        existing.copyWith(
          retryCount: nextRetryCount,
          status: OutboxStatus.permanentlyFailed,
          lastError: error,
          lastErrorCode: errorCode,
          clearNextRetryAt: true,
          updatedAt: now,
        ),
      );
    }

    final backoff = computeBackoffDelay(existing.retryCount);
    final nextRetryAt = now.add(backoff);

    await _dao.updateOperation(
      operationId,
      LocalSyncOutboxCompanion(
        retryCount: Value(nextRetryCount),
        status: Value(OutboxStatus.failed.name),
        lastError: Value(error),
        lastErrorCode: Value(errorCode),
        nextRetryAt: Value(nextRetryAt),
        updatedAt: Value(now),
      ),
    );

    return Result.success(
      existing.copyWith(
        retryCount: nextRetryCount,
        status: OutboxStatus.failed,
        lastError: error,
        lastErrorCode: errorCode,
        nextRetryAt: nextRetryAt,
        updatedAt: now,
      ),
    );
  }

  @override
  Future<Result<OutboxOperation>> markPermanentFailure(
    String operationId, {
    required String error,
    String? errorCode,
  }) async {
    final existing = await getById(operationId);
    if (existing == null) {
      return const Result.failure(
        ValidationFailure(message: 'Outbox operation not found.'),
      );
    }

    final now = _nowUtc();
    await _dao.updateOperation(
      operationId,
      LocalSyncOutboxCompanion(
        status: Value(OutboxStatus.permanentlyFailed.name),
        lastError: Value(error),
        lastErrorCode: Value(errorCode),
        nextRetryAt: const Value(null),
        updatedAt: Value(now),
      ),
    );

    return Result.success(
      existing.copyWith(
        status: OutboxStatus.permanentlyFailed,
        lastError: error,
        lastErrorCode: errorCode,
        clearNextRetryAt: true,
        updatedAt: now,
      ),
    );
  }

  @override
  Future<int> purgeCompleted() => _dao.deleteCompleted();

  @override
  Future<int> resetInterruptedProcessingOperations() =>
      _dao.resetInterruptedProcessing(_nowUtc());

  /// Orders operations so any prerequisite `depends_on_op_id` in the batch
  /// precedes its dependents regardless of timestamp skew.
  List<OutboxOperation> _sortByDependencyOrder(List<OutboxOperation> ops) {
    final byId = {for (final op in ops) op.id: op};
    final visited = <String>{};
    final visiting = <String>{};
    final ordered = <OutboxOperation>[];

    void visit(OutboxOperation op) {
      if (visited.contains(op.id) || visiting.contains(op.id)) {
        return;
      }
      visiting.add(op.id);
      final depId = op.dependsOnOpId;
      if (depId != null && byId.containsKey(depId)) {
        visit(byId[depId]!);
      }
      visiting.remove(op.id);
      visited.add(op.id);
      ordered.add(op);
    }

    for (final op in ops) {
      visit(op);
    }
    return ordered;
  }

  OutboxOperation _fromRow(LocalSyncOutboxData row) {
    return OutboxOperation(
      id: row.id,
      entityType: row.entityType,
      entityId: row.entityId,
      operation: OutboxOperationType.fromName(row.operation),
      payload: jsonDecode(row.payloadJson) as Map<String, dynamic>,
      idempotencyKey: row.idempotencyKey,
      retryCount: row.retryCount,
      maxRetries: row.maxRetries,
      status: OutboxStatus.fromName(row.status),
      lastError: row.lastError,
      lastErrorCode: row.lastErrorCode,
      metadata: row.metadataJson == null
          ? const {}
          : (jsonDecode(row.metadataJson!) as Map<String, dynamic>),
      nextRetryAt: row.nextRetryAt?.toUtc(),
      createdAt: row.createdAt.toUtc(),
      updatedAt: row.updatedAt.toUtc(),
    );
  }
}
