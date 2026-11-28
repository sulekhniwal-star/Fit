import 'package:fitkarma/features/profile/domain/user_profile.dart';

/// Local persistence boundary for [UserProfile] (backed by Drift + SQLCipher in production).
abstract interface class ProfileLocalStore {
  Future<UserProfile?> read(String userId);
  Future<void> write(UserProfile profile);
  Future<void> delete(String userId);
}

/// In-memory [ProfileLocalStore] for tests and pre-Drift local-first execution.
class InMemoryProfileLocalStore implements ProfileLocalStore {
  final Map<String, UserProfile> _records = {};

  @override
  Future<UserProfile?> read(String userId) async => _records[userId];

  @override
  Future<void> write(UserProfile profile) async {
    _records[profile.userId] = profile;
  }

  @override
  Future<void> delete(String userId) async {
    _records.remove(userId);
  }
}
