import 'package:fitkarma/features/health_tracking/domain/models/health_confidence.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_metadata.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_observation.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_source.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final tStart = HealthTimestamp(
    utcTime: DateTime.utc(2026, 12, 1, 2, 0, 0),
    timezoneOffsetMinutes: 330, // IST +05:30
  );
  final tEnd = HealthTimestamp(
    utcTime: DateTime.utc(2026, 12, 1, 9, 30, 0),
    timezoneOffsetMinutes: 330,
  );

  group('HealthTimestamp & HealthTimeRange', () {
    test('preserves UTC time, computes IST wall clock, and round-trips JSON', () {
      expect(tStart.toLocalWallClock(), DateTime.utc(2026, 12, 1, 7, 30, 0));

      final decodedTs = HealthTimestamp.fromJson(tStart.toJson());
      expect(decodedTs, tStart);

      final range = HealthTimeRange(start: tStart, end: tEnd);
      expect(range.duration, const Duration(hours: 7, minutes: 30));
      expect(HealthTimeRange.fromJson(range.toJson()), range);

      expect(
        () => HealthTimestamp(
          utcTime: DateTime.utc(2026, 12, 1),
          timezoneOffsetMinutes: 900,
        ),
        throwsArgumentError,
      );
      expect(
        () => HealthTimeRange(start: tEnd, end: tStart),
        throwsArgumentError,
      );
    });
  });

  group('HealthUnit, HealthQuantity & Compound Quantities', () {
    test('performs deterministic unit conversions and rejects cross-category conversions', () {
      final lbs = HealthQuantity(value: 154.32358, unit: HealthUnit.pounds);
      final kgs = lbs.convertTo(HealthUnit.kilograms);
      expect(kgs.unit, HealthUnit.kilograms);
      expect(kgs.value, closeTo(70.0, 0.01));

      final mmol = HealthQuantity(value: 5.5, unit: HealthUnit.mmolPerL);
      final mgdl = mmol.convertTo(HealthUnit.mgPerDl);
      expect(mgdl.unit, HealthUnit.mgPerDl);
      expect(mgdl.value, closeTo(99.1, 0.05));

      final hrs = HealthQuantity(value: 1.5, unit: HealthUnit.hours);
      expect(hrs.convertTo(HealthUnit.minutes).value, closeTo(90.0, 0.001));

      final liters = HealthQuantity(value: 2.0, unit: HealthUnit.liters);
      expect(
        liters.convertTo(HealthUnit.milliliters).value,
        closeTo(2000.0, 0.001),
      );

      expect(
        () => lbs.convertTo(HealthUnit.bpm),
        throwsArgumentError,
      );
    });

    test('computes BloodPressureQuantity MAP and pulse pressure', () {
      final bp = BloodPressureQuantity(systolicMmHg: 120, diastolicMmHg: 80);
      expect(bp.pulsePressure, 40);
      expect(bp.meanArterialPressure, closeTo(93.33, 0.01));
      expect(BloodPressureQuantity.fromJson(bp.toJson()), bp);

      expect(
        () => BloodPressureQuantity(systolicMmHg: 70, diastolicMmHg: 90),
        throwsArgumentError,
      );
    });
  });

  group('HealthObservation — All 7 Core Metrics & Serialization', () {
    test('auto-normalizes weight (lb -> kg) and glucose (mmol/L -> mg/dL) and round-trips all 7 metrics', () {
      const source = HealthDataSource(
        origin: HealthSourceOrigin.wearableDevice,
        deviceId: 'dev-1',
        deviceModel: 'FitBand',
        isOsAggregator: false,
      );

      final observations = <HealthObservation>[
        HealthObservation.steps(
          id: 'obs-steps',
          userId: 'u-1',
          count: 8450,
          timeRange: HealthTimeRange(start: tStart, end: tEnd),
          source: source,
          metadata: const HealthMetadata(
            sensorType: HealthSensorType.accelerometry,
            tags: ['morning_walk'],
          ),
        ),
        HealthObservation.heartRate(
          id: 'obs-hr',
          userId: 'u-1',
          bpm: 64,
          timestamp: tEnd,
          source: source,
          metadata: const HealthMetadata(
            sensorType: HealthSensorType.ppg,
            bodyLocation: 'wrist',
          ),
        ),
        HealthObservation.hrv(
          id: 'obs-hrv',
          userId: 'u-1',
          rmssdMs: 52.4,
          timestamp: tEnd,
          source: source,
        ),
        HealthObservation.sleep(
          id: 'obs-sleep',
          userId: 'u-1',
          sleep: SleepQuantity(
            totalMinutes: 450,
            deepMinutes: 95,
            remMinutes: 110,
            lightMinutes: 220,
            awakeMinutes: 25,
            sleepScore: 86,
          ),
          timeRange: HealthTimeRange(start: tStart, end: tEnd),
          source: source,
        ),
        HealthObservation.weight(
          id: 'obs-weight',
          userId: 'u-1',
          weight: HealthQuantity(value: 132.277, unit: HealthUnit.pounds),
          timestamp: tEnd,
          source: const HealthDataSource.manual(),
        ),
        HealthObservation.bloodPressure(
          id: 'obs-bp',
          userId: 'u-1',
          bloodPressure: BloodPressureQuantity(
            systolicMmHg: 118,
            diastolicMmHg: 76,
          ),
          timestamp: tEnd,
          source: const HealthDataSource.manual(),
        ),
        HealthObservation.glucose(
          id: 'obs-glucose',
          userId: 'u-1',
          glucose: GlucoseQuantity(
            value: 5.0,
            unit: HealthUnit.mmolPerL,
            mealContext: GlucoseMealContext.fasting,
          ),
          timestamp: tEnd,
          source: const HealthDataSource(origin: HealthSourceOrigin.cgmSensor),
          confidence: HealthConfidence(
            score: 0.92,
            level: HealthConfidenceLevel.clinical,
            isUserVerified: true,
          ),
          metadata: const HealthMetadata(
            sensorType: HealthSensorType.enzymatic,
            mealContext: GlucoseMealContext.fasting,
            isFasting: true,
          ),
        ),
      ];

      // Weight normalized to kg
      final weightObs = observations[4];
      expect(weightObs.quantity?.unit, HealthUnit.kilograms);
      expect(weightObs.quantity?.value, closeTo(60.0, 0.01));

      // Glucose normalized to mg/dL
      final glucoseObs = observations[6];
      expect(glucoseObs.glucose?.unit, HealthUnit.mgPerDl);
      expect(glucoseObs.glucose?.value, closeTo(90.09, 0.05));

      // All 7 serialize and deserialize losslessly
      for (final obs in observations) {
        final json = obs.toJson();
        final decoded = HealthObservation.fromJson(json);
        expect(decoded.id, obs.id);
        expect(decoded.userId, obs.userId);
        expect(decoded.metricType, obs.metricType);
        expect(decoded.timestamp, obs.timestamp);
        expect(decoded.timeRange, obs.timeRange);
        expect(decoded.quantity, obs.quantity);
        expect(decoded.bloodPressure, obs.bloodPressure);
        expect(decoded.sleep, obs.sleep);
        expect(decoded.glucose, obs.glucose);
        expect(decoded.source, obs.source);
        expect(decoded.confidence, obs.confidence);
        expect(decoded.metadata, obs.metadata);
        expect(decoded.syncEntityId, obs.id);
      }
    });
  });
}
