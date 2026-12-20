import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/sync/repository/synced_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/steps/step_entry.dart';

/// Repository contract for local-first step tracking and synchronization.
abstract interface class StepRepository {
  Future<Result<StepEntry>> logManualSteps({
    required String userId,
    required int stepCount,
    DateTime? date,
    String? idempotencyKey,
  });

  Future<Result<List<StepEntry>>> importProviderSteps({
    required String userId,
    required List<StepEntry> entries,
  });

  Future<Result<void>> deleteStepEntry(String id);

  Future<Result<DailyStepSummary>> getDailySummary(
    String userId,
    DateTime date, {
    int dailyGoal = 8000,
  });

  Future<Result<List<DailyStepSummary>>> getHistoricalDays(
    String userId, {
    int days = 7,
    int dailyGoal = 8000,
  });

  Stream<List<DailyStepSummary>> watchDailySummaries(
    String userId, {
    int dailyGoal = 8000,
  });

  Future<Result<MergeReport>> syncFromServer(String userId);
}
