import 'package:fitkarma/app/fitkarma_app.dart';
import 'package:fitkarma/core/config/app_config.dart';
import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/core/routing/app_router.dart';
import 'package:fitkarma/core/routing/app_routes.dart';
import 'package:fitkarma/core/routing/auth_nav_state.dart';
import 'package:fitkarma/core/supabase/supabase_auth_gateway.dart';
import 'package:fitkarma/features/auth/data/supabase_auth_repository.dart';
import 'package:fitkarma/features/auth/domain/phone_number_validator.dart';
import 'package:fitkarma/features/auth/presentation/otp_verification_screen.dart';
import 'package:fitkarma/features/auth/presentation/phone_entry_screen.dart';
import 'package:fitkarma/features/auth/presentation/phone_otp_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _SlowAuthGateway extends MockSupabaseAuthGateway {
  final Duration delay;

  _SlowAuthGateway(this.delay);

  @override
  Future<Result<void>> signInWithPhoneOtp({required String phoneE164}) async {
    await Future<void>.delayed(delay);
    return super.signInWithPhoneOtp(phoneE164: phoneE164);
  }

  @override
  Future<Result<AuthSessionSnapshot>> verifyPhoneOtp({
    required String phoneE164,
    required String token,
  }) async {
    await Future<void>.delayed(delay);
    return super.verifyPhoneOtp(phoneE164: phoneE164, token: token);
  }
}

void main() {
  const testConfig = AppConfig(
    environment: AppEnvironment.development,
    supabaseUrl: 'https://placeholder.supabase.co',
    supabaseAnonKey: 'placeholder-anon-key',
  );

  group('PhoneNumberValidator', () {
    test('normalizes 10-digit Indian numbers and E.164 numbers', () {
      expect(
        PhoneNumberValidator.normalizePhone('9876543210').getOrThrow(),
        '+919876543210',
      );
      expect(
        PhoneNumberValidator.normalizePhone('91 98765-43210').getOrThrow(),
        '+919876543210',
      );
      expect(
        PhoneNumberValidator.normalizePhone('+14155552671').getOrThrow(),
        '+14155552671',
      );
    });

    test('rejects invalid phone numbers and non-6-digit OTPs with FK-2001', () {
      final badPhone = PhoneNumberValidator.normalizePhone('12345');
      expect(badPhone.isFailure, isTrue);
      expect(badPhone.failureOrNull, isA<ValidationFailure>());

      final badOtp = PhoneNumberValidator.validateOtp('12ab');
      expect(badOtp.isFailure, isTrue);
      expect(badOtp.failureOrNull, isA<ValidationFailure>());

      expect(PhoneNumberValidator.validateOtp('123456').getOrThrow(), '123456');
    });
  });

  group('SupabaseAuthRepository & PhoneOtpController', () {
    test('maps request timeout to retryable NetworkFailure (FK-6001)', () async {
      final slowGateway = _SlowAuthGateway(const Duration(milliseconds: 80));
      addTearDown(slowGateway.dispose);
      final repo = SupabaseAuthRepository(slowGateway);

      final sendRes = await repo.sendPhoneOtp(
        phoneE164: '+919876543210',
        timeout: const Duration(milliseconds: 10),
      );
      expect(sendRes.isFailure, isTrue);
      expect(sendRes.failureOrNull, isA<NetworkFailure>());
      expect(sendRes.failureOrNull!.retryable, isTrue);

      final verifyRes = await repo.verifyPhoneOtp(
        phoneE164: '+919876543210',
        otp: '123456',
        timeout: const Duration(milliseconds: 10),
      );
      expect(verifyRes.isFailure, isTrue);
      expect(verifyRes.failureOrNull, isA<NetworkFailure>());
    });

    test('handles resend cooldown, invalid OTP, and retry flow', () async {
      final gateway = MockSupabaseAuthGateway();
      addTearDown(gateway.dispose);
      final repo = SupabaseAuthRepository(gateway);
      final navNotifier = AuthNavNotifier(gateway: gateway);
      addTearDown(navNotifier.dispose);

      final controller = PhoneOtpController(
        repository: repo,
        authNavNotifier: navNotifier,
        resendCooldownSeconds: 2,
      );
      addTearDown(controller.dispose);

      // 1. Timeout/network error on phone submit -> retry succeeds
      gateway.nextSendOtpFailure = const NetworkFailure();
      expect(await controller.submitPhone('9876543210'), isFalse);
      expect(controller.state.error, isA<NetworkFailure>());
      expect(controller.state.step, PhoneOtpStep.phoneEntry);

      expect(await controller.retryLastAction(), isTrue);
      expect(controller.state.step, PhoneOtpStep.otpEntry);
      expect(controller.state.normalizedPhone, '+919876543210');
      expect(controller.state.canResend, isFalse);

      // 2. Resend blocked during cooldown, allowed after cooldown
      expect(await controller.resendOtp(), isFalse);
      await Future<void>.delayed(const Duration(milliseconds: 2200));
      expect(controller.state.canResend, isTrue);
      expect(await controller.resendOtp(), isTrue);
      expect(controller.state.resendCount, 1);

      // 3. Invalid OTP sets AuthFailure without authenticating
      expect(await controller.verifyOtp('000000'), isFalse);
      expect(controller.state.error, isA<AuthFailure>());
      expect(navNotifier.isAuthenticated, isFalse);

      // 4. Valid OTP authenticates and persists session
      expect(await controller.verifyOtp('123456'), isTrue);
      expect(controller.state.step, PhoneOtpStep.authenticated);
      expect(navNotifier.isAuthenticated, isTrue);
      expect(gateway.currentUserId, isNotNull);
    });

    test('restores authenticated session persistence on startup', () async {
      final gateway = MockSupabaseAuthGateway(
        initialSession: const AuthSessionSnapshot(
          userId: 'persisted-user-1',
          phone: '+919876543210',
        ),
        initialAccessToken: 'persisted-jwt',
      );
      addTearDown(gateway.dispose);

      final navNotifier = AuthNavNotifier(gateway: gateway);
      addTearDown(navNotifier.dispose);
      expect(navNotifier.isAuthenticated, isTrue);

      await gateway.signOut();
      await Future<void>.delayed(Duration.zero);
      expect(navNotifier.isAuthenticated, isFalse);
    });
  });

  group('Phone OTP Widget & Integration Flow', () {
    testWidgets(
      'full Phone Entry -> invalid OTP -> retryable error -> valid OTP -> Dashboard flow (no Google Sign-In)',
      (tester) async {
        final gateway = MockSupabaseAuthGateway();
        addTearDown(gateway.dispose);
        final navNotifier = AuthNavNotifier(gateway: gateway);

        final router = createRouter(
          authNotifier: navNotifier,
          initialLocation: AppRoutes.login,
          loginBuilder: (_) => const PhoneEntryScreen(),
          otpBuilder: (_) => const OtpVerificationScreen(),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appConfigProvider.overrideWithValue(testConfig),
              supabaseAuthGatewayProvider.overrideWithValue(gateway),
              authNavNotifierProvider.overrideWith((ref) => navNotifier),
              appRouterProvider.overrideWithValue(router),
            ],
            child: const FitKarmaApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Phone entry screen visible with Google Sign-In option
        expect(find.byKey(const Key('phone_entry_input')), findsOneWidget);
        expect(find.byKey(const Key('google_sign_in_button')), findsOneWidget);

        // Invalid phone shows validation error
        await tester.enterText(
          find.byKey(const Key('phone_entry_input')),
          '123',
        );
        await tester.tap(find.byKey(const Key('phone_entry_submit')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('phone_entry_error')), findsOneWidget);

        // Valid phone navigates to OTP screen
        await tester.enterText(
          find.byKey(const Key('phone_entry_input')),
          '9876543210',
        );
        await tester.tap(find.byKey(const Key('phone_entry_submit')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('otp_code_input')), findsOneWidget);
        expect(find.text('+919876543210'), findsOneWidget);

        // Simulated timeout shows retryable error panel with Try Again button
        gateway.nextVerifyOtpFailure = const NetworkFailure();
        await tester.enterText(
          find.byKey(const Key('otp_code_input')),
          '123456',
        );
        await tester.tap(find.byKey(const Key('otp_verify_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('otp_error_panel')), findsOneWidget);
        expect(find.text('Try Again'), findsOneWidget);

        // Tap Try Again -> succeeds and redirects to Dashboard
        await tester.tap(find.text('Try Again'));
        await tester.pumpAndSettle();

        expect(navNotifier.isAuthenticated, isTrue);
        expect(find.text('Dashboard (DIP)'), findsOneWidget);
      },
    );

    testWidgets(
      'persisted authenticated session redirects directly to Dashboard on boot',
      (tester) async {
        final gateway = MockSupabaseAuthGateway(
          initialSession: const AuthSessionSnapshot(
            userId: 'persisted-user-99',
            phone: '+919876543210',
          ),
        );
        addTearDown(gateway.dispose);
        final navNotifier = AuthNavNotifier(gateway: gateway);

        final router = createRouter(
          authNotifier: navNotifier,
          initialLocation: AppRoutes.login,
          loginBuilder: (_) => const PhoneEntryScreen(),
          otpBuilder: (_) => const OtpVerificationScreen(),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appConfigProvider.overrideWithValue(testConfig),
              supabaseAuthGatewayProvider.overrideWithValue(gateway),
              authNavNotifierProvider.overrideWith((ref) => navNotifier),
              appRouterProvider.overrideWithValue(router),
            ],
            child: const FitKarmaApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Dashboard (DIP)'), findsOneWidget);
      },
    );
  });
}
