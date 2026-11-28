import 'dart:convert';

import 'package:fitkarma/core/config/app_config.dart';

/// Client-side Supabase environment configuration derived from [AppConfig].
///
/// Guarantees that only public configuration (`SUPABASE_URL`, `SUPABASE_ANON_KEY`)
/// is used and rejects any privileged `service_role` credential.
class SupabaseEnvironmentConfig {
  final String url;
  final String anonKey;
  final bool isMockMode;
  final bool debugLogging;

  const SupabaseEnvironmentConfig({
    required this.url,
    required this.anonKey,
    required this.isMockMode,
    this.debugLogging = false,
  });

  /// Builds a validated [SupabaseEnvironmentConfig] from [AppConfig].
  ///
  /// Throws [SecurityViolationException] if a `service_role` JWT is detected
  /// inside `supabaseAnonKey`.
  factory SupabaseEnvironmentConfig.fromAppConfig(
    AppConfig config, {
    bool forceMockMode = false,
  }) {
    final trimmedUrl = config.supabaseUrl.trim();
    final trimmedKey = config.supabaseAnonKey.trim();

    if (trimmedUrl.isEmpty) {
      throw ArgumentError('SUPABASE_URL must not be empty.');
    }
    if (trimmedKey.isEmpty) {
      throw ArgumentError('SUPABASE_ANON_KEY must not be empty.');
    }

    _assertNotServiceRoleJwt(trimmedKey);

    final isPlaceholder =
        trimmedUrl.contains('placeholder.supabase.co') ||
        trimmedKey == 'placeholder-anon-key';

    return SupabaseEnvironmentConfig(
      url: trimmedUrl,
      anonKey: trimmedKey,
      isMockMode: forceMockMode || isPlaceholder,
      debugLogging: config.isDevelopment,
    );
  }

  static void _assertNotServiceRoleJwt(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return;
    try {
      final normalized = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(normalized));
      final payload = jsonDecode(decoded);
      if (payload is Map<String, dynamic> && payload['role'] == 'service_role') {
        throw const SecurityViolationException(
          message:
              'A service_role JWT was passed as SUPABASE_ANON_KEY! '
              'Privileged keys are strictly prohibited in the client.',
          detectedKey: 'SUPABASE_SERVICE_ROLE_KEY',
        );
      }
    } on SecurityViolationException {
      rethrow;
    } catch (_) {
      // Non-JWT or malformed token payload; let Auth layer validate at runtime.
    }
  }
}
