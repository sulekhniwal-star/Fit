import 'package:fitkarma/core/sync/outbox_sync_engine.dart' show SyncStatus;

export 'package:fitkarma/core/sync/outbox_sync_engine.dart' show SyncStatus;

/// Immutable snapshot of the FitKarma synchronization state machine (ADR-029).
class SyncState {
  final SyncStatus status;
  final int processedCount;
  final DateTime? lastSyncedAt;
  final String? errorMessage;
  final String? errorCode;
  final DateTime? nextRetryAt;
  final Map<String, dynamic>? conflictDetails;

  const SyncState({
    this.status = SyncStatus.idle,
    this.processedCount = 0,
    this.lastSyncedAt,
    this.errorMessage,
    this.errorCode,
    this.nextRetryAt,
    this.conflictDetails,
  });

  bool get isSyncing => status == SyncStatus.syncing;

  SyncState copyWith({
    SyncStatus? status,
    int? processedCount,
    DateTime? lastSyncedAt,
    String? errorMessage,
    bool clearError = false,
    String? errorCode,
    DateTime? nextRetryAt,
    bool clearNextRetryAt = false,
    Map<String, dynamic>? conflictDetails,
    bool clearConflict = false,
  }) {
    return SyncState(
      status: status ?? this.status,
      processedCount: processedCount ?? this.processedCount,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
      nextRetryAt: clearNextRetryAt ? null : (nextRetryAt ?? this.nextRetryAt),
      conflictDetails: clearConflict
          ? null
          : (conflictDetails ?? this.conflictDetails),
    );
  }
}
