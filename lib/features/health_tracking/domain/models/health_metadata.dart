import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';

enum HealthSensorType {
  ppg,
  ecg,
  bioimpedance,
  enzymatic,
  accelerometry,
  manualEntry,
  unknown;

  static HealthSensorType? tryParse(String? value) {
    if (value == null) return null;
    return HealthSensorType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => HealthSensorType.unknown,
    );
  }
}

/// Extensible measurement context & sensor metadata (ADR-034).
class HealthMetadata {
  final HealthSensorType? sensorType;
  final String? bodyLocation;
  final GlucoseMealContext? mealContext;
  final bool? isFasting;
  final List<String> tags;
  final Map<String, dynamic> attributes;

  const HealthMetadata({
    this.sensorType,
    this.bodyLocation,
    this.mealContext,
    this.isFasting,
    this.tags = const [],
    this.attributes = const {},
  });

  Map<String, dynamic> toJson() => {
    if (sensorType != null) 'sensor_type': sensorType!.name,
    if (bodyLocation != null) 'body_location': bodyLocation,
    if (mealContext != null) 'meal_context': mealContext!.name,
    if (isFasting != null) 'is_fasting': isFasting,
    if (tags.isNotEmpty) 'tags': tags,
    if (attributes.isNotEmpty) 'attributes': attributes,
  };

  factory HealthMetadata.fromJson(Map<String, dynamic> json) {
    return HealthMetadata(
      sensorType: HealthSensorType.tryParse(json['sensor_type'] as String?),
      bodyLocation: json['body_location'] as String?,
      mealContext: json['meal_context'] != null
          ? GlucoseMealContext.fromName(json['meal_context'] as String?)
          : null,
      isFasting: json['is_fasting'] as bool?,
      tags: (json['tags'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(growable: false),
      attributes: (json['attributes'] as Map<String, dynamic>?) ?? const {},
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HealthMetadata &&
          runtimeType == other.runtimeType &&
          sensorType == other.sensorType &&
          bodyLocation == other.bodyLocation &&
          mealContext == other.mealContext &&
          isFasting == other.isFasting &&
          _listEq(tags, other.tags);

  @override
  int get hashCode => Object.hash(
    sensorType,
    bodyLocation,
    mealContext,
    isFasting,
    Object.hashAll(tags),
  );
}

bool _listEq<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
