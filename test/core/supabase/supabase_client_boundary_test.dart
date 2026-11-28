import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fitkarma/app/bootstrap.dart';
import 'package:fitkarma/app/fitkarma_app.dart';
import 'package:fitkarma/core/config/app_config.dart';
import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/providers/app_providers.dart';
import 'package:fitkarma/core/supabase/supabase_auth_gateway.dart';
import 'package:fitkarma/core/supabase/supabase_client_initializer.dart';
import 'package:fitkarma/core/supabase/supabase_config.dart';
import 'package:fitkarma/core/supabase/supabase_failure_mapper.dart';
import 'package:fitkarma/core/supabase/supabase_service_boundary.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

String _makeJwtWithRole(String role) {
  final header = base64Url.encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'));
  final payload = base64Url.encode(utf8.encode('{"role":"$role"}'));
  return '$header.$payload.sig';
}

void main() {
  group('SupabaseEnvironmentConfig & Secret Boundary', () {
    test('enables mock mode for placeholder credentials', () {
      final config = AppConfig.fromEnvironment();
      final sbConfig = SupabaseEnvironmentConfig.fromAppConfig(config);

      expect(sbConfig.isMockMode, isTrue);
      expect(sbConfig.url, 'https://placeholder.supabase.co');
      expect(sbConfig.anonKey, 'placeholder-anon-key');
    });

    test('disables mock mode for non-placeholder public credentials', () {
      const config = AppConfig(
        environment: AppEnvironment.production,
        supabaseUrl: 'https://fitkarma-prod.supabase.co',
        supabaseAnonKey: 'public-publishable-anon-key',
      );
      final sbConfig = SupabaseEnvironmentConfig.fromAppConfig(config);

      expect(sbConfig.isMockMode, isFalse);
      expect(sbConfig.debugLogging, isFalse);
    });

    test('rejects a service_role JWT passed as SUPABASE_ANON_KEY', () {
      final serviceRoleJwt = _makeJwtWithRole('service_role');
      final config = AppConfig(
        environment: AppEnvironment.development,
        supabaseUrl: 'https://fitkarma.supabase.co',
        supabaseAnonKey: serviceRoleJwt,
      );

      expect(
        () => SupabaseEnvironmentConfig.fromAppConfig(config),
        throwsA(
          isA<SecurityViolationException>().having(
            (e) => e.detectedKey,
            'detectedKey',
            'SUPABASE_SERVICE_ROLE_KEY',
          ),
        ),
      );
    });

    test('accepts an anon JWT passed as SUPABASE_ANON_KEY', () {
      final anonJwt = _makeJwtWithRole('anon');
      final config = AppConfig(
        environment: AppEnvironment.staging,
        supabaseUrl: 'https://fitkarma-stage.supabase.co',
        supabaseAnonKey: anonJwt,
      );

      final sbConfig = SupabaseEnvironmentConfig.fromAppConfig(config);
      expect(sbConfig.isMockMode, isFalse);
      expect(sbConfig.anonKey, anonJwt);
    });
  });

  group('SupabaseClientInitializer & Credential-Free App Boot', () {
    test(
      'initializes mock boundary without production credentials and passes healthCheck',
      () async {
        final result = await SupabaseClientInitializer.initialize(
          appConfig: AppConfig.fromEnvironment(),
        );

        expect(result.isSuccess, isTrue);
        final handle = result.getOrThrow();
        expect(handle.isMockMode, isTrue);
        expect(handle.auth, isA<MockSupabaseAuthGateway>());
        expect(handle.service, isA<MockSupabaseServiceBoundary>());
        expect(handle.auth.isAuthenticated, isFalse);

        final health = await handle.service.healthCheck();
        expect(health.isSuccess, isTrue);
        expect(health.getOrThrow(), isTrue);
      },
    );

    testWidgets(
      'bootstrap() and FitKarmaApp boot cleanly without production credentials',
      (tester) async {
        final boot = await bootstrap(forceMockSupabase: true);

        expect(boot.supabase.isMockMode, isTrue);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appConfigProvider.overrideWithValue(boot.config),
              supabaseConfigProvider.overrideWithValue(boot.supabase.config),
              supabaseAuthGatewayProvider.overrideWithValue(boot.supabase.auth),
              supabaseServiceBoundaryProvider.overrideWithValue(
                boot.supabase.service,
              ),
            ],
            child: const FitKarmaApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(FitKarmaApp), findsOneWidget);
      },
    );
  });

  group('SupabaseAuthGateway (Mock)', () {
    test('tracks session changes, access token, and signOut', () async {
      final auth = MockSupabaseAuthGateway();
      addTearDown(auth.dispose);

      final emitted = <AuthSessionSnapshot>[];
      final sub = auth.onSessionChange.listen(emitted.add);
      addTearDown(sub.cancel);

      expect(auth.isAuthenticated, isFalse);
      expect((await auth.getAccessToken()).getOrThrow(), isNull);

      const session = AuthSessionSnapshot(
        userId: 'user-123',
        phone: '+919876543210',
        appMetadata: {'role': 'member'},
      );
      auth.setMockSession(session, accessToken: 'jwt-mock-123');
      await Future<void>.delayed(Duration.zero);

      expect(auth.isAuthenticated, isTrue);
      expect(auth.currentUserId, 'user-123');
      expect((await auth.getAccessToken()).getOrThrow(), 'jwt-mock-123');

      final signOutRes = await auth.signOut();
      await Future<void>.delayed(Duration.zero);

      expect(signOutRes.isSuccess, isTrue);
      expect(auth.isAuthenticated, isFalse);
      expect(emitted.length, 2);
      expect(emitted.first.userId, 'user-123');
      expect(emitted.last.isAuthenticated, isFalse);
    });
  });

  group('Typed Service Boundary & Safe Failure Handling', () {
    test('MockSupabaseServiceBoundary handles Edge Functions and table ops', () async {
      final boundary = MockSupabaseServiceBoundary();
      boundary.seedTable('profiles', [
        {'id': 'u1', 'name': 'Asha'},
        {'id': 'u2', 'name': 'Ravi'},
      ]);

      final rowsRes = await boundary.selectRows<String>(
        table: 'profiles',
        filters: {'id': 'u1'},
        fromJson: (row) => row['name'] as String,
      );
      expect(rowsRes.getOrThrow(), ['Asha']);

      final insertRes = await boundary.insertRow<String>(
        table: 'profiles',
        values: {'id': 'u3', 'name': 'Meera'},
        fromJson: (row) => row['name'] as String,
      );
      expect(insertRes.getOrThrow(), 'Meera');

      boundary.registerEdgeHandler('estimate-test', (reqId, idem, payload) async {
        return Result.success(
          EdgeEnvelopeResponse(
            requestId: reqId,
            data: {'calories': 250, 'idem': idem},
            warnings: const ['estimated_portion'],
          ),
        );
      });

      final fnRes = await boundary.invokeEdgeFunction<int>(
        functionName: 'estimate-test',
        requestId: 'req-42',
        idempotencyKey: 'idem-42',
        payload: {'item': 'dosa'},
        fromJson: (json) => json['calories'] as int,
      );
      final envelope = fnRes.getOrThrow();
      expect(envelope.requestId, 'req-42');
      expect(envelope.data, 250);
      expect(envelope.warnings, ['estimated_portion']);

      final missingFn = await boundary.invokeEdgeFunction<Map<String, dynamic>>(
        functionName: 'unregistered-fn',
        fromJson: (j) => j,
      );
      expect(missingFn.isFailure, isTrue);
      expect(missingFn.failureOrNull, isA<ThirdPartyFailure>());
    });

    test('SupabaseFailureMapper maps SDK exceptions safely to FK-xxxx Failures', () {
      const mapper = SupabaseFailureMapper();

      expect(
        mapper.map(const AuthException('invalid token', statusCode: '401')),
        isA<AuthFailure>().having((f) => f.code, 'code', FailureCodes.authRequired),
      );
      expect(
        mapper.map(const AuthException('forbidden', statusCode: '403')),
        isA<AuthZFailure>().having((f) => f.code, 'code', FailureCodes.accessDenied),
      );
      expect(
        mapper.map(const PostgrestException(message: 'rls', code: '42501')),
        isA<AuthZFailure>(),
      );
      expect(
        mapper.map(const PostgrestException(message: 'dup', code: '23505')),
        isA<ConflictFailure>(),
      );
      expect(
        mapper.map(const PostgrestException(message: 'bad input', code: '22P02')),
        isA<ValidationFailure>(),
      );
      expect(
        mapper.map(
          FunctionException(
            status: 422,
            details: {
              'error': {
                'code': FailureCodes.aiLowConfidence,
                'message': 'Please confirm meal items.',
                'retryable': false,
                'request_id': 'req-ai-1',
              },
            },
          ),
        ),
        isA<AIFailure>()
            .having((f) => f.code, 'code', FailureCodes.aiLowConfidence)
            .having((f) => f.requestId, 'requestId', 'req-ai-1'),
      );
      expect(
        mapper.map(TimeoutException('timed out')),
        isA<NetworkFailure>().having((f) => f.retryable, 'retryable', isTrue),
      );
      expect(
        mapper.map(const SocketException('offline')),
        isA<NetworkFailure>(),
      );

      final internal = mapper.map(StateError('secret_db_password=12345'));
      expect(internal, isA<InternalFailure>());
      expect(internal.message.contains('12345'), isFalse);
    });
  });
}
