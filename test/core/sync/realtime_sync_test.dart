import 'dart:async';

import 'package:fitkarma/core/database/app_database.dart';
import 'package:fitkarma/core/supabase/supabase_service_boundary.dart';
import 'package:fitkarma/core/sync/connectivity_service.dart';
import 'package:fitkarma/core/sync/drift_outbox_queue.dart';
import 'package:fitkarma/core/sync/outbox_models.dart';
import 'package:fitkarma/core/sync/realtime/realtime_channel_gateway.dart';
import 'package:fitkarma/core/sync/realtime/realtime_models.dart';
import 'package:fitkarma/core/sync/realtime/realtime_sync_bridge.dart';
import 'package:fitkarma/core/sync/repository/repository_sync_worker.dart';
import 'package:fitkarma/core/sync/repository/sync_data_sources.dart';
import 'package:fitkarma/core/sync/repository/syncable_entity.dart';
import 'package:fitkarma/core/sync/repository/synced_repository.dart';
import 'package:fitkarma/core/sync/sync_coordinator.dart';
import 'package:flutter_test/flutter_test.dart';

class _RealtimeRecord implements SyncableEntity {
  @override
  final String syncEntityId;
  final String label;
  @override
  final DateTime syncUpdatedAt;
  @override
  final int syncVersion;
  @override
  final bool isSynced;
  @override
  final DateTime? lastSyncedAt;

  const _RealtimeRecord({
    required this.syncEntityId,
    required this.label,
    required this.syncUpdatedAt,
    this.syncVersion = 1,
    this.isSynced = false,
    this.lastSyncedAt,
  });

  factory _RealtimeRecord.fromJson(Map<String, dynamic> json) {
    return _RealtimeRecord(
      syncEntityId: json['id'] as String,
      label: json['label'] as String,
      syncUpdatedAt: DateTime.parse(json['updated_at'] as String).toUtc(),
      syncVersion: (json['version'] as int?) ?? 1,
      isSynced: true,
    );
  }

  @override
  Map<String, dynamic> toSyncJson() => {
    'id': syncEntityId,
    'label': label,
    'updated_at': syncUpdatedAt.toUtc().toIso8601String(),
    'version': syncVersion,
  };
}

class _MemoryLocalSource implements ILocalSyncDataSource<_RealtimeRecord> {
  final Map<String, _RealtimeRecord> _rows = {};
  int writeCount = 0;

  @override
  Future<void> deleteLocal(String id) async {
    _rows.remove(id);
  }

  @override
  Future<List<_RealtimeRecord>> getAll() async => _rows.values.toList();

  @override
  Future<_RealtimeRecord?> getById(String id) async => _rows[id];

  @override
  Future<void> upsertLocal(
    _RealtimeRecord entity, {
    required bool isSynced,
    DateTime? lastSyncedAt,
  }) async {
    writeCount++;
    _rows[entity.syncEntityId] = _RealtimeRecord(
      syncEntityId: entity.syncEntityId,
      label: entity.label,
      syncUpdatedAt: entity.syncUpdatedAt,
      syncVersion: entity.syncVersion,
      isSynced: isSynced,
      lastSyncedAt: lastSyncedAt ?? entity.lastSyncedAt,
    );
  }

  @override
  Stream<List<_RealtimeRecord>> watchAll() => const Stream.empty();

  @override
  Stream<_RealtimeRecord?> watchById(String id) => const Stream.empty();
}

void main() {
  final t0 = DateTime.utc(2026, 11, 28, 9, 0, 0);

  group('RealtimeSyncBridge — RLS Scoping & Consent Enforcement', () {
    test('subscribes only to consented tables with user_id=eq filter and drops revoked scopes', () async {
      final gateway = MockRealtimeChannelGateway();
      addTearDown(gateway.dispose);
      final bridge = RealtimeSyncBridge(gateway: gateway);
      addTearDown(bridge.dispose);

      var healthEventsReceived = 0;

      bridge.registerTable(
        RealtimeTableRegistration(
          spec: const RealtimeSubscriptionSpec(
            table: 'profiles',
            entityType: 'profile',
            requiredConsent: ConsentScope.baseProfile,
          ),
          onEvent: (_) async {},
          onCatchUpPull: () async {},
        ),
      );
      bridge.registerTable(
        RealtimeTableRegistration(
          spec: const RealtimeSubscriptionSpec(
            table: 'health_observations',
            entityType: 'health_observation',
            requiredConsent: ConsentScope.healthTracking,
          ),
          onEvent: (_) async {
            healthEventsReceived++;
          },
          onCatchUpPull: () async {},
        ),
      );

      await bridge.start(
        userId: 'user-rls-1',
        activeConsents: {ConsentScope.baseProfile},
      );

      expect(gateway.subscribedUserId, 'user-rls-1');
      expect(gateway.activeSpecs.map((s) => s.table).toList(), ['profiles']);
      expect(gateway.appliedFilters, ['user_id=eq.user-rls-1']);

      // Stray event for unconsented table is ignored
      gateway.emitEvent(
        RealtimeChangeEvent(
          table: 'health_observations',
          eventType: RealtimeEventType.insert,
          recordId: 'obs-1',
          newRecord: {'id': 'obs-1'},
          commitTimestamp: t0,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(healthEventsReceived, 0);

      // Granting healthTracking subscribes both; revoking all unsubscribes
      await bridge.updateConsents({
        ConsentScope.baseProfile,
        ConsentScope.healthTracking,
      });
      expect(gateway.activeSpecs.length, 2);

      await bridge.updateConsents({});
      expect(gateway.activeSpecs, isEmpty);
      expect(bridge.status, RealtimeConnectionStatus.disconnected);
    });
  });

  group('SyncedRepository.applyRealtimeEvent — Duplicate, Outbox Echo & Reordered Events', () {
    test('deduplicates outbox self-echoes, duplicate events, and discards stale reordered events', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);
      final local = _MemoryLocalSource();
      final boundary = MockSupabaseServiceBoundary();
      final remote = SupabaseTableRemoteDataSource<_RealtimeRecord>(
        boundary: boundary,
        table: 'records',
        fromJson: _RealtimeRecord.fromJson,
      );

      final repo = SyncedRepository<_RealtimeRecord>(
        entityType: 'record',
        local: local,
        remote: remote,
        outboxQueue: queue,
        nowUtc: () => t0,
      );

      // 1. Outbox self-echo deduplication (already completed in outbox)
      await queue.enqueue(
        OutboxOperation(
          id: 'op-echo-1',
          entityType: 'record',
          entityId: 'rec-1',
          operation: OutboxOperationType.create,
          payload: {'id': 'rec-1', 'label': 'Initial'},
          idempotencyKey: 'idem-echo-1',
          createdAt: t0,
          updatedAt: t0,
        ),
      );
      await queue.markCompleted('op-echo-1');

      final echoRes = await repo.applyRealtimeEvent(
        event: RealtimeChangeEvent(
          table: 'records',
          eventType: RealtimeEventType.insert,
          recordId: 'rec-1',
          newRecord: _RealtimeRecord(
            syncEntityId: 'rec-1',
            label: 'Initial',
            syncUpdatedAt: t0,
          ).toSyncJson(),
          commitTimestamp: t0,
          clientIdempotencyKey: 'idem-echo-1',
        ),
        fromJson: _RealtimeRecord.fromJson,
      );
      expect(echoRes.getOrThrow().mergedCount, 0);
      expect(local.writeCount, 0);

      // 2. Newer remote event (v2, t0 + 10m) applied once; duplicate ignored
      final newerEvent = RealtimeChangeEvent(
        table: 'records',
        eventType: RealtimeEventType.update,
        recordId: 'rec-2',
        newRecord: _RealtimeRecord(
          syncEntityId: 'rec-2',
          label: 'V2 Newer',
          syncUpdatedAt: t0.add(const Duration(minutes: 10)),
          syncVersion: 2,
        ).toSyncJson(),
        commitTimestamp: t0.add(const Duration(minutes: 10)),
      );

      final firstApply = await repo.applyRealtimeEvent(
        event: newerEvent,
        fromJson: _RealtimeRecord.fromJson,
      );
      expect(firstApply.getOrThrow().mergedCount, 1);
      expect((await local.getById('rec-2'))?.label, 'V2 Newer');

      final dupApply = await repo.applyRealtimeEvent(
        event: newerEvent,
        fromJson: _RealtimeRecord.fromJson,
      );
      expect(dupApply.getOrThrow().mergedCount, 0);
      expect(local.writeCount, 1);

      // 3. Reordered stale event (v1, t0) arrives late -> discarded safely
      final staleReordered = RealtimeChangeEvent(
        table: 'records',
        eventType: RealtimeEventType.update,
        recordId: 'rec-2',
        newRecord: _RealtimeRecord(
          syncEntityId: 'rec-2',
          label: 'V1 Stale',
          syncUpdatedAt: t0,
          syncVersion: 1,
        ).toSyncJson(),
        commitTimestamp: t0,
      );

      final staleApply = await repo.applyRealtimeEvent(
        event: staleReordered,
        fromJson: _RealtimeRecord.fromJson,
      );
      expect(staleApply.getOrThrow().mergedCount, 0);
      expect((await local.getById('rec-2'))?.label, 'V2 Newer');
    });
  });

  group('RealtimeSyncBridge — Dropped Events, Reconnect & Graceful Degradation', () {
    test('triggers catch-up pull on reconnect and degrades to polling/manual sync after maxReconnectAttempts', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final queue = DriftOutboxQueue(db.syncOutboxDao, nowUtc: () => t0);
      final local = _MemoryLocalSource();
      final boundary = MockSupabaseServiceBoundary();
      final remote = SupabaseTableRemoteDataSource<_RealtimeRecord>(
        boundary: boundary,
        table: 'records',
        fromJson: _RealtimeRecord.fromJson,
      );
      final repo = SyncedRepository<_RealtimeRecord>(
        entityType: 'record',
        local: local,
        remote: remote,
        outboxQueue: queue,
        nowUtc: () => t0,
      );

      final worker = RepositorySyncWorker();
      final connectivity = InMemoryConnectivityService(initialConnected: true);
      addTearDown(connectivity.dispose);
      final coordinator = SyncCoordinator(
        queue: queue,
        worker: worker,
        connectivity: connectivity,
        nowUtc: () => t0,
      );
      addTearDown(coordinator.dispose);

      final gateway = MockRealtimeChannelGateway();
      addTearDown(gateway.dispose);
      final bridge = RealtimeSyncBridge(
        gateway: gateway,
        syncCoordinator: coordinator,
        baseReconnectDelay: const Duration(milliseconds: 10),
        maxReconnectAttempts: 1,
        pollingFallbackInterval: const Duration(seconds: 60),
      );
      addTearDown(bridge.dispose);

      // Seed a missed record on server that was dropped while disconnected
      boundary.seedTable('records', [
        _RealtimeRecord(
          syncEntityId: 'rec-dropped',
          label: 'Recovered on CatchUp',
          syncUpdatedAt: t0,
        ).toSyncJson(),
      ]);

      bridge.registerTable(
        RealtimeTableRegistration(
          spec: const RealtimeSubscriptionSpec(
            table: 'records',
            entityType: 'record',
            requiredConsent: ConsentScope.baseProfile,
          ),
          onEvent: (e) async {
            await repo.applyRealtimeEvent(
              event: e,
              fromJson: _RealtimeRecord.fromJson,
            );
          },
          onCatchUpPull: () async {
            await repo.fetchAndMerge();
          },
        ),
      );

      await bridge.start(
        userId: 'user-drop-1',
        activeConsents: {ConsentScope.baseProfile},
      );

      // 1. Simulate drop -> reconnect -> triggers catch-up pull
      gateway.emitStatus(RealtimeConnectionStatus.reconnecting);
      gateway.emitStatus(RealtimeConnectionStatus.connected);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(bridge.catchUpPullCount, greaterThanOrEqualTo(1));
      expect((await local.getById('rec-dropped'))?.label, 'Recovered on CatchUp');

      // 2. Repeated failure degrades gracefully to polling/manual sync mode
      gateway.failNextSubscribe = true;
      gateway.emitStatus(RealtimeConnectionStatus.reconnecting);
      await Future<void>.delayed(const Duration(milliseconds: 40));

      expect(bridge.status, RealtimeConnectionStatus.degraded);
    });
  });
}
