import 'package:fitkarma/core/database/app_database.dart';
import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/sync/drift_outbox_queue.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';
import 'package:fitkarma/core/sync/outbox_sync_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final t0 = DateTime.utc(2026, 11, 28, 6, 0, 0);

  OutboxOperation makeOp({
    String id = 'op-1',
    String entityType = 'food_log',
    String entityId = 'log-1',
    OutboxOperationType operation = OutboxOperationType.create,
    String idempotencyKey = 'idem-1',
    int maxRetries = 3,
    Map<String, dynamic> metadata = const {},
    DateTime? createdAt,
  }) {
    final ts = createdAt ?? t0;
    return OutboxOperation(
      id: id,
      entityType: entityType,
      entityId: entityId,
      operation: operation,
      payload: {'kcal': 320},
      idempotencyKey: idempotencyKey,
      maxRetries: maxRetries,
      metadata: metadata,
      createdAt: ts,
      updatedAt: ts,
    );
  }

  group('DriftOutboxQueue — Enqueue & Duplicate Idempotency', () {
    test('enqueues valid operation and rejects empty idempotencyKey', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);

      final bad = await queue.enqueue(makeOp(idempotencyKey: '   '));
      expect(bad.isFailure, isTrue);
      expect(bad.failureOrNull, isA<ValidationFailure>());

      final ok = await queue.enqueue(makeOp());
      expect(ok.isSuccess, isTrue);
      expect(ok.getOrThrow().status, EnqueueStatus.enqueued);
      expect(ok.getOrThrow().operation.status, OutboxStatus.pending);
    });

    test('returns duplicatePending, duplicateCompleted, and duplicateFailed for matching idempotencyKey', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);

      // 1. Enqueue pending -> duplicatePending
      await queue.enqueue(makeOp(id: 'op-dup', idempotencyKey: 'idem-dup'));
      final dupPending = await queue.enqueue(
        makeOp(id: 'op-dup-2', idempotencyKey: 'idem-dup'),
      );
      expect(dupPending.getOrThrow().status, EnqueueStatus.duplicatePending);

      // 2. Mark completed -> duplicateCompleted
      await queue.markCompleted('op-dup');
      final dupCompleted = await queue.enqueue(
        makeOp(id: 'op-dup-3', idempotencyKey: 'idem-dup'),
      );
      expect(
        dupCompleted.getOrThrow().status,
        EnqueueStatus.duplicateCompleted,
      );

      // 3. New op marked failed -> duplicateFailed
      await queue.enqueue(makeOp(id: 'op-fail', idempotencyKey: 'idem-fail'));
      await queue.markRetryableFailure(
        'op-fail',
        error: '503 unavailable',
        errorCode: FailureCodes.syncTransient,
      );
      final dupFailed = await queue.enqueue(
        makeOp(id: 'op-fail-2', idempotencyKey: 'idem-fail'),
      );
      expect(dupFailed.getOrThrow().status, EnqueueStatus.duplicateFailed);
    });
  });

  group('DriftOutboxQueue — Retry Backoff, Permanent Failure & Dependencies', () {
    test('schedules exponential backoff and transitions to permanentlyFailed at maxRetries', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      var clock = t0;
      final queue = DriftOutboxQueue(
        db.syncOutboxDao,
        baseBackoffDelay: const Duration(seconds: 10),
        maxBackoffDelay: const Duration(minutes: 5),
        nowUtc: () => clock,
      );

      await queue.enqueue(makeOp(id: 'op-retry', maxRetries: 3));

      // Attempt 1 fails (retryCount 0 -> 1): backoff 10s
      final f1 = (await queue.markRetryableFailure(
        'op-retry',
        error: 'timeout',
        errorCode: FailureCodes.syncTransient,
      )).getOrThrow();
      expect(f1.status, OutboxStatus.failed);
      expect(f1.retryCount, 1);
      expect(f1.nextRetryAt, t0.add(const Duration(seconds: 10)));

      // Not eligible before 10s elapsed
      expect(
        await queue.getEligibleOperations(
          nowUtc: t0.add(const Duration(seconds: 5)),
        ),
        isEmpty,
      );

      // Eligible at 10s
      clock = t0.add(const Duration(seconds: 10));
      expect(
        (await queue.getEligibleOperations(nowUtc: clock)).length,
        1,
      );

      // Attempt 2 fails (retryCount 1 -> 2): backoff 20s
      final f2 = (await queue.markRetryableFailure(
        'op-retry',
        error: 'timeout 2',
        errorCode: FailureCodes.syncTransient,
      )).getOrThrow();
      expect(f2.status, OutboxStatus.failed);
      expect(f2.retryCount, 2);
      expect(f2.nextRetryAt, clock.add(const Duration(seconds: 20)));

      // Attempt 3 fails (retryCount 2 -> 3 == maxRetries): permanentlyFailed
      clock = clock.add(const Duration(seconds: 20));
      final f3 = (await queue.markRetryableFailure(
        'op-retry',
        error: 'timeout 3',
        errorCode: FailureCodes.syncTransient,
      )).getOrThrow();
      expect(f3.status, OutboxStatus.permanentlyFailed);
      expect(f3.retryCount, 3);
      expect(f3.nextRetryAt, isNull);
      expect(
        await queue.getEligibleOperations(
          nowUtc: clock.add(const Duration(hours: 1)),
        ),
        isEmpty,
      );
    });

    test('markPermanentFailure halts retries immediately', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);

      await queue.enqueue(makeOp(id: 'op-perm'));
      final res = (await queue.markPermanentFailure(
        'op-perm',
        error: 'Invalid payload',
        errorCode: FailureCodes.validation,
      )).getOrThrow();

      expect(res.status, OutboxStatus.permanentlyFailed);
      expect(res.lastErrorCode, FailureCodes.validation);
      expect(await queue.getEligibleOperations(), isEmpty);
    });

    test('orders eligible operations by depends_on_op_id even with timestamp skew', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);

      // Dependent has earlier timestamp than prerequisite
      await queue.enqueue(
        makeOp(
          id: 'op-child',
          idempotencyKey: 'idem-child',
          metadata: const {'depends_on_op_id': 'op-parent'},
          createdAt: t0,
        ),
      );
      await queue.enqueue(
        makeOp(
          id: 'op-parent',
          idempotencyKey: 'idem-parent',
          createdAt: t0.add(const Duration(minutes: 5)),
        ),
      );

      final eligible = await queue.getEligibleOperations();
      expect(eligible.map((e) => e.id).toList(), ['op-parent', 'op-child']);
    });
  });

  group('OutboxSyncEngine', () {
    test('processes success, transient failure, permanent failure, and conflict statuses', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);

      var mode = 'success';
      final engine = OutboxSyncEngine(
        queue: queue,
        nowUtc: () => t0,
        dispatcher: (op) async {
          return switch (mode) {
            'success' => const Result.success(null),
            'transient' => const Result.failure(SyncFailure()),
            'conflict' => const Result.failure(ConflictFailure()),
            _ => const Result.failure(ValidationFailure()),
          };
        },
      );
      addTearDown(engine.dispose);

      // 1. Success
      await engine.enqueueOutboxOperation(
        operationId: 'eng-1',
        entityType: 'profile',
        payload: {'a': 1},
      );
      await engine.processOutbox();
      expect(engine.currentStatus, SyncStatus.synced);
      expect((await queue.getById('eng-1'))?.status, OutboxStatus.completed);

      // 2. Transient retryable failure -> SyncStatus.error, OutboxStatus.failed
      mode = 'transient';
      await engine.enqueueOutboxOperation(
        operationId: 'eng-2',
        entityType: 'food_log',
        payload: {'b': 2},
      );
      await engine.processOutbox();
      expect(engine.currentStatus, SyncStatus.error);
      expect((await queue.getById('eng-2'))?.status, OutboxStatus.failed);

      // 3. Conflict -> SyncStatus.conflict, OutboxStatus.permanentlyFailed
      mode = 'conflict';
      await engine.enqueueOutboxOperation(
        operationId: 'eng-3',
        entityType: 'food_log',
        payload: {'c': 3},
      );
      await engine.processOutbox();
      expect(engine.currentStatus, SyncStatus.conflict);
      expect(
        (await queue.getById('eng-3'))?.status,
        OutboxStatus.permanentlyFailed,
      );
    });
  });
}
