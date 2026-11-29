import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile_companion_app/core/network/api_client.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
import 'package:mobile_companion_app/features/settings/services/can_config_service.dart';

CanConfigService _serviceWith(
    Future<http.Response> Function(http.Request request) handler,
    ) {
  return CanConfigService(apiClient: ApiClient(client: MockClient(handler)));
}

Matcher _networkFailure(NetworkFailureType type, {int? statusCode}) {
  return isA<NetworkException>()
      .having((error) => error.type, 'type', type)
      .having((error) => error.statusCode, 'statusCode', statusCode);
}

const _body = '{"enabled":true,"termination":true,"transceiverPower":true,'
    '"baudRate":250000,"activeProfile":"j1939-default",'
    '"discoveryMode":false,"sideEffects":[]}';

void main() {
  test('requests the reader configuration of the CAN port', () async {
    late http.Request captured;
    final service = _serviceWith((request) async {
      captured = request;
      return http.Response(_body, 200);
    });

    await service.fetchReaderConfig(
      host: '192.168.0.100',
      port: 10000,
      canPort: 'can0',
    );

    expect(captured.method, 'GET');
    expect(
      captured.url.toString(),
      'http://192.168.0.100:10000/api/v1/can/can0/reader/config',
    );
  });

  test('returns the configuration from a successful response', () async {
    final service = _serviceWith((_) async => http.Response(_body, 200));

    final config = await service.fetchReaderConfig(
      host: '192.168.0.100',
      port: 10000,
      canPort: 'can0',
    );

    expect(config.enabled, isTrue);
    expect(config.baudRate, 250000);
    expect(config.activeProfile, 'j1939-default');
    expect(config.discoveryMode, isFalse);
  });

  test('reports an unknown port as a bad status', () async {
    final service = _serviceWith(
          (_) async => http.Response('{"error":"unknown CAN port: can9"}', 404),
    );

    await expectLater(
      service.fetchReaderConfig(
        host: '192.168.0.100',
        port: 10000,
        canPort: 'can9',
      ),
      throwsA(_networkFailure(NetworkFailureType.badStatus, statusCode: 404)),
    );
  });

  test('reports a timeout', () async {
    final service = _serviceWith((_) async => throw TimeoutException('slow'));

    await expectLater(
      service.fetchReaderConfig(
        host: '192.168.0.100',
        port: 10000,
        canPort: 'can0',
      ),
      throwsA(_networkFailure(NetworkFailureType.timeout)),
    );
  });

  test('reports a network error', () async {
    final service = _serviceWith(
          (_) async => throw const SocketException('unreachable'),
    );

    await expectLater(
      service.fetchReaderConfig(
        host: '192.168.0.100',
        port: 10000,
        canPort: 'can0',
      ),
      throwsA(_networkFailure(NetworkFailureType.network)),
    );
  });

  test('reports a response that is not JSON', () async {
    final service = _serviceWith((_) async => http.Response('not json', 200));

    await expectLater(
      service.fetchReaderConfig(
        host: '192.168.0.100',
        port: 10000,
        canPort: 'can0',
      ),
      throwsA(_networkFailure(NetworkFailureType.invalidResponse)),
    );
  });

  test('reports a response that is not an object', () async {
    final service = _serviceWith((_) async => http.Response('[1,2]', 200));

    await expectLater(
      service.fetchReaderConfig(
        host: '192.168.0.100',
        port: 10000,
        canPort: 'can0',
      ),
      throwsA(_networkFailure(NetworkFailureType.invalidResponse)),
    );
  });
}