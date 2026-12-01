import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/supabase/supabase_auth_gateway.dart';

enum SessionRestorationStatus { restored, noSession, expired, failed }

class SessionRestorationResult {
  final SessionRestorationStatus status;
  final AuthSessionSnapshot? session;
  final Failure? failure;

  const SessionRestorationResult.restored(this.session)
    : status = SessionRestorationStatus.restored,
      failure = null;

  const SessionRestorationResult.noSession()
    : status = SessionRestorationStatus.noSession,
      session = null,
      failure = null;

  const SessionRestorationResult.expired()
    : status = SessionRestorationStatus.expired,
      session = null,
      failure = null;

  const SessionRestorationResult.failed(this.failure)
    : status = SessionRestorationStatus.failed,
      session = null;
}

enum RecoveryChannel { phoneOtp, emailMagicLink }

class AccountRecoveryRequest {
  final RecoveryChannel channel;
  final String identifier;

  const AccountRecoveryRequest({
    required this.channel,
    required this.identifier,
  });
}

/// Receipt issued when a DPDP account deletion request is queued.
class AccountDeletionReceipt {
  final String deletionRequestId;
  final String userId;
  final DateTime requestedAt;
  final DateTime scheduledPurgeAt;
  final int gracePeriodDays;
  final String? reason;
  final String status;

  const AccountDeletionReceipt({
    required this.deletionRequestId,
    required this.userId,
    required this.requestedAt,
    required this.scheduledPurgeAt,
    this.gracePeriodDays = 30,
    this.reason,
    this.status = 'scheduled',
  });

  bool isGracePeriodActive({DateTime? nowUtc}) {
    final now = nowUtc ?? DateTime.now().toUtc();
    return now.isBefore(scheduledPurgeAt);
  }
}

/// Client-side account lifecycle contract covering session restoration,
/// logout, expiration cleanup, account recovery, and DPDP deletion boundary.
abstract interface class AccountLifecycleService {
  Future<SessionRestorationResult> restoreSession({DateTime? nowUtc});

  Future<Result<void>> logout({bool wipeLocalData = false});

  Future<Result<void>> handleSessionExpiration();

  Future<Result<AccountDeletionReceipt>> requestAccountDeletion({
    String? reason,
    required bool confirmDataLoss,
    String? idempotencyKey,
  });

  Future<Result<void>> cancelAccountDeletion({
    required String deletionRequestId,
  });

  Future<Result<void>> initiateAccountRecovery(AccountRecoveryRequest request);
}
