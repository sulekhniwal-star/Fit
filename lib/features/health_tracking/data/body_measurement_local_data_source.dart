import 'dart:async';

import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/features/health_tracking/domain/body_measurements/body_measurement_entry.dart';

/// Reactive local-first [ILocalSyncDataSource] for [BodyMeasurementEntry].
class InMemoryBodyMeasurementLocalDataSource
    implements ILocalSyncDataSource<BodyMeasurementEntry> {
  final Map<String, BodyMeasurementEntry> _store = {};
  final StreamController<List<BodyMeasurementEntry>> _controller =
      StreamController<List<BodyMeasurementEntry>>.broadcast();

  List<BodyMeasurementEntry> _snapshot() =>
      _store.values.toList(growable: false);

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(_snapshot());
    }
  }

  @override
  Future<BodyMeasurementEntry?> getById(String id) async => _store[id];

  @override
  Future<List<BodyMeasurementEntry>> getAll() async => _snapshot();

  @override
  Stream<BodyMeasurementEntry?> watchById(String id) {
    return Stream<BodyMeasurementEntry?>.multi((emitter) {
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
  Stream<List<BodyMeasurementEntry>> watchAll() {
    return Stream<List<BodyMeasurementEntry>>.multi((emitter) {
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
    BodyMeasurementEntry entity, {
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
