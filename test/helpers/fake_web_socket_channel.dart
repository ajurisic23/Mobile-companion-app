import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class FakeWebSocketChannel extends Fake implements WebSocketChannel {
  final Completer<void> _ready = Completer<void>();
  final StreamController<dynamic> _incoming = StreamController<dynamic>();

  bool isConnected = false;
  bool isClosed = false;

  @override
  Future<void> get ready => _ready.future;

  @override
  Stream<dynamic> get stream => _incoming.stream;

  @override
  late final WebSocketSink sink = _FakeWebSocketSink(this);

  void completeReady() {
    isConnected = true;
    _ready.complete();
  }

  void failReady() => _ready.completeError(Exception('Connection refused'));

  void emit(String message) => _incoming.add(message);

  void emitError() => _incoming.addError(Exception('Connection lost'));

  void closeByGateway() {
    _incoming.close();
  }



}

class _FakeWebSocketSink extends Fake implements WebSocketSink {
  _FakeWebSocketSink(this._channel);

  final FakeWebSocketChannel _channel;

  @override
  Future<void> close([int? closeCode, String? closeReason]) {
    _channel.isClosed = true;
    return _channel.isConnected
        ? Future<void>.value()
        : Completer<void>().future;
  }
}