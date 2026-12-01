/// Consent scopes gating Realtime subscriptions for sensitive tables (ADR-031).
enum ConsentScope {
  baseProfile,
  healthTracking,
  familySharing,
}

enum RealtimeConnectionStatus {
  disconnected,
  connecting,
  connected,
  reconnecting,
  degraded,
}

enum RealtimeEventType { insert, update, delete }

/// Normalized Postgres change event received from Supabase Realtime.
class RealtimeChangeEvent {
  final String table;
  final RealtimeEventType eventType;
  final String recordId;
  final Map<String, dynamic>? newRecord;
  final Map<String, dynamic>? oldRecord;
  final DateTime commitTimestamp;
  final String? clientIdempotencyKey;

  const RealtimeChangeEvent({
    required this.table,
    required this.eventType,
    required this.recordId,
    this.newRecord,
    this.oldRecord,
    required this.commitTimestamp,
    this.clientIdempotencyKey,
  });
}

/// Subscription specification enforcing RLS `user_id` filter and consent scope.
class RealtimeSubscriptionSpec {
  final String table;
  final String entityType;
  final ConsentScope requiredConsent;

  const RealtimeSubscriptionSpec({
    required this.table,
    required this.entityType,
    required this.requiredConsent,
  });

  String rlsFilter(String userId) => 'user_id=eq.$userId';
}
