import 'package:fitkarma/core/database/app_database.dart';
import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/sync/connectivity_service.dart';
import 'package:fitkarma/core/sync/drift_outbox_queue.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';
import 'package:fitkarma/core/sync/sync_coordinator.dart';
import 'package:fitkarma/core/sync/sync_providers.dart';
import 'package:fitkarma/core/sync/sync_state.dart';
import 'package:fitkarma/core/sync/sync_worker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _ScriptedWorker implements ISyncWorker {
  final Future<SyncDispatchResult> Function(OutboxOperation op) handler;
  final List<String> dispatchedIds = [];

  _ScriptedWorker(this.handler);

  @override
  Future<SyncDispatchResult> dispatch(OutboxOperation operation) {
    dispatchedIds.add(operation.id);
    return handler(operation);
  }
}

void main() {
  final t0 = DateTime.utc(2026, 11, 28, 7, 0, 0);

  OutboxOperation makeOp(String id) => OutboxOperation(
    id: id,
    entityType: 'food_log',
    entityId: id,
    operation: OutboxOperationType.create,
    payload: {'id': id},
    idempotencyKey: 'idem-$id',
    createdAt: t0,
    updatedAt: t0,
  );

  group('SyncCoordinator State Machine Transitions', () {
    test('transitions idle -> syncing -> synced on successful batch', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);
      final connectivity = InMemoryConnectivityService(initialConnected: true);
      addTearDown(connectivity.dispose);
      final worker = _ScriptedWorker((_) async => const SyncDispatchResult.success());

      await queue.enqueue(makeOp('op-1'));
      await queue.enqueue(makeOp('op-2'));

      final coordinator = SyncCoordinator(
        queue: queue,
        worker: worker,
        connectivity: connectivity,
        nowUtc: () => t0,
      );
      addTearDown(coordinator.dispose);

      final statuses = <SyncStatus>[coordinator.state.status];
      final sub = coordinator.stream.listen((s) => statuses.add(s.status));
      addTearDown(sub.cancel);

      await coordinator.syncNow();
      await Future<void>.delayed(Duration.zero);

      expect(statuses, [SyncStatus.idle, SyncStatus.syncing, SyncStatus.synced]);
      expect(coordinator.state.processedCount, 2);
      expect(coordinator.state.lastSyncedAt, t0);
      expect(worker.dispatchedIds, ['op-1', 'op-2']);
    });

    test('transitions idle -> syncing -> error with backoff timer on transient failure, and halts on permanent failure', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);
      final connectivity = InMemoryConnectivityService(initialConnected: true);
      addTearDown(connectivity.dispose);

      var mode = 'transient';
      final worker = _ScriptedWorker((_) async {
        if (mode == 'transient') {
          return const SyncDispatchResult.transientFailure(
            errorMessage: '503 service unavailable',
          );
        }
        return const SyncDispatchResult.permanentFailure(
          errorMessage: '400 invalid schema',
        );
      });

      await queue.enqueue(makeOp('op-err-1'));

      final coordinator = SyncCoordinator(
        queue: queue,
        worker: worker,
        connectivity: connectivity,
        baseBackoffDelay: const Duration(seconds: 30),
        jitterRatio: 0.2,
        randomDouble: () => 0.5, // +10% jitter -> 33s
        nowUtc: () => t0,
      );
      addTearDown(coordinator.dispose);

      // Transient failure -> error + scheduled retry
      await coordinator.syncNow();
      expect(coordinator.state.status, SyncStatus.error);
      expect(coordinator.state.errorCode, FailureCodes.syncTransient);
      expect(coordinator.state.nextRetryAt, t0.add(const Duration(seconds: 33)));
      expect(coordinator.hasScheduledRetry, isTrue);
      coordinator.cancelSync(); // cancel timer before next check

      // Permanent failure -> error + no retry timer
      mode = 'permanent';
      await queue.enqueue(makeOp('op-err-2'));
      // Make op-err-1 ineligible by advancing less than 33s
      await coordinator.syncNow();
      expect(coordinator.state.status, SyncStatus.error);
      expect(coordinator.state.errorCode, FailureCodes.validation);
      expect(coordinator.state.nextRetryAt, isNull);
      expect(coordinator.hasScheduledRetry, isFalse);
      expect(
        (await queue.getById('op-err-2'))?.status,
        OutboxStatus.permanentlyFailed,
      );
    });

    test('transitions idle -> syncing -> conflict preserving conflictDetails and supports resetToIdle', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);
      final connectivity = InMemoryConnectivityService(initialConnected: true);
      addTearDown(connectivity.dispose);

      final worker = _ScriptedWorker(
        (_) async => const SyncDispatchResult.conflict(
          errorMessage: 'Version mismatch',
          conflictDetails: {'localVersion': 2, 'serverVersion': 3},
        ),
      );
      await queue.enqueue(makeOp('op-conf'));

      final coordinator = SyncCoordinator(
        queue: queue,
        worker: worker,
        connectivity: connectivity,
        nowUtc: () => t0,
      );
      addTearDown(coordinator.dispose);

      await coordinator.syncNow();
      expect(coordinator.state.status, SyncStatus.conflict);
      expect(coordinator.state.errorCode, FailureCodes.conflictReconciliation);
      expect(coordinator.state.conflictDetails, {
        'localVersion': 2,
        'serverVersion': 3,
      });

      coordinator.resetToIdle();
      expect(coordinator.state.status, SyncStatus.idle);
      expect(coordinator.state.conflictDetails, isNull);
    });
  });

  group('Connectivity, Cancellation & Interruption Recovery', () {
    test('blocks dispatch while offline (FK-3001) and auto-resumes on reconnection', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);
      final connectivity = InMemoryConnectivityService(initialConnected: false);
      addTearDown(connectivity.dispose);
      final worker = _ScriptedWorker((_) async => const SyncDispatchResult.success());

      await queue.enqueue(makeOp('op-offline'));

      final coordinator = SyncCoordinator(
        queue: queue,
        worker: worker,
        connectivity: connectivity,
        nowUtc: () => t0,
      );
      addTearDown(coordinator.dispose);

      await coordinator.syncNow();
      expect(coordinator.state.status, SyncStatus.error);
      expect(coordinator.state.errorCode, FailureCodes.offlineQueued);
      expect(worker.dispatchedIds, isEmpty);

      // Transition offline -> online triggers auto-resume
      connectivity.setConnected(true);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(coordinator.state.status, SyncStatus.synced);
      expect(worker.dispatchedIds, ['op-offline']);
    });

    test('cancelSync stops mid-batch and resets status to idle', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);
      final connectivity = InMemoryConnectivityService(initialConnected: true);
      addTearDown(connectivity.dispose);

      late SyncCoordinator coordinator;
      final worker = _ScriptedWorker((op) async {
        // Cancel after first operation starts
        coordinator.cancelSync();
        return const SyncDispatchResult.success();
      });

      await queue.enqueue(makeOp('op-c1'));
      await queue.enqueue(makeOp('op-c2'));

      coordinator = SyncCoordinator(
        queue: queue,
        worker: worker,
        connectivity: connectivity,
        nowUtc: () => t0,
      );
      addTearDown(coordinator.dispose);

      await coordinator.syncNow();
      expect(coordinator.state.status, SyncStatus.idle);
      expect(worker.dispatchedIds, ['op-c1']);
      expect((await queue.getById('op-c1'))?.status, OutboxStatus.completed);
      expect((await queue.getById('op-c2'))?.status, OutboxStatus.pending);
    });

    test('recoverInterruptedOperations resets orphaned processing rows and resumes safely', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);
      final connectivity = InMemoryConnectivityService(initialConnected: true);
      addTearDown(connectivity.dispose);
      final worker = _ScriptedWorker((_) async => const SyncDispatchResult.success());

      // Simulate crash while op-crash was in processing state
      await queue.enqueue(makeOp('op-crash'));
      await queue.markProcessing('op-crash');
      expect((await queue.getById('op-crash'))?.status, OutboxStatus.processing);

      final coordinator = SyncCoordinator(
        queue: queue,
        worker: worker,
        connectivity: connectivity,
        nowUtc: () => t0,
      );
      addTearDown(coordinator.dispose);

      final recoveredCount = await coordinator.recoverInterruptedOperations();
      expect(recoveredCount, 1);
      expect((await queue.getById('op-crash'))?.status, OutboxStatus.pending);

      await coordinator.syncNow();
      expect(coordinator.state.status, SyncStatus.synced);
      expect((await queue.getById('op-crash'))?.status, OutboxStatus.completed);
    });
  });

  group('Riverpod Sync Providers', () {
    test('exposes syncStatusProvider and syncCoordinatorProvider reactively', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);
      final connectivity = InMemoryConnectivityService(initialConnected: true);
      addTearDown(connectivity.dispose);
      final worker = _ScriptedWorker((_) async => const SyncDispatchResult.success());

      final container = ProviderContainer(
        overrides: [
          outboxQueueProvider.overrideWithValue(queue),
          syncWorkerProvider.overrideWithValue(worker),
          connectivityServiceProvider.overrideWithValue(connectivity),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(syncStatusProvider), SyncStatus.idle);
      await queue.enqueue(makeOp('op-rp-1'));

      await container.read(syncCoordinatorProvider.notifier).syncNow();
      expect(container.read(syncStatusProvider), SyncStatus.synced);
      expect(container.read(syncCoordinatorProvider).processedCount, 1);
    });
  });
}
