import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/gateway/services/gateway_websocket_status_service.dart';
import 'package:mobile_companion_app/features/gateway/models/gateway_websocket_status.dart';
import '../../../helpers/fake_web_socket_channel.dart';

void main() {
  late List<Uri> requestedUris;
  late List<FakeWebSocketChannel> channels;
  late List<GatewayStatusConnectionState> states;
  late GatewayStatusWebSocketService service;
  late List<GatewayStatusMessage> messages;
  setUp(() {
    requestedUris = [];
    channels = [];
    messages = [];
    states = [];
    service = GatewayStatusWebSocketService(
      channelFactory: (uri) {
        final channel = FakeWebSocketChannel();
        requestedUris.add(uri);
        channels.add(channel);
        return channel;
      },
    );
  });

  void connect() {
    service.connect(
      host: '192.168.0.100',
      port: 10000,
      onStatus: messages.add,
      onStateChanged: () => states.add(service.connectionState),
    );
  }

  group('GatewayStatusWebSocketService connection', () {
    test('connects to the status address', () {
      fakeAsync((async) {
        connect();

        expect(
          requestedUris.single.toString(),
          'ws://192.168.0.100:10000/api/v1/ws/status',
        );

        channels.single.completeReady();
        async.flushMicrotasks();

        expect(service.isConnected, isTrue);
        expect(states, [
          GatewayStatusConnectionState.connecting,
          GatewayStatusConnectionState.connected,
        ]);

        service.disconnect();
      });
    });

    test('starts reconnecting when the connection fails', () {
      fakeAsync((async) {
        connect();
        channels.single.failReady();
        async.flushMicrotasks();

        expect(service.isConnected, isFalse);
        expect(
          service.connectionState,
          GatewayStatusConnectionState.reconnecting,
        );
        expect(channels.single.isClosed, isTrue);

        service.disconnect();
      });
    });

    test('starts reconnecting when the gateway does not respond in time', () {
      fakeAsync((async) {
        connect();
        async.elapse(GatewayStatusWebSocketService.connectTimeout);

        expect(
          service.connectionState,
          GatewayStatusConnectionState.reconnecting,
        );

        service.disconnect();
      });
    });

    test('recovers after a failed connection attempt', () {
      fakeAsync((async) {
        connect();
        channels.single.failReady();
        async.flushMicrotasks();

        async.elapse(GatewayStatusWebSocketService.retryDelay);
        expect(channels, hasLength(2));

        channels.last.completeReady();
        async.flushMicrotasks();

        expect(service.isConnected, isTrue);

        service.disconnect();
      });
    });

    test('stops retrying after disconnect', () {
      fakeAsync((async) {
        connect();
        channels.single.failReady();
        async.flushMicrotasks();

        service.disconnect();
        async.elapse(const Duration(seconds: 30));

        expect(channels, hasLength(1));
        expect(
          service.connectionState,
          GatewayStatusConnectionState.disconnected,
        );
      });
    });
  });

  group('GatewayStatusWebSocketService messages', () {
    test('receives a status message', () {
      fakeAsync((async) {
        connect();
        channels.single.completeReady();
        async.flushMicrotasks();

        channels.single.emit('''
{
  "type": "status",
  "timestamp": 1795472175760,
  "status": "ok",
  "version": "1.0.0",
  "ports": {
    "can0": {"reader": {"running": true, "baudRate": 250000}}
  },
  "mqtt": {"enabled": true, "connected": false}
}
''');
        async.flushMicrotasks();

        final message = messages.single;
        expect(message.isOk, isTrue);
        expect(message.version, '1.0.0');
        expect(message.ports['can0']?.reader.running, isTrue);
        expect(message.ports['can0']?.reader.baudRate, 250000);
        expect(message.mqtt.enabled, isTrue);
        expect(message.mqtt.connected, isFalse);

        service.disconnect();
      });
    });

    test('ignores an invalid message and keeps the connection', () {
      fakeAsync((async) {
        connect();
        channels.single.completeReady();
        async.flushMicrotasks();

        channels.single.emit('not a json');
        channels.single.emit('{"type": "status", "status": "ok"}');
        async.flushMicrotasks();

        expect(messages, hasLength(1));
        expect(service.isConnected, isTrue);

        service.disconnect();
      });
    });

    test('does not deliver messages after disconnect', () {
      fakeAsync((async) {
        connect();
        channels.single.completeReady();
        async.flushMicrotasks();

        service.disconnect();
        channels.single.emit('{"type": "status", "status": "ok"}');
        async.flushMicrotasks();

        expect(messages, isEmpty);
      });
    });
  });

  group('GatewayStatusWebSocketService errors', () {
    test('reconnects and receives messages after the gateway closes', () {
      fakeAsync((async) {
        connect();
        channels.single.completeReady();
        async.flushMicrotasks();

        channels.single.closeByGateway();
        async.flushMicrotasks();
        async.elapse(GatewayStatusWebSocketService.retryDelay);

        channels.last.completeReady();
        async.flushMicrotasks();
        channels.last.emit('{"type": "status", "status": "ok"}');
        async.flushMicrotasks();

        expect(channels, hasLength(2));
        expect(messages, hasLength(1));
        expect(states, [
          GatewayStatusConnectionState.connecting,
          GatewayStatusConnectionState.connected,
          GatewayStatusConnectionState.disconnected,
          GatewayStatusConnectionState.reconnecting,
          GatewayStatusConnectionState.connected,
        ]);

        service.disconnect();
      });
    });

    test('closes the channel and retries after a stream error', () {
      fakeAsync((async) {
        connect();
        channels.single.completeReady();
        async.flushMicrotasks();

        channels.single.emitError();
        async.flushMicrotasks();

        expect(
          service.connectionState,
          GatewayStatusConnectionState.disconnected,
        );
        expect(channels.single.isClosed, isTrue);

        async.elapse(GatewayStatusWebSocketService.retryDelay);
        expect(channels, hasLength(2));

        service.disconnect();
      });
    });
  });




}