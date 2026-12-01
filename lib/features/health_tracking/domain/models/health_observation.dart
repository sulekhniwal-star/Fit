import 'package:fitkarma/core/sync/repository/syncable_entity.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_confidence.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_metadata.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_source.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';

enum HealthMetricType {
  steps,
  heartRate,
  hrv,
  sleep,
  weight,
  bloodPressure,
  glucose;

  static HealthMetricType fromName(String value) {
    return HealthMetricType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => throw ArgumentError('Unsupported HealthMetricType: $value'),
    );
  }
}

/// Canonical, provider-neutral health observation entity (ADR-034).
class HealthObservation implements SyncableEntity {
  final String id;
  final String userId;
  final HealthMetricType metricType;
  final HealthTimestamp timestamp;
  final HealthTimeRange? timeRange;
  final HealthQuantity? quantity;
  final BloodPressureQuantity? bloodPressure;
  final SleepQuantity? sleep;
  final GlucoseQuantity? glucose;
  final HealthDataSource source;
  final HealthConfidence confidence;
  final HealthMetadata metadata;
  @override
  final int syncVersion;
  @override
  final bool isSynced;
  final DateTime updatedAt;
  @override
  final DateTime? lastSyncedAt;

  const HealthObservation({
    required this.id,
    required this.userId,
    required this.metricType,
    required this.timestamp,
    this.timeRange,
    this.quantity,
    this.bloodPressure,
    this.sleep,
    this.glucose,
    required this.source,
    required this.confidence,
    this.metadata = const HealthMetadata(),
    this.syncVersion = 1,
    this.isSynced = false,
    required this.updatedAt,
    this.lastSyncedAt,
  });

  factory HealthObservation.steps({
    required String id,
    required String userId,
    required int count,
    required HealthTimeRange timeRange,
    required HealthDataSource source,
    HealthConfidence? confidence,
    HealthMetadata metadata = const HealthMetadata(),
    DateTime? updatedAt,
  }) {
    if (count < 0) {
      throw ArgumentError.value(count, 'count', 'Step count cannot be negative.');
    }
    return HealthObservation(
      id: id,
      userId: userId,
      metricType: HealthMetricType.steps,
      timestamp: timeRange.end,
      timeRange: timeRange,
      quantity: HealthQuantity(value: count.toDouble(), unit: HealthUnit.steps),
      source: source,
      confidence: confidence ?? HealthConfidence.high(isUserVerified: false),
      metadata: metadata,
      updatedAt: (updatedAt ?? DateTime.now()).toUtc(),
    );
  }

  factory HealthObservation.heartRate({
    required String id,
    required String userId,
    required double bpm,
    required HealthTimestamp timestamp,
    required HealthDataSource source,
    HealthConfidence? confidence,
    HealthMetadata metadata = const HealthMetadata(),
    DateTime? updatedAt,
  }) {
    if (bpm <= 0) {
      throw ArgumentError.value(bpm, 'bpm', 'Heart rate must be positive.');
    }
    return HealthObservation(
      id: id,
      userId: userId,
      metricType: HealthMetricType.heartRate,
      timestamp: timestamp,
      quantity: HealthQuantity(value: bpm, unit: HealthUnit.bpm),
      source: source,
      confidence: confidence ?? HealthConfidence.high(isUserVerified: false),
      metadata: metadata,
      updatedAt: (updatedAt ?? DateTime.now()).toUtc(),
    );
  }

  factory HealthObservation.hrv({
    required String id,
    required String userId,
    required double rmssdMs,
    required HealthTimestamp timestamp,
    required HealthDataSource source,
    HealthConfidence? confidence,
    HealthMetadata metadata = const HealthMetadata(),
    DateTime? updatedAt,
  }) {
    if (rmssdMs <= 0) {
      throw ArgumentError.value(rmssdMs, 'rmssdMs', 'HRV must be positive.');
    }
    return HealthObservation(
      id: id,
      userId: userId,
      metricType: HealthMetricType.hrv,
      timestamp: timestamp,
      quantity: HealthQuantity(value: rmssdMs, unit: HealthUnit.milliseconds),
      source: source,
      confidence: confidence ?? HealthConfidence.high(isUserVerified: false),
      metadata: metadata,
      updatedAt: (updatedAt ?? DateTime.now()).toUtc(),
    );
  }

  factory HealthObservation.sleep({
    required String id,
    required String userId,
    required SleepQuantity sleep,
    required HealthTimeRange timeRange,
    required HealthDataSource source,
    HealthConfidence? confidence,
    HealthMetadata metadata = const HealthMetadata(),
    DateTime? updatedAt,
  }) {
    return HealthObservation(
      id: id,
      userId: userId,
      metricType: HealthMetricType.sleep,
      timestamp: timeRange.end,
      timeRange: timeRange,
      sleep: sleep,
      source: source,
      confidence: confidence ?? HealthConfidence.high(isUserVerified: false),
      metadata: metadata,
      updatedAt: (updatedAt ?? DateTime.now()).toUtc(),
    );
  }

  /// Auto-normalizes weight to canonical [HealthUnit.kilograms].
  factory HealthObservation.weight({
    required String id,
    required String userId,
    required HealthQuantity weight,
    required HealthTimestamp timestamp,
    required HealthDataSource source,
    HealthConfidence? confidence,
    HealthMetadata metadata = const HealthMetadata(),
    DateTime? updatedAt,
  }) {
    final normalized = weight.convertTo(HealthUnit.kilograms);
    return HealthObservation(
      id: id,
      userId: userId,
      metricType: HealthMetricType.weight,
      timestamp: timestamp,
      quantity: normalized,
      source: source,
      confidence: confidence ?? HealthConfidence.high(),
      metadata: metadata,
      updatedAt: (updatedAt ?? DateTime.now()).toUtc(),
    );
  }

  factory HealthObservation.bloodPressure({
    required String id,
    required String userId,
    required BloodPressureQuantity bloodPressure,
    required HealthTimestamp timestamp,
    required HealthDataSource source,
    HealthConfidence? confidence,
    HealthMetadata metadata = const HealthMetadata(),
    DateTime? updatedAt,
  }) {
    return HealthObservation(
      id: id,
      userId: userId,
      metricType: HealthMetricType.bloodPressure,
      timestamp: timestamp,
      bloodPressure: bloodPressure,
      source: source,
      confidence: confidence ?? HealthConfidence.high(),
      metadata: metadata,
      updatedAt: (updatedAt ?? DateTime.now()).toUtc(),
    );
  }

  /// Auto-normalizes glucose to canonical [HealthUnit.mgPerDl].
  factory HealthObservation.glucose({
    required String id,
    required String userId,
    required GlucoseQuantity glucose,
    required HealthTimestamp timestamp,
    required HealthDataSource source,
    HealthConfidence? confidence,
    HealthMetadata metadata = const HealthMetadata(),
    DateTime? updatedAt,
  }) {
    return HealthObservation(
      id: id,
      userId: userId,
      metricType: HealthMetricType.glucose,
      timestamp: timestamp,
      glucose: glucose.normalized(),
      source: source,
      confidence: confidence ?? HealthConfidence.high(),
      metadata: metadata,
      updatedAt: (updatedAt ?? DateTime.now()).toUtc(),
    );
  }

  @override
  String get syncEntityId => id;

  @override
  DateTime get syncUpdatedAt => updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'metric_type': metricType.name,
    'timestamp': timestamp.toJson(),
    if (timeRange != null) 'time_range': timeRange!.toJson(),
    if (quantity != null) 'quantity': quantity!.toJson(),
    if (bloodPressure != null) 'blood_pressure': bloodPressure!.toJson(),
    if (sleep != null) 'sleep': sleep!.toJson(),
    if (glucose != null) 'glucose': glucose!.toJson(),
    'source': source.toJson(),
    'confidence': confidence.toJson(),
    'metadata': metadata.toJson(),
    'sync_version': syncVersion,
    'is_synced': isSynced,
    'updated_at': updatedAt.toUtc().toIso8601String(),
    if (lastSyncedAt != null)
      'last_synced_at': lastSyncedAt!.toUtc().toIso8601String(),
  };

  factory HealthObservation.fromJson(Map<String, dynamic> json) {
    return HealthObservation(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      metricType: HealthMetricType.fromName(json['metric_type'] as String),
      timestamp: HealthTimestamp.fromJson(
        json['timestamp'] as Map<String, dynamic>,
      ),
      timeRange: json['time_range'] != null
          ? HealthTimeRange.fromJson(
              json['time_range'] as Map<String, dynamic>,
            )
          : null,
      quantity: json['quantity'] != null
          ? HealthQuantity.fromJson(json['quantity'] as Map<String, dynamic>)
          : null,
      bloodPressure: json['blood_pressure'] != null
          ? BloodPressureQuantity.fromJson(
              json['blood_pressure'] as Map<String, dynamic>,
            )
          : null,
      sleep: json['sleep'] != null
          ? SleepQuantity.fromJson(json['sleep'] as Map<String, dynamic>)
          : null,
      glucose: json['glucose'] != null
          ? GlucoseQuantity.fromJson(json['glucose'] as Map<String, dynamic>)
          : null,
      source: HealthDataSource.fromJson(
        json['source'] as Map<String, dynamic>,
      ),
      confidence: HealthConfidence.fromJson(
        json['confidence'] as Map<String, dynamic>,
      ),
      metadata: json['metadata'] != null
          ? HealthMetadata.fromJson(json['metadata'] as Map<String, dynamic>)
          : const HealthMetadata(),
      syncVersion: (json['sync_version'] as num?)?.toInt() ?? 1,
      isSynced: (json['is_synced'] as bool?) ?? false,
      updatedAt: DateTime.parse(json['updated_at'] as String).toUtc(),
      lastSyncedAt: json['last_synced_at'] != null
          ? DateTime.parse(json['last_synced_at'] as String).toUtc()
          : null,
    );
  }

  @override
  Map<String, dynamic> toSyncJson() => toJson();
}
