import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/routing/auth_nav_state.dart';
import 'package:fitkarma/core/services/local_data_wipe_coordinator.dart';
import 'package:fitkarma/core/services/logging_service_contract.dart';
import 'package:fitkarma/core/supabase/supabase_auth_gateway.dart';
import 'package:fitkarma/core/supabase/supabase_service_boundary.dart';
import 'package:fitkarma/features/auth/domain/account_lifecycle.dart';
import 'package:fitkarma/features/auth/domain/phone_number_validator.dart';

/// Client-side [AccountLifecycleService] implementation per ADR-026.
///
/// Dispatches DPDP deletion requests to the `data-erasure` Edge Function boundary
/// without implementing the server-side deletion cascade itself.
class AccountLifecycleServiceImpl implements AccountLifecycleService {
  static const int statutoryGracePeriodDays = 30;
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final SupabaseAuthGateway _authGateway;
  final SupabaseServiceBoundary _serviceBoundary;
  final ILocalDataWipeCoordinator _wipeCoordinator;
  final AuthNavNotifier _authNavNotifier;
  final LoggingServiceContract? _logger;
  final DateTime Function() _nowUtc;

  AccountLifecycleServiceImpl({
    required this._authGateway,
    required this._serviceBoundary,
    required this._wipeCoordinator,
    required this._authNavNotifier,
    this._logger,
    DateTime Function()? nowUtc,
  }) : _nowUtc = nowUtc ?? (() => DateTime.now().toUtc());

  @override
  Future<SessionRestorationResult> restoreSession({DateTime? nowUtc}) async {
    try {
      final session = _authGateway.currentSession;
      if (!session.isAuthenticated) {
        _authNavNotifier.setUnauthenticated();
        return const SessionRestorationResult.noSession();
      }

      final now = nowUtc ?? _nowUtc();
      if (session.expiresAt != null && !session.expiresAt!.isAfter(now)) {
        await _wipeAndTerminateSession(userId: session.userId);
        return const SessionRestorationResult.expired();
      }

      _authNavNotifier.setAuthenticated();
      return SessionRestorationResult.restored(session);
    } catch (e, st) {
      _logger?.error('Session restoration failed', e, st);
      _authNavNotifier.setUnauthenticated();
      return const SessionRestorationResult.failed(
        InternalFailure(message: 'Could not restore session.'),
      );
    }
  }

  @override
  Future<Result<void>> logout({bool wipeLocalData = false}) async {
    final userId = _authGateway.currentUserId;
    if (wipeLocalData) {
      await _wipeCoordinator.wipeAll(userId: userId);
    }

    final signOutRes = await _authGateway.signOut();
    if (signOutRes.isFailure) {
      return signOutRes;
    }

    _authNavNotifier.setUnauthenticated();
    return const Result.success(null);
  }

  @override
  Future<Result<void>> handleSessionExpiration() async {
    final userId = _authGateway.currentUserId;
    await _wipeAndTerminateSession(userId: userId);
    return const Result.success(null);
  }

  Future<void> _wipeAndTerminateSession({String? userId}) async {
    // Wipe sensitive local caches BEFORE terminating session to prevent leakage.
    await _wipeCoordinator.wipeAll(userId: userId);
    await _authGateway.signOut();
    _authNavNotifier.setUnauthenticated();
  }

  @override
  Future<Result<AccountDeletionReceipt>> requestAccountDeletion({
    String? reason,
    required bool confirmDataLoss,
    String? idempotencyKey,
  }) async {
    if (!confirmDataLoss) {
      return const Result.failure(
        ValidationFailure(
          message: 'Explicit confirmation of data loss is required.',
        ),
      );
    }

    final userId = _authGateway.currentUserId;
    if (userId == null || userId.isEmpty) {
      return const Result.failure(AuthFailure());
    }

    final now = _nowUtc();
    final effectiveIdempotency =
        idempotencyKey ?? 'erasure-$userId-${now.millisecondsSinceEpoch}';

    final response = await _serviceBoundary
        .invokeEdgeFunction<AccountDeletionReceipt>(
          functionName: 'data-erasure',
          idempotencyKey: effectiveIdempotency,
          payload: {
            'user_id': userId,
            if (reason != null && reason.trim().isNotEmpty)
              'reason': reason.trim(),
            'confirm_data_loss': true,
            'grace_period_days': statutoryGracePeriodDays,
          },
          fromJson: (json) {
            final requestedAt =
                DateTime.tryParse(
                  (json['requested_at'] as String?) ?? '',
                )?.toUtc() ??
                now;
            final scheduledPurgeAt =
                DateTime.tryParse(
                  (json['scheduled_purge_at'] as String?) ?? '',
                )?.toUtc() ??
                requestedAt.add(const Duration(days: statutoryGracePeriodDays));

            return AccountDeletionReceipt(
              deletionRequestId:
                  (json['deletion_request_id'] as String?) ??
                  'del-${now.millisecondsSinceEpoch}',
              userId: (json['user_id'] as String?) ?? userId,
              requestedAt: requestedAt,
              scheduledPurgeAt: scheduledPurgeAt,
              gracePeriodDays:
                  (json['grace_period_days'] as int?) ??
                  statutoryGracePeriodDays,
              reason: reason?.trim(),
              status: (json['status'] as String?) ?? 'scheduled',
            );
          },
        );

    if (response.isFailure) {
      return Result.failure(response.failureOrNull!);
    }

    // Immediate local device wipe while server-side 30-day grace purge is queued.
    await _wipeAndTerminateSession(userId: userId);
    return Result.success(response.getOrThrow().data);
  }

  @override
  Future<Result<void>> cancelAccountDeletion({
    required String deletionRequestId,
  }) async {
    if (deletionRequestId.trim().isEmpty) {
      return const Result.failure(
        ValidationFailure(message: 'Deletion request ID is required.'),
      );
    }

    final res = await _serviceBoundary.invokeEdgeFunction<Map<String, dynamic>>(
      functionName: 'data-erasure-cancel',
      payload: {'deletion_request_id': deletionRequestId.trim()},
      fromJson: (j) => j,
    );

    return res.map((_) {});
  }

  @override
  Future<Result<void>> initiateAccountRecovery(
    AccountRecoveryRequest request,
  ) async {
    switch (request.channel) {
      case RecoveryChannel.phoneOtp:
        final normalized = PhoneNumberValidator.normalizePhone(
          request.identifier,
        );
        if (normalized.isFailure) {
          return Result.failure(normalized.failureOrNull!);
        }
        return _authGateway.signInWithPhoneOtp(
          phoneE164: normalized.getOrThrow(),
        );

      case RecoveryChannel.emailMagicLink:
        final email = request.identifier.trim();
        if (!_emailRegex.hasMatch(email)) {
          return const Result.failure(
            ValidationFailure(message: 'Enter a valid email address.'),
          );
        }
        return _authGateway.sendEmailRecoveryMagicLink(email: email);
    }
  }
}
