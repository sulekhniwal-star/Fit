import 'dart:async';

import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/core/routing/auth_nav_state.dart';
import 'package:fitkarma/core/supabase/supabase_auth_gateway.dart';
import 'package:fitkarma/features/auth/data/supabase_auth_repository.dart';
import 'package:fitkarma/features/auth/domain/auth_repository.dart';
import 'package:fitkarma/features/auth/domain/phone_number_validator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

enum PhoneOtpStep { phoneEntry, otpEntry, authenticated }

class PhoneOtpState {
  final PhoneOtpStep step;
  final String phoneInput;
  final String? normalizedPhone;
  final String otpInput;
  final bool isLoading;
  final bool isGoogleLoading;
  final bool wasGoogleCancelled;
  final int resendSecondsRemaining;
  final int resendCount;
  final Failure? error;
  final AuthSessionSnapshot? session;

  const PhoneOtpState({
    this.step = PhoneOtpStep.phoneEntry,
    this.phoneInput = '',
    this.normalizedPhone,
    this.otpInput = '',
    this.isLoading = false,
    this.isGoogleLoading = false,
    this.wasGoogleCancelled = false,
    this.resendSecondsRemaining = 0,
    this.resendCount = 0,
    this.error,
    this.session,
  });

  bool get isAnyLoading => isLoading || isGoogleLoading;

  bool get canResend =>
      !isAnyLoading && resendSecondsRemaining == 0 && normalizedPhone != null;

  PhoneOtpState copyWith({
    PhoneOtpStep? step,
    String? phoneInput,
    String? normalizedPhone,
    bool clearNormalizedPhone = false,
    String? otpInput,
    bool? isLoading,
    bool? isGoogleLoading,
    bool? wasGoogleCancelled,
    int? resendSecondsRemaining,
    int? resendCount,
    Failure? error,
    bool clearError = false,
    AuthSessionSnapshot? session,
    bool clearSession = false,
  }) {
    return PhoneOtpState(
      step: step ?? this.step,
      phoneInput: phoneInput ?? this.phoneInput,
      normalizedPhone: clearNormalizedPhone
          ? null
          : (normalizedPhone ?? this.normalizedPhone),
      otpInput: otpInput ?? this.otpInput,
      isLoading: isLoading ?? this.isLoading,
      isGoogleLoading: isGoogleLoading ?? this.isGoogleLoading,
      wasGoogleCancelled: wasGoogleCancelled ?? this.wasGoogleCancelled,
      resendSecondsRemaining:
          resendSecondsRemaining ?? this.resendSecondsRemaining,
      resendCount: resendCount ?? this.resendCount,
      error: clearError ? null : (error ?? this.error),
      session: clearSession ? null : (session ?? this.session),
    );
  }
}

/// Manages Phone OTP authentication state, resend cooldowns, timeouts,
/// invalid OTP errors, and session persistence handoff.
class PhoneOtpController extends StateNotifier<PhoneOtpState> {
  final AuthRepository _repository;
  final AuthNavNotifier _authNavNotifier;
  final Duration requestTimeout;
  final int resendCooldownSeconds;
  Timer? _resendTimer;

  PhoneOtpController({
    required AuthRepository repository,
    required this._authNavNotifier,
    this.requestTimeout = const Duration(seconds: 15),
    this.resendCooldownSeconds = 30,
  }) : _repository = repository,
       super(
         repository.currentSession.isAuthenticated
             ? PhoneOtpState(
                 step: PhoneOtpStep.authenticated,
                 session: repository.currentSession,
               )
             : const PhoneOtpState(),
       );

  void updatePhoneInput(String value) {
    state = state.copyWith(phoneInput: value, clearError: true);
  }

  void updateOtpInput(String value) {
    state = state.copyWith(otpInput: value, clearError: true);
  }

  Future<bool> submitPhone([String? rawPhone]) async {
    final input = rawPhone ?? state.phoneInput;
    final normalizedResult = PhoneNumberValidator.normalizePhone(input);
    if (normalizedResult.isFailure) {
      state = state.copyWith(
        phoneInput: input,
        error: normalizedResult.failureOrNull,
      );
      return false;
    }

    final phoneE164 = normalizedResult.getOrThrow();
    state = state.copyWith(
      phoneInput: input,
      normalizedPhone: phoneE164,
      isLoading: true,
      clearError: true,
    );

    final result = await _repository.sendPhoneOtp(
      phoneE164: phoneE164,
      timeout: requestTimeout,
    );

    if (!mounted) return false;

    return result.fold(
      onSuccess: (_) {
        state = state.copyWith(
          step: PhoneOtpStep.otpEntry,
          isLoading: false,
          otpInput: '',
          clearError: true,
        );
        _startResendCooldown();
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, error: failure);
        return false;
      },
    );
  }

  Future<bool> verifyOtp([String? rawOtp]) async {
    final phoneE164 = state.normalizedPhone;
    if (phoneE164 == null) {
      state = state.copyWith(
        step: PhoneOtpStep.phoneEntry,
        error: const ValidationFailure(
          message: 'Please enter your phone number first.',
        ),
      );
      return false;
    }

    final otpInput = rawOtp ?? state.otpInput;
    final otpValidation = PhoneNumberValidator.validateOtp(otpInput);
    if (otpValidation.isFailure) {
      state = state.copyWith(
        otpInput: otpInput,
        error: otpValidation.failureOrNull,
      );
      return false;
    }

    state = state.copyWith(
      otpInput: otpValidation.getOrThrow(),
      isLoading: true,
      clearError: true,
    );

    final result = await _repository.verifyPhoneOtp(
      phoneE164: phoneE164,
      otp: otpValidation.getOrThrow(),
      timeout: requestTimeout,
    );

    if (!mounted) return false;

    return result.fold(
      onSuccess: (session) {
        _cancelResendTimer();
        state = state.copyWith(
          step: PhoneOtpStep.authenticated,
          isLoading: false,
          resendSecondsRemaining: 0,
          session: session,
          clearError: true,
        );
        _authNavNotifier.setAuthenticated();
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, error: failure);
        return false;
      },
    );
  }

  Future<bool> resendOtp() async {
    if (!state.canResend) return false;
    final phoneE164 = state.normalizedPhone!;

    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.sendPhoneOtp(
      phoneE164: phoneE164,
      timeout: requestTimeout,
    );

    if (!mounted) return false;

    return result.fold(
      onSuccess: (_) {
        state = state.copyWith(
          isLoading: false,
          resendCount: state.resendCount + 1,
          clearError: true,
        );
        _startResendCooldown();
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, error: failure);
        return false;
      },
    );
  }

  Future<bool> retryLastAction() {
    if (state.step == PhoneOtpStep.otpEntry) {
      return verifyOtp();
    }
    return submitPhone();
  }

  void editPhoneNumber() {
    _cancelResendTimer();
    state = state.copyWith(
      step: PhoneOtpStep.phoneEntry,
      otpInput: '',
      resendSecondsRemaining: 0,
      wasGoogleCancelled: false,
      clearError: true,
    );
  }

  Future<bool> signInWithGoogle() async {
    if (state.isAnyLoading) return false;
    state = state.copyWith(
      isGoogleLoading: true,
      wasGoogleCancelled: false,
      clearError: true,
    );

    final result = await _repository.signInWithGoogle();
    if (!mounted) return false;

    return result.fold(
      onSuccess: (outcome) {
        if (outcome.isCancelled || outcome.session == null) {
          state = state.copyWith(
            isGoogleLoading: false,
            wasGoogleCancelled: true,
            clearError: true,
          );
          return false;
        }
        _cancelResendTimer();
        state = state.copyWith(
          step: PhoneOtpStep.authenticated,
          isGoogleLoading: false,
          wasGoogleCancelled: false,
          session: outcome.session,
          clearError: true,
        );
        _authNavNotifier.setAuthenticated();
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(
          isGoogleLoading: false,
          wasGoogleCancelled: false,
          error: failure,
        );
        return false;
      },
    );
  }

  Future<bool> logout() async {
    _cancelResendTimer();
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.signOut();
    if (!mounted) return false;

    return result.fold(
      onSuccess: (_) {
        state = const PhoneOtpState();
        _authNavNotifier.setUnauthenticated();
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, error: failure);
        return false;
      },
    );
  }

  void _startResendCooldown() {
    _cancelResendTimer();
    if (resendCooldownSeconds <= 0) {
      state = state.copyWith(resendSecondsRemaining: 0);
      return;
    }
    state = state.copyWith(resendSecondsRemaining: resendCooldownSeconds);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final next = state.resendSecondsRemaining - 1;
      if (next <= 0) {
        timer.cancel();
        state = state.copyWith(resendSecondsRemaining: 0);
      } else {
        state = state.copyWith(resendSecondsRemaining: next);
      }
    });
  }

  void _cancelResendTimer() {
    _resendTimer?.cancel();
    _resendTimer = null;
  }

  @override
  void dispose() {
    _cancelResendTimer();
    super.dispose();
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final gateway = ref.watch(supabaseAuthGatewayProvider);
  return SupabaseAuthRepository(gateway);
});

final phoneOtpControllerProvider =
    StateNotifierProvider<PhoneOtpController, PhoneOtpState>((ref) {
      final repository = ref.watch(authRepositoryProvider);
      final authNavNotifier = ref.read(authNavNotifierProvider);
      return PhoneOtpController(
        repository: repository,
        authNavNotifier: authNavNotifier,
      );
    });
