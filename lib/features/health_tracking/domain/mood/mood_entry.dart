import 'package:fitkarma/core/sync/repository/syncable_entity.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';

/// Documented mood scale (1-5) for local-first mood logging (TASK 029).
enum MoodLevel {
  veryLow(1, 'Very Low'),
  low(2, 'Low'),
  neutral(3, 'Neutral'),
  good(4, 'Good'),
  great(5, 'Great');

  final int score;
  final String label;

  const MoodLevel(this.score, this.label);

  static MoodLevel fromName(String? value) {
    return MoodLevel.values.firstWhere(
      (e) => e.name == value,
      orElse: () => MoodLevel.neutral,
    );
  }

  static MoodLevel fromScore(int score) {
    return MoodLevel.values.firstWhere(
      (e) => e.score == score,
      orElse: () => MoodLevel.neutral,
    );
  }
}

/// Local-first mood log entry with sensitive-note protection (TASK 029).
class MoodEntry implements SyncableEntity {
  final String id;
  final String userId;
  final MoodLevel mood;

  /// Optional personal note. Treated as potentially sensitive health content:
  /// excluded from [toString] and [toSafeLogSummary].
  final String? note;

  final HealthTimestamp recordedAt;
  final bool isDeleted;
  @override
  final int syncVersion;
  @override
  final bool isSynced;
  final DateTime updatedAt;
  @override
  final DateTime? lastSyncedAt;

  const MoodEntry({
    required this.id,
    required this.userId,
    required this.mood,
    this.note,
    required this.recordedAt,
    this.isDeleted = false,
    this.syncVersion = 1,
    this.isSynced = false,
    required this.updatedAt,
    this.lastSyncedAt,
  });

  bool get hasNote => note != null && note!.isNotEmpty;

  /// Safe diagnostic map that never leaks raw sensitive note content.
  Map<String, dynamic> toSafeLogSummary() => {
    'id': id,
    'mood': mood.name,
    'recorded_at': recordedAt.utcTime.toIso8601String(),
    'has_note': hasNote,
    'note_length': note?.length ?? 0,
    'is_deleted': isDeleted,
    'is_synced': isSynced,
  };

  @override
  String toString() {
    final noteStatus = hasNote ? '[REDACTED_SENSITIVE_NOTE]' : 'null';
    return 'MoodEntry(id: $id, mood: ${mood.name}, recordedAt: ${recordedAt.utcTime.toIso8601String()}, note: $noteStatus)';
  }

  MoodEntry copyWith({
    String? id,
    String? userId,
    MoodLevel? mood,
    String? note,
    bool clearNote = false,
    HealthTimestamp? recordedAt,
    bool? isDeleted,
    int? syncVersion,
    bool? isSynced,
    DateTime? updatedAt,
    DateTime? lastSyncedAt,
  }) {
    return MoodEntry(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      mood: mood ?? this.mood,
      note: clearNote ? null : (note ?? this.note),
      recordedAt: recordedAt ?? this.recordedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      syncVersion: syncVersion ?? this.syncVersion,
      isSynced: isSynced ?? this.isSynced,
      updatedAt: updatedAt ?? this.updatedAt,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }

  @override
  String get syncEntityId => id;

  @override
  DateTime get syncUpdatedAt => updatedAt;

  @override
  Map<String, dynamic> toSyncJson() => {
    'id': id,
    'user_id': userId,
    'metric_type': 'mood',
    'mood': mood.name,
    'mood_score': mood.score,
    if (hasNote) 'note': note,
    'note_sensitive': true,
    'recorded_at': recordedAt.toJson(),
    'is_deleted': isDeleted,
    'sync_version': syncVersion,
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };

  factory MoodEntry.fromJson(Map<String, dynamic> json) {
    return MoodEntry(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      mood: MoodLevel.fromName(json['mood'] as String?),
      note: json['note'] as String?,
      recordedAt: HealthTimestamp.fromJson(
        json['recorded_at'] as Map<String, dynamic>,
      ),
      isDeleted: (json['is_deleted'] as bool?) ?? false,
      syncVersion: (json['sync_version'] as num?)?.toInt() ?? 1,
      isSynced: (json['is_synced'] as bool?) ?? true,
      updatedAt: DateTime.parse(json['updated_at'] as String).toUtc(),
      lastSyncedAt: json['last_synced_at'] != null
          ? DateTime.parse(json['last_synced_at'] as String).toUtc()
          : null,
    );
  }
}
