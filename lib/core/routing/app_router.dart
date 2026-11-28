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
        builder: (context, state) => const PlaceholderScreen(title: 'Sleep'),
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

/// Provider managing the active application GoRouter instance.
final appRouterProvider = Provider<GoRouter>((ref) {
  final authNotifier = ref.watch(authNavNotifierProvider);
  final onboardingBuilder = ref.watch(onboardingScreenBuilderProvider);
  final loginBuilder = ref.watch(loginScreenBuilderProvider);
  final otpBuilder = ref.watch(otpScreenBuilderProvider);
  final doshaWellnessBuilder = ref.watch(doshaWellnessScreenBuilderProvider);
  return createRouter(
    authNotifier: authNotifier,
    onboardingBuilder: onboardingBuilder,
    loginBuilder: loginBuilder,
    otpBuilder: otpBuilder,
    doshaWellnessBuilder: doshaWellnessBuilder,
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
