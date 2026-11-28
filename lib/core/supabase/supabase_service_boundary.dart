import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/errors/result.dart';
import 'package:fitkarma/core/supabase/supabase_auth_gateway.dart';
import 'package:fitkarma/core/supabase/supabase_failure_mapper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Typed response envelope returned by FitKarma Edge Functions per Brain/api_contract.md.
class EdgeEnvelopeResponse<T> {
  final String requestId;
  final T data;
  final List<String> warnings;

  const EdgeEnvelopeResponse({
    required this.requestId,
    required this.data,
    this.warnings = const [],
  });
}

/// Typed client-side Supabase service boundary.
///
/// Feature modules depend on this contract rather than raw [SupabaseClient]
/// internals, ensuring consistent envelope handling and safe [Failure] mapping.
abstract class SupabaseServiceBoundary {
  bool get isMockMode;
  SupabaseAuthGateway get auth;

  Future<Result<EdgeEnvelopeResponse<T>>> invokeEdgeFunction<T>({
    required String functionName,
    Map<String, dynamic> payload = const {},
    String? requestId,
    String? idempotencyKey,
    required T Function(Map<String, dynamic> json) fromJson,
  });

  Future<Result<List<T>>> selectRows<T>({
    required String table,
    String columns = '*',
    Map<String, Object?> filters = const {},
    int? limit,
    required T Function(Map<String, dynamic> row) fromJson,
  });

  Future<Result<T>> insertRow<T>({
    required String table,
    required Map<String, dynamic> values,
    required T Function(Map<String, dynamic> row) fromJson,
  });

  Future<Result<T>> rpc<T>({
    required String functionName,
    Map<String, dynamic> params = const {},
    required T Function(dynamic data) fromJson,
  });

  Future<Result<bool>> healthCheck();
}

/// Live [SupabaseServiceBoundary] backed by [SupabaseClient].
class LiveSupabaseServiceBoundary implements SupabaseServiceBoundary {
  final SupabaseClient _client;
  final SupabaseAuthGateway _authGateway;
  final SupabaseFailureMapper _failureMapper;
  int _requestCounter = 0;

  LiveSupabaseServiceBoundary({
    required this._client,
    required this._authGateway,
    this._failureMapper = const SupabaseFailureMapper(),
  });

  @override
  bool get isMockMode => false;

  @override
  SupabaseAuthGateway get auth => _authGateway;

  String _nextRequestId() {
    _requestCounter++;
    return 'fk-${DateTime.now().microsecondsSinceEpoch}-$_requestCounter';
  }

  @override
  Future<Result<EdgeEnvelopeResponse<T>>> invokeEdgeFunction<T>({
    required String functionName,
    Map<String, dynamic> payload = const {},
    String? requestId,
    String? idempotencyKey,
    required T Function(Map<String, dynamic> json) fromJson,
  }) async {
    final effectiveRequestId = requestId ?? _nextRequestId();
    try {
      final response = await _client.functions.invoke(
        functionName,
        body: {
          'request_id': effectiveRequestId,
          'idempotency_key': ?idempotencyKey,
          'payload': payload,
        },
      );

      final body = response.data;
      if (body is! Map<String, dynamic>) {
        return Result.failure(
          ThirdPartyFailure(
            message: 'Unexpected response format from server.',
            requestId: effectiveRequestId,
          ),
        );
      }

      final envelopeError = body['error'];
      if (envelopeError is Map<String, dynamic>) {
        return Result.failure(
          Failure.fromJson({
            ...envelopeError,
            if (envelopeError['request_id'] == null)
              'request_id': effectiveRequestId,
          }),
        );
      }

      final rawData = body['data'];
      final dataMap = rawData is Map<String, dynamic>
          ? rawData
          : <String, dynamic>{};
      final rawWarnings = body['warnings'];
      final warnings = rawWarnings is List
          ? rawWarnings.whereType<String>().toList(growable: false)
          : const <String>[];

      return Result.success(
        EdgeEnvelopeResponse<T>(
          requestId: (body['request_id'] as String?) ?? effectiveRequestId,
          data: fromJson(dataMap),
          warnings: warnings,
        ),
      );
    } catch (e, st) {
      return Result.failure(
        _failureMapper.map(e, stackTrace: st, requestId: effectiveRequestId),
      );
    }
  }

  @override
  Future<Result<List<T>>> selectRows<T>({
    required String table,
    String columns = '*',
    Map<String, Object?> filters = const {},
    int? limit,
    required T Function(Map<String, dynamic> row) fromJson,
  }) async {
    try {
      PostgrestFilterBuilder<List<Map<String, dynamic>>> query = _client
          .from(table)
          .select(columns);

      for (final entry in filters.entries) {
        final value = entry.value;
        if (value == null) {
          query = query.filter(entry.key, 'is', null);
        } else {
          query = query.eq(entry.key, value);
        }
      }

      final rows = limit != null ? await query.limit(limit) : await query;
      return Result.success(rows.map(fromJson).toList(growable: false));
    } catch (e, st) {
      return Result.failure(_failureMapper.map(e, stackTrace: st));
    }
  }

  @override
  Future<Result<T>> insertRow<T>({
    required String table,
    required Map<String, dynamic> values,
    required T Function(Map<String, dynamic> row) fromJson,
  }) async {
    try {
      final row = await _client.from(table).insert(values).select().single();
      return Result.success(fromJson(row));
    } catch (e, st) {
      return Result.failure(_failureMapper.map(e, stackTrace: st));
    }
  }

  @override
  Future<Result<T>> rpc<T>({
    required String functionName,
    Map<String, dynamic> params = const {},
    required T Function(dynamic data) fromJson,
  }) async {
    try {
      final data = await _client.rpc(functionName, params: params);
      return Result.success(fromJson(data));
    } catch (e, st) {
      return Result.failure(_failureMapper.map(e, stackTrace: st));
    }
  }

  @override
  Future<Result<bool>> healthCheck() async {
    final result = await invokeEdgeFunction<Map<String, dynamic>>(
      functionName: 'health-check',
      fromJson: (json) => json,
    );
    return result.map((res) => res.data['status'] == 'ok');
  }
}

typedef MockEdgeHandler =
    Future<Result<EdgeEnvelopeResponse<Map<String, dynamic>>>> Function(
      String requestId,
      String? idempotencyKey,
      Map<String, dynamic> payload,
    );

/// Mock [SupabaseServiceBoundary] for booting and testing without production
/// credentials.
class MockSupabaseServiceBoundary implements SupabaseServiceBoundary {
  final MockSupabaseAuthGateway _authGateway;
  final Map<String, MockEdgeHandler> _edgeHandlers = {};
  final Map<String, List<Map<String, dynamic>>> _tables = {};
  int _requestCounter = 0;

  MockSupabaseServiceBoundary({MockSupabaseAuthGateway? authGateway})
    : _authGateway = authGateway ?? MockSupabaseAuthGateway();

  @override
  bool get isMockMode => true;

  @override
  SupabaseAuthGateway get auth => _authGateway;

  void registerEdgeHandler(String functionName, MockEdgeHandler handler) {
    _edgeHandlers[functionName] = handler;
  }

  void seedTable(String table, List<Map<String, dynamic>> rows) {
    _tables[table] = rows.map((r) => Map<String, dynamic>.from(r)).toList();
  }

  @override
  Future<Result<EdgeEnvelopeResponse<T>>> invokeEdgeFunction<T>({
    required String functionName,
    Map<String, dynamic> payload = const {},
    String? requestId,
    String? idempotencyKey,
    required T Function(Map<String, dynamic> json) fromJson,
  }) async {
    _requestCounter++;
    final effectiveRequestId = requestId ?? 'mock-req-$_requestCounter';
    final handler = _edgeHandlers[functionName];
    if (handler != null) {
      final res = await handler(effectiveRequestId, idempotencyKey, payload);
      return res.map(
        (env) => EdgeEnvelopeResponse<T>(
          requestId: env.requestId,
          data: fromJson(env.data),
          warnings: env.warnings,
        ),
      );
    }

    if (functionName == 'health-check') {
      return Result.success(
        EdgeEnvelopeResponse<T>(
          requestId: effectiveRequestId,
          data: fromJson({
            'status': 'ok',
            'service': 'fitkarma-edge-mock',
            'environment': 'mock',
          }),
        ),
      );
    }

    return Result.failure(
      ThirdPartyFailure(
        message: 'Mock Edge Function "$functionName" is not registered.',
        requestId: effectiveRequestId,
      ),
    );
  }

  @override
  Future<Result<List<T>>> selectRows<T>({
    required String table,
    String columns = '*',
    Map<String, Object?> filters = const {},
    int? limit,
    required T Function(Map<String, dynamic> row) fromJson,
  }) async {
    final rows = _tables[table] ?? const [];
    Iterable<Map<String, dynamic>> filtered = rows.where((row) {
      for (final entry in filters.entries) {
        if (row[entry.key] != entry.value) return false;
      }
      return true;
    });
    if (limit != null) {
      filtered = filtered.take(limit);
    }
    return Result.success(filtered.map(fromJson).toList(growable: false));
  }

  @override
  Future<Result<T>> insertRow<T>({
    required String table,
    required Map<String, dynamic> values,
    required T Function(Map<String, dynamic> row) fromJson,
  }) async {
    final copy = Map<String, dynamic>.from(values);
    _tables.putIfAbsent(table, () => []).add(copy);
    return Result.success(fromJson(copy));
  }

  @override
  Future<Result<T>> rpc<T>({
    required String functionName,
    Map<String, dynamic> params = const {},
    required T Function(dynamic data) fromJson,
  }) async {
    return Result.failure(
      ThirdPartyFailure(
        message: 'Mock RPC "$functionName" is not registered.',
      ),
    );
  }

  @override
  Future<Result<bool>> healthCheck() async => const Result.success(true);
}
