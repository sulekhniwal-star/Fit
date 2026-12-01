import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';

/// Contract for the generic offline outbox / sync queue (ADR-028).
abstract interface class IOutboxQueue {
  Future<Result<OutboxEnqueueResult>> enqueue(OutboxOperation operation);

  Future<List<OutboxOperation>> getEligibleOperations({
    int limit = 50,
    DateTime? nowUtc,
  });

  Future<OutboxOperation?> getById(String id);

  Future<OutboxOperation?> getByIdempotencyKey(String idempotencyKey);

  Future<Result<OutboxOperation>> markProcessing(String operationId);

  Future<Result<OutboxOperation>> markCompleted(String operationId);

  Future<Result<OutboxOperation>> markRetryableFailure(
    String operationId, {
    required String error,
    String? errorCode,
    DateTime? nowUtc,
  });

  Future<Result<OutboxOperation>> markPermanentFailure(
    String operationId, {
    required String error,
    String? errorCode,
  });

  Future<int> purgeCompleted();

  Future<int> resetInterruptedProcessingOperations();
}
