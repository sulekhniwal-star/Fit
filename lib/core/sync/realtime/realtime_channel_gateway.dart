import 'dart:async';

import 'package:fitkarma/core/sync/realtime/realtime_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Gateway abstracting Supabase Realtime channel subscriptions (ADR-031).
abstract interface class IRealtimeChannelGateway {
  Stream<RealtimeChangeEvent> get events;
  Stream<RealtimeConnectionStatus> get connectionStatus;

  Future<void> subscribe({
    required String userId,
    required List<RealtimeSubscriptionSpec> specs,
  });

  Future<void> unsubscribeAll();
}

/// Live [IRealtimeChannelGateway] backed by [SupabaseClient] Realtime channels
/// with strict `user_id=eq.<userId>` RLS filtering.
class SupabaseRealtimeChannelGateway implements IRealtimeChannelGateway {
  final SupabaseClient _client;
  final StreamController<RealtimeChangeEvent> _eventsController =
      StreamController<RealtimeChangeEvent>.broadcast();
  final StreamController<RealtimeConnectionStatus> _statusController =
      StreamController<RealtimeConnectionStatus>.broadcast();

  final List<RealtimeChannel> _activeChannels = [];

  SupabaseRealtimeChannelGateway(this._client);

  @override
  Stream<RealtimeChangeEvent> get events => _eventsController.stream;

  @override
  Stream<RealtimeConnectionStatus> get connectionStatus =>
      _statusController.stream;

  @override
  Future<void> subscribe({
    required String userId,
    required List<RealtimeSubscriptionSpec> specs,
  }) async {
    await unsubscribeAll();
    if (specs.isEmpty) return;

    _emitStatus(RealtimeConnectionStatus.connecting);

    for (final spec in specs) {
      final channel = _client.channel('fitkarma_${spec.table}_$userId');
      channel
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: spec.table,
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: userId,
            ),
            callback: (payload) {
              final eventType = switch (payload.eventType) {
                PostgresChangeEvent.insert => RealtimeEventType.insert,
                PostgresChangeEvent.update => RealtimeEventType.update,
                PostgresChangeEvent.delete => RealtimeEventType.delete,
                _ => RealtimeEventType.update,
              };
              final recordId =
                  (payload.newRecord['id'] as String?) ??
                  (payload.oldRecord['id'] as String?) ??
                  '';
              final clientIdem =
                  payload.newRecord['client_idempotency_key'] as String?;

              if (!_eventsController.isClosed) {
                _eventsController.add(
                  RealtimeChangeEvent(
                    table: spec.table,
                    eventType: eventType,
                    recordId: recordId,
                    newRecord: payload.newRecord.isEmpty
                        ? null
                        : payload.newRecord,
                    oldRecord: payload.oldRecord.isEmpty
                        ? null
                        : payload.oldRecord,
                    commitTimestamp: payload.commitTimestamp.toUtc(),
                    clientIdempotencyKey: clientIdem,
                  ),
                );
              }
            },
          )
          .subscribe((status, error) {
            if (status == RealtimeSubscribeStatus.subscribed) {
              _emitStatus(RealtimeConnectionStatus.connected);
            } else if (status == RealtimeSubscribeStatus.channelError ||
                status == RealtimeSubscribeStatus.timedOut) {
              _emitStatus(RealtimeConnectionStatus.reconnecting);
            } else if (status == RealtimeSubscribeStatus.closed) {
              _emitStatus(RealtimeConnectionStatus.disconnected);
            }
          });
      _activeChannels.add(channel);
    }
  }

  @override
  Future<void> unsubscribeAll() async {
    for (final ch in _activeChannels) {
      await _client.removeChannel(ch);
    }
    _activeChannels.clear();
    _emitStatus(RealtimeConnectionStatus.disconnected);
  }

  void _emitStatus(RealtimeConnectionStatus status) {
    if (!_statusController.isClosed) {
      _statusController.add(status);
    }
  }

  Future<void> dispose() async {
    await unsubscribeAll();
    await _eventsController.close();
    await _statusController.close();
  }
}

/// Deterministic mock [IRealtimeChannelGateway] for testing duplicate,
/// reordered, dropped, and consent-scoped Realtime flows.
class MockRealtimeChannelGateway implements IRealtimeChannelGateway {
  final StreamController<RealtimeChangeEvent> _eventsController =
      StreamController<RealtimeChangeEvent>.broadcast();
  final StreamController<RealtimeConnectionStatus> _statusController =
      StreamController<RealtimeConnectionStatus>.broadcast();

  String? subscribedUserId;
  List<RealtimeSubscriptionSpec> activeSpecs = const [];
  List<String> appliedFilters = const [];
  bool failNextSubscribe = false;

  @override
  Stream<RealtimeChangeEvent> get events => _eventsController.stream;

  @override
  Stream<RealtimeConnectionStatus> get connectionStatus =>
      _statusController.stream;

  @override
  Future<void> subscribe({
    required String userId,
    required List<RealtimeSubscriptionSpec> specs,
  }) async {
    if (failNextSubscribe) {
      failNextSubscribe = false;
      _statusController.add(RealtimeConnectionStatus.reconnecting);
      throw StateError('Simulated websocket connection failure');
    }
    subscribedUserId = userId;
    activeSpecs = List.unmodifiable(specs);
    appliedFilters = specs.map((s) => s.rlsFilter(userId)).toList(growable: false);
    if (!_statusController.isClosed) {
      _statusController.add(RealtimeConnectionStatus.connected);
    }
  }

  @override
  Future<void> unsubscribeAll() async {
    subscribedUserId = null;
    activeSpecs = const [];
    appliedFilters = const [];
    if (!_statusController.isClosed) {
      _statusController.add(RealtimeConnectionStatus.disconnected);
    }
  }

  void emitEvent(RealtimeChangeEvent event) {
    if (!_eventsController.isClosed) {
      _eventsController.add(event);
    }
  }

  void emitStatus(RealtimeConnectionStatus status) {
    if (!_statusController.isClosed) {
      _statusController.add(status);
    }
  }

  Future<void> dispose() async {
    await _eventsController.close();
    await _statusController.close();
  }
}
