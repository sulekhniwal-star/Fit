import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/services/logging_service_contract.dart';
import 'package:fitkarma/core/supabase/supabase_service_boundary.dart';
import 'package:fitkarma/core/sync/sync_engine_contract.dart';
import 'package:fitkarma/features/profile/data/profile_dto.dart';
import 'package:fitkarma/features/profile/data/profile_local_store.dart';
import 'package:fitkarma/features/profile/domain/profile_repository.dart';
import 'package:fitkarma/features/profile/domain/profile_validator.dart';
import 'package:fitkarma/features/profile/domain/user_profile.dart';

/// Local-first [ProfileRepository] keeping Supabase synchronization behind
/// the repository boundary and scrubbing sensitive biometrics from logs.
class LocalFirstProfileRepository implements ProfileRepository {
  final ProfileLocalStore _localStore;
  final SupabaseServiceBoundary _remoteBoundary;
  final SyncEngineContract? _syncEngine;
  final LoggingServiceContract? _logger;

  const LocalFirstProfileRepository({
    required this._localStore,
    required this._remoteBoundary,
    this._syncEngine,
    this._logger,
  });

  @override
  Future<Result<UserProfile?>> getProfile(String userId) async {
    final local = await _localStore.read(userId);
    if (local != null) {
      return Result.success(local);
    }
    return syncFromServer(userId);
  }

  @override
  Future<Result<UserProfile>> saveProfile(UserProfile profile) async {
    final validation = ProfileValidator.validate(profile);
    if (validation.isFailure) {
      return validation;
    }

    final validProfile = validation.getOrThrow().copyWith(
      isSynced: false,
      updatedAt: profile.updatedAt.toUtc(),
    );

    // 1. Persist locally first (offline-first guarantee).
    await _localStore.write(validProfile);

    final rowPayload = ProfileDto.toRow(validProfile);

    // 2. Enqueue outbox mutation if sync engine is wired.
    await _syncEngine?.enqueueOutboxOperation(
      operationId: 'profile-${validProfile.userId}-${validProfile.updatedAt.millisecondsSinceEpoch}',
      entityType: 'profile',
      payload: rowPayload,
    );

    _logger?.info(
      'Profile saved locally',
      validProfile.toSanitizedDiagnosticMap(),
    );

    // 3. Best-effort remote sync behind repository boundary.
    final remoteResult = await _remoteBoundary.insertRow<UserProfile>(
      table: 'profiles',
      values: rowPayload,
      fromJson: (row) => ProfileDto.fromRow(row, isSynced: true),
    );

    if (remoteResult.isSuccess) {
      final synced = remoteResult.getOrThrow();
      await _localStore.write(synced);
      _logger?.info(
        'Profile synced to server',
        synced.toSanitizedDiagnosticMap(),
      );
      return Result.success(synced);
    }

    // Remote failure does not fail the local-first save; remains queued with isSynced: false.
    _logger?.warning(
      'Profile remote sync deferred (code: ${remoteResult.failureOrNull?.code})',
    );
    return Result.success(validProfile);
  }

  @override
  Future<Result<UserProfile?>> syncFromServer(String userId) async {
    final result = await _remoteBoundary.selectRows<UserProfile>(
      table: 'profiles',
      filters: {'user_id': userId},
      limit: 1,
      fromJson: (row) => ProfileDto.fromRow(row, isSynced: true),
    );

    return result.fold(
      onSuccess: (rows) async {
        if (rows.isEmpty) {
          return const Result.success(null);
        }
        final fetched = rows.first;
        await _localStore.write(fetched);
        _logger?.info(
          'Profile hydrated from server',
          fetched.toSanitizedDiagnosticMap(),
        );
        return Result.success(fetched);
      },
      onFailure: Result.failure,
    );
  }

  @override
  Future<Result<void>> clearLocalProfile(String userId) async {
    await _localStore.delete(userId);
    return const Result.success(null);
  }
}
