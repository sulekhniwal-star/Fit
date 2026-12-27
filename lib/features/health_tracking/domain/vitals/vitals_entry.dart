import 'package:fitkarma/core/sync/repository/syncable_entity.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_confidence.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_metadata.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_observation.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_source.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';

/// Sensitive blood pressure log entry (TASK 032B).
///
/// Treated as sensitive: [toString] and [toSafeLogSummary] redact clinical
/// readings and notes. No medical interpretation or diagnosis is computed.
class BloodPressureEntry implements SyncableEntity {
  final String id;
  final String userId;
  final BloodPressureQuantity bloodPressure;
  final int? pulseBpm;
  final HealthTimestamp recordedAt;
  final HealthDataSource source;
  final HealthConfidence confidence;
  final String? note;
  final bool isDeleted;
  @override
  final int syncVersion;
  @override
  final bool isSynced;
  final DateTime updatedAt;
  @override
  final DateTime? lastSyncedAt;

  BloodPressureEntry({
    required this.id,
    required this.userId,
    required this.bloodPressure,
    this.pulseBpm,
    required this.recordedAt,
    required this.source,
    HealthConfidence? confidence,
    this.note,
    this.isDeleted = false,
    this.syncVersion = 1,
    this.isSynced = false,
    required this.updatedAt,
    this.lastSyncedAt,
  }) : confidence = confidence ??
           HealthConfidence.high(
             isUserVerified: source.origin == HealthSourceOrigin.manual,
           );

  HealthObservation toHealthObservation() {
    return HealthObservation.bloodPressure(
      id: id,
      userId: userId,
      bloodPressure: bloodPressure,
      timestamp: recordedAt,
      source: source,
      confidence: confidence,
      metadata: HealthMetadata(
        sensorType: source.origin == HealthSourceOrigin.manual
            ? HealthSensorType.manualEntry
            : null,
        attributes: {
          if (pulseBpm != null) 'pulse_bpm': pulseBpm,
          'sensitive': true,
        },
      ),
      updatedAt: updatedAt,
    );
  }

  Map<String, dynamic> toSafeLogSummary() => {
    'id': id,
    'source': source.origin.name,
    'recorded_at': recordedAt.utcTime.toIso8601String(),
    'is_deleted': isDeleted,
    'is_synced': isSynced,
  };

  @override
  String toString() =>
      'BloodPressureEntry(id: $id, source: ${source.origin.name}, reading: [REDACTED_VITALS])';

  BloodPressureEntry copyWith({
    String? id,
    String? userId,
    BloodPressureQuantity? bloodPressure,
    int? pulseBpm,
    bool clearPulse = false,
    HealthTimestamp? recordedAt,
    HealthDataSource? source,
    HealthConfidence? confidence,
    String? note,
    bool clearNote = false,
    bool? isDeleted,
    int? syncVersion,
    bool? isSynced,
    DateTime? updatedAt,
    DateTime? lastSyncedAt,
  }) {
    return BloodPressureEntry(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      bloodPressure: bloodPressure ?? this.bloodPressure,
      pulseBpm: clearPulse ? null : (pulseBpm ?? this.pulseBpm),
      recordedAt: recordedAt ?? this.recordedAt,
      source: source ?? this.source,
      confidence: confidence ?? this.confidence,
      note: clearNote ? null : (note ?? this.note),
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
    'metric_type': 'blood_pressure',
    'systolic_mmhg': isDeleted ? 0.0 : bloodPressure.systolicMmHg,
    'diastolic_mmhg': isDeleted ? 0.0 : bloodPressure.diastolicMmHg,
    if (!isDeleted && pulseBpm != null) 'pulse_bpm': pulseBpm,
    'recorded_at': recordedAt.toJson(),
    'source': source.toJson(),
    'confidence': confidence.toJson(),
    if (!isDeleted && note != null && note!.isNotEmpty) 'note': note,
    'sensitive': true,
    'is_deleted': isDeleted,
    'sync_version': syncVersion,
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };

  factory BloodPressureEntry.fromJson(Map<String, dynamic> json) {
    final isDeleted = (json['is_deleted'] as bool?) ?? false;
    final sys = (json['systolic_mmhg'] as num).toDouble();
    final dia = (json['diastolic_mmhg'] as num).toDouble();
    return BloodPressureEntry(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      bloodPressure: isDeleted
          ? BloodPressureQuantity(systolicMmHg: 120, diastolicMmHg: 80)
          : BloodPressureQuantity(systolicMmHg: sys, diastolicMmHg: dia),
      pulseBpm: (json['pulse_bpm'] as num?)?.toInt(),
      recordedAt: HealthTimestamp.fromJson(
        json['recorded_at'] as Map<String, dynamic>,
      ),
      source: HealthDataSource.fromJson(json['source'] as Map<String, dynamic>),
      confidence: json['confidence'] != null
          ? HealthConfidence.fromJson(
              json['confidence'] as Map<String, dynamic>,
            )
          : null,
      note: json['note'] as String?,
      isDeleted: isDeleted,
      syncVersion: (json['sync_version'] as num?)?.toInt() ?? 1,
      isSynced: (json['is_synced'] as bool?) ?? true,
      updatedAt: DateTime.parse(json['updated_at'] as String).toUtc(),
      lastSyncedAt: json['last_synced_at'] != null
          ? DateTime.parse(json['last_synced_at'] as String).toUtc()
          : null,
    );
  }
}

/// Sensitive manual/device glucose log entry normalized to mg/dL (TASK 032B).
class GlucoseEntry implements SyncableEntity {
  final String id;
  final String userId;
  final GlucoseQuantity glucose;
  final double originalValue;
  final HealthUnit originalUnit;
  final HealthTimestamp recordedAt;
  final HealthDataSource source;
  final HealthConfidence confidence;
  final String? note;
  final bool isDeleted;
  @override
  final int syncVersion;
  @override
  final bool isSynced;
  final DateTime updatedAt;
  @override
  final DateTime? lastSyncedAt;

  GlucoseEntry({
    required this.id,
    required this.userId,
    required this.glucose,
    required this.originalValue,
    required this.originalUnit,
    required this.recordedAt,
    required this.source,
    HealthConfidence? confidence,
    this.note,
    this.isDeleted = false,
    this.syncVersion = 1,
    this.isSynced = false,
    required this.updatedAt,
    this.lastSyncedAt,
  }) : confidence = confidence ??
           HealthConfidence.high(
             isUserVerified: source.origin == HealthSourceOrigin.manual,
           );

  double valueIn(HealthUnit unit) {
    return HealthQuantity(
      value: glucose.mgPerDl,
      unit: HealthUnit.mgPerDl,
    ).convertTo(unit).value;
  }

  HealthObservation toHealthObservation() {
    return HealthObservation.glucose(
      id: id,
      userId: userId,
      glucose: glucose,
      timestamp: recordedAt,
      source: source,
      confidence: confidence,
      metadata: HealthMetadata(
        sensorType: source.origin == HealthSourceOrigin.manual
            ? HealthSensorType.manualEntry
            : null,
        mealContext: glucose.mealContext,
        attributes: const {'sensitive': true},
      ),
      updatedAt: updatedAt,
    );
  }

  Map<String, dynamic> toSafeLogSummary() => {
    'id': id,
    'source': source.origin.name,
    'meal_context': glucose.mealContext.name,
    'recorded_at': recordedAt.utcTime.toIso8601String(),
    'is_deleted': isDeleted,
    'is_synced': isSynced,
  };

  @override
  String toString() =>
      'GlucoseEntry(id: $id, source: ${source.origin.name}, reading: [REDACTED_VITALS])';

  GlucoseEntry copyWith({
    String? id,
    String? userId,
    GlucoseQuantity? glucose,
    double? originalValue,
    HealthUnit? originalUnit,
    HealthTimestamp? recordedAt,
    HealthDataSource? source,
    HealthConfidence? confidence,
    String? note,
    bool clearNote = false,
    bool? isDeleted,
    int? syncVersion,
    bool? isSynced,
    DateTime? updatedAt,
    DateTime? lastSyncedAt,
  }) {
    return GlucoseEntry(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      glucose: glucose ?? this.glucose,
      originalValue: originalValue ?? this.originalValue,
      originalUnit: originalUnit ?? this.originalUnit,
      recordedAt: recordedAt ?? this.recordedAt,
      source: source ?? this.source,
      confidence: confidence ?? this.confidence,
      note: clearNote ? null : (note ?? this.note),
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
    'metric_type': 'glucose',
    'value_mg_dl': isDeleted ? 0.0 : glucose.mgPerDl,
    'original_value': isDeleted ? 0.0 : originalValue,
    'original_unit': originalUnit.name,
    'meal_context': glucose.mealContext.name,
    'recorded_at': recordedAt.toJson(),
    'source': source.toJson(),
    'confidence': confidence.toJson(),
    if (!isDeleted && note != null && note!.isNotEmpty) 'note': note,
    'sensitive': true,
    'is_deleted': isDeleted,
    'sync_version': syncVersion,
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };

  factory GlucoseEntry.fromJson(Map<String, dynamic> json) {
    final isDeleted = (json['is_deleted'] as bool?) ?? false;
    final mgDl = (json['value_mg_dl'] as num).toDouble();
    final mealContext = GlucoseMealContext.fromName(
      json['meal_context'] as String?,
    );
    return GlucoseEntry(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      glucose: GlucoseQuantity(
        value: isDeleted || mgDl <= 0 ? 100.0 : mgDl,
        unit: HealthUnit.mgPerDl,
        mealContext: mealContext,
      ),
      originalValue: (json['original_value'] as num).toDouble(),
      originalUnit: HealthUnit.fromName(json['original_unit'] as String),
      recordedAt: HealthTimestamp.fromJson(
        json['recorded_at'] as Map<String, dynamic>,
      ),
      source: HealthDataSource.fromJson(json['source'] as Map<String, dynamic>),
      confidence: json['confidence'] != null
          ? HealthConfidence.fromJson(
              json['confidence'] as Map<String, dynamic>,
            )
          : null,
      note: json['note'] as String?,
      isDeleted: isDeleted,
      syncVersion: (json['sync_version'] as num?)?.toInt() ?? 1,
      isSynced: (json['is_synced'] as bool?) ?? true,
      updatedAt: DateTime.parse(json['updated_at'] as String).toUtc(),
      lastSyncedAt: json['last_synced_at'] != null
          ? DateTime.parse(json['last_synced_at'] as String).toUtc()
          : null,
    );
  }
}
