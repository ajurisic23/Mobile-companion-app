import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/gateway/services/gateway_websocket_service.dart';

import '../../../helpers/fake_web_socket_channel.dart';

void main() {
  late List<Uri> requestedUris;
  late List<FakeWebSocketChannel> channels;
  late List<String> messages;
  late List<Object> errors;
  late GatewayWebSocketService service;

  setUp(() {
    requestedUris = [];
    channels = [];
    messages = [];
    errors = [];
    service = GatewayWebSocketService(
      channelFactory: (uri) {
        final channel = FakeWebSocketChannel();
        requestedUris.add(uri);
        channels.add(channel);
        return channel;
      },
    );
  });

  void connect(FakeAsync async, {String canPort = 'can0'}) {
    service
        .connect(
      host: '192.168.0.100',
      port: 10000,
      canPort: canPort,
      onMessage: messages.add,
    )
        .catchError((Object error) {
      errors.add(error);
    });
    async.flushMicrotasks();
  }

  void connectSuccessfully(FakeAsync async) {
    connect(async);
    channels.last.completeReady();
    async.flushMicrotasks();
  }

  group('GatewayWebSocketService connection', () {
    test('connects to the selected CAN port', () {
      fakeAsync((async) {
        connect(async);

        expect(service.status, GatewayWebSocketStatus.connecting);
        expect(
          requestedUris.single.toString(),
          'ws://192.168.0.100:10000/api/v1/can/can0/ws',
        );

        channels.single.completeReady();
        async.flushMicrotasks();

        expect(service.isConnected, isTrue);
        expect(errors, isEmpty);
      });
    });

    test('reports an error when the connection fails', () {
      fakeAsync((async) {
        connect(async);
        channels.single.failReady();
        async.flushMicrotasks();

        expect(service.status, GatewayWebSocketStatus.error);
        expect(service.isConnected, isFalse);
        expect(channels.single.isClosed, isTrue);
        expect(errors, hasLength(1));
      });
    });

    test('disconnects while the connection is still opening', () {
      fakeAsync((async) {
        connect(async);

        var isDone = false;
        service.disconnect().then((_) => isDone = true);
        async.flushMicrotasks();

        expect(isDone, isTrue);
        expect(service.status, GatewayWebSocketStatus.disconnected);
        expect(channels.single.isClosed, isTrue);
      });
    });

    test('late failure of the old port does not close the new one', () {
      fakeAsync((async) {
        connect(async);
        connect(async, canPort: 'can1');
        channels.last.completeReady();
        async.flushMicrotasks();

        channels.first.failReady();
        async.flushMicrotasks();

        expect(channels, hasLength(2));
        expect(channels.last.isClosed, isFalse);
        expect(service.isConnected, isTrue);
      });
    });
  });

  group('GatewayWebSocketService messages', () {
    test('delivers received messages in order', () {
      fakeAsync((async) {
        connectSuccessfully(async);

        channels.single.emit('first');
        channels.single.emit('second');
        async.flushMicrotasks();

        expect(messages, ['first', 'second']);
      });
    });

    test('does not deliver messages after disconnect', () {
      fakeAsync((async) {
        connectSuccessfully(async);

        service.disconnect();
        channels.single.emit('late');
        async.flushMicrotasks();

        expect(messages, isEmpty);
      });
    });
  });

  group('GatewayWebSocketService errors', () {
    test('reports an error after a stream error', () {
      fakeAsync((async) {
        connectSuccessfully(async);

        channels.single.emitError();
        async.flushMicrotasks();

        expect(service.status, GatewayWebSocketStatus.error);
        expect(channels.single.isClosed, isTrue);
      });
    });

    test('becomes disconnected when the gateway closes the connection', () {
      fakeAsync((async) {
        connectSuccessfully(async);

        channels.single.closeByGateway();
        async.flushMicrotasks();

        expect(service.status, GatewayWebSocketStatus.disconnected);
        expect(service.isConnected, isFalse);
      });
    });
  });
}