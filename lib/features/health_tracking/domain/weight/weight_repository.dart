import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/sync/repository/synced_repository.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_unit.dart';
import 'package:fitkarma/features/health_tracking/domain/weight/weight_entry.dart';

/// Repository contract for local-first weight logging and synchronization.
abstract interface class WeightRepository {
  Future<Result<WeightEntry>> logWeight({
    required String userId,
    required double value,
    required HealthUnit unit,
    DateTime? recordedAt,
    String? note,
    String? idempotencyKey,
  });

  Future<Result<WeightEntry>> updateWeight({
    required String id,
    required double value,
    required HealthUnit unit,
    DateTime? recordedAt,
    String? note,
  });

  Future<Result<void>> deleteWeight(String id);

  Future<Result<List<WeightEntry>>> getHistory(String userId);

  Stream<List<WeightEntry>> watchHistory(String userId);

  Future<Result<MergeReport>> syncFromServer(String userId);
}
