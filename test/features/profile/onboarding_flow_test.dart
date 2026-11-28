import 'package:fitkarma/app/fitkarma_app.dart';
import 'package:fitkarma/core/config/app_config.dart';
import 'package:fitkarma/core/localization/app_language.dart';
import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/core/routing/app_router.dart';
import 'package:fitkarma/core/routing/app_routes.dart';
import 'package:fitkarma/core/routing/auth_nav_state.dart';
import 'package:fitkarma/core/supabase/supabase_auth_gateway.dart';
import 'package:fitkarma/features/profile/data/profile_local_store.dart';
import 'package:fitkarma/features/profile/domain/onboarding_permissions.dart';
import 'package:fitkarma/features/profile/domain/user_profile.dart';
import 'package:fitkarma/features/profile/presentation/onboarding/onboarding_flow_screen.dart';
import 'package:fitkarma/features/profile/presentation/profile_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const testConfig = AppConfig(
    environment: AppEnvironment.development,
    supabaseUrl: 'https://placeholder.supabase.co',
    supabaseAnonKey: 'placeholder-anon-key',
  );

  Future<void> tapNext(WidgetTester tester) async {
    final nextBtn = find.byKey(const Key('onboarding_next_button'));
    await tester.ensureVisible(nextBtn);
    await tester.tap(nextBtn);
    await tester.pumpAndSettle();
  }

  group('Onboarding End-to-End Flow', () {
    testWidgets(
      'completes all 10 steps with validation gates, persists UserProfile, and reaches Dashboard',
      (tester) async {
        final gateway = MockSupabaseAuthGateway();
        addTearDown(gateway.dispose);
        final localStore = InMemoryProfileLocalStore();
        final navNotifier = AuthNavNotifier(gateway: gateway);
        final permissions = MockOnboardingPermissionsGateway();

        final router = createRouter(
          authNotifier: navNotifier,
          initialLocation: AppRoutes.onboarding,
          onboardingBuilder: (_) => const OnboardingFlowScreen(),
        );

        late ProviderContainer container;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appConfigProvider.overrideWithValue(testConfig),
              supabaseAuthGatewayProvider.overrideWithValue(gateway),
              authNavNotifierProvider.overrideWith((ref) => navNotifier),
              profileLocalStoreProvider.overrideWithValue(localStore),
              onboardingPermissionsGatewayProvider.overrideWithValue(
                permissions,
              ),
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

        // 1. Welcome step: non-medical lifestyle framing
        expect(find.text('Step 1 of 10'), findsOneWidget);
        expect(
          find.textContaining('not medical diagnosis or treatment'),
          findsOneWidget,
        );
        await tapNext(tester);

        // 2. Language selection
        expect(find.text('Step 2 of 10'), findsOneWidget);
        await tester.ensureVisible(find.byKey(const Key('lang_option_hi')));
        await tester.tap(find.byKey(const Key('lang_option_hi')));
        await tester.pumpAndSettle();
        expect(container.read(appLanguageProvider), AppLanguage.hindi);
        await tapNext(tester);

        // 3. Account setup
        expect(find.text('Step 3 of 10'), findsOneWidget);
        await tester.enterText(
          find.byKey(const Key('onboarding_display_name_input')),
          'Asha',
        );
        expect(
          find.byKey(const Key('onboarding_go_to_login_button')),
          findsOneWidget,
        );
        await tapNext(tester);

        // 4. Basic profile (test validation gate then valid entry)
        expect(find.text('Step 4 of 10'), findsOneWidget);
        await tester.enterText(
          find.byKey(const Key('onboarding_age_input')),
          '10',
        );
        await tapNext(tester);
        expect(find.byKey(const Key('onboarding_error_panel')), findsOneWidget);
        expect(find.text('Step 4 of 10'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('onboarding_age_input')),
          '29',
        );
        await tester.ensureVisible(find.byKey(const Key('sex_chip_female')));
        await tester.tap(find.byKey(const Key('sex_chip_female')));
        await tester.enterText(
          find.byKey(const Key('onboarding_height_input')),
          '162',
        );
        await tester.enterText(
          find.byKey(const Key('onboarding_weight_input')),
          '58',
        );
        await tapNext(tester);

        // 5. Fitness goals
        expect(find.text('Step 5 of 10'), findsOneWidget);
        await tester.tap(find.byKey(const Key('goal_chip_fatLoss')));
        await tester.pumpAndSettle();
        await tapNext(tester);

        // 6. Dietary identity & preferences
        expect(find.text('Step 6 of 10'), findsOneWidget);
        await tester.tap(find.byKey(const Key('diet_chip_jain')));
        await tester.ensureVisible(
          find.byKey(const Key('onboarding_fasting_switch')),
        );
        await tester.tap(find.byKey(const Key('onboarding_fasting_switch')));
        await tester.enterText(
          find.byKey(const Key('onboarding_allergies_input')),
          'peanut',
        );
        await tapNext(tester);

        // 7. Activity baseline
        expect(find.text('Step 7 of 10'), findsOneWidget);
        await tester.ensureVisible(
          find.byKey(const Key('activity_option_veryActive')),
        );
        await tester.tap(find.byKey(const Key('activity_option_veryActive')));
        await tester.pumpAndSettle();
        await tapNext(tester);

        // 8. Consent & privacy (blocked until accepted)
        expect(find.text('Step 8 of 10'), findsOneWidget);
        await tapNext(tester);
        expect(find.byKey(const Key('onboarding_error_panel')), findsOneWidget);
        expect(find.text('Step 8 of 10'), findsOneWidget);

        await tester.tap(find.byKey(const Key('onboarding_consent_checkbox')));
        await tester.pumpAndSettle();
        await tapNext(tester);

        // 9. Notification & Health permissions
        expect(find.text('Step 9 of 10'), findsOneWidget);
        await tester.tap(
          find.byKey(const Key('onboarding_request_notifications_button')),
        );
        await tester.tap(
          find.byKey(const Key('onboarding_request_health_button')),
        );
        await tester.pumpAndSettle();
        await tapNext(tester);

        // 10. Optional Ayurveda / Dosha personalization
        expect(find.text('Step 10 of 10'), findsOneWidget);
        await tester.tap(find.byKey(const Key('dosha_option_pitta')));
        await tester.pumpAndSettle();

        final completeBtn = find.byKey(const Key('onboarding_complete_button'));
        await tester.ensureVisible(completeBtn);
        await tester.tap(completeBtn);
        await tester.pumpAndSettle();

        // Reaches main app Dashboard
        expect(navNotifier.isAuthenticated, isTrue);
        expect(find.text('Dashboard (DIP)'), findsOneWidget);

        // Profile persisted with all onboarding selections
        final saved = await localStore.read('local-onboarding-user');
        expect(saved, isNotNull);
        expect(saved!.displayName, 'Asha');
        expect(saved.ageYears, 29);
        expect(saved.sex, BiologicalSex.female);
        expect(saved.heightCm, 162.0);
        expect(saved.weightKg, 58.0);
        expect(saved.goals.contains(FitnessGoal.fatLoss), isTrue);
        expect(saved.dietaryIdentity, DietaryIdentity.jain);
        expect(saved.nutritionPreferences.fastingEnabled, isTrue);
        expect(saved.nutritionPreferences.allergies, ['peanut']);
        expect(saved.activityLevel, ActivityLevel.veryActive);
        expect(saved.languageCode, 'hi');
        expect(saved.notificationPreferences.mealReminders, isTrue);
        expect(saved.healthSyncEnabled, isTrue);
        expect(saved.doshaPreference, DoshaPreference.pitta);
        expect(saved.consentAcceptedAt, isNotNull);
      },
    );

    testWidgets(
      'can skip optional Dosha step and still reach Dashboard',
      (tester) async {
        final gateway = MockSupabaseAuthGateway();
        addTearDown(gateway.dispose);
        final localStore = InMemoryProfileLocalStore();
        final navNotifier = AuthNavNotifier(gateway: gateway);

        final router = createRouter(
          authNotifier: navNotifier,
          initialLocation: AppRoutes.onboarding,
          onboardingBuilder: (_) => const OnboardingFlowScreen(),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appConfigProvider.overrideWithValue(testConfig),
              supabaseAuthGatewayProvider.overrideWithValue(gateway),
              authNavNotifierProvider.overrideWith((ref) => navNotifier),
              profileLocalStoreProvider.overrideWithValue(localStore),
              appRouterProvider.overrideWithValue(router),
            ],
            child: const FitKarmaApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Advance through steps 1..7 with defaults
        for (var i = 0; i < 7; i++) {
          await tapNext(tester);
        }

        // Step 8: accept consent
        await tester.tap(find.byKey(const Key('onboarding_consent_checkbox')));
        await tester.pumpAndSettle();
        await tapNext(tester);

        // Step 9: skip permissions -> Step 10
        await tapNext(tester);
        expect(find.text('Step 10 of 10'), findsOneWidget);

        // Skip Dosha
        final skipBtn = find.byKey(const Key('onboarding_skip_dosha_button'));
        await tester.ensureVisible(skipBtn);
        await tester.tap(skipBtn);
        await tester.pumpAndSettle();

        expect(navNotifier.isAuthenticated, isTrue);
        expect(find.text('Dashboard (DIP)'), findsOneWidget);

        final saved = await localStore.read('local-onboarding-user');
        expect(saved, isNotNull);
        expect(saved!.doshaPreference, isNull);
      },
    );
  });
}
