import 'package:fitkarma/core/sync/repository/syncable_entity.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';

/// Local-first water intake entry normalized to milliliters (TASK 030).
class WaterEntry implements SyncableEntity {
  final String id;
  final String userId;
  final int amountMl;
  final double originalAmount;
  final HealthUnit originalUnit;
  final HealthTimestamp recordedAt;
  final DateTime localDate;
  final bool isDeleted;
  @override
  final int syncVersion;
  @override
  final bool isSynced;
  final DateTime updatedAt;
  @override
  final DateTime? lastSyncedAt;

  WaterEntry({
    required this.id,
    required this.userId,
    required this.amountMl,
    required this.originalAmount,
    required this.originalUnit,
    required this.recordedAt,
    DateTime? localDate,
    this.isDeleted = false,
    this.syncVersion = 1,
    this.isSynced = false,
    required this.updatedAt,
    this.lastSyncedAt,
  }) : localDate = _normalizeDate(localDate ?? recordedAt.toLocalWallClock());

  static DateTime _normalizeDate(DateTime dt) =>
      DateTime.utc(dt.year, dt.month, dt.day);

  double amountIn(HealthUnit unit) {
    if (unit == HealthUnit.liters) return amountMl / 1000.0;
    return amountMl.toDouble();
  }

  WaterEntry copyWith({
    String? id,
    String? userId,
    int? amountMl,
    double? originalAmount,
    HealthUnit? originalUnit,
    HealthTimestamp? recordedAt,
    DateTime? localDate,
    bool? isDeleted,
    int? syncVersion,
    bool? isSynced,
    DateTime? updatedAt,
    DateTime? lastSyncedAt,
  }) {
    return WaterEntry(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      amountMl: amountMl ?? this.amountMl,
      originalAmount: originalAmount ?? this.originalAmount,
      originalUnit: originalUnit ?? this.originalUnit,
      recordedAt: recordedAt ?? this.recordedAt,
      localDate: localDate ?? this.localDate,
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
    'metric_type': 'water',
    'amount_ml': amountMl,
    'original_amount': originalAmount,
    'original_unit': originalUnit.name,
    'recorded_at': recordedAt.toJson(),
    'local_date': localDate.toIso8601String().substring(0, 10),
    'is_deleted': isDeleted,
    'sync_version': syncVersion,
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };

  factory WaterEntry.fromJson(Map<String, dynamic> json) {
    return WaterEntry(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      amountMl: (json['amount_ml'] as num).toInt(),
      originalAmount: (json['original_amount'] as num).toDouble(),
      originalUnit: HealthUnit.fromName(json['original_unit'] as String),
      recordedAt: HealthTimestamp.fromJson(
        json['recorded_at'] as Map<String, dynamic>,
      ),
      localDate: json['local_date'] != null
          ? DateTime.parse(json['local_date'] as String)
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

/// Aggregated daily water intake total & goal progress.
class DailyWaterSummary {
  final DateTime localDate;
  final int totalMl;
  final int goalMl;
  final List<WaterEntry> entries;
  final bool allSynced;

  const DailyWaterSummary({
    required this.localDate,
    required this.totalMl,
    this.goalMl = 2500,
    required this.entries,
    required this.allSynced,
  });

  double get progressRatio =>
      goalMl <= 0 ? 0.0 : (totalMl / goalMl).clamp(0.0, 1.0);

  int get glassCount => (totalMl / 250).round();

  static List<DailyWaterSummary> aggregateByDay(
    List<WaterEntry> activeEntries, {
    int goalMl = 2500,
  }) {
    final grouped = <DateTime, List<WaterEntry>>{};
    for (final entry in activeEntries) {
      grouped.putIfAbsent(entry.localDate, () => []).add(entry);
    }

    final dates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    return dates
        .map((date) {
          final dayEntries = grouped[date]!;
          final total = dayEntries.fold<int>(0, (sum, e) => sum + e.amountMl);
          final allSynced = dayEntries.every((e) => e.isSynced);
          return DailyWaterSummary(
            localDate: date,
            totalMl: total,
            goalMl: goalMl,
            entries: List<WaterEntry>.unmodifiable(dayEntries),
            allSynced: allSynced,
          );
        })
        .toList(growable: false);
  }
}
