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

typedef StatusChannelFactory = WebSocketChannel Function(Uri uri);

class GatewayStatusWebSocketService {
  GatewayStatusWebSocketService({
    StatusChannelFactory? channelFactory,
  }) : _channelFactory = channelFactory ?? WebSocketChannel.connect;

  static const String statusPath = '/api/v1/ws/status';
  static const Duration baseReconnectDelay = Duration(seconds: 1);
  static const Duration maxReconnectDelay = Duration(seconds: 10);
  static const Duration readyTimeout = Duration(seconds: 5);

  final StatusChannelFactory _channelFactory;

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
  bool _isHandlingFailure = false;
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
    _isHandlingFailure = false;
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
    await _openSocket(sessionId: sessionId, isRetry: false);
  }

  Future<void> _openSocket({
    required int sessionId,
    required bool isRetry,
  }) async {
    if (_manualDisconnect || sessionId != _sessionId) return;

    final host = _host;
    final port = _port;
    if (host == null || port == null) return;

    if (isRetry) {
      _connectionState = GatewayStatusConnectionState.reconnecting;
      _onReconnecting?.call(_reconnectAttempts, _currentBackoffDelay());
    } else {
      _connectionState = GatewayStatusConnectionState.connecting;
    }

    WebSocketChannel? channel;
    try {
      final uri = buildUri(host: host, port: port);
      channel = _channelFactory(uri);
      _channel = channel;

      await channel.ready.timeout(readyTimeout);

      if (_manualDisconnect || sessionId != _sessionId || _channel != channel) {
        await _closeChannelQuietly(channel);
        return;
      }

      _isHandlingFailure = false;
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
          unawaited(
            _handleSocketFailure(
              sessionId: sessionId,
              failedChannel: channel,
              nextState: GatewayStatusConnectionState.disconnected,
              error: error,
            ),
          );
        },
        onDone: () {
          if (_manualDisconnect || sessionId != _sessionId) return;
          unawaited(
            _handleSocketFailure(
              sessionId: sessionId,
              failedChannel: channel,
              nextState: GatewayStatusConnectionState.disconnected,
            ),
          );
        },
        cancelOnError: true,
      );
    } catch (e) {
      if (_manualDisconnect || sessionId != _sessionId) {
        await _closeChannelQuietly(channel);
        return;
      }
      await _handleSocketFailure(
        sessionId: sessionId,
        failedChannel: channel,
        nextState: GatewayStatusConnectionState.disconnected,
        error: e,
      );
    }
  }

  Future<void> _handleSocketFailure({
    required int sessionId,
    required WebSocketChannel? failedChannel,
    required GatewayStatusConnectionState nextState,
    Object? error,
  }) async {
    if (_manualDisconnect || sessionId != _sessionId) return;
    if (_isHandlingFailure && _channel == null) return;

    _isHandlingFailure = true;

    if (failedChannel == null || _channel == failedChannel) {
      await _closeCurrentSocket(nextState: nextState);
    }

    if (_manualDisconnect || sessionId != _sessionId) return;

    if (error != null) {
      _onError?.call(error);
    }
    _onDisconnected?.call();

    _scheduleReconnect(sessionId: sessionId);
  }

  Duration _currentBackoffDelay() {
    final attempt = _reconnectAttempts.clamp(1, 100);
    final factor = 1 << (attempt - 1).clamp(0, 4);
    final rawSeconds = baseReconnectDelay.inSeconds * factor;
    return Duration(
      seconds: rawSeconds.clamp(
        baseReconnectDelay.inSeconds,
        maxReconnectDelay.inSeconds,
      ),
    );
  }

  void _scheduleReconnect({required int sessionId}) {
    if (_manualDisconnect || sessionId != _sessionId) return;

    _cancelReconnectTimer();
    _reconnectAttempts++;
    final delay = _currentBackoffDelay();

    // Namjerno ostavljamo _connectionState na disconnected dok traje pauza,
    // tako UI drži "Disconnected" dok se ne pokrene novi pokušaj spajanja.
    _reconnectTimer = Timer(delay, () {
      if (_manualDisconnect || sessionId != _sessionId) return;
      unawaited(_openSocket(sessionId: sessionId, isRetry: true));
    });
  }

  void _cancelReconnectTimer() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }

  Future<void> _closeChannelQuietly(WebSocketChannel? channel) async {
    if (channel == null) return;
    try {
      await channel.sink.close();
    } catch (_) {}
  }

  Future<void> _closeCurrentSocket({
    required GatewayStatusConnectionState nextState,
  }) async {
    final sub = _subscription;
    _subscription = null;
    if (sub != null) {
      await sub.cancel();
    }

    final existingChannel = _channel;
    _channel = null;

    await _closeChannelQuietly(existingChannel);

    _connectionState = nextState;
  }

  Future<void> disconnect() async {
    _manualDisconnect = true;
    _isHandlingFailure = false;
    _sessionId++;
    _reconnectAttempts = 0;
    _cancelReconnectTimer();
    await _closeCurrentSocket(
      nextState: GatewayStatusConnectionState.disconnected,
    );
  }
}
