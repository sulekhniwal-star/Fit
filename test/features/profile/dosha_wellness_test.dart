import 'package:fitkarma/app/fitkarma_app.dart';
import 'package:fitkarma/core/config/app_config.dart';
import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/core/routing/app_router.dart';
import 'package:fitkarma/core/routing/app_routes.dart';
import 'package:fitkarma/core/routing/auth_nav_state.dart';
import 'package:fitkarma/core/supabase/supabase_auth_gateway.dart';
import 'package:fitkarma/core/supabase/supabase_service_boundary.dart';
import 'package:fitkarma/features/profile/data/local_first_profile_repository.dart';
import 'package:fitkarma/features/profile/data/local_first_wellness_repository.dart';
import 'package:fitkarma/features/profile/data/profile_local_store.dart';
import 'package:fitkarma/features/profile/domain/user_profile.dart';
import 'package:fitkarma/features/profile/domain/wellness/dosha_models.dart';
import 'package:fitkarma/features/profile/domain/wellness/dosha_wellness_service.dart';
import 'package:fitkarma/features/profile/presentation/profile_providers.dart';
import 'package:fitkarma/features/profile/presentation/wellness/dosha_wellness_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const service = DoshaWellnessService();

  group('DoshaWellnessService Deterministic Scoring Rules (ADR-025)', () {
    test('questionnaire covers all 7 classical Prakriti dimensions', () {
      expect(DoshaWellnessService.questions.length, 7);
      final dims = DoshaWellnessService.questions.map((q) => q.dimension).toSet();
      expect(dims, PrakritiDimension.values.toSet());
    });

    test('rejects empty answers with FK-2001 ValidationFailure', () {
      final res = service.calculateScore(const {});
      expect(res.isFailure, isTrue);
      expect(res.failureOrNull, isA<ValidationFailure>());
    });

    test('assigns single dominant constitution when top exceeds runner-up by > 15%', () {
      // 5 Vata, 1 Pitta, 1 Kapha -> 71.4% vs 14.3%
      final res = service.calculateScore({
        PrakritiDimension.physicalFrame: DoshaType.vata,
        PrakritiDimension.skinAndTemperature: DoshaType.vata,
        PrakritiDimension.appetiteAndDigestion: DoshaType.vata,
        PrakritiDimension.physicalEnergy: DoshaType.vata,
        PrakritiDimension.sleepPattern: DoshaType.vata,
        PrakritiDimension.stressResponse: DoshaType.pitta,
        PrakritiDimension.climateAffinity: DoshaType.kapha,
      });

      final score = res.getOrThrow();
      expect(score.constitution, DoshaConstitution.vataDominant);
      expect(score.primaryDosha, DoshaType.vata);
      expect(score.secondaryDosha, isNull);
    });

    test('assigns dual-dosha constitution and applies classical tie-breaking (Vata -> Pitta -> Kapha)', () {
      // 3 Vata, 3 Pitta, 1 Kapha -> gap 0% <= 15%, range 28.6% > 15%
      final vataPitta = service.calculateScore({
        PrakritiDimension.physicalFrame: DoshaType.vata,
        PrakritiDimension.skinAndTemperature: DoshaType.vata,
        PrakritiDimension.appetiteAndDigestion: DoshaType.vata,
        PrakritiDimension.physicalEnergy: DoshaType.pitta,
        PrakritiDimension.sleepPattern: DoshaType.pitta,
        PrakritiDimension.stressResponse: DoshaType.pitta,
        PrakritiDimension.climateAffinity: DoshaType.kapha,
      }).getOrThrow();

      expect(vataPitta.constitution, DoshaConstitution.vataPitta);
      expect(vataPitta.primaryDosha, DoshaType.vata);
      expect(vataPitta.secondaryDosha, DoshaType.pitta);

      // 1 Vata, 3 Pitta, 3 Kapha -> Pitta beats Kapha on tie-break
      final pittaKapha = service.calculateScore({
        PrakritiDimension.physicalFrame: DoshaType.vata,
        PrakritiDimension.skinAndTemperature: DoshaType.pitta,
        PrakritiDimension.appetiteAndDigestion: DoshaType.pitta,
        PrakritiDimension.physicalEnergy: DoshaType.pitta,
        PrakritiDimension.sleepPattern: DoshaType.kapha,
        PrakritiDimension.stressResponse: DoshaType.kapha,
        PrakritiDimension.climateAffinity: DoshaType.kapha,
      }).getOrThrow();

      expect(pittaKapha.constitution, DoshaConstitution.pittaKapha);
      expect(pittaKapha.primaryDosha, DoshaType.pitta);
      expect(pittaKapha.secondaryDosha, DoshaType.kapha);
    });

    test('assigns tridoshic equilibrium when range <= 15%', () {
      // 3 Vata (42.9%), 2 Pitta (28.6%), 2 Kapha (28.6%) -> range 14.3% <= 15%
      final score = service.calculateScore({
        PrakritiDimension.physicalFrame: DoshaType.vata,
        PrakritiDimension.skinAndTemperature: DoshaType.vata,
        PrakritiDimension.appetiteAndDigestion: DoshaType.vata,
        PrakritiDimension.physicalEnergy: DoshaType.pitta,
        PrakritiDimension.sleepPattern: DoshaType.pitta,
        PrakritiDimension.stressResponse: DoshaType.kapha,
        PrakritiDimension.climateAffinity: DoshaType.kapha,
      }).getOrThrow();

      expect(score.constitution, DoshaConstitution.tridoshic);
    });

    test('recommendations never carry medical claims', () {
      for (final c in DoshaConstitution.values) {
        final recs = service.recommendationsFor(c);
        expect(recs, isNotEmpty);
        for (final r in recs) {
          expect(r.isMedicalClaim, isFalse);
        }
      }
    });
  });

  group('LocalFirstWellnessRepository & Layer Decoupling', () {
    test('stores answers/profile, syncs UserProfile.doshaPreference, and supports skip/reset without altering biometrics', () async {
      final localStore = InMemoryProfileLocalStore();
      final profileRepo = LocalFirstProfileRepository(
        localStore: localStore,
        remoteBoundary: MockSupabaseServiceBoundary(),
      );
      final wellnessRepo = LocalFirstWellnessRepository(
        profileRepository: profileRepo,
      );
      addTearDown(wellnessRepo.dispose);

      const userId = 'user-dosha-1';
      await profileRepo.saveProfile(
        UserProfile(
          userId: userId,
          ageYears: 30,
          sex: BiologicalSex.male,
          heightCm: 175.0,
          weightKg: 72.0,
          goals: const [FitnessGoal.muscleGain],
          activityLevel: ActivityLevel.moderatelyActive,
          updatedAt: DateTime.utc(2026, 11, 28),
        ),
      );

      final watched = <WellnessProfile?>[];
      final sub = wellnessRepo.watchWellnessProfile(userId).listen(watched.add);
      addTearDown(sub.cancel);

      // 1. Evaluate & save Pitta dominant
      final built = service.evaluateAndBuildProfile(
        userId: userId,
        answers: {
          for (final d in PrakritiDimension.values) d: DoshaType.pitta,
        },
      ).getOrThrow();
      await wellnessRepo.saveWellnessProfile(built);
      await Future<void>.delayed(Duration.zero);

      final userAfterSave = (await profileRepo.getProfile(userId)).getOrThrow()!;
      expect(userAfterSave.doshaPreference, DoshaPreference.pitta);
      // Clinical biometrics remain 100% invariant
      expect(userAfterSave.ageYears, 30);
      expect(userAfterSave.heightCm, 175.0);
      expect(userAfterSave.weightKg, 72.0);

      // 2. Skip clears doshaPreference
      await wellnessRepo.skipAssessment(userId);
      await Future<void>.delayed(Duration.zero);
      final skipped = (await wellnessRepo.getWellnessProfile(userId)).getOrThrow()!;
      expect(skipped.isSkipped, isTrue);
      expect(
        (await profileRepo.getProfile(userId)).getOrThrow()!.doshaPreference,
        isNull,
      );

      // 3. Reset removes wellness profile
      await wellnessRepo.resetWellnessProfile(userId);
      await Future<void>.delayed(Duration.zero);
      expect((await wellnessRepo.getWellnessProfile(userId)).getOrThrow(), isNull);
      expect(watched.last, isNull);
    });
  });

  group('DoshaWellnessScreen Widget Flow', () {
    testWidgets('displays disclaimer, supports skip -> revisit -> calculate -> reset', (tester) async {
      const testConfig = AppConfig(
        environment: AppEnvironment.development,
        supabaseUrl: 'https://placeholder.supabase.co',
        supabaseAnonKey: 'placeholder-anon-key',
      );
      final gateway = MockSupabaseAuthGateway(
        initialSession: const AuthSessionSnapshot(userId: 'user-ui-1'),
      );
      addTearDown(gateway.dispose);
      final navNotifier = AuthNavNotifier(gateway: gateway);
      final router = createRouter(
        authNotifier: navNotifier,
        initialLocation: AppRoutes.wellnessDosha,
        doshaWellnessBuilder: (_) => const DoshaWellnessScreen(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appConfigProvider.overrideWithValue(testConfig),
            supabaseAuthGatewayProvider.overrideWithValue(gateway),
            authNavNotifierProvider.overrideWith((ref) => navNotifier),
            profileLocalStoreProvider.overrideWithValue(
              InMemoryProfileLocalStore(),
            ),
            appRouterProvider.overrideWithValue(router),
          ],
          child: const FitKarmaApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Disclaimer visible
      expect(find.byKey(const Key('dosha_disclaimer_card')), findsOneWidget);
      expect(
        find.textContaining('NOT clinical diagnoses, medical treatments'),
        findsOneWidget,
      );

      // Skip and revisit
      await tester.ensureVisible(find.byKey(const Key('dosha_skip_button')));
      await tester.tap(find.byKey(const Key('dosha_skip_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dosha_skipped_card')), findsOneWidget);

      await tester.tap(find.byKey(const Key('dosha_revisit_button')));
      await tester.pumpAndSettle();

      // Answer all 7 questions as Kapha and save
      for (final dim in PrakritiDimension.values) {
        final opt = find.byKey(Key('dosha_q_${dim.name}_kapha'));
        await tester.ensureVisible(opt);
        await tester.tap(opt);
      }
      await tester.ensureVisible(find.byKey(const Key('dosha_save_button')));
      await tester.tap(find.byKey(const Key('dosha_save_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('dosha_result_card')), findsOneWidget);
      expect(find.text('Kapha Dominant'), findsOneWidget);

      // Reset back to questionnaire
      await tester.ensureVisible(find.byKey(const Key('dosha_reset_button')));
      await tester.tap(find.byKey(const Key('dosha_reset_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dosha_save_button')), findsOneWidget);
    });
  });
}
