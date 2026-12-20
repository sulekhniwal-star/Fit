import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/features/health_tracking/domain/models/health_source.dart';
import 'package:fitkarma/features/health_tracking/domain/steps/step_entry.dart';

/// Provider-neutral gateway interface for OS health step aggregators
/// (e.g., Android Health Connect / Apple HealthKit in future tasks).
abstract interface class StepHealthProviderGateway {
  HealthSourceOrigin get providerOrigin;

  Future<bool> isAvailable();

  Future<bool> hasPermission();

  Future<Result<List<StepEntry>>> fetchStepsForRange({
    required String userId,
    required DateTime startUtc,
    required DateTime endUtc,
  });
}
