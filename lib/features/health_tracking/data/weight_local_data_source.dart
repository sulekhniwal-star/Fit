import 'dart:async';

import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/features/health_tracking/domain/weight/weight_entry.dart';

/// Reactive local-first [ILocalSyncDataSource] for [WeightEntry].
class InMemoryWeightLocalDataSource implements ILocalSyncDataSource<WeightEntry> {
  final Map<String, WeightEntry> _store = {};
  final StreamController<List<WeightEntry>> _controller =
      StreamController<List<WeightEntry>>.broadcast();

  List<WeightEntry> _snapshot() => _store.values.toList(growable: false);

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(_snapshot());
    }
  }

  @override
  Future<WeightEntry?> getById(String id) async => _store[id];

  @override
  Future<List<WeightEntry>> getAll() async => _snapshot();

  @override
  Stream<WeightEntry?> watchById(String id) {
    return Stream<WeightEntry?>.multi((emitter) {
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
  Stream<List<WeightEntry>> watchAll() {
    return Stream<List<WeightEntry>>.multi((emitter) {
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
    WeightEntry entity, {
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
