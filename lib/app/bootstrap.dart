import 'package:fitkarma/core/config/app_config.dart';
import 'package:fitkarma/core/services/console_logging_service.dart';
import 'package:fitkarma/core/supabase/supabase_auth_gateway.dart';
import 'package:fitkarma/core/supabase/supabase_client_initializer.dart';
import 'package:fitkarma/core/supabase/supabase_config.dart';
import 'package:fitkarma/core/supabase/supabase_service_boundary.dart';
import 'package:flutter/widgets.dart';

/// Result of pre-run application initialization.
class BootstrapResult {
  final AppConfig config;
  final SupabaseBoundaryHandle supabase;

  const BootstrapResult({
    required this.config,
    required this.supabase,
  });
}

/// Pre-run initialization hook for services, environment, and Supabase boundary.
///
/// Safe to invoke without production credentials: falls back to mock Supabase
/// gateways when placeholder configuration is active or initialization fails.
Future<BootstrapResult> bootstrap({
  AppConfig? configOverride,
  bool forceMockSupabase = false,
}) async {
  WidgetsFlutterBinding.ensureInitialized();

  final config = configOverride ?? AppConfig.fromEnvironment();
  final logger = ConsoleLoggingService(config);

  final initResult = await SupabaseClientInitializer.initialize(
    appConfig: config,
    logger: logger,
    forceMockMode: forceMockSupabase,
  );

  final handle = initResult.getOrElse((failure) {
    logger.warning(
      'Falling back to mock Supabase boundary after initialization failure (code: ${failure.code})',
    );
    final mockAuth = MockSupabaseAuthGateway();
    return SupabaseBoundaryHandle(
      config: SupabaseEnvironmentConfig.fromAppConfig(
        config,
        forceMockMode: true,
      ),
      auth: mockAuth,
      service: MockSupabaseServiceBoundary(authGateway: mockAuth),
    );
  });

  return BootstrapResult(config: config, supabase: handle);
}
