import 'dart:async';

import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/features/health_tracking/domain/mood/mood_entry.dart';

/// Reactive local-first [ILocalSyncDataSource] for [MoodEntry].
class InMemoryMoodLocalDataSource implements ILocalSyncDataSource<MoodEntry> {
  final Map<String, MoodEntry> _store = {};
  final StreamController<List<MoodEntry>> _controller =
      StreamController<List<MoodEntry>>.broadcast();

  List<MoodEntry> _snapshot() => _store.values.toList(growable: false);

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(_snapshot());
    }
  }

  @override
  Future<MoodEntry?> getById(String id) async => _store[id];

  @override
  Future<List<MoodEntry>> getAll() async => _snapshot();

  @override
  Stream<MoodEntry?> watchById(String id) {
    return Stream<MoodEntry?>.multi((emitter) {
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
  Stream<List<MoodEntry>> watchAll() {
    return Stream<List<MoodEntry>>.multi((emitter) {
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
    MoodEntry entity, {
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
