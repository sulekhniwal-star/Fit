/// Provider-neutral origin classification for health observations (ADR-034).
enum HealthSourceOrigin {
  manual,
  healthConnect,
  appleHealth,
  bleDevice,
  wearableDevice,
  cgmSensor;

  static HealthSourceOrigin fromName(String? value) {
    return HealthSourceOrigin.values.firstWhere(
      (e) => e.name == value,
      orElse: () => HealthSourceOrigin.manual,
    );
  }
}

/// Source attribution & provenance metadata without OS SDK coupling.
class HealthDataSource {
  final HealthSourceOrigin origin;
  final String? deviceId;
  final String? deviceModel;
  final String? appPackageName;
  final bool isOsAggregator;
  final String? externalRecordId;

  const HealthDataSource({
    required this.origin,
    this.deviceId,
    this.deviceModel,
    this.appPackageName,
    this.isOsAggregator = false,
    this.externalRecordId,
  });

  const HealthDataSource.manual({String? externalRecordId})
    : this(
        origin: HealthSourceOrigin.manual,
        isOsAggregator: false,
        externalRecordId: externalRecordId,
      );

  Map<String, dynamic> toJson() => {
    'origin': origin.name,
    if (deviceId != null) 'device_id': deviceId,
    if (deviceModel != null) 'device_model': deviceModel,
    if (appPackageName != null) 'app_package_name': appPackageName,
    'is_os_aggregator': isOsAggregator,
    if (externalRecordId != null) 'external_record_id': externalRecordId,
  };

  factory HealthDataSource.fromJson(Map<String, dynamic> json) {
    return HealthDataSource(
      origin: HealthSourceOrigin.fromName(json['origin'] as String?),
      deviceId: json['device_id'] as String?,
      deviceModel: json['device_model'] as String?,
      appPackageName: json['app_package_name'] as String?,
      isOsAggregator: (json['is_os_aggregator'] as bool?) ?? false,
      externalRecordId: json['external_record_id'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HealthDataSource &&
          runtimeType == other.runtimeType &&
          origin == other.origin &&
          deviceId == other.deviceId &&
          deviceModel == other.deviceModel &&
          appPackageName == other.appPackageName &&
          isOsAggregator == other.isOsAggregator &&
          externalRecordId == other.externalRecordId;

  @override
  int get hashCode => Object.hash(
    origin,
    deviceId,
    deviceModel,
    appPackageName,
    isOsAggregator,
    externalRecordId,
  );
}
