import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/sync/repository/synced_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/mood/mood_entry.dart';

/// Repository contract for local-first mood logging (TASK 029).
abstract interface class MoodRepository {
  Future<Result<MoodEntry>> logMood({
    required String userId,
    required MoodLevel mood,
    String? note,
    DateTime? recordedAt,
    String? idempotencyKey,
  });

  Future<Result<void>> deleteMood(String id);

  Future<Result<List<MoodEntry>>> getHistory(
    String userId, {
    int limit = 50,
  });

  Stream<List<MoodEntry>> watchHistory(String userId);

  Future<Result<MergeReport>> syncFromServer(String userId);
}
