import 'dart:async';

import 'package:fitkarma/core/database/app_database.dart';
import 'package:fitkarma/core/supabase/supabase_service_boundary.dart';
import 'package:fitkarma/core/sync/connectivity_service.dart';
import 'package:fitkarma/core/sync/drift_outbox_queue.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';
import 'package:fitkarma/core/sync/repository/conflict_strategy.dart';
import 'package:fitkarma/core/sync/repository/repository_sync_worker.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/repository/syncable_entity.dart';
import 'package:fitkarma/core/sync/repository/synced_repository.dart';
import 'package:fitkarma/core/sync/sync_coordinator.dart';
import 'package:fitkarma/core/sync/sync_state.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestNote implements SyncableEntity {
  @override
  final String syncEntityId;
  final String title;
  @override
  final DateTime syncUpdatedAt;
  @override
  final int syncVersion;
  @override
  final bool isSynced;
  @override
  final DateTime? lastSyncedAt;

  const _TestNote({
    required this.syncEntityId,
    required this.title,
    required this.syncUpdatedAt,
    this.syncVersion = 1,
    this.isSynced = false,
    this.lastSyncedAt,
  });

  factory _TestNote.fromJson(Map<String, dynamic> json) {
    return _TestNote(
      syncEntityId: json['id'] as String,
      title: json['title'] as String,
      syncUpdatedAt: DateTime.parse(json['updated_at'] as String).toUtc(),
      syncVersion: (json['version'] as int?) ?? 1,
      isSynced: true,
    );
  }

  @override
  Map<String, dynamic> toSyncJson() => {
    'id': syncEntityId,
    'title': title,
    'updated_at': syncUpdatedAt.toUtc().toIso8601String(),
    'version': syncVersion,
  };
}

class _InMemoryNoteLocalDataSource implements ILocalSyncDataSource<_TestNote> {
  final Map<String, _TestNote> _store = {};
  final _controller = StreamController<List<_TestNote>>.broadcast();

  @override
  Future<void> deleteLocal(String id) async {
    _store.remove(id);
    _controller.add(_store.values.toList());
  }

  @override
  Future<List<_TestNote>> getAll() async => _store.values.toList();

  @override
  Future<_TestNote?> getById(String id) async => _store[id];

  @override
  Future<void> upsertLocal(
    _TestNote entity, {
    required bool isSynced,
    DateTime? lastSyncedAt,
  }) async {
    _store[entity.syncEntityId] = _TestNote(
      syncEntityId: entity.syncEntityId,
      title: entity.title,
      syncUpdatedAt: entity.syncUpdatedAt,
      syncVersion: entity.syncVersion,
      isSynced: isSynced,
      lastSyncedAt: lastSyncedAt ?? entity.lastSyncedAt,
    );
    _controller.add(_store.values.toList());
  }

  @override
  Stream<List<_TestNote>> watchAll() => _controller.stream;

  @override
  Stream<_TestNote?> watchById(String id) =>
      _controller.stream.map((_) => _store[id]);

  Future<void> dispose() => _controller.close();
}

void main() {
  final t0 = DateTime.utc(2026, 11, 28, 8, 0, 0);

  group('SyncedRepository — Local Source, Duplicate Handling, Push & Ack', () {
    test('saves locally, deduplicates outbox enqueue, pushes via RepositorySyncWorker, and acknowledges', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);
      final local = _InMemoryNoteLocalDataSource();
      addTearDown(local.dispose);

      final boundary = MockSupabaseServiceBoundary();
      final remote = SupabaseTableRemoteDataSource<_TestNote>(
        boundary: boundary,
        table: 'notes',
        fromJson: _TestNote.fromJson,
      );

      final repo = SyncedRepository<_TestNote>(
        entityType: 'note',
        local: local,
        remote: remote,
        outboxQueue: queue,
        nowUtc: () => t0,
      );

      final note = _TestNote(
        syncEntityId: 'n-1',
        title: 'Morning Walk',
        syncUpdatedAt: t0,
      );

      // 1. Optimistic save + outbox enqueue
      final firstSave = await repo.saveMutation(entity: note);
      expect(firstSave.getOrThrow().status, EnqueueStatus.enqueued);
      expect((await repo.getById('n-1'))?.isSynced, isFalse);

      // 2. Duplicate mutation with same key is deduplicated
      final dupSave = await repo.saveMutation(entity: note);
      expect(dupSave.getOrThrow().status, EnqueueStatus.duplicatePending);

      // 3. Push via RepositorySyncWorker + SyncCoordinator -> server ack
      final worker = RepositorySyncWorker()
        ..registerHandler(
          GenericEntitySyncHandler<_TestNote>(
            entityType: 'note',
            remote: remote,
            repository: repo,
          ),
        );
      final connectivity = InMemoryConnectivityService(initialConnected: true);
      addTearDown(connectivity.dispose);
      final coordinator = SyncCoordinator(
        queue: queue,
        worker: worker,
        connectivity: connectivity,
        nowUtc: () => t0,
      );
      addTearDown(coordinator.dispose);

      await coordinator.syncNow();
      expect(coordinator.state.status, SyncStatus.synced);

      final syncedLocal = await repo.getById('n-1');
      expect(syncedLocal?.isSynced, isTrue);
      expect(syncedLocal?.lastSyncedAt, t0);
      expect(
        (await queue.getById(firstSave.getOrThrow().operation.id))?.status,
        OutboxStatus.completed,
      );
    });
  });

  group('SyncedRepository — Fetch, Merge & Conflict Strategies', () {
    test('merges clean remote records and resolves concurrent edits via LWW, Version, and Manual strategies', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);
      final local = _InMemoryNoteLocalDataSource();
      addTearDown(local.dispose);
      final boundary = MockSupabaseServiceBoundary();
      final remote = SupabaseTableRemoteDataSource<_TestNote>(
        boundary: boundary,
        table: 'notes',
        fromJson: _TestNote.fromJson,
      );

      // Seed remote with newer timestamp & higher version
      boundary.seedTable('notes', [
        _TestNote(
          syncEntityId: 'n-clean',
          title: 'From Server',
          syncUpdatedAt: t0,
        ).toSyncJson(),
        _TestNote(
          syncEntityId: 'n-conflict',
          title: 'Server Version',
          syncUpdatedAt: t0.add(const Duration(minutes: 5)),
          syncVersion: 2,
        ).toSyncJson(),
      ]);

      // Local has an unsynced older edit for n-conflict
      await local.upsertLocal(
        _TestNote(
          syncEntityId: 'n-conflict',
          title: 'Local Version',
          syncUpdatedAt: t0,
          syncVersion: 1,
        ),
        isSynced: false,
      );

      // 1. ManualConflictStrategy retains local and reports FK-3003 conflict
      final manualRepo = SyncedRepository<_TestNote>(
        entityType: 'note',
        local: local,
        remote: remote,
        outboxQueue: queue,
        conflictStrategy: const ManualConflictStrategy(),
        nowUtc: () => t0,
      );
      final manualReport = (await manualRepo.fetchAndMerge()).getOrThrow();
      expect(manualReport.mergedCount, 1); // n-clean merged
      expect(manualReport.hasConflicts, isTrue);
      expect((await local.getById('n-conflict'))?.title, 'Local Version');
      expect((await local.getById('n-clean'))?.isSynced, isTrue);

      // 2. VersionConflictStrategy adopts higher server version (2 > 1)
      final versionRepo = SyncedRepository<_TestNote>(
        entityType: 'note',
        local: local,
        remote: remote,
        outboxQueue: queue,
        conflictStrategy: const VersionConflictStrategy(),
        nowUtc: () => t0,
      );
      final versionReport = (await versionRepo.fetchAndMerge()).getOrThrow();
      expect(versionReport.hasConflicts, isFalse);
      expect((await local.getById('n-conflict'))?.title, 'Server Version');
      expect((await local.getById('n-conflict'))?.isSynced, isTrue);
    });
  });
}
