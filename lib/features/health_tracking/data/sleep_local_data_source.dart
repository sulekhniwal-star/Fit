import 'dart:async';

import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/features/health_tracking/domain/sleep/sleep_entry.dart';

/// Reactive local-first [ILocalSyncDataSource] for [SleepEntry].
class InMemorySleepLocalDataSource implements ILocalSyncDataSource<SleepEntry> {
  final Map<String, SleepEntry> _store = {};
  final StreamController<List<SleepEntry>> _controller =
      StreamController<List<SleepEntry>>.broadcast();

  List<SleepEntry> _snapshot() => _store.values.toList(growable: false);

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(_snapshot());
    }
  }

  @override
  Future<SleepEntry?> getById(String id) async => _store[id];

  @override
  Future<List<SleepEntry>> getAll() async => _snapshot();

  @override
  Stream<SleepEntry?> watchById(String id) {
    return Stream<SleepEntry?>.multi((emitter) {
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
  Stream<List<SleepEntry>> watchAll() {
    return Stream<List<SleepEntry>>.multi((emitter) {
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
    SleepEntry entity, {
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
