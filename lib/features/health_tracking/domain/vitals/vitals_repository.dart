import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/sync/repository/synced_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_source.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';
import 'package:fitkarma/features/health_tracking/domain/vitals/vitals_entry.dart';

/// Repository contract for encrypted local-first blood pressure & glucose logs.
abstract interface class VitalsRepository {
  Future<Result<BloodPressureEntry>> logBloodPressure({
    required String userId,
    required double systolicMmHg,
    required double diastolicMmHg,
    int? pulseBpm,
    HealthDataSource? source,
    DateTime? recordedAt,
    String? note,
    String? idempotencyKey,
  });

  Future<Result<BloodPressureEntry>> updateBloodPressure({
    required String id,
    required double systolicMmHg,
    required double diastolicMmHg,
    int? pulseBpm,
    String? note,
  });

  Future<Result<void>> deleteBloodPressure(String id);

  Future<Result<List<BloodPressureEntry>>> getBloodPressureHistory(
    String userId,
  );

  Stream<List<BloodPressureEntry>> watchBloodPressureHistory(String userId);

  Future<Result<MergeReport>> syncBloodPressureFromServer(String userId);

  Future<Result<GlucoseEntry>> logGlucose({
    required String userId,
    required double value,
    required HealthUnit unit,
    GlucoseMealContext mealContext = GlucoseMealContext.unspecified,
    HealthDataSource? source,
    DateTime? recordedAt,
    String? note,
    String? idempotencyKey,
  });

  Future<Result<GlucoseEntry>> updateGlucose({
    required String id,
    required double value,
    required HealthUnit unit,
    GlucoseMealContext mealContext = GlucoseMealContext.unspecified,
    String? note,
  });

  Future<Result<void>> deleteGlucose(String id);

  Future<Result<List<GlucoseEntry>>> getGlucoseHistory(String userId);

  Stream<List<GlucoseEntry>> watchGlucoseHistory(String userId);

  Future<Result<MergeReport>> syncGlucoseFromServer(String userId);
}
