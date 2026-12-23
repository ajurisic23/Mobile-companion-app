import 'dart:async';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../../core/network/api_client.dart';

typedef CanChannelFactory = WebSocketChannel Function(Uri uri);
enum GatewayWebSocketStatus {
  disconnected,
  connecting,
  connected,
  error,
}

class GatewayWebSocketService {
  GatewayWebSocketService({CanChannelFactory? channelFactory})
    : _channelFactory = channelFactory ?? WebSocketChannel.connect;

  final CanChannelFactory _channelFactory;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  GatewayWebSocketStatus _status = GatewayWebSocketStatus.disconnected;

  GatewayWebSocketStatus get status => _status;
  bool get isConnected =>
      _status == GatewayWebSocketStatus.connected && _channel != null;

  Stream<dynamic>? get stream => _channel?.stream;

  static Uri buildUri({
    required String host,
    required int port,
    required String canPort,
  }) {
    final normalizedPort = canPort.trim().replaceFirst(RegExp(r'^/+|/+$'), '');
    return ApiClient.buildUri(
      scheme: 'ws',
      host: host,
      port: port,
      path: '/api/v1/can/$normalizedPort/ws',
    );
  }

  Future<void> connect({
    required String host,
    required int port,
    required String canPort,
    required void Function(String message) onMessage,
  }) async {
    await disconnect();

    _status = GatewayWebSocketStatus.connecting;
    WebSocketChannel? channel;
    try {
      final uri = buildUri(host: host, port: port, canPort: canPort);

      channel = _channelFactory(uri);
      _channel = channel;

      await channel.ready;

      if (_channel != channel) {
        return;
      }

      _status = GatewayWebSocketStatus.connected;

      _subscription = channel.stream.listen(
            (data) {
          onMessage(data.toString());
        },
        onError: (Object error, StackTrace stackTrace) {
          _cleanup(nextStatus: GatewayWebSocketStatus.error);
        },
        onDone: () {
          final statusAfterClose = _status == GatewayWebSocketStatus.connected
              ? GatewayWebSocketStatus.disconnected
              : _status;
          _cleanup(nextStatus: statusAfterClose);
        },
        cancelOnError: true,
      );
    } catch (e) {
      if (_channel == channel) {
        _cleanup(nextStatus: GatewayWebSocketStatus.error);
      }
      rethrow;
    }
  }

  void _cleanup({required GatewayWebSocketStatus nextStatus}) {
    _subscription?.cancel();
    _subscription = null;

    final existingChannel = _channel;
    _channel = null;

    if (existingChannel != null) {
      try {
        existingChannel.sink.close();
      } catch (_) {}
    }

    _status = nextStatus;
  }

  Future<void> disconnect() async {
    _subscription?.cancel();
    _subscription = null;

    final existingChannel = _channel;
    _channel = null;

    existingChannel?.sink.close().ignore();

    _status = GatewayWebSocketStatus.disconnected;
  }
}