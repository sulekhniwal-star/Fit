import 'dart:async';

import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/supabase/supabase_failure_mapper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Immutable client-safe snapshot of the current authentication session.
class AuthSessionSnapshot {
  final String? userId;
  final String? email;
  final String? phone;
  final DateTime? expiresAt;
  final Map<String, dynamic> appMetadata;

  const AuthSessionSnapshot({
    this.userId,
    this.email,
    this.phone,
    this.expiresAt,
    this.appMetadata = const {},
  });

  const AuthSessionSnapshot.unauthenticated()
    : userId = null,
      email = null,
      phone = null,
      expiresAt = null,
      appMetadata = const {};

  bool get isAuthenticated => userId != null && userId!.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthSessionSnapshot &&
          runtimeType == other.runtimeType &&
          userId == other.userId &&
          email == other.email &&
          phone == other.phone &&
          expiresAt == other.expiresAt;

  @override
  int get hashCode => Object.hash(userId, email, phone, expiresAt);
}

/// Outcome of a Google Sign-In attempt.
enum GoogleSignInStatus { authenticated, cancelled }

class GoogleSignInOutcome {
  final GoogleSignInStatus status;
  final AuthSessionSnapshot? session;

  const GoogleSignInOutcome.authenticated(this.session)
    : status = GoogleSignInStatus.authenticated;

  const GoogleSignInOutcome.cancelled()
    : status = GoogleSignInStatus.cancelled,
      session = null;

  bool get isAuthenticated =>
      status == GoogleSignInStatus.authenticated && session != null;
  bool get isCancelled => status == GoogleSignInStatus.cancelled;
}

/// Abstract authentication gateway decoupling features from the Supabase SDK.
abstract class SupabaseAuthGateway {
  AuthSessionSnapshot get currentSession;
  String? get currentUserId;
  bool get isAuthenticated;
  Stream<AuthSessionSnapshot> get onSessionChange;

  Future<Result<String?>> getAccessToken();
  Future<Result<void>> signInWithPhoneOtp({required String phoneE164});
  Future<Result<AuthSessionSnapshot>> verifyPhoneOtp({
    required String phoneE164,
    required String token,
  });
  Future<Result<GoogleSignInOutcome>> signInWithGoogle();
  Future<Result<void>> sendEmailRecoveryMagicLink({required String email});
  Future<Result<void>> signOut();
}

/// Live [SupabaseAuthGateway] backed by Supabase [GoTrueClient].
class LiveSupabaseAuthGateway implements SupabaseAuthGateway {
  final GoTrueClient _auth;
  final SupabaseFailureMapper _failureMapper;

  LiveSupabaseAuthGateway(
    this._auth, {
    this._failureMapper = const SupabaseFailureMapper(),
  });

  @override
  AuthSessionSnapshot get currentSession => _toSnapshot(_auth.currentSession);

  @override
  String? get currentUserId => _auth.currentUser?.id;

  @override
  bool get isAuthenticated => _auth.currentSession != null;

  @override
  Stream<AuthSessionSnapshot> get onSessionChange =>
      _auth.onAuthStateChange.map((state) => _toSnapshot(state.session));

  @override
  Future<Result<String?>> getAccessToken() async {
    try {
      return Result.success(_auth.currentSession?.accessToken);
    } catch (e, st) {
      return Result.failure(_failureMapper.map(e, stackTrace: st));
    }
  }

  @override
  Future<Result<void>> signInWithPhoneOtp({required String phoneE164}) async {
    try {
      await _auth.signInWithOtp(phone: phoneE164);
      return const Result.success(null);
    } catch (e, st) {
      return Result.failure(_failureMapper.map(e, stackTrace: st));
    }
  }

  @override
  Future<Result<AuthSessionSnapshot>> verifyPhoneOtp({
    required String phoneE164,
    required String token,
  }) async {
    try {
      final response = await _auth.verifyOTP(
        phone: phoneE164,
        token: token,
        type: OtpType.sms,
      );
      final snapshot = _toSnapshot(response.session);
      if (!snapshot.isAuthenticated) {
        return Result.failure(
          const AuthFailure(
            message: 'The verification code is invalid or has expired.',
          ),
        );
      }
      return Result.success(snapshot);
    } catch (e, st) {
      return Result.failure(_failureMapper.map(e, stackTrace: st));
    }
  }

  @override
  Future<Result<GoogleSignInOutcome>> signInWithGoogle() async {
    try {
      final launched = await _auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'fitkarma://auth-callback',
      );
      if (!launched) {
        return const Result.success(GoogleSignInOutcome.cancelled());
      }
      final immediate = _toSnapshot(_auth.currentSession);
      if (immediate.isAuthenticated) {
        return Result.success(GoogleSignInOutcome.authenticated(immediate));
      }

      final state = await _auth.onAuthStateChange
          .firstWhere(
            (s) =>
                s.event == AuthChangeEvent.signedIn ||
                s.event == AuthChangeEvent.signedOut,
          )
          .timeout(const Duration(seconds: 60));

      final snapshot = _toSnapshot(state.session);
      if (!snapshot.isAuthenticated) {
        return const Result.success(GoogleSignInOutcome.cancelled());
      }
      return Result.success(GoogleSignInOutcome.authenticated(snapshot));
    } on TimeoutException {
      return const Result.failure(
        NetworkFailure(
          message: 'Google Sign-In timed out. Please try again.',
        ),
      );
    } on AuthException catch (e, st) {
      final msg = e.message.toLowerCase();
      if (msg.contains('cancel') ||
          msg.contains('access_denied') ||
          msg.contains('popup_closed')) {
        return const Result.success(GoogleSignInOutcome.cancelled());
      }
      return Result.failure(_failureMapper.map(e, stackTrace: st));
    } catch (e, st) {
      return Result.failure(_failureMapper.map(e, stackTrace: st));
    }
  }

  @override
  Future<Result<void>> sendEmailRecoveryMagicLink({
    required String email,
  }) async {
    try {
      await _auth.signInWithOtp(
        email: email,
        emailRedirectTo: 'fitkarma://auth-callback',
      );
      return const Result.success(null);
    } catch (e, st) {
      return Result.failure(_failureMapper.map(e, stackTrace: st));
    }
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      await _auth.signOut();
      return const Result.success(null);
    } catch (e, st) {
      return Result.failure(_failureMapper.map(e, stackTrace: st));
    }
  }

  AuthSessionSnapshot _toSnapshot(Session? session) {
    final user = session?.user;
    if (session == null || user == null) {
      return const AuthSessionSnapshot.unauthenticated();
    }
    return AuthSessionSnapshot(
      userId: user.id,
      email: user.email,
      phone: user.phone,
      expiresAt: session.expiresAt != null
          ? DateTime.fromMillisecondsSinceEpoch(
              session.expiresAt! * 1000,
              isUtc: true,
            )
          : null,
      appMetadata: Map<String, dynamic>.unmodifiable(user.appMetadata),
    );
  }
}

/// In-memory mock [SupabaseAuthGateway] allowing the app and tests to boot
/// without production Supabase credentials.
class MockSupabaseAuthGateway implements SupabaseAuthGateway {
  AuthSessionSnapshot _session;
  String? _accessToken;
  final StreamController<AuthSessionSnapshot> _controller =
      StreamController<AuthSessionSnapshot>.broadcast();

  MockSupabaseAuthGateway({
    AuthSessionSnapshot initialSession =
        const AuthSessionSnapshot.unauthenticated(),
    String? initialAccessToken,
    this.googleMockEmail = 'asha@fitkarma.in',
  }) : _session = initialSession,
       _accessToken = initialAccessToken;

  @override
  AuthSessionSnapshot get currentSession => _session;

  @override
  String? get currentUserId => _session.userId;

  @override
  bool get isAuthenticated => _session.isAuthenticated;

  @override
  Stream<AuthSessionSnapshot> get onSessionChange => _controller.stream;

  void setMockSession(
    AuthSessionSnapshot session, {
    String? accessToken = 'mock-access-token',
  }) {
    _session = session;
    _accessToken = session.isAuthenticated ? accessToken : null;
    if (!_controller.isClosed) {
      _controller.add(_session);
    }
  }

  @override
  Future<Result<String?>> getAccessToken() async => Result.success(_accessToken);

  String? lastRequestedPhone;
  String? lastRecoveryEmail;
  String expectedMockOtp = '123456';
  Failure? nextSendOtpFailure;
  Failure? nextVerifyOtpFailure;
  Failure? nextRecoveryFailure;
  bool simulateGoogleCancel = false;
  Failure? nextGoogleFailure;
  String googleMockEmail = 'asha@fitkarma.in';
  final Map<String, AuthSessionSnapshot> _googleUsersByEmail = {};

  @override
  Future<Result<GoogleSignInOutcome>> signInWithGoogle() async {
    if (simulateGoogleCancel) {
      simulateGoogleCancel = false;
      return const Result.success(GoogleSignInOutcome.cancelled());
    }
    final failure = nextGoogleFailure;
    if (failure != null) {
      nextGoogleFailure = null;
      return Result.failure(failure);
    }

    // Reuse existing user record for the same email to guarantee no duplicate users.
    final snapshot = _googleUsersByEmail.putIfAbsent(
      googleMockEmail,
      () => AuthSessionSnapshot(
        userId: 'google-user-${googleMockEmail.hashCode.abs()}',
        email: googleMockEmail,
        expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        appMetadata: const {'provider': 'google'},
      ),
    );
    setMockSession(snapshot, accessToken: 'mock-google-jwt');
    return Result.success(GoogleSignInOutcome.authenticated(snapshot));
  }

  @override
  Future<Result<void>> signInWithPhoneOtp({required String phoneE164}) async {
    final failure = nextSendOtpFailure;
    if (failure != null) {
      nextSendOtpFailure = null;
      return Result.failure(failure);
    }
    lastRequestedPhone = phoneE164;
    return const Result.success(null);
  }

  @override
  Future<Result<AuthSessionSnapshot>> verifyPhoneOtp({
    required String phoneE164,
    required String token,
  }) async {
    final failure = nextVerifyOtpFailure;
    if (failure != null) {
      nextVerifyOtpFailure = null;
      return Result.failure(failure);
    }
    if (token != expectedMockOtp) {
      return const Result.failure(
        AuthFailure(message: 'Invalid verification code. Please try again.'),
      );
    }
    final snapshot = AuthSessionSnapshot(
      userId: 'mock-user-${phoneE164.replaceAll('+', '')}',
      phone: phoneE164,
      expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
    );
    setMockSession(snapshot);
    return Result.success(snapshot);
  }

  @override
  Future<Result<void>> sendEmailRecoveryMagicLink({
    required String email,
  }) async {
    try {
      await _auth.signInWithOtp(
        email: email,
        emailRedirectTo: 'fitkarma://auth-callback',
      );
      return const Result.success(null);
    } catch (e, st) {
      return Result.failure(_failureMapper.map(e, stackTrace: st));
    }
  }

  @override
  Future<Result<void>> sendEmailRecoveryMagicLink({
    required String email,
  }) async {
    final failure = nextRecoveryFailure;
    if (failure != null) {
      nextRecoveryFailure = null;
      return Result.failure(failure);
    }
    lastRecoveryEmail = email;
    return const Result.success(null);
  }

  @override
  Future<Result<void>> signOut() async {
    setMockSession(const AuthSessionSnapshot.unauthenticated());
    return const Result.success(null);
  }

  Future<void> dispose() async {
    await _controller.close();
  }
}
