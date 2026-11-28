import 'package:fitkarma/core/config/app_config.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/services/logging_service_contract.dart';
import 'package:fitkarma/core/supabase/supabase_auth_gateway.dart';
import 'package:fitkarma/core/supabase/supabase_config.dart';
import 'package:fitkarma/core/supabase/supabase_failure_mapper.dart';
import 'package:fitkarma/core/supabase/supabase_service_boundary.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Bundle produced by [SupabaseClientInitializer.initialize].
class SupabaseBoundaryHandle {
  final SupabaseEnvironmentConfig config;
  final SupabaseAuthGateway auth;
  final SupabaseServiceBoundary service;

  const SupabaseBoundaryHandle({
    required this.config,
    required this.auth,
    required this.service,
  });

  bool get isMockMode => config.isMockMode;
}

/// Initializes the client-side Supabase integration boundary safely.
///
/// - Enforces secret boundaries via [SupabaseEnvironmentConfig.fromAppConfig].
/// - Automatically falls back to mock gateways when running with placeholder
///   credentials or `forceMockMode: true`, allowing the app to boot without
///   production credentials.
class SupabaseClientInitializer {
  const SupabaseClientInitializer._();

  static Future<Result<SupabaseBoundaryHandle>> initialize({
    required AppConfig appConfig,
    LoggingServiceContract? logger,
    bool forceMockMode = false,
    SupabaseClient? overrideClient,
  }) async {
    // SecurityViolationException must propagate immediately if a server secret
    // was bundled into client configuration.
    final config = SupabaseEnvironmentConfig.fromAppConfig(
      appConfig,
      forceMockMode: forceMockMode,
    );

    final failureMapper = SupabaseFailureMapper(logger: logger);

    if (config.isMockMode && overrideClient == null) {
      logger?.info(
        'Supabase initialized in mock mode (no production credentials)',
        {'environment': appConfig.environment.name},
      );
      final mockAuth = MockSupabaseAuthGateway();
      final mockService = MockSupabaseServiceBoundary(authGateway: mockAuth);
      return Result.success(
        SupabaseBoundaryHandle(
          config: config,
          auth: mockAuth,
          service: mockService,
        ),
      );
    }

    try {
      final client = overrideClient ?? await _ensureInitialized(config);
      final liveAuth = LiveSupabaseAuthGateway(
        client.auth,
        failureMapper: failureMapper,
      );
      final liveService = LiveSupabaseServiceBoundary(
        client: client,
        authGateway: liveAuth,
        failureMapper: failureMapper,
      );

      logger?.info(
        'Supabase live client initialized',
        {'environment': appConfig.environment.name},
      );

      return Result.success(
        SupabaseBoundaryHandle(
          config: config,
          auth: liveAuth,
          service: liveService,
        ),
      );
    } catch (e, st) {
      return Result.failure(failureMapper.map(e, stackTrace: st));
    }
  }

  static Future<SupabaseClient> _ensureInitialized(
    SupabaseEnvironmentConfig config,
  ) async {
    try {
      return Supabase.instance.client;
    } catch (_) {
      final instance = await Supabase.initialize(
        url: config.url,
        publishableKey: config.anonKey,
        debug: config.debugLogging,
      );
      return instance.client;
    }
  }
}
