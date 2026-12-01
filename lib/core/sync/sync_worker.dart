import 'package:fitkarma/core/sync/outbox_models.dart';

enum SyncDispatchStatus {
  success,
  transientFailure,
  permanentFailure,
  conflict,
}

class SyncDispatchResult {
  final SyncDispatchStatus status;
  final String? errorMessage;
  final String? errorCode;
  final Map<String, dynamic>? conflictDetails;

  const SyncDispatchResult.success()
    : status = SyncDispatchStatus.success,
      errorMessage = null,
      errorCode = null,
      conflictDetails = null;

  const SyncDispatchResult.transientFailure({
    required String this.errorMessage,
    String this.errorCode = 'FK-3002',
  }) : status = SyncDispatchStatus.transientFailure,
       conflictDetails = null;

  const SyncDispatchResult.permanentFailure({
    required String this.errorMessage,
    String this.errorCode = 'FK-2001',
  }) : status = SyncDispatchStatus.permanentFailure,
       conflictDetails = null;

  const SyncDispatchResult.conflict({
    required String this.errorMessage,
    String this.errorCode = 'FK-3003',
    this.conflictDetails,
  }) : status = SyncDispatchStatus.conflict;
}

/// Pluggable remote dispatcher interface invoked by [SyncCoordinator].
abstract interface class ISyncWorker {
  Future<SyncDispatchResult> dispatch(OutboxOperation operation);
}
