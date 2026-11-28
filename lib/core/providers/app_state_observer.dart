import 'package:fitkarma/core/services/logging_service_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Application-level Riverpod ProviderObserver for structured logging of lifecycle events.
base class AppProviderObserver extends ProviderObserver {
  final LoggingServiceContract? logger;

  const AppProviderObserver({this.logger});

  @override
  void didAddProvider(
    ProviderObserverContext context,
    Object? value,
  ) {
    logger?.debug(
      'Provider added: ${context.provider.name ?? context.provider.runtimeType}',
    );
  }

  @override
  void didUpdateProvider(
    ProviderObserverContext context,
    Object? previousValue,
    Object? newValue,
  ) {
    logger?.debug(
      'Provider updated: ${context.provider.name ?? context.provider.runtimeType}',
    );
  }

  @override
  void didDisposeProvider(
    ProviderObserverContext context,
  ) {
    logger?.debug(
      'Provider disposed: ${context.provider.name ?? context.provider.runtimeType}',
    );
  }

  @override
  void providerDidFail(
    ProviderObserverContext context,
    Object error,
    StackTrace stackTrace,
  ) {
    logger?.error(
      'Provider failed: ${context.provider.name ?? context.provider.runtimeType}',
      error,
      stackTrace,
    );
  }
}
