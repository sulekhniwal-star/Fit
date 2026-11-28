import 'dart:async';

import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/supabase/supabase_auth_gateway.dart';
import 'package:fitkarma/features/auth/domain/auth_repository.dart';

/// [AuthRepository] backed by [SupabaseAuthGateway] with timeout protection.
class SupabaseAuthRepository implements AuthRepository {
  final SupabaseAuthGateway _gateway;

  const SupabaseAuthRepository(this._gateway);

  @override
  AuthSessionSnapshot get currentSession => _gateway.currentSession;

  @override
  Stream<AuthSessionSnapshot> get sessionChanges => _gateway.onSessionChange;

  @override
  Future<Result<void>> sendPhoneOtp({
    required String phoneE164,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    try {
      return await _gateway
          .signInWithPhoneOtp(phoneE164: phoneE164)
          .timeout(timeout);
    } on TimeoutException {
      return const Result.failure(
        NetworkFailure(
          message: 'Sending the verification code timed out. Please try again.',
        ),
      );
    }
  }

  @override
  Future<Result<AuthSessionSnapshot>> verifyPhoneOtp({
    required String phoneE164,
    required String otp,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    try {
      return await _gateway
          .verifyPhoneOtp(phoneE164: phoneE164, token: otp)
          .timeout(timeout);
    } on TimeoutException {
      return const Result.failure(
        NetworkFailure(
          message: 'Verifying the code timed out. Please try again.',
        ),
      );
    }
  }

  @override
  Future<Result<GoogleSignInOutcome>> signInWithGoogle({
    Duration timeout = const Duration(seconds: 30),
  }) async {
    try {
      return await _gateway.signInWithGoogle().timeout(timeout);
    } on TimeoutException {
      return const Result.failure(
        NetworkFailure(
          message: 'Google Sign-In timed out. Please try again.',
        ),
      );
    }
  }

  @override
  Future<Result<void>> signOut() => _gateway.signOut();
}
