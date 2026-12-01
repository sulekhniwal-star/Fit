import 'dart:async';

/// Connectivity awareness abstraction for the sync state machine (ADR-029).
abstract interface class IConnectivityService {
  bool get isConnected;
  Stream<bool> get onConnectivityChanged;
}

/// Deterministic in-memory [IConnectivityService] for tests and offline-first boot.
class InMemoryConnectivityService implements IConnectivityService {
  bool _isConnected;
  final StreamController<bool> _controller = StreamController<bool>.broadcast();

  InMemoryConnectivityService({bool initialConnected = true})
    : _isConnected = initialConnected;

  @override
  bool get isConnected => _isConnected;

  @override
  Stream<bool> get onConnectivityChanged => _controller.stream;

  void setConnected(bool connected) {
    if (_isConnected == connected) return;
    _isConnected = connected;
    if (!_controller.isClosed) {
      _controller.add(_isConnected);
    }
  }

  Future<void> dispose() async {
    await _controller.close();
  }
}
