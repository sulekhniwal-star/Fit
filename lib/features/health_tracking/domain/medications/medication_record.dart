import 'package:fitkarma/core/sync/repository/syncable_entity.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';

enum MedicationStatus {
  active,
  paused,
  completed,
  discontinued;

  static MedicationStatus fromName(String? value) {
    return MedicationStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => MedicationStatus.active,
    );
  }
}

enum MedicationDoseStatus {
  scheduled,
  taken,
  skipped,
  missed;

  static MedicationDoseStatus fromName(String? value) {
    return MedicationDoseStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => MedicationDoseStatus.scheduled,
    );
  }
}

/// Daily scheduled time slot (24-hour local clock) for a medication.
class MedicationScheduleSlot {
  final int hour;
  final int minute;

  const MedicationScheduleSlot({required this.hour, required this.minute});

  String formatHm() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  Map<String, dynamic> toJson() => {'hour': hour, 'minute': minute};

  factory MedicationScheduleSlot.fromJson(Map<String, dynamic> json) {
    return MedicationScheduleSlot(
      hour: (json['hour'] as num).toInt(),
      minute: (json['minute'] as num).toInt(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MedicationScheduleSlot &&
          runtimeType == other.runtimeType &&
          hour == other.hour &&
          minute == other.minute;

  @override
  int get hashCode => Object.hash(hour, minute);
}

/// Logged dose status event for medication adherence history.
class MedicationDoseLog {
  final String id;
  final String medicationId;
  final String userId;
  final MedicationDoseStatus status;
  final HealthTimestamp loggedAt;

  const MedicationDoseLog({
    required this.id,
    required this.medicationId,
    required this.userId,
    required this.status,
    required this.loggedAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'medication_id': medicationId,
    'user_id': userId,
    'status': status.name,
    'logged_at': loggedAt.toJson(),
  };

  factory MedicationDoseLog.fromJson(Map<String, dynamic> json) {
    return MedicationDoseLog(
      id: json['id'] as String,
      medicationId: json['medication_id'] as String,
      userId: json['user_id'] as String,
      status: MedicationDoseStatus.fromName(json['status'] as String?),
      loggedAt: HealthTimestamp.fromJson(
        json['logged_at'] as Map<String, dynamic>,
      ),
    );
  }
}

/// Sensitive medication record matching `public.medications` (TASK 031).
///
/// Treated as sensitive: [toString] and [toSafeLogSummary] redact [name],
/// [dosage], and [instructions].
class MedicationRecord implements SyncableEntity {
  final String id;
  final String userId;
  final String name;
  final String dosage;
  final String frequency;
  final String? instructions;
  final bool isActive;
  final MedicationStatus status;
  final List<MedicationScheduleSlot> scheduleSlots;
  final List<MedicationDoseLog> doseHistory;
  final Map<String, dynamic> metadata;
  final bool isDeleted;
  @override
  final int syncVersion;
  @override
  final bool isSynced;
  final DateTime updatedAt;
  @override
  final DateTime? lastSyncedAt;

  const MedicationRecord({
    required this.id,
    required this.userId,
    required this.name,
    required this.dosage,
    required this.frequency,
    this.instructions,
    this.isActive = true,
    this.status = MedicationStatus.active,
    this.scheduleSlots = const [],
    this.doseHistory = const [],
    this.metadata = const {},
    this.isDeleted = false,
    this.syncVersion = 1,
    this.isSynced = false,
    required this.updatedAt,
    this.lastSyncedAt,
  });

  /// Safe diagnostic map that never leaks sensitive medication details.
  Map<String, dynamic> toSafeLogSummary() => {
    'id': id,
    'status': status.name,
    'is_active': isActive,
    'schedule_count': scheduleSlots.length,
    'dose_log_count': doseHistory.length,
    'has_instructions': instructions != null && instructions!.isNotEmpty,
    'is_deleted': isDeleted,
    'is_synced': isSynced,
  };

  @override
  String toString() =>
      'MedicationRecord(id: $id, status: ${status.name}, isActive: $isActive, name: [REDACTED_MEDICATION])';

  MedicationRecord copyWith({
    String? id,
    String? userId,
    String? name,
    String? dosage,
    String? frequency,
    String? instructions,
    bool clearInstructions = false,
    bool? isActive,
    MedicationStatus? status,
    List<MedicationScheduleSlot>? scheduleSlots,
    List<MedicationDoseLog>? doseHistory,
    Map<String, dynamic>? metadata,
    bool? isDeleted,
    int? syncVersion,
    bool? isSynced,
    DateTime? updatedAt,
    DateTime? lastSyncedAt,
  }) {
    return MedicationRecord(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      dosage: dosage ?? this.dosage,
      frequency: frequency ?? this.frequency,
      instructions:
          clearInstructions ? null : (instructions ?? this.instructions),
      isActive: isActive ?? this.isActive,
      status: status ?? this.status,
      scheduleSlots: scheduleSlots ?? this.scheduleSlots,
      doseHistory: doseHistory ?? this.doseHistory,
      metadata: metadata ?? this.metadata,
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
    'name': name,
    'dosage': dosage,
    'frequency': frequency,
    if (instructions != null && instructions!.isNotEmpty)
      'instructions': instructions,
    'is_active': isActive,
    'status': status.name,
    'schedule_slots': scheduleSlots.map((s) => s.toJson()).toList(),
    'dose_history': doseHistory.map((d) => d.toJson()).toList(),
    'metadata': {
      ...metadata,
      'sensitive': true,
    },
    'is_deleted': isDeleted,
    'sync_version': syncVersion,
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };

  factory MedicationRecord.fromJson(Map<String, dynamic> json) {
    final slotsRaw = (json['schedule_slots'] as List<dynamic>?) ?? const [];
    final dosesRaw = (json['dose_history'] as List<dynamic>?) ?? const [];
    return MedicationRecord(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      name: json['name'] as String,
      dosage: json['dosage'] as String,
      frequency: json['frequency'] as String,
      instructions: json['instructions'] as String?,
      isActive: (json['is_active'] as bool?) ?? true,
      status: MedicationStatus.fromName(json['status'] as String?),
      scheduleSlots: slotsRaw
          .map(
            (e) => MedicationScheduleSlot.fromJson(e as Map<String, dynamic>),
          )
          .toList(growable: false),
      doseHistory: dosesRaw
          .map((e) => MedicationDoseLog.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      metadata: Map<String, dynamic>.from(
        (json['metadata'] as Map<String, dynamic>?) ?? const {},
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
