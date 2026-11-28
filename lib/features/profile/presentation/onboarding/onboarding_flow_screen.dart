import 'package:fitkarma/core/localization/app_language.dart';
import 'package:fitkarma/core/localization/app_strings.dart';
import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/core/routing/app_routes.dart';
import 'package:fitkarma/features/profile/domain/user_profile.dart';
import 'package:fitkarma/features/profile/presentation/onboarding/onboarding_controller.dart';
import 'package:fitkarma/shared/presentation/theme/app_colors.dart';
import 'package:fitkarma/shared/presentation/theme/app_spacing.dart';
import 'package:fitkarma/shared/presentation/theme/app_typography.dart';
import 'package:fitkarma/shared/presentation/widgets/app_error_panel.dart';
import 'package:fitkarma/shared/presentation/widgets/app_scaffold.dart';
import 'package:fitkarma/shared/presentation/widgets/app_text_field.dart';
import 'package:fitkarma/shared/presentation/widgets/app_top_bar.dart';
import 'package:fitkarma/shared/presentation/widgets/bento_card.dart';
import 'package:fitkarma/shared/presentation/widgets/primary_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Complete multi-step FitKarma onboarding flow covering welcome, language,
/// account setup, baseline profile, goals, diet, activity, DPDP consent,
/// permissions, and optional Ayurveda/Dosha wellness personalization.
class OnboardingFlowScreen extends ConsumerWidget {
  const OnboardingFlowScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final state = ref.watch(onboardingControllerProvider);
    final controller = ref.read(onboardingControllerProvider.notifier);
    final authGateway = ref.watch(supabaseAuthGatewayProvider);

    final progress = (state.stepIndex + 1) / state.totalSteps;
    final isLastStep = state.currentStep == OnboardingStep.dosha;

    return AppScaffold(
      appBar: AppTopBar(
        title: strings.appTitle,
        leading: state.stepIndex > 0
            ? IconButton(
                key: const Key('onboarding_back_button'),
                icon: const Icon(Icons.arrow_back_rounded),
                tooltip: strings.back,
                onPressed: state.isSubmitting ? null : controller.previousStep,
              )
            : null,
      ),
      body: Column(
        children: [
          LinearProgressIndicator(
            value: progress,
            backgroundColor: AppColors.surfaceElevated,
            color: AppColors.primary,
            minHeight: 4,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Step ${state.stepIndex + 1} of ${state.totalSteps}',
                    key: const Key('onboarding_step_indicator'),
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _buildStepBody(
                    context,
                    strings,
                    state,
                    controller,
                    authGateway.isAuthenticated,
                  ),
                  if (state.error != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    AppErrorPanel(
                      key: const Key('onboarding_error_panel'),
                      message: state.error!.message,
                      errorCode: state.error!.code,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  if (isLastStep) ...[
                    PrimaryButton(
                      key: const Key('onboarding_complete_button'),
                      label: strings.done,
                      isLoading: state.isSubmitting,
                      onPressed: () =>
                          controller.completeOnboarding(skipDosha: false),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Center(
                      child: TextButton(
                        key: const Key('onboarding_skip_dosha_button'),
                        onPressed: state.isSubmitting
                            ? null
                            : () =>
                                controller.completeOnboarding(skipDosha: true),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        child: const Text('Skip Dosha & Finish'),
                      ),
                    ),
                  ] else
                    PrimaryButton(
                      key: const Key('onboarding_next_button'),
                      label: strings.next,
                      isLoading: state.isSubmitting,
                      onPressed: controller.nextStep,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepBody(
    BuildContext context,
    AppStrings strings,
    OnboardingState state,
    OnboardingController controller,
    bool isAuthenticated,
  ) {
    switch (state.currentStep) {
      case OnboardingStep.welcome:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.welcomeTitle,
              style: AppTypography.displayMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              strings.welcomeSubtitle,
              style: AppTypography.bodyLarge.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            BentoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Everyday Indian Nutrition & Holistic Wellness',
                    style: AppTypography.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Track meals, movement, sleep, and habits offline-first. '
                    'FitKarma provides lifestyle and wellness guidance, not medical diagnosis or treatment.',
                    style: AppTypography.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        );

      case OnboardingStep.language:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Choose Your Language',
              style: AppTypography.displayMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'You can switch languages anytime in Settings.',
              style: AppTypography.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            RadioGroup<AppLanguage>(
              groupValue: state.language,
              onChanged: (v) {
                if (v != null) controller.selectLanguage(v);
              },
              child: Column(
                children: AppLanguage.values
                    .map(
                      (lang) => RadioListTile<AppLanguage>(
                        key: Key('lang_option_${lang.code}'),
                        title: Text(lang.nativeName),
                        subtitle: Text(lang.englishName),
                        value: lang,
                      ),
                    )
                    .toList(growable: false),
              ),
            ),
          ],
        );

      case OnboardingStep.accountSetup:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Account Setup',
              style: AppTypography.displayMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              isAuthenticated
                  ? 'Your FitKarma account is connected and ready.'
                  : 'Personalize your profile name or sign in with Phone OTP / Google.',
              style: AppTypography.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              key: const Key('onboarding_display_name_input'),
              label: 'Display Name (Optional)',
              hint: 'e.g., Asha',
              onChanged: controller.updateDisplayName,
            ),
            const SizedBox(height: AppSpacing.md),
            if (!isAuthenticated)
              OutlinedButton.icon(
                key: const Key('onboarding_go_to_login_button'),
                onPressed: () => context.go(AppRoutes.login),
                icon: const Icon(Icons.login_rounded),
                label: Text('${strings.login} (Phone OTP / Google)'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
              ),
          ],
        );

      case OnboardingStep.basicProfile:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Basic Profile',
              style: AppTypography.displayMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Age, sex (for calorie/BMR calculations), height, and weight stay encrypted on your device.',
              style: AppTypography.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              key: const Key('onboarding_age_input'),
              label: 'Age (years)',
              hint: state.ageText,
              keyboardType: TextInputType.number,
              onChanged: controller.updateAge,
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Sex (for calculations)', style: AppTypography.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              children: BiologicalSex.values
                  .map(
                    (s) => ChoiceChip(
                      key: Key('sex_chip_${s.name}'),
                      label: Text(_sexLabel(s)),
                      selected: state.sex == s,
                      onSelected: (_) => controller.selectSex(s),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              key: const Key('onboarding_height_input'),
              label: 'Height (cm)',
              hint: state.heightText,
              keyboardType: TextInputType.number,
              onChanged: controller.updateHeight,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              key: const Key('onboarding_weight_input'),
              label: 'Weight (kg)',
              hint: state.weightText,
              keyboardType: TextInputType.number,
              onChanged: controller.updateWeight,
            ),
          ],
        );

      case OnboardingStep.goals:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Fitness Goals',
              style: AppTypography.displayMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Select one or more goals to personalize your daily insights.',
              style: AppTypography.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: FitnessGoal.values
                  .map(
                    (g) => FilterChip(
                      key: Key('goal_chip_${g.name}'),
                      label: Text(_goalLabel(g)),
                      selected: state.goals.contains(g),
                      onSelected: (_) => controller.toggleGoal(g),
                    ),
                  )
                  .toList(growable: false),
            ),
          ],
        );

      case OnboardingStep.dietary:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Dietary Identity & Preferences',
              style: AppTypography.displayMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: DietaryIdentity.values
                  .map(
                    (d) => ChoiceChip(
                      key: Key('diet_chip_${d.name}'),
                      label: Text(_dietLabel(d)),
                      selected: state.dietaryIdentity == d,
                      onSelected: (_) => controller.selectDietaryIdentity(d),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: AppSpacing.md),
            SwitchListTile(
              key: const Key('onboarding_fasting_switch'),
              title: const Text('Include fasting windows'),
              value: state.fastingEnabled,
              onChanged: controller.setFastingEnabled,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              key: const Key('onboarding_allergies_input'),
              label: 'Allergies or avoided foods (comma-separated)',
              hint: 'e.g., peanut, lactose',
              onChanged: controller.updateAllergies,
            ),
          ],
        );

      case OnboardingStep.activity:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Activity Baseline',
              style: AppTypography.displayMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            RadioGroup<ActivityLevel>(
              groupValue: state.activityLevel,
              onChanged: (v) {
                if (v != null) controller.selectActivityLevel(v);
              },
              child: Column(
                children: ActivityLevel.values
                    .map(
                      (level) => RadioListTile<ActivityLevel>(
                        key: Key('activity_option_${level.name}'),
                        title: Text(_activityLabel(level)),
                        value: level,
                      ),
                    )
                    .toList(growable: false),
              ),
            ),
          ],
        );

      case OnboardingStep.consent:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Consent & Privacy',
              style: AppTypography.displayMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            BentoCard(
              child: Text(
                '• Your health observations are encrypted locally on your device.\n'
                '• Family sharing never starts without your explicit consent and can be revoked anytime.\n'
                '• You can export or delete your data from Data Vault.\n'
                '• FitKarma offers lifestyle and wellness guidance only, not medical diagnosis.',
                style: AppTypography.bodyMedium,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            CheckboxListTile(
              key: const Key('onboarding_consent_checkbox'),
              value: state.consentAccepted,
              onChanged: (v) => controller.setConsentAccepted(v ?? false),
              title: const Text(
                'I understand and consent to FitKarma storing my wellness profile.',
              ),
            ),
          ],
        );

      case OnboardingStep.permissions:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Permissions',
              style: AppTypography.displayMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Enable reminders and OS health sync (optional; you can change these later).',
              style: AppTypography.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            BentoCard(
              child: ListTile(
                title: const Text('Meal & Hydration Notifications'),
                subtitle: Text(
                  state.notificationPermissionGranted
                      ? 'Enabled'
                      : 'Not enabled yet',
                ),
                trailing: TextButton(
                  key: const Key('onboarding_request_notifications_button'),
                  onPressed: controller.requestNotificationPermission,
                  child: Text(
                    state.notificationPermissionGranted ? 'Allowed' : 'Allow',
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            BentoCard(
              child: ListTile(
                title: const Text('Health Connect / Apple Health'),
                subtitle: Text(
                  state.healthPermissionGranted
                      ? 'Connected'
                      : 'Sync steps, sleep, and workouts',
                ),
                trailing: TextButton(
                  key: const Key('onboarding_request_health_button'),
                  onPressed: controller.requestHealthPermission,
                  child: Text(
                    state.healthPermissionGranted ? 'Connected' : 'Connect',
                  ),
                ),
              ),
            ),
          ],
        );

      case OnboardingStep.dosha:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ayurveda / Dosha Preference (Optional)',
              style: AppTypography.displayMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Optional traditional wellness preference for lifestyle & food-pairing tips. '
              'Not a medical assessment.',
              style: AppTypography.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            RadioGroup<DoshaPreference>(
              groupValue: state.doshaPreference,
              onChanged: controller.selectDosha,
              child: Column(
                children: DoshaPreference.values
                    .map(
                      (d) => RadioListTile<DoshaPreference>(
                        key: Key('dosha_option_${d.name}'),
                        title: Text(_doshaLabel(d)),
                        value: d,
                      ),
                    )
                    .toList(growable: false),
              ),
            ),
          ],
        );
    }
  }

  static String _sexLabel(BiologicalSex s) => switch (s) {
    BiologicalSex.female => 'Female',
    BiologicalSex.male => 'Male',
    BiologicalSex.other => 'Other',
    BiologicalSex.preferNotToSay => 'Prefer not to say',
  };

  static String _goalLabel(FitnessGoal g) => switch (g) {
    FitnessGoal.fatLoss => 'Fat Loss',
    FitnessGoal.muscleGain => 'Muscle Gain',
    FitnessGoal.maintenance => 'Maintenance',
    FitnessGoal.metabolicHealth => 'Metabolic Wellness',
    FitnessGoal.endurance => 'Endurance',
    FitnessGoal.flexibility => 'Flexibility',
  };

  static String _dietLabel(DietaryIdentity d) => switch (d) {
    DietaryIdentity.vegetarian => 'Vegetarian',
    DietaryIdentity.eggetarian => 'Eggetarian',
    DietaryIdentity.nonVegetarian => 'Non-Vegetarian',
    DietaryIdentity.vegan => 'Vegan',
    DietaryIdentity.jain => 'Jain',
    DietaryIdentity.pescatarian => 'Pescatarian',
  };

  static String _activityLabel(ActivityLevel a) => switch (a) {
    ActivityLevel.sedentary => 'Sedentary (mostly desk-based)',
    ActivityLevel.lightlyActive => 'Lightly Active (light walks)',
    ActivityLevel.moderatelyActive => 'Moderately Active (3-4 workouts/week)',
    ActivityLevel.veryActive => 'Very Active (daily training)',
    ActivityLevel.athlete => 'Athlete / High Volume',
  };

  static String _doshaLabel(DoshaPreference d) => switch (d) {
    DoshaPreference.vata => 'Vata (Light, energetic, creative)',
    DoshaPreference.pitta => 'Pitta (Focused, warm, driven)',
    DoshaPreference.kapha => 'Kapha (Grounded, steady, calm)',
    DoshaPreference.balanced => 'Balanced / Not Sure',
  };
}
