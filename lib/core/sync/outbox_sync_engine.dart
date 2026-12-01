import 'dart:async';

import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';
import 'package:fitkarma/core/sync/outbox_queue_contract.dart';
import 'package:fitkarma/core/sync/sync_engine_contract.dart';

enum SyncStatus { idle, syncing, synced, error, conflict }

typedef OutboxDispatcher = Future<Result<void>> Function(OutboxOperation op);

/// Bridges [IOutboxQueue] to the application-level [SyncEngineContract] boundary.
class OutboxSyncEngine implements SyncEngineContract {
  final IOutboxQueue _queue;
  final OutboxDispatcher _dispatcher;
  final DateTime Function() _nowUtc;

  final StreamController<bool> _isSyncingController =
      StreamController<bool>.broadcast();
  final StreamController<SyncStatus> _statusController =
      StreamController<SyncStatus>.broadcast();

  SyncStatus _currentStatus = SyncStatus.idle;
  bool _isProcessing = false;

  OutboxSyncEngine({
    required this._queue,
    required this._dispatcher,
    DateTime Function()? nowUtc,
  }) : _nowUtc = nowUtc ?? (() => DateTime.now().toUtc());

  SyncStatus get currentStatus => _currentStatus;
  Stream<SyncStatus> get syncStatusStream => _statusController.stream;

  @override
  Stream<bool> get isSyncingStream => _isSyncingController.stream;

  @override
  Future<void> enqueueOutboxOperation({
    required String operationId,
    required String entityType,
    required Map<String, dynamic> payload,
    String? entityId,
    OutboxOperationType operationType = OutboxOperationType.upsert,
    String? idempotencyKey,
    Map<String, dynamic> metadata = const {},
  }) async {
    final now = _nowUtc();
    await _queue.enqueue(
      OutboxOperation(
        id: operationId,
        entityType: entityType,
        entityId: entityId ?? operationId,
        operation: operationType,
        payload: payload,
        idempotencyKey: idempotencyKey ?? operationId,
        metadata: metadata,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  @override
  Future<void> processOutbox() async {
    if (_isProcessing) return;
    _isProcessing = true;
    _setStatus(SyncStatus.syncing);
    _isSyncingController.add(true);

    try {
      final eligible = await _queue.getEligibleOperations(nowUtc: _nowUtc());
      if (eligible.isEmpty) {
        _setStatus(SyncStatus.synced);
        return;
      }

      var hasConflict = false;
      var hasError = false;

      for (final op in eligible) {
        await _queue.markProcessing(op.id);
        final res = await _dispatcher(op);

        if (res.isSuccess) {
          await _queue.markCompleted(op.id);
          continue;
        }

        final failure = res.failureOrNull!;
        if (failure is ConflictFailure) {
          hasConflict = true;
          await _queue.markPermanentFailure(
            op.id,
            error: failure.message,
            errorCode: failure.code,
          );
        } else if (failure.retryable) {
          hasError = true;
          await _queue.markRetryableFailure(
            op.id,
            error: failure.message,
            errorCode: failure.code,
          );
        } else {
          hasError = true;
          await _queue.markPermanentFailure(
            op.id,
            error: failure.message,
            errorCode: failure.code,
          );
        }
      }

      if (hasConflict) {
        _setStatus(SyncStatus.conflict);
      } else if (hasError) {
        _setStatus(SyncStatus.error);
      } else {
        _setStatus(SyncStatus.synced);
      }
    } finally {
      _isProcessing = false;
      _isSyncingController.add(false);
    }
  }

  void _setStatus(SyncStatus status) {
    _currentStatus = status;
    if (!_statusController.isClosed) {
      _statusController.add(status);
    }
  }

  Future<void> dispose() async {
    await _isSyncingController.close();
    await _statusController.close();
  }
}
