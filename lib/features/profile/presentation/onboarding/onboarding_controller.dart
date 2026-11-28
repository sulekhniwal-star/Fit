import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/localization/app_language.dart';
import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/core/routing/auth_nav_state.dart';
import 'package:fitkarma/core/supabase/supabase_auth_gateway.dart';
import 'package:fitkarma/features/profile/domain/onboarding_permissions.dart';
import 'package:fitkarma/features/profile/domain/profile_repository.dart';
import 'package:fitkarma/features/profile/domain/profile_validator.dart';
import 'package:fitkarma/features/profile/domain/user_profile.dart';
import 'package:fitkarma/features/profile/presentation/profile_providers.dart';
import 'package:flutter_riverpod/legacy.dart';

enum OnboardingStep {
  welcome,
  language,
  accountSetup,
  basicProfile,
  goals,
  dietary,
  activity,
  consent,
  permissions,
  dosha,
}

class OnboardingState {
  final OnboardingStep currentStep;
  final AppLanguage language;
  final String displayName;
  final String ageText;
  final BiologicalSex sex;
  final String heightText;
  final String weightText;
  final Set<FitnessGoal> goals;
  final DietaryIdentity dietaryIdentity;
  final bool fastingEnabled;
  final String allergiesText;
  final ActivityLevel activityLevel;
  final bool consentAccepted;
  final bool notificationPermissionRequested;
  final bool notificationPermissionGranted;
  final bool healthPermissionRequested;
  final bool healthPermissionGranted;
  final DoshaPreference? doshaPreference;
  final bool isSubmitting;
  final bool isCompleted;
  final Failure? error;

  const OnboardingState({
    this.currentStep = OnboardingStep.welcome,
    this.language = AppLanguage.english,
    this.displayName = '',
    this.ageText = '28',
    this.sex = BiologicalSex.preferNotToSay,
    this.heightText = '168',
    this.weightText = '65',
    this.goals = const {FitnessGoal.maintenance},
    this.dietaryIdentity = DietaryIdentity.vegetarian,
    this.fastingEnabled = false,
    this.allergiesText = '',
    this.activityLevel = ActivityLevel.moderatelyActive,
    this.consentAccepted = false,
    this.notificationPermissionRequested = false,
    this.notificationPermissionGranted = false,
    this.healthPermissionRequested = false,
    this.healthPermissionGranted = false,
    this.doshaPreference,
    this.isSubmitting = false,
    this.isCompleted = false,
    this.error,
  });

  int get stepIndex => currentStep.index;
  int get totalSteps => OnboardingStep.values.length;

  OnboardingState copyWith({
    OnboardingStep? currentStep,
    AppLanguage? language,
    String? displayName,
    String? ageText,
    BiologicalSex? sex,
    String? heightText,
    String? weightText,
    Set<FitnessGoal>? goals,
    DietaryIdentity? dietaryIdentity,
    bool? fastingEnabled,
    String? allergiesText,
    ActivityLevel? activityLevel,
    bool? consentAccepted,
    bool? notificationPermissionRequested,
    bool? notificationPermissionGranted,
    bool? healthPermissionRequested,
    bool? healthPermissionGranted,
    DoshaPreference? doshaPreference,
    bool clearDosha = false,
    bool? isSubmitting,
    bool? isCompleted,
    Failure? error,
    bool clearError = false,
  }) {
    return OnboardingState(
      currentStep: currentStep ?? this.currentStep,
      language: language ?? this.language,
      displayName: displayName ?? this.displayName,
      ageText: ageText ?? this.ageText,
      sex: sex ?? this.sex,
      heightText: heightText ?? this.heightText,
      weightText: weightText ?? this.weightText,
      goals: goals ?? this.goals,
      dietaryIdentity: dietaryIdentity ?? this.dietaryIdentity,
      fastingEnabled: fastingEnabled ?? this.fastingEnabled,
      allergiesText: allergiesText ?? this.allergiesText,
      activityLevel: activityLevel ?? this.activityLevel,
      consentAccepted: consentAccepted ?? this.consentAccepted,
      notificationPermissionRequested:
          notificationPermissionRequested ??
          this.notificationPermissionRequested,
      notificationPermissionGranted:
          notificationPermissionGranted ?? this.notificationPermissionGranted,
      healthPermissionRequested:
          healthPermissionRequested ?? this.healthPermissionRequested,
      healthPermissionGranted:
          healthPermissionGranted ?? this.healthPermissionGranted,
      doshaPreference: clearDosha
          ? null
          : (doshaPreference ?? this.doshaPreference),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isCompleted: isCompleted ?? this.isCompleted,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Manages the multi-step FitKarma onboarding flow, validation gates,
/// language switching, permissions, and profile persistence.
class OnboardingController extends StateNotifier<OnboardingState> {
  final ProfileRepository _profileRepository;
  final SupabaseAuthGateway _authGateway;
  final AuthNavNotifier _authNavNotifier;
  final OnboardingPermissionsGateway _permissionsGateway;
  final void Function(AppLanguage language) _onLanguageChanged;

  OnboardingController({
    required this._profileRepository,
    required this._authGateway,
    required this._authNavNotifier,
    required this._permissionsGateway,
    required this._onLanguageChanged,
  }) : super(const OnboardingState());

  void selectLanguage(AppLanguage language) {
    state = state.copyWith(language: language, clearError: true);
    _onLanguageChanged(language);
  }

  void updateDisplayName(String value) {
    state = state.copyWith(displayName: value, clearError: true);
  }

  void updateAge(String value) {
    state = state.copyWith(ageText: value, clearError: true);
  }

  void selectSex(BiologicalSex sex) {
    state = state.copyWith(sex: sex, clearError: true);
  }

  void updateHeight(String value) {
    state = state.copyWith(heightText: value, clearError: true);
  }

  void updateWeight(String value) {
    state = state.copyWith(weightText: value, clearError: true);
  }

  void toggleGoal(FitnessGoal goal) {
    final next = Set<FitnessGoal>.from(state.goals);
    if (next.contains(goal)) {
      next.remove(goal);
    } else {
      next.add(goal);
    }
    state = state.copyWith(goals: next, clearError: true);
  }

  void selectDietaryIdentity(DietaryIdentity identity) {
    state = state.copyWith(dietaryIdentity: identity, clearError: true);
  }

  void setFastingEnabled(bool enabled) {
    state = state.copyWith(fastingEnabled: enabled, clearError: true);
  }

  void updateAllergies(String value) {
    state = state.copyWith(allergiesText: value, clearError: true);
  }

  void selectActivityLevel(ActivityLevel level) {
    state = state.copyWith(activityLevel: level, clearError: true);
  }

  void setConsentAccepted(bool accepted) {
    state = state.copyWith(consentAccepted: accepted, clearError: true);
  }

  void selectDosha(DoshaPreference? dosha) {
    state = state.copyWith(
      doshaPreference: dosha,
      clearDosha: dosha == null,
      clearError: true,
    );
  }

  Future<void> requestNotificationPermission() async {
    final granted = await _permissionsGateway.requestNotificationPermission();
    if (!mounted) return;
    state = state.copyWith(
      notificationPermissionRequested: true,
      notificationPermissionGranted: granted,
      clearError: true,
    );
  }

  Future<void> requestHealthPermission() async {
    final granted = await _permissionsGateway.requestHealthPermission();
    if (!mounted) return;
    state = state.copyWith(
      healthPermissionRequested: true,
      healthPermissionGranted: granted,
      clearError: true,
    );
  }

  bool nextStep() {
    final validationError = _validateCurrentStep();
    if (validationError != null) {
      state = state.copyWith(error: validationError);
      return false;
    }

    final nextIdx = state.currentStep.index + 1;
    if (nextIdx >= OnboardingStep.values.length) {
      return true;
    }
    state = state.copyWith(
      currentStep: OnboardingStep.values[nextIdx],
      clearError: true,
    );
    return true;
  }

  void previousStep() {
    final prevIdx = state.currentStep.index - 1;
    if (prevIdx >= 0) {
      state = state.copyWith(
        currentStep: OnboardingStep.values[prevIdx],
        clearError: true,
      );
    }
  }

  Future<bool> completeOnboarding({bool skipDosha = false}) async {
    if (!state.consentAccepted) {
      state = state.copyWith(
        error: const ValidationFailure(
          message: 'Please review and accept the privacy consent to continue.',
        ),
      );
      return false;
    }

    final profileResult = _buildValidatedProfile(skipDosha: skipDosha);
    if (profileResult.isFailure) {
      state = state.copyWith(error: profileResult.failureOrNull);
      return false;
    }

    state = state.copyWith(isSubmitting: true, clearError: true);
    final saveResult = await _profileRepository.saveProfile(
      profileResult.getOrThrow(),
    );

    if (!mounted) return false;

    return saveResult.fold(
      onSuccess: (_) {
        state = state.copyWith(
          isSubmitting: false,
          isCompleted: true,
          clearError: true,
        );
        _authNavNotifier.setAuthenticated();
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isSubmitting: false, error: failure);
        return false;
      },
    );
  }

  Failure? _validateCurrentStep() {
    switch (state.currentStep) {
      case OnboardingStep.basicProfile:
        final age = int.tryParse(state.ageText.trim());
        final height = double.tryParse(state.heightText.trim());
        final weight = double.tryParse(state.weightText.trim());
        if (age == null || height == null || weight == null) {
          return const ValidationFailure(
            message: 'Enter valid numeric values for age, height, and weight.',
          );
        }
        final probe = _buildProfileObject(
          ageYears: age,
          heightCm: height,
          weightKg: weight,
          goals: state.goals.isEmpty
              ? const [FitnessGoal.maintenance]
              : state.goals.toList(growable: false),
        );
        return ProfileValidator.validate(probe).failureOrNull;
      case OnboardingStep.goals:
        if (state.goals.isEmpty) {
          return const ValidationFailure(
            message: 'Select at least one fitness goal.',
          );
        }
        return null;
      case OnboardingStep.consent:
        if (!state.consentAccepted) {
          return const ValidationFailure(
            message: 'Please accept the privacy and data consent to continue.',
          );
        }
        return null;
      default:
        return null;
    }
  }

  dynamic _buildValidatedProfile({required bool skipDosha}) {
    final age = int.tryParse(state.ageText.trim()) ?? -1;
    final height = double.tryParse(state.heightText.trim()) ?? -1;
    final weight = double.tryParse(state.weightText.trim()) ?? -1;
    final profile = _buildProfileObject(
      ageYears: age,
      heightCm: height,
      weightKg: weight,
      goals: state.goals.toList(growable: false),
      skipDosha: skipDosha,
    );
    return ProfileValidator.validate(profile);
  }

  UserProfile _buildProfileObject({
    required int ageYears,
    required double heightCm,
    required double weightKg,
    required List<FitnessGoal> goals,
    bool skipDosha = false,
  }) {
    final userId = _authGateway.currentUserId ?? 'local-onboarding-user';
    final allergies = state.allergiesText
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList(growable: false);

    return UserProfile(
      userId: userId,
      displayName: state.displayName.trim().isEmpty
          ? null
          : state.displayName.trim(),
      ageYears: ageYears,
      sex: state.sex,
      heightCm: heightCm,
      weightKg: weightKg,
      goals: goals,
      activityLevel: state.activityLevel,
      nutritionPreferences: NutritionPreferences(
        fastingEnabled: state.fastingEnabled,
        allergies: allergies,
      ),
      languageCode: state.language.code,
      dietaryIdentity: state.dietaryIdentity,
      notificationPreferences: NotificationPreferences(
        mealReminders: state.notificationPermissionGranted,
        hydrationReminders: state.notificationPermissionGranted,
        workoutReminders: state.notificationPermissionGranted,
        weeklySummary: state.notificationPermissionGranted,
      ),
      doshaPreference: skipDosha ? null : state.doshaPreference,
      healthSyncEnabled: state.healthPermissionGranted,
      consentAcceptedAt: state.consentAccepted ? DateTime.now().toUtc() : null,
      updatedAt: DateTime.now().toUtc(),
    );
  }
}

final onboardingControllerProvider =
    StateNotifierProvider<OnboardingController, OnboardingState>((ref) {
      final profileRepository = ref.watch(profileRepositoryProvider);
      final authGateway = ref.watch(supabaseAuthGatewayProvider);
      final authNavNotifier = ref.read(authNavNotifierProvider);
      final permissionsGateway = ref.watch(onboardingPermissionsGatewayProvider);
      final localeNotifier = ref.read(appLanguageProvider.notifier);

      return OnboardingController(
        profileRepository: profileRepository,
        authGateway: authGateway,
        authNavNotifier: authNavNotifier,
        permissionsGateway: permissionsGateway,
        onLanguageChanged: localeNotifier.setLanguage,
      );
    });
