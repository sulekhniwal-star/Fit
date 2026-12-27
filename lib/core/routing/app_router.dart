import 'package:fitkarma/core/routing/app_router_contract.dart';
import 'package:fitkarma/core/routing/app_routes.dart';
import 'package:fitkarma/core/routing/auth_nav_state.dart';
import 'package:fitkarma/core/routing/placeholder_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

/// Builds the GoRouter instance configured with authentication boundaries and all placeholder routes.
GoRouter createRouter({
  required AuthNavNotifier authNotifier,
  String initialLocation = AppRoutes.onboarding,
  WidgetBuilder? onboardingBuilder,
  WidgetBuilder? loginBuilder,
  WidgetBuilder? otpBuilder,
  WidgetBuilder? doshaWellnessBuilder,
  WidgetBuilder? weightBuilder,
  WidgetBuilder? stepsBuilder,
  WidgetBuilder? sleepBuilder,
  WidgetBuilder? moodBuilder,
  WidgetBuilder? waterBuilder,
  WidgetBuilder? medicationsBuilder,
  WidgetBuilder? bodyMeasurementsBuilder,
  WidgetBuilder? habitsBuilder,
  WidgetBuilder? vitalsBuilder,
}) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    refreshListenable: authNotifier,
    redirect: (BuildContext context, GoRouterState state) {
      final isAuthenticated = authNotifier.isAuthenticated;
      final matchedLocation = state.matchedLocation;
      final isPublic = AppRoutes.isPublicRoute(matchedLocation);

      // Unauthenticated access to protected route redirects to onboarding
      if (!isAuthenticated && !isPublic) {
        return AppRoutes.onboarding;
      }

      // Authenticated user trying to access public auth/onboarding routes redirects to dashboard
      if (isAuthenticated && isPublic) {
        return AppRoutes.dashboard;
      }

      return null;
    },
    routes: [
      // 1. Unauthenticated routes
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        builder: (context, state) =>
            onboardingBuilder?.call(context) ??
            const PlaceholderScreen(title: 'Onboarding'),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) =>
            loginBuilder?.call(context) ??
            const PlaceholderScreen(title: 'Login'),
      ),
      GoRoute(
        path: AppRoutes.otp,
        name: 'otp',
        builder: (context, state) =>
            otpBuilder?.call(context) ??
            const PlaceholderScreen(title: 'Phone OTP'),
      ),

      // 2. Authenticated top-level product areas
      GoRoute(
        path: AppRoutes.dashboard,
        name: 'dashboard',
        builder: (context, state) =>
            const PlaceholderScreen(title: 'Dashboard (DIP)'),
      ),
      GoRoute(
        path: AppRoutes.nutrition,
        name: 'nutrition',
        builder: (context, state) =>
            const PlaceholderScreen(title: 'Nutrition'),
        routes: [
          GoRoute(
            path: 'log',
            name: 'nutritionLog',
            builder: (context, state) =>
                const PlaceholderScreen(title: 'Food Log'),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.workouts,
        name: 'workouts',
        builder: (context, state) => const PlaceholderScreen(title: 'Workouts'),
      ),
      GoRoute(
        path: AppRoutes.sleep,
        name: 'sleep',
        builder: (context, state) =>
            sleepBuilder?.call(context) ??
            const PlaceholderScreen(title: 'Sleep'),
      ),
      GoRoute(
        path: AppRoutes.recovery,
        name: 'recovery',
        builder: (context, state) => const PlaceholderScreen(title: 'Recovery'),
      ),
      GoRoute(
        path: AppRoutes.mealAnalyze,
        name: 'mealAnalyze',
        builder: (context, state) =>
            const PlaceholderScreen(title: 'AI Meal Analysis'),
      ),
      GoRoute(
        path: AppRoutes.family,
        name: 'family',
        builder: (context, state) =>
            const PlaceholderScreen(title: 'Family Care Dashboard'),
      ),
      GoRoute(
        path: AppRoutes.subscriptions,
        name: 'subscriptions',
        builder: (context, state) =>
            const PlaceholderScreen(title: 'Subscriptions & UPI'),
      ),
      GoRoute(
        path: AppRoutes.settings,
        name: 'settings',
        builder: (context, state) => const PlaceholderScreen(title: 'Settings'),
      ),
      GoRoute(
        path: AppRoutes.dataVault,
        name: 'dataVault',
        builder: (context, state) =>
            const PlaceholderScreen(title: 'Data Vault'),
      ),
      GoRoute(
        path: AppRoutes.wellnessDosha,
        name: 'wellnessDosha',
        builder: (context, state) =>
            doshaWellnessBuilder?.call(context) ??
            const PlaceholderScreen(title: 'Ayurveda & Dosha Wellness'),
      ),
      GoRoute(
        path: AppRoutes.weight,
        name: 'weight',
        builder: (context, state) =>
            weightBuilder?.call(context) ??
            const PlaceholderScreen(title: 'Weight Tracking'),
      ),
      GoRoute(
        path: AppRoutes.steps,
        name: 'steps',
        builder: (context, state) =>
            stepsBuilder?.call(context) ??
            const PlaceholderScreen(title: 'Step Tracking'),
      ),
      GoRoute(
        path: AppRoutes.mood,
        name: 'mood',
        builder: (context, state) =>
            moodBuilder?.call(context) ??
            const PlaceholderScreen(title: 'Mood'),
      ),
      GoRoute(
        path: AppRoutes.water,
        name: 'water',
        builder: (context, state) =>
            waterBuilder?.call(context) ??
            const PlaceholderScreen(title: 'Water Intake'),
      ),
      GoRoute(
        path: AppRoutes.medications,
        name: 'medications',
        builder: (context, state) =>
            medicationsBuilder?.call(context) ??
            const PlaceholderScreen(title: 'Medications'),
      ),
      GoRoute(
        path: AppRoutes.bodyMeasurements,
        name: 'bodyMeasurements',
        builder: (context, state) =>
            bodyMeasurementsBuilder?.call(context) ??
            const PlaceholderScreen(title: 'Body Measurements'),
      ),
      GoRoute(
        path: AppRoutes.habits,
        name: 'habits',
        builder: (context, state) =>
            habitsBuilder?.call(context) ??
            const PlaceholderScreen(title: 'Habits'),
      ),
      GoRoute(
        path: AppRoutes.vitals,
        name: 'vitals',
        builder: (context, state) =>
            vitalsBuilder?.call(context) ??
            const PlaceholderScreen(title: 'Blood Pressure & Glucose'),
      ),
    ],
  );
}

/// Overridable builder for the onboarding screen (wired from app/features layer).
final onboardingScreenBuilderProvider = Provider<WidgetBuilder?>((ref) => null);

/// Overridable builder for the login screen (wired from app/features layer).
final loginScreenBuilderProvider = Provider<WidgetBuilder?>((ref) => null);

/// Overridable builder for the OTP verification screen (wired from app/features layer).
final otpScreenBuilderProvider = Provider<WidgetBuilder?>((ref) => null);

/// Overridable builder for the Ayurveda/Dosha wellness screen (wired from app/features layer).
final doshaWellnessScreenBuilderProvider = Provider<WidgetBuilder?>((ref) => null);

/// Overridable builder for the weight tracking screen (wired from app/features layer).
final weightScreenBuilderProvider = Provider<WidgetBuilder?>((ref) => null);

/// Overridable builder for the step tracking screen (wired from app/features layer).
final stepsScreenBuilderProvider = Provider<WidgetBuilder?>((ref) => null);

/// Overridable builder for the sleep tracking screen (wired from app/features layer).
final sleepScreenBuilderProvider = Provider<WidgetBuilder?>((ref) => null);

/// Overridable builder for the mood tracking screen (wired from app/features layer).
final moodScreenBuilderProvider = Provider<WidgetBuilder?>((ref) => null);

/// Overridable builder for the water tracking screen (wired from app/features layer).
final waterScreenBuilderProvider = Provider<WidgetBuilder?>((ref) => null);

/// Overridable builder for the medication tracking screen (wired from app/features layer).
final medicationsScreenBuilderProvider = Provider<WidgetBuilder?>((ref) => null);

/// Overridable builder for the body measurements screen (wired from app/features layer).
final bodyMeasurementsScreenBuilderProvider = Provider<WidgetBuilder?>((ref) => null);

/// Overridable builder for the habit tracking screen (wired from app/features layer).
final habitsScreenBuilderProvider = Provider<WidgetBuilder?>((ref) => null);

/// Overridable builder for the vitals (BP & glucose) screen (wired from app/features layer).
final vitalsScreenBuilderProvider = Provider<WidgetBuilder?>((ref) => null);

/// Provider managing the active application GoRouter instance.
final appRouterProvider = Provider<GoRouter>((ref) {
  final authNotifier = ref.watch(authNavNotifierProvider);
  final onboardingBuilder = ref.watch(onboardingScreenBuilderProvider);
  final loginBuilder = ref.watch(loginScreenBuilderProvider);
  final otpBuilder = ref.watch(otpScreenBuilderProvider);
  final doshaWellnessBuilder = ref.watch(doshaWellnessScreenBuilderProvider);
  final weightBuilder = ref.watch(weightScreenBuilderProvider);
  final stepsBuilder = ref.watch(stepsScreenBuilderProvider);
  final sleepBuilder = ref.watch(sleepScreenBuilderProvider);
  final moodBuilder = ref.watch(moodScreenBuilderProvider);
  final waterBuilder = ref.watch(waterScreenBuilderProvider);
  final medicationsBuilder = ref.watch(medicationsScreenBuilderProvider);
  final bodyMeasurementsBuilder = ref.watch(
    bodyMeasurementsScreenBuilderProvider,
  );
  final habitsBuilder = ref.watch(habitsScreenBuilderProvider);
  final vitalsBuilder = ref.watch(vitalsScreenBuilderProvider);
  return createRouter(
    authNotifier: authNotifier,
    onboardingBuilder: onboardingBuilder,
    loginBuilder: loginBuilder,
    otpBuilder: otpBuilder,
    doshaWellnessBuilder: doshaWellnessBuilder,
    weightBuilder: weightBuilder,
    stepsBuilder: stepsBuilder,
    sleepBuilder: sleepBuilder,
    moodBuilder: moodBuilder,
    waterBuilder: waterBuilder,
    medicationsBuilder: medicationsBuilder,
    bodyMeasurementsBuilder: bodyMeasurementsBuilder,
    habitsBuilder: habitsBuilder,
    vitalsBuilder: vitalsBuilder,
  );
});

/// Implementation of [AppRouterContract] using GoRouter.
class GoRouterAppRouter implements AppRouterContract {
  final GoRouter _router;

  GoRouterAppRouter(this._router);

  @override
  void navigateTo(String path, {Object? extra}) {
    _router.go(path, extra: extra);
  }

  @override
  void replaceWith(String path, {Object? extra}) {
    _router.replace(path, extra: extra);
  }

  @override
  void pop() {
    _router.pop();
  }

  @override
  String get currentRoute {
    return _router.routerDelegate.currentConfiguration.uri.toString();
  }
}

/// Provider exposing [AppRouterContract] abstraction.
final appRouterContractProvider = Provider<AppRouterContract>((ref) {
  final router = ref.watch(appRouterProvider);
  return GoRouterAppRouter(router);
});
