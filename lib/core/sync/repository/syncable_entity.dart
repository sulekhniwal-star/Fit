/// Contract for local-first entities synchronized between Drift and Supabase (ADR-030).
abstract interface class SyncableEntity {
  String get syncEntityId;
  DateTime get syncUpdatedAt;
  int get syncVersion;
  bool get isSynced;
  DateTime? get lastSyncedAt;
  Map<String, dynamic> toSyncJson();
}
