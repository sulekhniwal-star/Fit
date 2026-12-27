import 'dart:async';

import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/features/health_tracking/data/medication_local_cipher.dart';
import 'package:fitkarma/features/health_tracking/domain/medications/medication_record.dart';

/// Encrypted local-first [ILocalSyncDataSource] for [MedicationRecord].
///
/// Stores only ciphertext envelopes in [_encryptedStore] and decrypts on read.
class EncryptedMedicationLocalDataSource
    implements ILocalSyncDataSource<MedicationRecord> {
  final MedicationLocalCipher _cipher;
  final Map<String, String> _encryptedStore = {};
  final StreamController<List<MedicationRecord>> _controller =
      StreamController<List<MedicationRecord>>.broadcast();

  EncryptedMedicationLocalDataSource({required this._cipher});

  /// Exposes the raw stored ciphertext envelope for security/encryption tests.
  String? rawEncryptedPayload(String id) => _encryptedStore[id];

  MedicationRecord _decrypt(String envelope) {
    final json = _cipher.decryptJson(envelope);
    return MedicationRecord.fromJson(json);
  }

  String _encrypt(MedicationRecord entity) {
    final json = {
      ...entity.toSyncJson(),
      'is_synced': entity.isSynced,
      if (entity.lastSyncedAt != null)
        'last_synced_at': entity.lastSyncedAt!.toUtc().toIso8601String(),
    };
    return _cipher.encryptJson(json);
  }

  List<MedicationRecord> _snapshot() =>
      _encryptedStore.values.map(_decrypt).toList(growable: false);

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(_snapshot());
    }
  }

  @override
  Future<MedicationRecord?> getById(String id) async {
    final raw = _encryptedStore[id];
    if (raw == null) return null;
    return _decrypt(raw);
  }

  @override
  Future<List<MedicationRecord>> getAll() async => _snapshot();

  @override
  Stream<MedicationRecord?> watchById(String id) {
    return Stream<MedicationRecord?>.multi((emitter) {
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
  Stream<List<MedicationRecord>> watchAll() {
    return Stream<List<MedicationRecord>>.multi((emitter) {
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
    MedicationRecord entity, {
    required bool isSynced,
    DateTime? lastSyncedAt,
  }) async {
    final updated = entity.copyWith(
      isSynced: isSynced,
      lastSyncedAt: lastSyncedAt ?? entity.lastSyncedAt,
    );
    _encryptedStore[entity.id] = _encrypt(updated);
    _emit();
  }

  @override
  Future<void> deleteLocal(String id) async {
    _encryptedStore.remove(id);
    _emit();
  }

  Future<void> dispose() => _controller.close();
}
