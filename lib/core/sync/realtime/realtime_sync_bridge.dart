import 'dart:async';
import 'dart:math' as math;

import 'package:fitkarma/core/sync/realtime/realtime_channel_gateway.dart';
import 'package:fitkarma/core/sync/realtime/realtime_models.dart';
import 'package:fitkarma/core/sync/sync_coordinator.dart';

class RealtimeTableRegistration {
  final RealtimeSubscriptionSpec spec;
  final Future<void> Function(RealtimeChangeEvent event) onEvent;
  final Future<void> Function() onCatchUpPull;

  const RealtimeTableRegistration({
    required this.spec,
    required this.onEvent,
    required this.onCatchUpPull,
  });
}

/// Coordinates Supabase Realtime subscriptions with RLS/consent enforcement,
/// exponential reconnect backoff, catch-up pull for dropped events, and
/// graceful degradation to polling/manual sync (ADR-031).
class RealtimeSyncBridge {
  final IRealtimeChannelGateway _gateway;
  final SyncCoordinator? _syncCoordinator;
  final Duration baseReconnectDelay;
  final Duration maxReconnectDelay;
  final int maxReconnectAttempts;
  final Duration pollingFallbackInterval;

  final Map<String, RealtimeTableRegistration> _registrations = {};
  final StreamController<RealtimeConnectionStatus> _statusController =
      StreamController<RealtimeConnectionStatus>.broadcast();

  StreamSubscription<RealtimeChangeEvent>? _eventSub;
  StreamSubscription<RealtimeConnectionStatus>? _statusSub;
  Timer? _reconnectTimer;
  Timer? _pollingTimer;

  String? _activeUserId;
  Set<ConsentScope> _activeConsents = const {};
  RealtimeConnectionStatus _status = RealtimeConnectionStatus.disconnected;
  bool _needsCatchUpOnConnect = false;
  int _reconnectAttempts = 0;
  int catchUpPullCount = 0;

  RealtimeSyncBridge({
    required this._gateway,
    this._syncCoordinator,
    this.baseReconnectDelay = const Duration(seconds: 2),
    this.maxReconnectDelay = const Duration(minutes: 2),
    this.maxReconnectAttempts = 3,
    this.pollingFallbackInterval = const Duration(seconds: 30),
  }) {
    _eventSub = _gateway.events.listen(_handleIncomingEvent);
    _statusSub = _gateway.connectionStatus.listen(_handleGatewayStatus);
  }

  RealtimeConnectionStatus get status => _status;
  Stream<RealtimeConnectionStatus> get statusStream => _statusController.stream;

  void registerTable(RealtimeTableRegistration registration) {
    _registrations[registration.spec.table] = registration;
  }

  Duration computeReconnectDelay(int attempt) {
    final exp = math.max(0, math.min(attempt, 10));
    final rawMs = baseReconnectDelay.inMilliseconds * (1 << exp);
    final cappedMs = math.min(rawMs, maxReconnectDelay.inMilliseconds);
    return Duration(milliseconds: cappedMs);
  }

  Future<void> start({
    required String userId,
    required Set<ConsentScope> activeConsents,
  }) async {
    _activeUserId = userId.trim().isEmpty ? null : userId.trim();
    _activeConsents = Set<ConsentScope>.unmodifiable(activeConsents);
    _reconnectAttempts = 0;
    _cancelTimers();
    await _subscribeConsented();
  }

  Future<void> updateConsents(Set<ConsentScope> nextConsents) async {
    _activeConsents = Set<ConsentScope>.unmodifiable(nextConsents);
    if (_activeUserId == null) return;
    await _subscribeConsented();
  }

  Future<void> stop() async {
    _activeUserId = null;
    _activeConsents = const {};
    _needsCatchUpOnConnect = false;
    _cancelTimers();
    await _gateway.unsubscribeAll();
    _emitStatus(RealtimeConnectionStatus.disconnected);
  }

  Future<void> pullRemoteChanges() async {
    catchUpPullCount++;
    for (final reg in _consentedRegistrations()) {
      await reg.onCatchUpPull();
    }
    await _syncCoordinator?.syncNow();
  }

  List<RealtimeTableRegistration> _consentedRegistrations() {
    return _registrations.values
        .where((r) => _activeConsents.contains(r.spec.requiredConsent))
        .toList(growable: false);
  }

  Future<void> _subscribeConsented() async {
    final userId = _activeUserId;
    final consentedSpecs = _consentedRegistrations()
        .map((r) => r.spec)
        .toList(growable: false);

    if (userId == null || consentedSpecs.isEmpty) {
      await _gateway.unsubscribeAll();
      _emitStatus(RealtimeConnectionStatus.disconnected);
      return;
    }

    try {
      await _gateway.subscribe(userId: userId, specs: consentedSpecs);
    } catch (_) {
      _scheduleReconnectOrDegrade();
    }
  }

  Future<void> _handleIncomingEvent(RealtimeChangeEvent event) async {
    final reg = _registrations[event.table];
    if (reg == null) return;
    // Defense-in-depth: ignore events for revoked/missing consent scopes.
    if (!_activeConsents.contains(reg.spec.requiredConsent)) {
      return;
    }
    await reg.onEvent(event);
  }

  void _handleGatewayStatus(RealtimeConnectionStatus gatewayStatus) {
    switch (gatewayStatus) {
      case RealtimeConnectionStatus.connected:
        _reconnectAttempts = 0;
        _cancelTimers();
        _emitStatus(RealtimeConnectionStatus.connected);
        if (_needsCatchUpOnConnect) {
          _needsCatchUpOnConnect = false;
          unawaited(pullRemoteChanges());
        }

      case RealtimeConnectionStatus.reconnecting:
        _needsCatchUpOnConnect = true;
        _emitStatus(RealtimeConnectionStatus.reconnecting);
        _scheduleReconnectOrDegrade();

      case RealtimeConnectionStatus.disconnected:
        if (_activeUserId != null && _consentedRegistrations().isNotEmpty) {
          _needsCatchUpOnConnect = true;
        }
        _emitStatus(RealtimeConnectionStatus.disconnected);

      case RealtimeConnectionStatus.connecting:
        _emitStatus(RealtimeConnectionStatus.connecting);

      case RealtimeConnectionStatus.degraded:
        _enterDegradedPollingMode();
    }
  }

  void _scheduleReconnectOrDegrade() {
    if (_activeUserId == null) return;
    if (_reconnectAttempts >= maxReconnectAttempts) {
      _enterDegradedPollingMode();
      return;
    }

    final delay = computeReconnectDelay(_reconnectAttempts);
    _reconnectAttempts++;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(delay, () {
      if (_activeUserId != null) {
        unawaited(_subscribeConsented());
      }
    });
  }

  void _enterDegradedPollingMode() {
    _reconnectTimer?.cancel();
    _emitStatus(RealtimeConnectionStatus.degraded);
    _pollingTimer?.cancel();
    // Immediately fall back to pull/manual sync and schedule periodic polling.
    unawaited(pullRemoteChanges());
    _pollingTimer = Timer.periodic(pollingFallbackInterval, (_) {
      if (_activeUserId != null) {
        unawaited(pullRemoteChanges());
      }
    });
  }

  void _emitStatus(RealtimeConnectionStatus next) {
    _status = next;
    if (!_statusController.isClosed) {
      _statusController.add(next);
    }
  }

  void _cancelTimers() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  Future<void> dispose() async {
    _cancelTimers();
    await _eventSub?.cancel();
    await _statusSub?.cancel();
    await _statusController.close();
  }
}
