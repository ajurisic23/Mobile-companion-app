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

  Future<void> connect({
    required String host,
    required int port,
    required void Function(GatewayStatusMessage status) onStatus,
    void Function(Object error)? onError,
    void Function()? onDisconnected,
  }) async {
    await disconnect();

    _connectionState = GatewayStatusConnectionState.connecting;

    try {
      final uri = buildUri(host: host, port: port);

      final channel = WebSocketChannel.connect(uri);
      _channel = channel;

      await channel.ready;

      if (_channel != channel) {
        return;
      }

      _connectionState = GatewayStatusConnectionState.connected;

      _subscription = channel.stream.listen(
            (data) {
          final parsed = GatewayStatusMessage.tryFromRawMessage(data.toString());
          if (parsed != null) {
            onStatus(parsed);
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          _cleanup(nextState: GatewayStatusConnectionState.error);
          onError?.call(error);
        },
        onDone: () {
          final stateAfterClose =
          _connectionState == GatewayStatusConnectionState.connected
              ? GatewayStatusConnectionState.disconnected
              : _connectionState;
          _cleanup(nextState: stateAfterClose);
          onDisconnected?.call();
        },
        cancelOnError: true,
      );
    } catch (e) {
      _cleanup(nextState: GatewayStatusConnectionState.error);
      onError?.call(e);
    }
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