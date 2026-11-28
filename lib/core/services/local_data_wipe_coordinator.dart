import 'package:fitkarma/core/services/logging_service_contract.dart';

typedef WipeStoreCallback = Future<void> Function(String? userId);

/// Summary of a cross-store local data wipe execution.
class WipeReport {
  final List<String> wipedStores;
  final Map<String, Object> failedStores;

  const WipeReport({
    required this.wipedStores,
    required this.failedStores,
  });

  bool get allSucceeded => failedStores.isEmpty;
}

/// Coordinates sequential, fault-tolerant local data wiping across storage domains.
abstract interface class ILocalDataWipeCoordinator {
  void registerWipeableStore(String storeName, WipeStoreCallback wipeFn);
  void unregisterStore(String storeName);
  Future<WipeReport> wipeAll({String? userId});
}

/// Default [ILocalDataWipeCoordinator] implementation.
///
/// Isolates failures in individual stores so all remaining stores still wipe.
class LocalDataWipeCoordinator implements ILocalDataWipeCoordinator {
  final LoggingServiceContract? _logger;
  final Map<String, WipeStoreCallback> _stores = {};

  LocalDataWipeCoordinator({LoggingServiceContract? logger})
    : _logger = logger;

  @override
  void registerWipeableStore(String storeName, WipeStoreCallback wipeFn) {
    _stores[storeName] = wipeFn;
  }

  @override
  void unregisterStore(String storeName) {
    _stores.remove(storeName);
  }

  @override
  Future<WipeReport> wipeAll({String? userId}) async {
    final wiped = <String>[];
    final failed = <String, Object>{};

    for (final entry in _stores.entries) {
      try {
        await entry.value(userId);
        wiped.add(entry.key);
      } catch (err, st) {
        failed[entry.key] = err;
        _logger?.error(
          'Local store wipe failed for ${entry.key}',
          err,
          st,
        );
      }
    }

    _logger?.info('Local data wipe completed', {
      'wipedCount': wiped.length,
      'failedCount': failed.length,
    });

    return WipeReport(
      wipedStores: List<String>.unmodifiable(wiped),
      failedStores: Map<String, Object>.unmodifiable(failed),
    );
  }
}
