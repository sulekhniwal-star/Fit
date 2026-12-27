import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';

/// Access control boundary for sensitive medication records (TASK 031).
///
/// Enforces authenticated ownership (`actingUserId == ownerUserId`) unless
/// explicit delegated read consent has been granted.
class MedicationAccessGuard {
  const MedicationAccessGuard();

  Result<void> assertCanRead({
    required String? actingUserId,
    required String ownerUserId,
    bool hasExplicitDelegatedReadConsent = false,
  }) {
    if (actingUserId == null || actingUserId.trim().isEmpty) {
      return const Result.failure(
        AuthFailure(message: 'Authentication required to access medications.'),
      );
    }
    if (actingUserId.trim() == ownerUserId.trim()) {
      return const Result.success(null);
    }
    if (hasExplicitDelegatedReadConsent) {
      return const Result.success(null);
    }
    return const Result.failure(
      AuthZFailure(
        message: 'Access denied: medication records are private to the owner.',
      ),
    );
  }

  Result<void> assertCanWrite({
    required String? actingUserId,
    required String ownerUserId,
  }) {
    if (actingUserId == null || actingUserId.trim().isEmpty) {
      return const Result.failure(
        AuthFailure(message: 'Authentication required to modify medications.'),
      );
    }
    if (actingUserId.trim() != ownerUserId.trim()) {
      return const Result.failure(
        AuthZFailure(
          message: 'Access denied: only the owner may modify medication records.',
        ),
      );
    }
    return const Result.success(null);
  }
}
