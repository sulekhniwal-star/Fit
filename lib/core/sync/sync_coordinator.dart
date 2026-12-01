import 'dart:async';
import 'dart:math' as math;

import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/sync/connectivity_service.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';
import 'package:fitkarma/core/sync/outbox_queue_contract.dart';
import 'package:fitkarma/core/sync/sync_state.dart';
import 'package:fitkarma/core/sync/sync_worker.dart';
import 'package:flutter_riverpod/legacy.dart';

/// Orchestrates outbox draining, connectivity auto-resume, exponential backoff
/// with jitter, mid-batch cancellation, and crash interruption recovery (ADR-029).
class SyncCoordinator extends StateNotifier<SyncState> {
  final IOutboxQueue _queue;
  final ISyncWorker _worker;
  final IConnectivityService _connectivity;
  final Duration baseBackoffDelay;
  final Duration maxBackoffDelay;
  final double jitterRatio;
  final DateTime Function() _nowUtc;
  final double Function() _randomDouble;

  StreamSubscription<bool>? _connectivitySub;
  Timer? _retryTimer;
  bool _cancelRequested = false;
  bool _isRunning = false;

  SyncCoordinator({
    required this._queue,
    required this._worker,
    required this._connectivity,
    this.baseBackoffDelay = const Duration(seconds: 2),
    this.maxBackoffDelay = const Duration(minutes: 15),
    this.jitterRatio = 0.2,
    DateTime Function()? nowUtc,
    double Function()? randomDouble,
  }) : _nowUtc = nowUtc ?? (() => DateTime.now().toUtc()),
       _randomDouble = randomDouble ?? (() => math.Random().nextDouble()),
       super(const SyncState()) {
    _connectivitySub = _connectivity.onConnectivityChanged.listen((connected) {
      if (connected && mounted && !_isRunning) {
        unawaited(syncNow());
      }
    });
  }

  bool get hasScheduledRetry => _retryTimer?.isActive ?? false;

  /// Scans outbox for orphaned `processing` rows left by an unexpected crash
  /// or power loss and resets them to `pending`.
  Future<int> recoverInterruptedOperations() {
    return _queue.resetInterruptedProcessingOperations();
  }

  /// Computes `min(maxDelay, baseDelay * 2^retryCount)` with bounded jitter.
  Duration computeBackoffWithJitter(int retryCount) {
    final exponent = math.max(0, math.min(retryCount, 20));
    final rawMs = baseBackoffDelay.inMilliseconds * (1 << exponent);
    final cappedMs = math.min(rawMs, maxBackoffDelay.inMilliseconds);
    final jitterSpan = (cappedMs * jitterRatio).round();
    final jitterOffset = jitterSpan == 0
        ? 0
        : (_randomDouble().clamp(0.0, 1.0) * jitterSpan).round();
    return Duration(milliseconds: cappedMs + jitterOffset);
  }

  Future<void> syncNow() async {
    if (_isRunning || !mounted) return;

    if (!_connectivity.isConnected) {
      state = state.copyWith(
        status: SyncStatus.error,
        errorMessage: 'No internet connection. Changes remain queued offline.',
        errorCode: FailureCodes.offlineQueued,
        clearNextRetryAt: true,
        clearConflict: true,
      );
      return;
    }

    _cancelRetryTimer();
    _cancelRequested = false;
    _isRunning = true;

    state = state.copyWith(
      status: SyncStatus.syncing,
      clearError: true,
      clearNextRetryAt: true,
      clearConflict: true,
    );

    try {
      final eligible = await _queue.getEligibleOperations(nowUtc: _nowUtc());
      var processed = 0;

      for (final op in eligible) {
        if (_cancelRequested || !mounted) {
          if (mounted) {
            state = state.copyWith(
              status: SyncStatus.idle,
              processedCount: processed,
              clearError: true,
              clearNextRetryAt: true,
            );
          }
          return;
        }

        await _queue.markProcessing(op.id);
        final result = await _worker.dispatch(op);

        if (_cancelRequested || !mounted) {
          // If cancelled mid-dispatch, leave safe state or reset processing if needed.
          if (result.status == SyncDispatchStatus.success) {
            await _queue.markCompleted(op.id);
          } else {
            await _queue.resetInterruptedProcessingOperations();
          }
          if (mounted) {
            state = state.copyWith(
              status: SyncStatus.idle,
              processedCount: processed,
              clearError: true,
              clearNextRetryAt: true,
            );
          }
          return;
        }

        switch (result.status) {
          case SyncDispatchStatus.success:
            await _queue.markCompleted(op.id);
            processed++;

          case SyncDispatchStatus.transientFailure:
            final updatedRes = await _queue.markRetryableFailure(
              op.id,
              error: result.errorMessage ?? 'Transient sync failure.',
              errorCode: result.errorCode ?? FailureCodes.syncTransient,
              nowUtc: _nowUtc(),
            );
            final updated = updatedRes.dataOrNull;
            final stillRetryable =
                updated != null &&
                updated.status != OutboxStatus.permanentlyFailed;

            DateTime? nextRetryAt;
            if (stillRetryable) {
              final delay = computeBackoffWithJitter(op.retryCount);
              nextRetryAt = _nowUtc().add(delay);
              _scheduleRetry(delay);
            }

            state = state.copyWith(
              status: SyncStatus.error,
              processedCount: processed,
              errorMessage: result.errorMessage ?? 'Transient sync failure.',
              errorCode: result.errorCode ?? FailureCodes.syncTransient,
              nextRetryAt: nextRetryAt,
              clearNextRetryAt: nextRetryAt == null,
            );
            return;

          case SyncDispatchStatus.permanentFailure:
            await _queue.markPermanentFailure(
              op.id,
              error: result.errorMessage ?? 'Permanent validation failure.',
              errorCode: result.errorCode ?? FailureCodes.validation,
            );
            state = state.copyWith(
              status: SyncStatus.error,
              processedCount: processed,
              errorMessage:
                  result.errorMessage ?? 'Permanent validation failure.',
              errorCode: result.errorCode ?? FailureCodes.validation,
              clearNextRetryAt: true,
            );
            return;

          case SyncDispatchStatus.conflict:
            await _queue.markPermanentFailure(
              op.id,
              error: result.errorMessage ?? 'Sync conflict detected.',
              errorCode: result.errorCode ?? FailureCodes.conflictReconciliation,
            );
            state = state.copyWith(
              status: SyncStatus.conflict,
              processedCount: processed,
              errorMessage: result.errorMessage ?? 'Sync conflict detected.',
              errorCode:
                  result.errorCode ?? FailureCodes.conflictReconciliation,
              conflictDetails: result.conflictDetails ?? const {},
              clearNextRetryAt: true,
            );
            return;
        }
      }

      if (mounted) {
        state = state.copyWith(
          status: SyncStatus.synced,
          processedCount: processed,
          lastSyncedAt: _nowUtc(),
          clearError: true,
          clearNextRetryAt: true,
          clearConflict: true,
        );
      }
    } finally {
      _isRunning = false;
    }
  }

  void cancelSync() {
    _cancelRequested = true;
    _cancelRetryTimer();
    if (!_isRunning && mounted) {
      state = state.copyWith(
        status: SyncStatus.idle,
        clearError: true,
        clearNextRetryAt: true,
      );
    }
  }

  void resetToIdle() {
    _cancelRetryTimer();
    if (mounted) {
      state = state.copyWith(
        status: SyncStatus.idle,
        clearError: true,
        clearNextRetryAt: true,
        clearConflict: true,
      );
    }
  }

  void _scheduleRetry(Duration delay) {
    _cancelRetryTimer();
    _retryTimer = Timer(delay, () {
      if (mounted && !_isRunning) {
        unawaited(syncNow());
      }
    });
  }

  void _cancelRetryTimer() {
    _retryTimer?.cancel();
    _retryTimer = null;
  }

  @override
  void dispose() {
    _cancelRequested = true;
    _cancelRetryTimer();
    _connectivitySub?.cancel();
    super.dispose();
  }
}
