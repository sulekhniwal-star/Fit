import 'dart:async';

import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/repository/syncable_entity.dart';
import 'package:fitkarma/features/health_tracking/data/medication_local_cipher.dart';

/// Generic encrypted local-first [ILocalSyncDataSource] for sensitive health entities.
class EncryptedJsonLocalDataSource<T extends SyncableEntity>
    implements ILocalSyncDataSource<T> {
  final MedicationLocalCipher _cipher;
  final T Function(Map<String, dynamic> json) _fromJson;
  final T Function(T entity, bool isSynced, DateTime? lastSyncedAt) _withSync;
  final Map<String, String> _encryptedStore = {};
  final StreamController<List<T>> _controller =
      StreamController<List<T>>.broadcast();

  EncryptedJsonLocalDataSource({
    required this._cipher,
    required this._fromJson,
    required this._withSync,
  });

  String? rawEncryptedPayload(String id) => _encryptedStore[id];

  T _decrypt(String envelope) => _fromJson(_cipher.decryptJson(envelope));

  String _encrypt(T entity) {
    final json = {
      ...entity.toSyncJson(),
      'is_synced': entity.isSynced,
      if (entity.lastSyncedAt != null)
        'last_synced_at': entity.lastSyncedAt!.toUtc().toIso8601String(),
    };
    return _cipher.encryptJson(json);
  }

  List<T> _snapshot() =>
      _encryptedStore.values.map(_decrypt).toList(growable: false);

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(_snapshot());
    }
  }

  @override
  Future<T?> getById(String id) async {
    final raw = _encryptedStore[id];
    if (raw == null) return null;
    return _decrypt(raw);
  }

  @override
  Future<List<T>> getAll() async => _snapshot();

  @override
  Stream<T?> watchById(String id) {
    return Stream<T?>.multi((emitter) {
      final initial = _encryptedStore[id];
      emitter.add(initial == null ? null : _decrypt(initial));
      final sub = _controller.stream.listen(
        (_) {
          final raw = _encryptedStore[id];
          emitter.add(raw == null ? null : _decrypt(raw));
        },
        onError: emitter.addError,
        onDone: emitter.close,
      );
      emitter.onCancel = sub.cancel;
    });
  }

  @override
  Stream<List<T>> watchAll() {
    return Stream<List<T>>.multi((emitter) {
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
    T entity, {
    required bool isSynced,
    DateTime? lastSyncedAt,
  }) async {
    final updated = _withSync(entity, isSynced, lastSyncedAt);
    _encryptedStore[entity.syncEntityId] = _encrypt(updated);
    _emit();
  }

  @override
  Future<void> deleteLocal(String id) async {
    _encryptedStore.remove(id);
    _emit();
  }

  Future<void> dispose() => _controller.close();
}
