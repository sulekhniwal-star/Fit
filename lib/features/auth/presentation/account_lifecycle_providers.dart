import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/core/routing/auth_nav_state.dart';
import 'package:fitkarma/features/auth/data/account_lifecycle_service_impl.dart';
import 'package:fitkarma/features/auth/domain/account_lifecycle.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final accountLifecycleServiceProvider = Provider<AccountLifecycleService>((
  ref,
) {
  final authGateway = ref.watch(supabaseAuthGatewayProvider);
  final serviceBoundary = ref.watch(supabaseServiceBoundaryProvider);
  final wipeCoordinator = ref.watch(localDataWipeCoordinatorProvider);
  final authNavNotifier = ref.read(authNavNotifierProvider);
  final logger = ref.watch(loggingServiceProvider);

  return AccountLifecycleServiceImpl(
    authGateway: authGateway,
    serviceBoundary: serviceBoundary,
    wipeCoordinator: wipeCoordinator,
    authNavNotifier: authNavNotifier,
    logger: logger,
  );
});
