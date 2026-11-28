import 'package:fitkarma/app/fitkarma_app.dart';
import 'package:fitkarma/core/config/app_config.dart';
import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/core/routing/app_router.dart';
import 'package:fitkarma/core/routing/app_routes.dart';
import 'package:fitkarma/core/routing/auth_nav_state.dart';
import 'package:fitkarma/core/supabase/supabase_auth_gateway.dart';
import 'package:fitkarma/features/auth/presentation/otp_verification_screen.dart';
import 'package:fitkarma/features/auth/presentation/phone_entry_screen.dart';
import 'package:fitkarma/features/auth/presentation/phone_otp_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const testConfig = AppConfig(
    environment: AppEnvironment.development,
    supabaseUrl: 'https://placeholder.supabase.co',
    supabaseAnonKey: 'placeholder-anon-key',
  );

  group('Google Sign-In Integration Flow (Mocked Auth Boundary)', () {
    testWidgets(
      'handles cancellation, provider error, session establishment, logout, and no duplicate user records',
      (tester) async {
        final gateway = MockSupabaseAuthGateway(
          googleMockEmail: 'asha@fitkarma.in',
        );
        addTearDown(gateway.dispose);
        final navNotifier = AuthNavNotifier(gateway: gateway);

        final router = createRouter(
          authNotifier: navNotifier,
          initialLocation: AppRoutes.login,
          loginBuilder: (_) => const PhoneEntryScreen(),
          otpBuilder: (_) => const OtpVerificationScreen(),
        );

        late ProviderContainer container;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appConfigProvider.overrideWithValue(testConfig),
              supabaseAuthGatewayProvider.overrideWithValue(gateway),
              authNavNotifierProvider.overrideWith((ref) => navNotifier),
              appRouterProvider.overrideWithValue(router),
            ],
            child: Consumer(
              builder: (context, ref, _) {
                container = ProviderScope.containerOf(context);
                return const FitKarmaApp();
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. User cancellation: shows gentle notice, no error panel, stays unauthenticated
        gateway.simulateGoogleCancel = true;
        await tester.ensureVisible(
          find.byKey(const Key('google_sign_in_button')),
        );
        await tester.tap(find.byKey(const Key('google_sign_in_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('google_cancelled_notice')), findsOneWidget);
        expect(find.byKey(const Key('phone_entry_error')), findsNothing);
        expect(navNotifier.isAuthenticated, isFalse);

        // 2. Provider error: shows AppErrorPanel with FK-6001, stays unauthenticated
        gateway.nextGoogleFailure = const ThirdPartyFailure(
          message: 'Google authentication provider is temporarily unavailable.',
        );
        await tester.ensureVisible(
          find.byKey(const Key('google_sign_in_button')),
        );
        await tester.tap(find.byKey(const Key('google_sign_in_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('phone_entry_error')), findsOneWidget);
        expect(find.text(FailureCodes.externalUnavailable), findsOneWidget);
        expect(navNotifier.isAuthenticated, isFalse);

        // 3. Successful Google Sign-In establishes session and navigates to Dashboard
        await tester.ensureVisible(
          find.byKey(const Key('google_sign_in_button')),
        );
        await tester.tap(find.byKey(const Key('google_sign_in_button')));
        await tester.pumpAndSettle();

        expect(navNotifier.isAuthenticated, isTrue);
        final firstUserId = gateway.currentUserId;
        expect(firstUserId, isNotNull);
        expect(find.text('Dashboard (DIP)'), findsOneWidget);

        // 4. Logout clears session and redirects to Onboarding
        final loggedOut = await container
            .read(phoneOtpControllerProvider.notifier)
            .logout();
        await tester.pumpAndSettle();

        expect(loggedOut, isTrue);
        expect(navNotifier.isAuthenticated, isFalse);
        expect(gateway.currentUserId, isNull);
        expect(find.text('Onboarding'), findsOneWidget);

        // 5. Re-signing in with same Google account reuses the exact same userId (no duplicate)
        router.go(AppRoutes.login);
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('google_sign_in_button')),
        );
        await tester.tap(find.byKey(const Key('google_sign_in_button')));
        await tester.pumpAndSettle();

        expect(navNotifier.isAuthenticated, isTrue);
        expect(gateway.currentUserId, firstUserId);
        expect(find.text('Dashboard (DIP)'), findsOneWidget);
      },
    );
  });
}
