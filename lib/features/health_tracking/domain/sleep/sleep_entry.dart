import 'package:fitkarma/core/sync/repository/syncable_entity.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_confidence.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_metadata.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_observation.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_source.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';

/// Nightly sleep & recovery record with source attribution (TASK 028).
///
/// [sleepDate] represents the local wake-up calendar date (normalized to UTC
/// midnight) so overnight sessions (e.g. 23:15 -> 06:45) are attributed to the
/// morning they conclude, regardless of timezone offsets or midnight crossings.
class SleepEntry implements SyncableEntity {
  final String id;
  final String userId;
  final DateTime sleepDate;
  final HealthTimeRange bedtimeRange;
  final SleepQuantity sleep;
  final int? recoveryScore;
  final int? qualityRating;
  final String? note;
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

  SleepEntry({
    required this.id,
    required this.userId,
    DateTime? sleepDate,
    required this.bedtimeRange,
    required this.sleep,
    this.recoveryScore,
    this.qualityRating,
    this.note,
    required this.source,
    HealthConfidence? confidence,
    this.isDeleted = false,
    this.syncVersion = 1,
    this.isSynced = false,
    required this.updatedAt,
    this.lastSyncedAt,
  }) : sleepDate = _normalizeSleepDate(sleepDate, bedtimeRange),
       confidence = confidence ??
           HealthConfidence.high(
             isUserVerified: source.origin == HealthSourceOrigin.manual,
           );

  /// Derives the nightly record date from the wake-up local wall clock when
  /// [explicitDate] is not provided.
  static DateTime _normalizeSleepDate(
    DateTime? explicitDate,
    HealthTimeRange range,
  ) {
    final base = explicitDate ?? range.end.toLocalWallClock();
    return DateTime.utc(base.year, base.month, base.day);
  }

  /// Resolves an overnight or same-day [HealthTimeRange] from local wall-clock
  /// bedtime/wake times and a [timezoneOffsetMinutes].
  ///
  /// When [bedHour]:[bedMinute] is >= [wakeHour]:[wakeMinute], bedtime is
  /// placed on the calendar day prior to [wakeDateLocal] (overnight boundary).
  static HealthTimeRange resolveOvernightRange({
    required DateTime wakeDateLocal,
    required int bedHour,
    required int bedMinute,
    required int wakeHour,
    required int wakeMinute,
    required int timezoneOffsetMinutes,
  }) {
    final wakeWall = DateTime.utc(
      wakeDateLocal.year,
      wakeDateLocal.month,
      wakeDateLocal.day,
      wakeHour,
      wakeMinute,
    );
    final bedDay = (bedHour * 60 + bedMinute) >= (wakeHour * 60 + wakeMinute)
        ? DateTime.utc(
            wakeDateLocal.year,
            wakeDateLocal.month,
            wakeDateLocal.day,
          ).subtract(const Duration(days: 1))
        : DateTime.utc(
            wakeDateLocal.year,
            wakeDateLocal.month,
            wakeDateLocal.day,
          );
    final bedWall = DateTime.utc(
      bedDay.year,
      bedDay.month,
      bedDay.day,
      bedHour,
      bedMinute,
    );

    final offset = Duration(minutes: timezoneOffsetMinutes);
    return HealthTimeRange(
      start: HealthTimestamp(
        utcTime: bedWall.subtract(offset),
        timezoneOffsetMinutes: timezoneOffsetMinutes,
      ),
      end: HealthTimestamp(
        utcTime: wakeWall.subtract(offset),
        timezoneOffsetMinutes: timezoneOffsetMinutes,
      ),
    );
  }

  int get durationMinutes => sleep.totalMinutes.round();

  bool get hasStages =>
      sleep.deepMinutes > 0 ||
      sleep.remMinutes > 0 ||
      sleep.lightMinutes > 0 ||
      sleep.awakeMinutes > 0;

  HealthObservation toHealthObservation() {
    return HealthObservation.sleep(
      id: id,
      userId: userId,
      sleep: sleep,
      timeRange: bedtimeRange,
      source: source,
      confidence: confidence,
      metadata: HealthMetadata(
        sensorType: source.origin == HealthSourceOrigin.manual
            ? HealthSensorType.manualEntry
            : null,
        attributes: {
          'sleep_date': sleepDate.toIso8601String().substring(0, 10),
          if (recoveryScore != null) 'recovery_score': recoveryScore,
          if (qualityRating != null) 'quality_rating': qualityRating,
          if (note != null && note!.isNotEmpty) 'note': note,
        },
      ),
      updatedAt: updatedAt,
    );
  }

  SleepEntry copyWith({
    String? id,
    String? userId,
    DateTime? sleepDate,
    HealthTimeRange? bedtimeRange,
    SleepQuantity? sleep,
    int? recoveryScore,
    bool clearRecoveryScore = false,
    int? qualityRating,
    bool clearQualityRating = false,
    String? note,
    bool clearNote = false,
    HealthDataSource? source,
    HealthConfidence? confidence,
    bool? isDeleted,
    int? syncVersion,
    bool? isSynced,
    DateTime? updatedAt,
    DateTime? lastSyncedAt,
  }) {
    return SleepEntry(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      sleepDate: sleepDate ?? this.sleepDate,
      bedtimeRange: bedtimeRange ?? this.bedtimeRange,
      sleep: sleep ?? this.sleep,
      recoveryScore:
          clearRecoveryScore ? null : (recoveryScore ?? this.recoveryScore),
      qualityRating:
          clearQualityRating ? null : (qualityRating ?? this.qualityRating),
      note: clearNote ? null : (note ?? this.note),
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
    'sleep_date': sleepDate.toIso8601String().substring(0, 10),
    'duration_minutes': durationMinutes,
    'bedtime_range': bedtimeRange.toJson(),
    'sleep': sleep.toJson(),
    if (sleep.sleepScore != null) 'sleep_score': sleep.sleepScore!.round(),
    if (recoveryScore != null) 'recovery_score': recoveryScore,
    if (qualityRating != null) 'quality_rating': qualityRating,
    if (note != null && note!.isNotEmpty) 'note': note,
    'source': source.toJson(),
    'confidence': confidence.toJson(),
    'is_deleted': isDeleted,
    'sync_version': syncVersion,
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };

  factory SleepEntry.fromJson(Map<String, dynamic> json) {
    final bedtimeRange = HealthTimeRange.fromJson(
      json['bedtime_range'] as Map<String, dynamic>,
    );
    return SleepEntry(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      sleepDate: json['sleep_date'] != null
          ? DateTime.parse(json['sleep_date'] as String)
          : null,
      bedtimeRange: bedtimeRange,
      sleep: SleepQuantity.fromJson(json['sleep'] as Map<String, dynamic>),
      recoveryScore: (json['recovery_score'] as num?)?.toInt(),
      qualityRating: (json['quality_rating'] as num?)?.toInt(),
      note: json['note'] as String?,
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

/// Summary over recent nightly sleep records.
class SleepSummary {
  final SleepEntry? latest;
  final double? sevenNightAverageMinutes;
  final double? sevenNightAverageSleepScore;
  final double? sevenNightAverageRecoveryScore;
  final int recordCount;

  const SleepSummary({
    this.latest,
    this.sevenNightAverageMinutes,
    this.sevenNightAverageSleepScore,
    this.sevenNightAverageRecoveryScore,
    this.recordCount = 0,
  });

  factory SleepSummary.fromEntries(List<SleepEntry> activeEntries) {
    if (activeEntries.isEmpty) return const SleepSummary();
    final sorted = [...activeEntries]
      ..sort((a, b) {
        final byDate = b.sleepDate.compareTo(a.sleepDate);
        if (byDate != 0) return byDate;
        return b.bedtimeRange.end.utcTime.compareTo(a.bedtimeRange.end.utcTime);
      });

    final latest = sorted.first;
    final window = sorted.take(7).toList(growable: false);
    final avgMinutes =
        window.fold<double>(0, (sum, e) => sum + e.sleep.totalMinutes) /
        window.length;

    final sleepScores = window
        .map((e) => e.sleep.sleepScore)
        .whereType<double>()
        .toList(growable: false);
    final avgSleepScore = sleepScores.isEmpty
        ? null
        : sleepScores.reduce((a, b) => a + b) / sleepScores.length;

    final recoveryScores = window
        .map((e) => e.recoveryScore)
        .whereType<int>()
        .toList(growable: false);
    final avgRecovery = recoveryScores.isEmpty
        ? null
        : recoveryScores.reduce((a, b) => a + b) / recoveryScores.length;

    return SleepSummary(
      latest: latest,
      sevenNightAverageMinutes: avgMinutes,
      sevenNightAverageSleepScore: avgSleepScore,
      sevenNightAverageRecoveryScore: avgRecovery,
      recordCount: sorted.length,
    );
  }
}
