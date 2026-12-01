import 'package:fitkarma/core/sync/connectivity_service.dart';
import 'package:fitkarma/core/sync/outbox_queue_contract.dart';
import 'package:fitkarma/core/sync/sync_coordinator.dart';
import 'package:fitkarma/core/sync/sync_state.dart';
import 'package:fitkarma/core/sync/sync_worker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

/// Connectivity service provider (defaults to in-memory connected service;
/// override with platform connectivity adapter in production).
final connectivityServiceProvider = Provider<IConnectivityService>((ref) {
  final service = InMemoryConnectivityService();
  ref.onDispose(service.dispose);
  return service;
});

/// Overridable outbox queue provider for [SyncCoordinator].
final outboxQueueProvider = Provider<IOutboxQueue>((ref) {
  throw UnimplementedError(
    'outboxQueueProvider must be overridden with DriftOutboxQueue',
  );
});

/// Overridable sync worker provider for [SyncCoordinator].
final syncWorkerProvider = Provider<ISyncWorker>((ref) {
  throw UnimplementedError(
    'syncWorkerProvider must be overridden with an ISyncWorker implementation',
  );
});

/// Riverpod [StateNotifierProvider] exposing the sync state machine.
final syncCoordinatorProvider =
    StateNotifierProvider<SyncCoordinator, SyncState>((ref) {
      final queue = ref.watch(outboxQueueProvider);
      final worker = ref.watch(syncWorkerProvider);
      final connectivity = ref.watch(connectivityServiceProvider);
      return SyncCoordinator(
        queue: queue,
        worker: worker,
        connectivity: connectivity,
      );
    });

/// Exposes the reactive [SyncStatus] enum for UI indicators.
final syncStatusProvider = Provider<SyncStatus>((ref) {
  return ref.watch(syncCoordinatorProvider).status;
});

/// Exposes the stream of [SyncState] transitions.
final syncStateStreamProvider = StreamProvider<SyncState>((ref) {
  final coordinator = ref.watch(syncCoordinatorProvider.notifier);
  return coordinator.stream;
});

/// Reactive connectivity stream provider.
final connectivityStreamProvider = StreamProvider<bool>((ref) {
  final service = ref.watch(connectivityServiceProvider);
  return service.onConnectivityChanged;
});

/// Current offline flag derived from [connectivityServiceProvider] and [connectivityStreamProvider].
final isOfflineProvider = Provider<bool>((ref) {
  final streamAsync = ref.watch(connectivityStreamProvider);
  return streamAsync.when(
    data: (connected) => !connected,
    loading: () => !ref.watch(connectivityServiceProvider).isConnected,
    error: (_, _) => !ref.watch(connectivityServiceProvider).isConnected,
  );
});

/// Pending outbox operation count (overridable; defaults to 0).
final pendingOutboxCountProvider = Provider<int>((ref) => 0);
