import 'dart:async';

import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/features/health_tracking/domain/habits/habit_entity.dart';

/// Reactive local-first [ILocalSyncDataSource] for [HabitEntity].
class InMemoryHabitLocalDataSource implements ILocalSyncDataSource<HabitEntity> {
  final Map<String, HabitEntity> _store = {};
  final StreamController<List<HabitEntity>> _controller =
      StreamController<List<HabitEntity>>.broadcast();

  List<HabitEntity> _snapshot() => _store.values.toList(growable: false);

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(_snapshot());
    }
  }

  @override
  Future<HabitEntity?> getById(String id) async => _store[id];

  @override
  Future<List<HabitEntity>> getAll() async => _snapshot();

  @override
  Stream<HabitEntity?> watchById(String id) {
    return Stream<HabitEntity?>.multi((emitter) {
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
  Stream<List<HabitEntity>> watchAll() {
    return Stream<List<HabitEntity>>.multi((emitter) {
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
    HabitEntity entity, {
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
