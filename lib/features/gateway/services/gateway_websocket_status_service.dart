import 'dart:async';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../../core/network/api_client.dart';
import '../models/gateway_websocket_status.dart';

enum GatewayStatusConnectionState {
  disconnected,
  connecting,
  connected,
  reconnecting,
  error,
}

class GatewayStatusWebSocketService {
  static const String statusPath = '/api/v1/ws/status';
  static const Duration baseReconnectDelay = Duration(seconds: 1);
  static const Duration maxReconnectDelay = Duration(seconds: 10);

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;

  GatewayStatusConnectionState _connectionState =
      GatewayStatusConnectionState.disconnected;

  String? _host;
  int? _port;
  void Function(GatewayStatusMessage status)? _onStatus;
  void Function(Object error)? _onError;
  void Function()? _onDisconnected;
  void Function()? _onConnected;
  void Function(int attempt, Duration nextDelay)? _onReconnecting;

  bool _manualDisconnect = false;
  int _sessionId = 0;
  int _reconnectAttempts = 0;

  GatewayStatusConnectionState get connectionState => _connectionState;
  bool get isConnected =>
      _connectionState == GatewayStatusConnectionState.connected &&
          _channel != null;

  static Uri buildUri({
    required String host,
    required int port,
  }) {
    return ApiClient.buildUri(
      scheme: 'ws',
      host: host,
      port: port,
      path: statusPath,
    );
  }

  Future<void> connect({
    required String host,
    required int port,
    required void Function(GatewayStatusMessage status) onStatus,
    void Function(Object error)? onError,
    void Function()? onDisconnected,
    void Function()? onConnected,
    void Function(int attempt, Duration nextDelay)? onReconnecting,
  }) async {
    _manualDisconnect = false;
    _cancelReconnectTimer();

    _host = host;
    _port = port;
    _onStatus = onStatus;
    _onError = onError;
    _onDisconnected = onDisconnected;
    _onConnected = onConnected;
    _onReconnecting = onReconnecting;
    _reconnectAttempts = 0;

    final sessionId = ++_sessionId;
    await _closeCurrentSocket(nextState: GatewayStatusConnectionState.connecting);
    await _openSocket(sessionId: sessionId);
  }

  Future<void> _openSocket({required int sessionId}) async {
    if (_manualDisconnect || sessionId != _sessionId) return;

    final host = _host;
    final port = _port;
    if (host == null || port == null) return;

    _connectionState = _reconnectAttempts == 0
        ? GatewayStatusConnectionState.connecting
        : GatewayStatusConnectionState.reconnecting;

    try {
      final uri = buildUri(host: host, port: port);
      final channel = WebSocketChannel.connect(uri);
      _channel = channel;

      await channel.ready;

      if (_manualDisconnect || sessionId != _sessionId || _channel != channel) {
        return;
      }

      _reconnectAttempts = 0;
      _connectionState = GatewayStatusConnectionState.connected;
      _onConnected?.call();

      _subscription = channel.stream.listen(
            (data) {
          if (_manualDisconnect || sessionId != _sessionId) return;
          final parsed = GatewayStatusMessage.tryFromRawMessage(data.toString());
          if (parsed != null) {
            _onStatus?.call(parsed);
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          if (_manualDisconnect || sessionId != _sessionId) return;
          unawaited(_closeCurrentSocket(nextState: GatewayStatusConnectionState.error));
          _onError?.call(error);
          _scheduleReconnect(sessionId: sessionId);
        },
        onDone: () {
          if (_manualDisconnect || sessionId != _sessionId) return;
          unawaited(
            _closeCurrentSocket(nextState: GatewayStatusConnectionState.disconnected),
          );
          _onDisconnected?.call();
          _scheduleReconnect(sessionId: sessionId);
        },
        cancelOnError: true,
      );
    } catch (e) {
      if (_manualDisconnect || sessionId != _sessionId) return;
      await _closeCurrentSocket(nextState: GatewayStatusConnectionState.error);
      _onError?.call(e);
      _scheduleReconnect(sessionId: sessionId);
    }
  }

  void _scheduleReconnect({required int sessionId}) {
    if (_manualDisconnect || sessionId != _sessionId) return;

    _cancelReconnectTimer();
    _reconnectAttempts++;

    final factor = 1 << (_reconnectAttempts - 1).clamp(0, 4);
    final rawSeconds = baseReconnectDelay.inSeconds * factor;
    final delay = Duration(
      seconds: rawSeconds.clamp(
        baseReconnectDelay.inSeconds,
        maxReconnectDelay.inSeconds,
      ),
    );

    _connectionState = GatewayStatusConnectionState.reconnecting;
    _onReconnecting?.call(_reconnectAttempts, delay);

    _reconnectTimer = Timer(delay, () {
      if (_manualDisconnect || sessionId != _sessionId) return;
      unawaited(_openSocket(sessionId: sessionId));
    });
  }

  void _cancelReconnectTimer() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }

  Future<void> _closeCurrentSocket({
    required GatewayStatusConnectionState nextState,
  }) async {
    _subscription?.cancel();
    _subscription = null;

    final existingChannel = _channel;
    _channel = null;

    if (existingChannel != null) {
      try {
        await existingChannel.sink.close();
      } catch (_) {}
    }

    _connectionState = nextState;
  }

  Future<void> disconnect() async {
    _manualDisconnect = true;
    _sessionId++;
    _reconnectAttempts = 0;
    _cancelReconnectTimer();
    await _closeCurrentSocket(
      nextState: GatewayStatusConnectionState.disconnected,
    );
  }
}
