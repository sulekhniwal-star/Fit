import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/sync/repository/synced_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_source.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_timestamp.dart';
import 'package:fitkarma/features/health_tracking/domain/sleep/sleep_entry.dart';

/// Repository contract for local-first sleep & recovery logging (TASK 028).
abstract interface class SleepRepository {
  Future<Result<SleepEntry>> logSleep({
    required String userId,
    required HealthTimestamp bedtime,
    required HealthTimestamp wakeTime,
    double deepMinutes = 0,
    double remMinutes = 0,
    double lightMinutes = 0,
    double awakeMinutes = 0,
    double? sleepScore,
    int? recoveryScore,
    int? qualityRating,
    String? note,
    HealthDataSource? source,
    String? idempotencyKey,
  });

  Future<Result<SleepEntry>> updateSleep({
    required String id,
    required HealthTimestamp bedtime,
    required HealthTimestamp wakeTime,
    double deepMinutes = 0,
    double remMinutes = 0,
    double lightMinutes = 0,
    double awakeMinutes = 0,
    double? sleepScore,
    int? recoveryScore,
    int? qualityRating,
    String? note,
  });

  Future<Result<void>> deleteSleep(String id);

  Future<Result<List<SleepEntry>>> getNightlyHistory(
    String userId, {
    int limit = 30,
  });

  Stream<List<SleepEntry>> watchNightlyHistory(String userId);

  Future<Result<MergeReport>> syncFromServer(String userId);
}
