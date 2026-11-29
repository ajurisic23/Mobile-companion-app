import 'dart:async';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../../core/network/api_client.dart';
import '../models/gateway_websocket_status.dart';

enum GatewayStatusConnectionState {
  disconnected,
  connecting,
  connected,
  error,
}

class GatewayStatusWebSocketService {
  static const String statusPath = '/api/v1/ws/status';

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  GatewayStatusConnectionState _connectionState =
      GatewayStatusConnectionState.disconnected;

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



  void _cleanup({required GatewayStatusConnectionState nextState}) {
    _subscription?.cancel();
    _subscription = null;

    final existingChannel = _channel;
    _channel = null;

    if (existingChannel != null) {
      try {
        existingChannel.sink.close();
      } catch (_) {}
    }

    _connectionState = nextState;
  }

  Future<void> disconnect() async {
    _subscription?.cancel();
    _subscription = null;

    final existingChannel = _channel;
    _channel = null;

    if (existingChannel != null) {
      try {
        await existingChannel.sink.close();
      } catch (_) {}
    }

    _connectionState = GatewayStatusConnectionState.disconnected;
  }
}