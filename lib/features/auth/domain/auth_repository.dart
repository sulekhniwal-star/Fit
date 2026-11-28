import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/supabase/supabase_auth_gateway.dart';

/// Domain repository contract for FitKarma Phone OTP authentication.
abstract class AuthRepository {
  AuthSessionSnapshot get currentSession;
  Stream<AuthSessionSnapshot> get sessionChanges;

  Future<Result<void>> sendPhoneOtp({
    required String phoneE164,
    Duration timeout = const Duration(seconds: 15),
  });

  Future<Result<AuthSessionSnapshot>> verifyPhoneOtp({
    required String phoneE164,
    required String otp,
    Duration timeout = const Duration(seconds: 15),
  });

  Future<Result<GoogleSignInOutcome>> signInWithGoogle({
    Duration timeout = const Duration(seconds: 30),
  });

  Future<Result<void>> signOut();
}
