import 'package:fitkarma/core/sync/repository/syncable_entity.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_confidence.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_observation.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_source.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';

/// Local-first step entry with source attribution (TASK 027).
class StepEntry implements SyncableEntity {
  final String id;
  final String userId;
  final DateTime localDate;
  final int stepCount;
  final HealthTimeRange timeRange;
  final HealthDataSource source;
  final HealthConfidence confidence;
  final bool isDeleted;
  @override
  final int syncVersion;
  @override
  final bool isSynced;
  final DateTime updatedAt;
  @override
  final DateTime? lastSyncedAt;

  StepEntry({
    required this.id,
    required this.userId,
    required DateTime localDate,
    required this.stepCount,
    required this.timeRange,
    required this.source,
    HealthConfidence? confidence,
    this.isDeleted = false,
    this.syncVersion = 1,
    this.isSynced = false,
    required this.updatedAt,
    this.lastSyncedAt,
  }) : localDate = DateTime.utc(localDate.year, localDate.month, localDate.day),
       confidence = confidence ?? HealthConfidence.high(isUserVerified: false);

  HealthObservation toHealthObservation() {
    return HealthObservation.steps(
      id: id,
      userId: userId,
      count: stepCount,
      timeRange: timeRange,
      source: source,
      confidence: confidence,
      updatedAt: updatedAt,
    );
  }

  StepEntry copyWith({
    String? id,
    String? userId,
    DateTime? localDate,
    int? stepCount,
    HealthTimeRange? timeRange,
    HealthDataSource? source,
    HealthConfidence? confidence,
    bool? isDeleted,
    int? syncVersion,
    bool? isSynced,
    DateTime? updatedAt,
    DateTime? lastSyncedAt,
  }) {
    return StepEntry(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      localDate: localDate ?? this.localDate,
      stepCount: stepCount ?? this.stepCount,
      timeRange: timeRange ?? this.timeRange,
      source: source ?? this.source,
      confidence: confidence ?? this.confidence,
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
    'metric_type': 'steps',
    'local_date': localDate.toIso8601String().substring(0, 10),
    'step_count': stepCount,
    'time_range': timeRange.toJson(),
    'source': source.toJson(),
    'confidence': confidence.toJson(),
    'is_deleted': isDeleted,
    'sync_version': syncVersion,
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };

  factory StepEntry.fromJson(Map<String, dynamic> json) {
    return StepEntry(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      localDate: DateTime.parse(json['local_date'] as String),
      stepCount: (json['step_count'] as num).toInt(),
      timeRange: HealthTimeRange.fromJson(
        json['time_range'] as Map<String, dynamic>,
      ),
      source: HealthDataSource.fromJson(json['source'] as Map<String, dynamic>),
      confidence: json['confidence'] != null
          ? HealthConfidence.fromJson(
              json['confidence'] as Map<String, dynamic>,
            )
          : null,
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

/// Aggregated daily step total with source attribution and sync state.
class DailyStepSummary {
  final DateTime localDate;
  final int totalSteps;
  final int dailyGoal;
  final List<HealthSourceOrigin> sources;
  final List<StepEntry> entries;
  final bool allSynced;

  const DailyStepSummary({
    required this.localDate,
    required this.totalSteps,
    this.dailyGoal = 8000,
    required this.sources,
    required this.entries,
    required this.allSynced,
  });

  double get progressRatio =>
      dailyGoal <= 0 ? 0.0 : (totalSteps / dailyGoal).clamp(0.0, 1.0);

  static List<DailyStepSummary> aggregateByDay(
    List<StepEntry> activeEntries, {
    int dailyGoal = 8000,
  }) {
    final grouped = <DateTime, List<StepEntry>>{};
    for (final entry in activeEntries) {
      grouped.putIfAbsent(entry.localDate, () => []).add(entry);
    }

    final dates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    return dates
        .map((date) {
          final dayEntries = grouped[date]!;
          final total = dayEntries.fold<int>(0, (sum, e) => sum + e.stepCount);
          final sources = dayEntries
              .map((e) => e.source.origin)
              .toSet()
              .toList(growable: false);
          final allSynced = dayEntries.every((e) => e.isSynced);
          return DailyStepSummary(
            localDate: date,
            totalSteps: total,
            dailyGoal: dailyGoal,
            sources: sources,
            entries: List<StepEntry>.unmodifiable(dayEntries),
            allSynced: allSynced,
          );
        })
        .toList(growable: false);
  }
}
