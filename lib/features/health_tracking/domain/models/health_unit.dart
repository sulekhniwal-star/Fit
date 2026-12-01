enum HealthUnitCategory {
  count,
  mass,
  time,
  frequency,
  pressure,
  glucose,
  volume,
}

enum HealthUnit {
  steps(HealthUnitCategory.count, 'steps'),
  kilograms(HealthUnitCategory.mass, 'kg'),
  pounds(HealthUnitCategory.mass, 'lb'),
  milliseconds(HealthUnitCategory.time, 'ms'),
  seconds(HealthUnitCategory.time, 's'),
  minutes(HealthUnitCategory.time, 'min'),
  hours(HealthUnitCategory.time, 'hr'),
  bpm(HealthUnitCategory.frequency, 'bpm'),
  mmHg(HealthUnitCategory.pressure, 'mmHg'),
  mgPerDl(HealthUnitCategory.glucose, 'mg/dL'),
  mmolPerL(HealthUnitCategory.glucose, 'mmol/L'),
  milliliters(HealthUnitCategory.volume, 'mL'),
  liters(HealthUnitCategory.volume, 'L');

  final HealthUnitCategory category;
  final String symbol;

  const HealthUnit(this.category, this.symbol);

  static HealthUnit fromName(String value) {
    return HealthUnit.values.firstWhere(
      (u) => u.name == value || u.symbol == value,
      orElse: () => throw ArgumentError('Unsupported HealthUnit: $value'),
    );
  }
}

/// Type-safe scalar quantity with deterministic unit conversions (ADR-034).
class HealthQuantity {
  static const double _kgPerPound = 0.45359237;
  static const double _mgDlPerMmolL = 18.0182;

  final double value;
  final HealthUnit unit;

  HealthQuantity({
    required this.value,
    required this.unit,
  }) {
    if (!value.isFinite) {
      throw ArgumentError.value(value, 'value', 'Quantity must be finite.');
    }
  }

  HealthQuantity convertTo(HealthUnit targetUnit) {
    if (unit == targetUnit) return this;
    if (unit.category != targetUnit.category) {
      throw ArgumentError(
        'Cannot convert ${unit.name} (${unit.category.name}) '
        'to ${targetUnit.name} (${targetUnit.category.name}).',
      );
    }

    final converted = switch (unit.category) {
      HealthUnitCategory.mass =>
        unit == HealthUnit.pounds
            ? value * _kgPerPound
            : value / _kgPerPound,
      HealthUnitCategory.glucose =>
        unit == HealthUnit.mmolPerL
            ? value * _mgDlPerMmolL
            : value / _mgDlPerMmolL,
      HealthUnitCategory.volume =>
        unit == HealthUnit.liters ? value * 1000.0 : value / 1000.0,
      HealthUnitCategory.time => _convertTime(value, unit, targetUnit),
      HealthUnitCategory.count ||
      HealthUnitCategory.frequency ||
      HealthUnitCategory.pressure => value,
    };

    return HealthQuantity(value: converted, unit: targetUnit);
  }

  static double _convertTime(double v, HealthUnit from, HealthUnit to) {
    final ms = switch (from) {
      HealthUnit.milliseconds => v,
      HealthUnit.seconds => v * 1000.0,
      HealthUnit.minutes => v * 60000.0,
      HealthUnit.hours => v * 3600000.0,
      _ => throw StateError('Not a time unit'),
    };
    return switch (to) {
      HealthUnit.milliseconds => ms,
      HealthUnit.seconds => ms / 1000.0,
      HealthUnit.minutes => ms / 60000.0,
      HealthUnit.hours => ms / 3600000.0,
      _ => throw StateError('Not a time unit'),
    };
  }

  Map<String, dynamic> toJson() => {
    'value': value,
    'unit': unit.name,
  };

  factory HealthQuantity.fromJson(Map<String, dynamic> json) {
    return HealthQuantity(
      value: (json['value'] as num).toDouble(),
      unit: HealthUnit.fromName(json['unit'] as String),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HealthQuantity &&
          runtimeType == other.runtimeType &&
          value == other.value &&
          unit == other.unit;

  @override
  int get hashCode => Object.hash(value, unit);
}

class BloodPressureQuantity {
  final double systolicMmHg;
  final double diastolicMmHg;

  BloodPressureQuantity({
    required this.systolicMmHg,
    required this.diastolicMmHg,
  }) {
    if (systolicMmHg <= 0 || diastolicMmHg <= 0) {
      throw ArgumentError('Blood pressure values must be positive.');
    }
    if (systolicMmHg < diastolicMmHg) {
      throw ArgumentError('Systolic pressure must be >= diastolic pressure.');
    }
  }

  double get pulsePressure => systolicMmHg - diastolicMmHg;

  /// Mean Arterial Pressure: DBP + 1/3 (SBP - DBP)
  double get meanArterialPressure => diastolicMmHg + (pulsePressure / 3.0);

  Map<String, dynamic> toJson() => {
    'systolic_mmhg': systolicMmHg,
    'diastolic_mmhg': diastolicMmHg,
  };

  factory BloodPressureQuantity.fromJson(Map<String, dynamic> json) {
    return BloodPressureQuantity(
      systolicMmHg: (json['systolic_mmhg'] as num).toDouble(),
      diastolicMmHg: (json['diastolic_mmhg'] as num).toDouble(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BloodPressureQuantity &&
          runtimeType == other.runtimeType &&
          systolicMmHg == other.systolicMmHg &&
          diastolicMmHg == other.diastolicMmHg;

  @override
  int get hashCode => Object.hash(systolicMmHg, diastolicMmHg);
}

class SleepQuantity {
  final double totalMinutes;
  final double deepMinutes;
  final double remMinutes;
  final double lightMinutes;
  final double awakeMinutes;
  final double? sleepScore;

  SleepQuantity({
    required this.totalMinutes,
    this.deepMinutes = 0,
    this.remMinutes = 0,
    this.lightMinutes = 0,
    this.awakeMinutes = 0,
    this.sleepScore,
  }) {
    if (totalMinutes < 0 ||
        deepMinutes < 0 ||
        remMinutes < 0 ||
        lightMinutes < 0 ||
        awakeMinutes < 0) {
      throw ArgumentError('Sleep durations cannot be negative.');
    }
  }

  Map<String, dynamic> toJson() => {
    'total_minutes': totalMinutes,
    'deep_minutes': deepMinutes,
    'rem_minutes': remMinutes,
    'light_minutes': lightMinutes,
    'awake_minutes': awakeMinutes,
    if (sleepScore != null) 'sleep_score': sleepScore,
  };

  factory SleepQuantity.fromJson(Map<String, dynamic> json) {
    return SleepQuantity(
      totalMinutes: (json['total_minutes'] as num).toDouble(),
      deepMinutes: (json['deep_minutes'] as num?)?.toDouble() ?? 0,
      remMinutes: (json['rem_minutes'] as num?)?.toDouble() ?? 0,
      lightMinutes: (json['light_minutes'] as num?)?.toDouble() ?? 0,
      awakeMinutes: (json['awake_minutes'] as num?)?.toDouble() ?? 0,
      sleepScore: (json['sleep_score'] as num?)?.toDouble(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SleepQuantity &&
          runtimeType == other.runtimeType &&
          totalMinutes == other.totalMinutes &&
          deepMinutes == other.deepMinutes &&
          remMinutes == other.remMinutes &&
          lightMinutes == other.lightMinutes &&
          awakeMinutes == other.awakeMinutes &&
          sleepScore == other.sleepScore;

  @override
  int get hashCode => Object.hash(
    totalMinutes,
    deepMinutes,
    remMinutes,
    lightMinutes,
    awakeMinutes,
    sleepScore,
  );
}

enum GlucoseMealContext {
  fasting,
  preMeal,
  postMeal,
  bedtime,
  unspecified;

  static GlucoseMealContext fromName(String? value) {
    return GlucoseMealContext.values.firstWhere(
      (e) => e.name == value,
      orElse: () => GlucoseMealContext.unspecified,
    );
  }
}

class GlucoseQuantity {
  final double value;
  final HealthUnit unit;
  final GlucoseMealContext mealContext;

  GlucoseQuantity({
    required this.value,
    required this.unit,
    this.mealContext = GlucoseMealContext.unspecified,
  }) {
    if (unit.category != HealthUnitCategory.glucose) {
      throw ArgumentError('GlucoseQuantity requires a glucose unit.');
    }
    if (!value.isFinite || value <= 0) {
      throw ArgumentError('Glucose value must be positive.');
    }
  }

  double get mgPerDl =>
      HealthQuantity(value: value, unit: unit).convertTo(HealthUnit.mgPerDl).value;

  GlucoseQuantity normalized() => GlucoseQuantity(
    value: mgPerDl,
    unit: HealthUnit.mgPerDl,
    mealContext: mealContext,
  );

  Map<String, dynamic> toJson() => {
    'value': value,
    'unit': unit.name,
    'meal_context': mealContext.name,
  };

  factory GlucoseQuantity.fromJson(Map<String, dynamic> json) {
    return GlucoseQuantity(
      value: (json['value'] as num).toDouble(),
      unit: HealthUnit.fromName(json['unit'] as String),
      mealContext: GlucoseMealContext.fromName(
        json['meal_context'] as String?,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GlucoseQuantity &&
          runtimeType == other.runtimeType &&
          value == other.value &&
          unit == other.unit &&
          mealContext == other.mealContext;

  @override
  int get hashCode => Object.hash(value, unit, mealContext);
}
