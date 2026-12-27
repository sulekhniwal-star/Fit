import 'dart:math' as math;

import 'package:fitkarma/core/sync/repository/syncable_entity.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';

enum LengthUnit {
  cm('cm'),
  inches('in');

  final String symbol;

  const LengthUnit(this.symbol);

  static const double _cmPerInch = 2.54;

  double toCm(double value) =>
      this == LengthUnit.inches ? value * _cmPerInch : value;

  double fromCm(double cm) =>
      this == LengthUnit.inches ? cm / _cmPerInch : cm;

  static LengthUnit fromName(String? value) {
    return LengthUnit.values.firstWhere(
      (e) => e.name == value || e.symbol == value,
      orElse: () => LengthUnit.cm,
    );
  }
}

/// Local-first body measurement entry normalized to centimeters & UTC (TASK 032).
class BodyMeasurementEntry implements SyncableEntity {
  final String id;
  final String userId;
  final double? waistCm;
  final double? hipCm;
  final double? chestCm;
  final double? armCm;
  final double? thighCm;
  final double? bodyFatPercent;
  final LengthUnit originalUnit;
  final HealthTimestamp recordedAt;
  final String? note;
  final bool isDeleted;
  @override
  final int syncVersion;
  @override
  final bool isSynced;
  final DateTime updatedAt;
  @override
  final DateTime? lastSyncedAt;

  const BodyMeasurementEntry({
    required this.id,
    required this.userId,
    this.waistCm,
    this.hipCm,
    this.chestCm,
    this.armCm,
    this.thighCm,
    this.bodyFatPercent,
    this.originalUnit = LengthUnit.cm,
    required this.recordedAt,
    this.note,
    this.isDeleted = false,
    this.syncVersion = 1,
    this.isSynced = false,
    required this.updatedAt,
    this.lastSyncedAt,
  });

  double? valueIn(double? cmValue, LengthUnit unit) {
    if (cmValue == null) return null;
    return unit.fromCm(cmValue);
  }

  /// Deterministic Waist-to-Hip Ratio when both waist and hip are present.
  double? get waistToHipRatio {
    if (waistCm == null || hipCm == null || hipCm! <= 0) return null;
    return double.parse((waistCm! / hipCm!).toStringAsFixed(3));
  }

  /// Deterministic US Navy body-fat estimate (%) from centimeter measurements.
  static double? estimateBodyFatNavy({
    required bool isFemale,
    required double heightCm,
    required double waistCm,
    required double neckCm,
    double? hipCm,
  }) {
    if (heightCm <= 0 || waistCm <= 0 || neckCm <= 0) return null;
    final heightIn = LengthUnit.inches.fromCm(heightCm);
    final waistIn = LengthUnit.inches.fromCm(waistCm);
    final neckIn = LengthUnit.inches.fromCm(neckCm);
    if (isFemale) {
      if (hipCm == null || hipCm <= 0) return null;
      final hipIn = LengthUnit.inches.fromCm(hipCm);
      final sum = waistIn + hipIn - neckIn;
      if (sum <= 0) return null;
      final bf =
          163.205 * _log10(sum) - 97.684 * _log10(heightIn) - 78.387;
      return double.parse(bf.clamp(2.0, 70.0).toStringAsFixed(1));
    } else {
      final diff = waistIn - neckIn;
      if (diff <= 0) return null;
      final bf =
          86.010 * _log10(diff) - 70.041 * _log10(heightIn) + 36.76;
      return double.parse(bf.clamp(2.0, 70.0).toStringAsFixed(1));
    }
  }

  static double _log10(double x) => math.log(x) / math.ln10;

  BodyMeasurementEntry copyWith({
    String? id,
    String? userId,
    double? waistCm,
    bool clearWaist = false,
    double? hipCm,
    bool clearHip = false,
    double? chestCm,
    bool clearChest = false,
    double? armCm,
    bool clearArm = false,
    double? thighCm,
    bool clearThigh = false,
    double? bodyFatPercent,
    bool clearBodyFat = false,
    LengthUnit? originalUnit,
    HealthTimestamp? recordedAt,
    String? note,
    bool clearNote = false,
    bool? isDeleted,
    int? syncVersion,
    bool? isSynced,
    DateTime? updatedAt,
    DateTime? lastSyncedAt,
  }) {
    return BodyMeasurementEntry(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      waistCm: clearWaist ? null : (waistCm ?? this.waistCm),
      hipCm: clearHip ? null : (hipCm ?? this.hipCm),
      chestCm: clearChest ? null : (chestCm ?? this.chestCm),
      armCm: clearArm ? null : (armCm ?? this.armCm),
      thighCm: clearThigh ? null : (thighCm ?? this.thighCm),
      bodyFatPercent:
          clearBodyFat ? null : (bodyFatPercent ?? this.bodyFatPercent),
      originalUnit: originalUnit ?? this.originalUnit,
      recordedAt: recordedAt ?? this.recordedAt,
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
    'metric_type': 'body_measurements',
    if (waistCm != null) 'waist_cm': waistCm,
    if (hipCm != null) 'hip_cm': hipCm,
    if (chestCm != null) 'chest_cm': chestCm,
    if (armCm != null) 'arm_cm': armCm,
    if (thighCm != null) 'thigh_cm': thighCm,
    if (bodyFatPercent != null) 'body_fat_percent': bodyFatPercent,
    'original_unit': originalUnit.name,
    'recorded_at': recordedAt.toJson(),
    if (note != null && note!.isNotEmpty) 'note': note,
    'is_deleted': isDeleted,
    'sync_version': syncVersion,
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };

  factory BodyMeasurementEntry.fromJson(Map<String, dynamic> json) {
    return BodyMeasurementEntry(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      waistCm: (json['waist_cm'] as num?)?.toDouble(),
      hipCm: (json['hip_cm'] as num?)?.toDouble(),
      chestCm: (json['chest_cm'] as num?)?.toDouble(),
      armCm: (json['arm_cm'] as num?)?.toDouble(),
      thighCm: (json['thigh_cm'] as num?)?.toDouble(),
      bodyFatPercent: (json['body_fat_percent'] as num?)?.toDouble(),
      originalUnit: LengthUnit.fromName(json['original_unit'] as String?),
      recordedAt: HealthTimestamp.fromJson(
        json['recorded_at'] as Map<String, dynamic>,
      ),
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
