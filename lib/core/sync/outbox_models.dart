enum OutboxOperationType {
  create,
  update,
  delete,
  upsert;

  static OutboxOperationType fromName(String? value) {
    return OutboxOperationType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => OutboxOperationType.upsert,
    );
  }
}

enum OutboxStatus {
  pending,
  processing,
  completed,
  failed,
  permanentlyFailed;

  static OutboxStatus fromName(String? value) {
    return OutboxStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => OutboxStatus.pending,
    );
  }
}

enum EnqueueStatus {
  enqueued,
  duplicatePending,
  duplicateCompleted,
  duplicateFailed,
}

class OutboxEnqueueResult {
  final EnqueueStatus status;
  final OutboxOperation operation;

  const OutboxEnqueueResult({
    required this.status,
    required this.operation,
  });

  bool get isDuplicate => status != EnqueueStatus.enqueued;
}

/// Generic offline mutation queued in [LocalSyncOutbox] per ADR-028.
class OutboxOperation {
  final String id;
  final String entityType;
  final String entityId;
  final OutboxOperationType operation;
  final Map<String, dynamic> payload;
  final String idempotencyKey;
  final int retryCount;
  final int maxRetries;
  final OutboxStatus status;
  final String? lastError;
  final String? lastErrorCode;
  final Map<String, dynamic> metadata;
  final DateTime? nextRetryAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const OutboxOperation({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.payload,
    required this.idempotencyKey,
    this.retryCount = 0,
    this.maxRetries = 5,
    this.status = OutboxStatus.pending,
    this.lastError,
    this.lastErrorCode,
    this.metadata = const {},
    this.nextRetryAt,
    required this.createdAt,
    required this.updatedAt,
  });

  String? get dependsOnOpId {
    final val = metadata['depends_on_op_id'];
    return val is String && val.trim().isNotEmpty ? val.trim() : null;
  }

  OutboxOperation copyWith({
    String? id,
    String? entityType,
    String? entityId,
    OutboxOperationType? operation,
    Map<String, dynamic>? payload,
    String? idempotencyKey,
    int? retryCount,
    int? maxRetries,
    OutboxStatus? status,
    String? lastError,
    bool clearLastError = false,
    String? lastErrorCode,
    bool clearLastErrorCode = false,
    Map<String, dynamic>? metadata,
    DateTime? nextRetryAt,
    bool clearNextRetryAt = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return OutboxOperation(
      id: id ?? this.id,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      operation: operation ?? this.operation,
      payload: payload ?? this.payload,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      retryCount: retryCount ?? this.retryCount,
      maxRetries: maxRetries ?? this.maxRetries,
      status: status ?? this.status,
      lastError: clearLastError ? null : (lastError ?? this.lastError),
      lastErrorCode: clearLastErrorCode
          ? null
          : (lastErrorCode ?? this.lastErrorCode),
      metadata: metadata ?? this.metadata,
      nextRetryAt: clearNextRetryAt ? null : (nextRetryAt ?? this.nextRetryAt),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
