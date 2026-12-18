import 'package:flutter/foundation.dart';

import '../../gateway/models/can_port.dart';
import '../../gateway/models/gateway_info.dart';
import '../../gateway/services/gateway_websocket_service.dart';
import 'live_signal_store.dart';

class LiveCanController extends ChangeNotifier {
  LiveCanController({
    required this._webSocketService,
    required this._signalStore,
  });

  final GatewayWebSocketService _webSocketService;
  final LiveSignalStore _signalStore;

  int _sessionId = 0;
  bool _isDisposed = false;

  bool get isConnected => _webSocketService.isConnected;

  GatewayWebSocketStatus get status => _webSocketService.status;

  Future<void> connect({
    required GatewayInfo gateway,
    required CanPort canPort,
  }) async {
    if (_isDisposed || !canPort.enabled) return;

    final currentSession = ++_sessionId;

    await _webSocketService.disconnect();

    if (_isDisposed || currentSession != _sessionId) return;

    _signalStore.clear();

    try {
      await _webSocketService.connect(
        host: gateway.host,
        port: gateway.port,
        canPort: canPort.name,
        onMessage: (rawMessage) {
          if (_isDisposed || currentSession != _sessionId) return;
          _signalStore.applyRawJson(rawMessage);
        },
      );
    } finally {
      _safeNotifyListeners();
    }
  }

  Future<void> disconnect() async {
    if (_isDisposed) return;

    final currentSession = ++_sessionId;

    await _webSocketService.disconnect();

    if (_isDisposed || currentSession != _sessionId) return;

    _signalStore.clear();
    _safeNotifyListeners();
  }

  void _safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _sessionId++;
    _webSocketService.disconnect();
    super.dispose();
  }
}
