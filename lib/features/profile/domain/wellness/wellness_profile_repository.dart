import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/features/profile/domain/wellness/dosha_models.dart';

/// Repository contract for the separate Ayurveda/Dosha wellness layer (ADR-025).
abstract interface class WellnessProfileRepository {
  Future<Result<WellnessProfile?>> getWellnessProfile(String userId);
  Stream<WellnessProfile?> watchWellnessProfile(String userId);
  Future<Result<WellnessProfile>> saveWellnessProfile(WellnessProfile profile);
  Future<Result<WellnessProfile>> skipAssessment(String userId);
  Future<Result<void>> resetWellnessProfile(String userId);
}
