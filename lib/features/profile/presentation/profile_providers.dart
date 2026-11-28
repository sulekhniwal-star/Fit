import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/features/profile/data/local_first_profile_repository.dart';
import 'package:fitkarma/features/profile/data/local_first_wellness_repository.dart';
import 'package:fitkarma/features/profile/data/profile_local_store.dart';
import 'package:fitkarma/features/profile/domain/onboarding_permissions.dart';
import 'package:fitkarma/features/profile/domain/profile_repository.dart';
import 'package:fitkarma/features/profile/domain/wellness/dosha_wellness_service.dart';
import 'package:fitkarma/features/profile/domain/wellness/wellness_profile_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final profileLocalStoreProvider = Provider<ProfileLocalStore>((ref) {
  return InMemoryProfileLocalStore();
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final localStore = ref.watch(profileLocalStoreProvider);
  final remoteBoundary = ref.watch(supabaseServiceBoundaryProvider);
  final logger = ref.watch(loggingServiceProvider);
  return LocalFirstProfileRepository(
    localStore: localStore,
    remoteBoundary: remoteBoundary,
    logger: logger,
  );
});

final onboardingPermissionsGatewayProvider =
    Provider<OnboardingPermissionsGateway>((ref) {
      return MockOnboardingPermissionsGateway();
    });

final doshaWellnessServiceProvider = Provider<DoshaWellnessService>((ref) {
  return const DoshaWellnessService();
});

final wellnessProfileRepositoryProvider = Provider<WellnessProfileRepository>((
  ref,
) {
  final profileRepository = ref.watch(profileRepositoryProvider);
  final repo = LocalFirstWellnessRepository(
    profileRepository: profileRepository,
  );
  ref.onDispose(repo.dispose);
  return repo;
});
