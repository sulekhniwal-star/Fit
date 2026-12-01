/// UTC timestamp paired with explicit local timezone offset minutes (ADR-034).
class HealthTimestamp {
  final DateTime utcTime;
  final int timezoneOffsetMinutes;

  HealthTimestamp({
    required DateTime utcTime,
    required this.timezoneOffsetMinutes,
  }) : utcTime = utcTime.toUtc() {
    if (timezoneOffsetMinutes < -720 || timezoneOffsetMinutes > 840) {
      throw ArgumentError.value(
        timezoneOffsetMinutes,
        'timezoneOffsetMinutes',
        'Timezone offset must be between -720 and +840 minutes.',
      );
    }
  }

  factory HealthTimestamp.fromDateTime(DateTime dt) {
    return HealthTimestamp(
      utcTime: dt.toUtc(),
      timezoneOffsetMinutes: dt.timeZoneOffset.inMinutes,
    );
  }

  DateTime toLocalWallClock() {
    return utcTime.add(Duration(minutes: timezoneOffsetMinutes));
  }

  Map<String, dynamic> toJson() => {
    'utc_time': utcTime.toIso8601String(),
    'timezone_offset_minutes': timezoneOffsetMinutes,
  };

  factory HealthTimestamp.fromJson(Map<String, dynamic> json) {
    return HealthTimestamp(
      utcTime: DateTime.parse(json['utc_time'] as String).toUtc(),
      timezoneOffsetMinutes:
          (json['timezone_offset_minutes'] as num).toInt(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HealthTimestamp &&
          runtimeType == other.runtimeType &&
          utcTime == other.utcTime &&
          timezoneOffsetMinutes == other.timezoneOffsetMinutes;

  @override
  int get hashCode => Object.hash(utcTime, timezoneOffsetMinutes);
}

/// Time interval represented by normalized [HealthTimestamp] bounds.
class HealthTimeRange {
  final HealthTimestamp start;
  final HealthTimestamp end;

  HealthTimeRange({
    required this.start,
    required this.end,
  }) {
    if (end.utcTime.isBefore(start.utcTime)) {
      throw ArgumentError('HealthTimeRange end must not precede start.');
    }
  }

  Duration get duration => end.utcTime.difference(start.utcTime);

  Map<String, dynamic> toJson() => {
    'start': start.toJson(),
    'end': end.toJson(),
  };

  factory HealthTimeRange.fromJson(Map<String, dynamic> json) {
    return HealthTimeRange(
      start: HealthTimestamp.fromJson(json['start'] as Map<String, dynamic>),
      end: HealthTimestamp.fromJson(json['end'] as Map<String, dynamic>),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HealthTimeRange &&
          runtimeType == other.runtimeType &&
          start == other.start &&
          end == other.end;

  @override
  int get hashCode => Object.hash(start, end);
}
