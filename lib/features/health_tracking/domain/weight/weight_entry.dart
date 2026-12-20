import 'package:fitkarma/core/sync/repository/syncable_entity.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_confidence.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_observation.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_source.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';

/// Local-first weight entry normalized to canonical kilograms (TASK 026).
class WeightEntry implements SyncableEntity {
  final String id;
  final String userId;
  final double weightKg;
  final double originalValue;
  final HealthUnit originalUnit;
  final HealthTimestamp recordedAt;
  final HealthDataSource source;
  final String? note;
  final bool isDeleted;
  @override
  final int syncVersion;
  @override
  final bool isSynced;
  final DateTime updatedAt;
  @override
  final DateTime? lastSyncedAt;

  const WeightEntry({
    required this.id,
    required this.userId,
    required this.weightKg,
    required this.originalValue,
    required this.originalUnit,
    required this.recordedAt,
    this.source = const HealthDataSource.manual(),
    this.note,
    this.isDeleted = false,
    this.syncVersion = 1,
    this.isSynced = false,
    required this.updatedAt,
    this.lastSyncedAt,
  });

  double valueIn(HealthUnit unit) {
    return HealthQuantity(
      value: weightKg,
      unit: HealthUnit.kilograms,
    ).convertTo(unit).value;
  }

  HealthObservation toHealthObservation() {
    return HealthObservation.weight(
      id: id,
      userId: userId,
      weight: HealthQuantity(value: originalValue, unit: originalUnit),
      timestamp: recordedAt,
      source: source,
      confidence: HealthConfidence.high(),
      updatedAt: updatedAt,
    );
  }

  WeightEntry copyWith({
    String? id,
    String? userId,
    double? weightKg,
    double? originalValue,
    HealthUnit? originalUnit,
    HealthTimestamp? recordedAt,
    HealthDataSource? source,
    String? note,
    bool clearNote = false,
    bool? isDeleted,
    int? syncVersion,
    bool? isSynced,
    DateTime? updatedAt,
    DateTime? lastSyncedAt,
  }) {
    return WeightEntry(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      weightKg: weightKg ?? this.weightKg,
      originalValue: originalValue ?? this.originalValue,
      originalUnit: originalUnit ?? this.originalUnit,
      recordedAt: recordedAt ?? this.recordedAt,
      source: source ?? this.source,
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
    'metric_type': 'weight',
    'weight_kg': weightKg,
    'original_value': originalValue,
    'original_unit': originalUnit.name,
    'recorded_at': recordedAt.toJson(),
    'source': source.toJson(),
    if (note != null) 'note': note,
    'is_deleted': isDeleted,
    'sync_version': syncVersion,
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };

  factory WeightEntry.fromJson(Map<String, dynamic> json) {
    return WeightEntry(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      weightKg: (json['weight_kg'] as num).toDouble(),
      originalValue:
          (json['original_value'] as num?)?.toDouble() ??
          (json['weight_kg'] as num).toDouble(),
      originalUnit: json['original_unit'] != null
          ? HealthUnit.fromName(json['original_unit'] as String)
          : HealthUnit.kilograms,
      recordedAt: HealthTimestamp.fromJson(
        json['recorded_at'] as Map<String, dynamic>,
      ),
      source: json['source'] != null
          ? HealthDataSource.fromJson(json['source'] as Map<String, dynamic>)
          : const HealthDataSource.manual(),
      note: json['note'] as String?,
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

/// Basic deterministic trend summary computed from active [WeightEntry] history.
class WeightTrendSummary {
  final double? latestKg;
  final double? previousKg;
  final double? deltaKg;
  final double? minKg;
  final double? maxKg;
  final double? averageKg;
  final int entryCount;

  const WeightTrendSummary({
    this.latestKg,
    this.previousKg,
    this.deltaKg,
    this.minKg,
    this.maxKg,
    this.averageKg,
    this.entryCount = 0,
  });

  factory WeightTrendSummary.compute(List<WeightEntry> activeEntries) {
    if (activeEntries.isEmpty) {
      return const WeightTrendSummary();
    }

    final sorted = List<WeightEntry>.from(activeEntries)
      ..sort(
        (a, b) => b.recordedAt.utcTime.compareTo(a.recordedAt.utcTime),
      );

    final latest = sorted.first.weightKg;
    final previous = sorted.length > 1 ? sorted[1].weightKg : null;
    final delta = previous != null ? latest - previous : null;

    var minVal = sorted.first.weightKg;
    var maxVal = sorted.first.weightKg;
    var sum = 0.0;
    for (final entry in sorted) {
      if (entry.weightKg < minVal) minVal = entry.weightKg;
      if (entry.weightKg > maxVal) maxVal = entry.weightKg;
      sum += entry.weightKg;
    }

    return WeightTrendSummary(
      latestKg: latest,
      previousKg: previous,
      deltaKg: delta,
      minKg: minVal,
      maxKg: maxVal,
      averageKg: sum / sorted.length,
      entryCount: sorted.length,
    );
  }
}
