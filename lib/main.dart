import 'package:fitkarma/app/bootstrap.dart';
import 'package:fitkarma/app/fitkarma_app.dart';
import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/core/providers/app_state_observer.dart';
import 'package:fitkarma/core/routing/app_router.dart';
import 'package:fitkarma/features/auth/presentation/otp_verification_screen.dart';
import 'package:fitkarma/features/auth/presentation/phone_entry_screen.dart';
import 'package:fitkarma/features/health_tracking/presentation/body_measurements/body_measurement_screen.dart';
import 'package:fitkarma/features/health_tracking/presentation/habits/habit_tracking_screen.dart';
import 'package:fitkarma/features/health_tracking/presentation/medications/medication_tracking_screen.dart';
import 'package:fitkarma/features/health_tracking/presentation/vitals/vitals_tracking_screen.dart';
import 'package:fitkarma/features/health_tracking/presentation/mood/mood_tracking_screen.dart';
import 'package:fitkarma/features/health_tracking/presentation/sleep/sleep_tracking_screen.dart';
import 'package:fitkarma/features/health_tracking/presentation/water/water_tracking_screen.dart';
import 'package:fitkarma/features/health_tracking/presentation/steps/step_tracking_screen.dart';
import 'package:fitkarma/features/health_tracking/presentation/weight/weight_tracking_screen.dart';
import 'package:fitkarma/features/profile/presentation/onboarding/onboarding_flow_screen.dart';
import 'package:fitkarma/features/profile/presentation/wellness/dosha_wellness_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

void main() async {
  final boot = await bootstrap();

  runApp(
    ProviderScope(
      observers: const [AppProviderObserver()],
      overrides: [
        appConfigProvider.overrideWithValue(boot.config),
        supabaseConfigProvider.overrideWithValue(boot.supabase.config),
        supabaseAuthGatewayProvider.overrideWithValue(boot.supabase.auth),
        supabaseServiceBoundaryProvider.overrideWithValue(
          boot.supabase.service,
        ),
        onboardingScreenBuilderProvider.overrideWithValue(
          (_) => const OnboardingFlowScreen(),
        ),
        loginScreenBuilderProvider.overrideWithValue(
          (_) => const PhoneEntryScreen(),
        ),
        otpScreenBuilderProvider.overrideWithValue(
          (_) => const OtpVerificationScreen(),
        ),
        doshaWellnessScreenBuilderProvider.overrideWithValue(
          (_) => const DoshaWellnessScreen(),
        ),
        weightScreenBuilderProvider.overrideWithValue(
          (_) => const WeightTrackingScreen(),
        ),
        stepsScreenBuilderProvider.overrideWithValue(
          (_) => const StepTrackingScreen(),
        ),
        sleepScreenBuilderProvider.overrideWithValue(
          (_) => const SleepTrackingScreen(),
        ),
        moodScreenBuilderProvider.overrideWithValue(
          (_) => const MoodTrackingScreen(),
        ),
        waterScreenBuilderProvider.overrideWithValue(
          (_) => const WaterTrackingScreen(),
        ),
        medicationsScreenBuilderProvider.overrideWithValue(
          (_) => const MedicationTrackingScreen(),
        ),
        bodyMeasurementsScreenBuilderProvider.overrideWithValue(
          (_) => const BodyMeasurementScreen(),
        ),
        habitsScreenBuilderProvider.overrideWithValue(
          (_) => const HabitTrackingScreen(),
        ),
        vitalsScreenBuilderProvider.overrideWithValue(
          (_) => const VitalsTrackingScreen(),
        ),
      ],
      child: const FitKarmaApp(),
    ),
  );
}
