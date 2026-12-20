import 'dart:async';

import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/features/health_tracking/domain/water/water_entry.dart';

/// Reactive local-first [ILocalSyncDataSource] for [WaterEntry].
class InMemoryWaterLocalDataSource implements ILocalSyncDataSource<WaterEntry> {
  final Map<String, WaterEntry> _store = {};
  final StreamController<List<WaterEntry>> _controller =
      StreamController<List<WaterEntry>>.broadcast();

  List<WaterEntry> _snapshot() => _store.values.toList(growable: false);

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(_snapshot());
    }
  }

  @override
  Future<WaterEntry?> getById(String id) async => _store[id];

  @override
  Future<List<WaterEntry>> getAll() async => _snapshot();

  @override
  Stream<WaterEntry?> watchById(String id) {
    return Stream<WaterEntry?>.multi((emitter) {
      emitter.add(_store[id]);
      final sub = _controller.stream.listen(
        (_) => emitter.add(_store[id]),
        onError: emitter.addError,
        onDone: emitter.close,
      );
      emitter.onCancel = sub.cancel;
    });
  }

  @override
  Stream<List<WaterEntry>> watchAll() {
    return Stream<List<WaterEntry>>.multi((emitter) {
      emitter.add(_snapshot());
      final sub = _controller.stream.listen(
        emitter.add,
        onError: emitter.addError,
        onDone: emitter.close,
      );
      emitter.onCancel = sub.cancel;
    });
  }

  @override
  Future<void> upsertLocal(
    WaterEntry entity, {
    required bool isSynced,
    DateTime? lastSyncedAt,
  }) async {
    _store[entity.id] = entity.copyWith(
      isSynced: isSynced,
      lastSyncedAt: lastSyncedAt ?? entity.lastSyncedAt,
    );
    _emit();
  }

  @override
  Future<void> deleteLocal(String id) async {
    _store.remove(id);
    _emit();
  }

  Future<void> dispose() => _controller.close();
}
