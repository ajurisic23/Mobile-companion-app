import 'dart:async';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../../../core/network/api_client.dart';
import '../models/gateway_websocket_status.dart';

enum GatewayStatusConnectionState {
  disconnected,
  connecting,
  connected,
  reconnecting,
}

typedef StatusChannelFactory = WebSocketChannel Function(Uri uri);

class GatewayStatusWebSocketService {
  GatewayStatusWebSocketService({StatusChannelFactory? channelFactory})
      : _channelFactory = channelFactory ?? WebSocketChannel.connect;

  static const String statusPath = '/api/v1/ws/status';
  static const Duration retryDelay = Duration(seconds: 2);
  static const Duration connectTimeout = Duration(seconds: 5);

  final StatusChannelFactory _channelFactory;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _retryTimer;
  void Function()? _onStateChanged;

  GatewayStatusConnectionState _connectionState =
      GatewayStatusConnectionState.disconnected;

  GatewayStatusConnectionState get connectionState => _connectionState;

  bool get isConnected =>
      _connectionState == GatewayStatusConnectionState.connected;

  static Uri buildUri({required String host, required int port}) {
    return ApiClient.buildUri(
      scheme: 'ws',
      host: host,
      port: port,
      path: statusPath,
    );
  }

  void connect({
    required String host,
    required int port,
    required void Function(GatewayStatusMessage status) onStatus,
    required void Function() onStateChanged,
  }) {
    disconnect();
    _onStateChanged = onStateChanged;
    _setState(GatewayStatusConnectionState.connecting);
    _open(buildUri(host: host, port: port), onStatus);
  }

  void disconnect() {
    _onStateChanged = null;
    _retryTimer?.cancel();
    _retryTimer = null;
    _closeSocket();
    _connectionState = GatewayStatusConnectionState.disconnected;
  }

  Future<void> _open(
      Uri uri,
      void Function(GatewayStatusMessage status) onStatus,
      ) async {
    final channel = _channelFactory(uri);
    _channel = channel;

    void handleLost() {
      if (_channel != channel) return;

      final wasConnected = isConnected;
      _closeSocket();
      _setState(
        wasConnected
            ? GatewayStatusConnectionState.disconnected
            : GatewayStatusConnectionState.reconnecting,
      );
      _retryTimer = Timer(retryDelay, () {
        _setState(GatewayStatusConnectionState.reconnecting);
        _open(uri, onStatus);
      });
    }

    try {
      await channel.ready.timeout(connectTimeout);
    } catch (_) {
      handleLost();
      return;
    }

    if (_channel != channel) return;

    _setState(GatewayStatusConnectionState.connected);
    _subscription = channel.stream.listen(
          (data) {
        final status = GatewayStatusMessage.tryFromRawMessage(data.toString());
        if (status != null) onStatus(status);
      },
      onError: (_) => handleLost(),
      onDone: handleLost,
      cancelOnError: true,
    );
  }

  void _closeSocket() {
    _subscription?.cancel();
    _subscription = null;
    _channel?.sink.close().ignore();
    _channel = null;
  }

  void _setState(GatewayStatusConnectionState state) {
    if (_connectionState == state) return;
    _connectionState = state;
    _onStateChanged?.call();
  }
}