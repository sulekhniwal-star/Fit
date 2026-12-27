import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/sync/repository/synced_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/body_measurements/body_measurement_entry.dart';

/// Repository contract for local-first body measurements (TASK 032).
abstract interface class BodyMeasurementRepository {
  Future<Result<BodyMeasurementEntry>> logMeasurement({
    required String userId,
    LengthUnit unit = LengthUnit.cm,
    double? waist,
    double? hip,
    double? chest,
    double? arm,
    double? thigh,
    double? bodyFatPercent,
    DateTime? recordedAt,
    String? note,
    String? idempotencyKey,
  });

  Future<Result<BodyMeasurementEntry>> updateMeasurement({
    required String id,
    LengthUnit unit = LengthUnit.cm,
    double? waist,
    double? hip,
    double? chest,
    double? arm,
    double? thigh,
    double? bodyFatPercent,
    DateTime? recordedAt,
    String? note,
  });

  Future<Result<void>> deleteMeasurement(String id);

  Future<Result<List<BodyMeasurementEntry>>> getHistory(
    String userId, {
    int limit = 50,
  });

  Stream<List<BodyMeasurementEntry>> watchHistory(String userId);

  Future<Result<MergeReport>> syncFromServer(String userId);
}
