import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/sync/repository/synced_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';
import 'package:fitkarma/features/health_tracking/domain/water/water_entry.dart';

/// Repository contract for local-first water tracking (TASK 030).
abstract interface class WaterRepository {
  Future<Result<WaterEntry>> logWater({
    required String userId,
    required double amount,
    required HealthUnit unit,
    DateTime? recordedAt,
    String? idempotencyKey,
  });

  Future<Result<void>> deleteWater(String id);

  Future<Result<DailyWaterSummary>> getDailySummary(
    String userId,
    DateTime date, {
    int goalMl = 2500,
  });

  Future<Result<List<WaterEntry>>> getHistory(
    String userId, {
    int limit = 50,
  });

  Stream<List<WaterEntry>> watchHistory(String userId);

  Future<Result<MergeReport>> syncFromServer(String userId);
}
