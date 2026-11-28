import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/features/profile/domain/user_profile.dart';

/// Repository contract for local-first user profile persistence and sync.
///
/// Server synchronization is encapsulated behind this boundary.
abstract class ProfileRepository {
  /// Reads the user's profile locally first, fetching from server only when absent.
  Future<Result<UserProfile?>> getProfile(String userId);

  /// Validates and persists the profile locally first, enqueues an outbox sync
  /// operation, and attempts best-effort server synchronization.
  Future<Result<UserProfile>> saveProfile(UserProfile profile);

  /// Refreshes the local profile from the server.
  Future<Result<UserProfile?>> syncFromServer(String userId);

  /// Removes locally cached profile data (e.g., on logout or data erasure).
  Future<Result<void>> clearLocalProfile(String userId);
}
