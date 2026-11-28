import 'dart:async';
import 'dart:io';

import 'package:fitkarma/core/errors/failure.dart';
import 'package:fitkarma/core/services/logging_service_contract.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Maps Supabase SDK, Edge Function, and network exceptions into safe [Failure]s.
///
/// Guarantees that raw SQL details, stack traces, and credentials are never
/// surfaced in user-facing [Failure.message] strings.
class SupabaseFailureMapper {
  final LoggingServiceContract? _logger;

  const SupabaseFailureMapper({this._logger});

  Failure map(Object error, {StackTrace? stackTrace, String? requestId}) {
    if (error is Failure) {
      return error;
    }

    if (error is AuthException) {
      _logger?.warning(
        'Supabase auth failure (status: ${error.statusCode}, requestId: $requestId)',
      );
      final status = int.tryParse(error.statusCode ?? '');
      if (status == 403) {
        return AuthZFailure(requestId: requestId);
      }
      return AuthFailure(requestId: requestId);
    }

    if (error is FunctionException) {
      final mapped = _mapFunctionException(error, requestId: requestId);
      _logger?.warning(
        'Supabase Edge Function failure (status: ${error.status}, code: ${mapped.code}, requestId: $requestId)',
      );
      return mapped;
    }

    if (error is PostgrestException) {
      _logger?.warning(
        'Supabase PostgREST failure (code: ${error.code}, requestId: $requestId)',
      );
      return _mapPostgrestException(error, requestId: requestId);
    }

    if (error is StorageException) {
      _logger?.warning(
        'Supabase Storage failure (status: ${error.statusCode}, requestId: $requestId)',
      );
      final status = int.tryParse(error.statusCode ?? '');
      if (status == 401) return AuthFailure(requestId: requestId);
      if (status == 403) return AuthZFailure(requestId: requestId);
      return ThirdPartyFailure(
        message: 'Storage service is temporarily unavailable.',
        requestId: requestId,
      );
    }

    if (error is TimeoutException || error is SocketException) {
      _logger?.warning(
        'Supabase network/timeout failure (${error.runtimeType}, requestId: $requestId)',
      );
      return NetworkFailure(requestId: requestId);
    }

    _logger?.error(
      'Unexpected Supabase boundary error (requestId: $requestId)',
      error,
      stackTrace,
    );
    return InternalFailure(requestId: requestId);
  }

  Failure _mapFunctionException(
    FunctionException error, {
    String? requestId,
  }) {
    final details = error.details;
    if (details is Map<String, dynamic>) {
      final envelopeError = details['error'];
      if (envelopeError is Map<String, dynamic>) {
        return Failure.fromJson({
          ...envelopeError,
          if (requestId != null && envelopeError['request_id'] == null)
            'request_id': requestId,
        });
      }
      if (details['code'] is String) {
        return Failure.fromJson({
          ...details,
          if (requestId != null && details['request_id'] == null)
            'request_id': requestId,
        });
      }
    }

    return switch (error.status) {
      401 => AuthFailure(requestId: requestId),
      403 => AuthZFailure(requestId: requestId),
      400 || 422 => ValidationFailure(requestId: requestId),
      409 => ConflictFailure(requestId: requestId),
      502 || 503 || 504 => ThirdPartyFailure(requestId: requestId),
      _ => InternalFailure(requestId: requestId),
    };
  }

  Failure _mapPostgrestException(
    PostgrestException error, {
    String? requestId,
  }) {
    final code = error.code ?? '';
    // 42501: insufficient_privilege (RLS violation)
    if (code == '42501') {
      return AuthZFailure(requestId: requestId);
    }
    // 23505: unique_violation
    if (code == '23505') {
      return ConflictFailure(requestId: requestId);
    }
    // 22xxx / 23xxx data/constraint validation errors
    if (code.startsWith('22') || code.startsWith('23')) {
      return ValidationFailure(requestId: requestId);
    }
    // PGRST301 / JWT errors
    if (code.startsWith('PGRST3')) {
      return AuthFailure(requestId: requestId);
    }
    return ThirdPartyFailure(
      message: 'Could not complete the data request. Please try again.',
      requestId: requestId,
    );
  }
}
