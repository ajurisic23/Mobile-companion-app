import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile_companion_app/core/network/api_client.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_config_update.dart';
import 'package:mobile_companion_app/features/settings/services/mqtt_config_service.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_status.dart';

MqttConfigService _serviceWith(
  Future<http.Response> Function(http.Request request) handler,
) {
  return MqttConfigService(apiClient: ApiClient(client: MockClient(handler)));
}

Matcher _networkFailure(NetworkFailureType type, {int? statusCode}) {
  return isA<NetworkException>()
      .having((error) => error.type, 'type', type)
      .having((error) => error.statusCode, 'statusCode', statusCode);
}

const _body =
    '{"broker":"broker.local","port":1883,"clientId":"canapp",'
    '"passwordSet":false,"tls":{"enabled":false,"insecureSkipVerify":false},'
    '"keepAliveSeconds":30,"qos":1,"retain":false,"cleanSession":true}';

const _updatedBody =
    '{"broker":"new.local","port":8883,"clientId":"canapp",'
    '"username":"user","passwordSet":true,'
    '"tls":{"enabled":true,"insecureSkipVerify":false},'
    '"keepAliveSeconds":30,"qos":1,"retain":false,"cleanSession":true,'
    '"sideEffects":["client reconnected"]}';

Future<void> _fetch(MqttConfigService service) {
  return service.fetchConfig(host: '192.168.0.100', port: 10000);
}

Future<void> _update(MqttConfigService service) {
  return service.updateConfig(
    host: '192.168.0.100',
    port: 10000,
    update: const MqttConfigUpdate(retain: true),
  );
}

Future<MqttStatus> _fetchStatus(MqttConfigService service) {
  return service.fetchStatus(host: '192.168.0.100', port: 10000);
}

void main() {
  group('fetchConfig', () {
    test('requests the MQTT configuration', () async {
      late http.Request captured;
      final service = _serviceWith((request) async {
        captured = request;
        return http.Response(_body, 200);
      });

      await _fetch(service);

      expect(captured.method, 'GET');
      expect(
        captured.url.toString(),
        'http://192.168.0.100:10000/api/v1/mqtt/config',
      );
    });

    test('returns the configuration from a successful response', () async {
      final service = _serviceWith((_) async => http.Response(_body, 200));

      final config = await service.fetchConfig(
        host: '192.168.0.100',
        port: 10000,
      );

      expect(config.broker, 'broker.local');
      expect(config.port, 1883);
      expect(config.clientId, 'canapp');
      expect(config.passwordSet, isFalse);
      expect(config.tls.enabled, isFalse);
      expect(config.keepAliveSeconds, 30);
      expect(config.qos, 1);
    });

    test('reports a server error as a bad status', () async {
      final service = _serviceWith(
        (_) async => http.Response('{"error":"internal failure"}', 500),
      );

      await expectLater(
        _fetch(service),
        throwsA(_networkFailure(NetworkFailureType.badStatus, statusCode: 500)),
      );
    });

    test('reports a timeout', () async {
      final service = _serviceWith((_) async => throw TimeoutException('slow'));

      await expectLater(
        _fetch(service),
        throwsA(_networkFailure(NetworkFailureType.timeout)),
      );
    });

    test('reports a network error', () async {
      final service = _serviceWith(
        (_) async => throw const SocketException('unreachable'),
      );

      await expectLater(
        _fetch(service),
        throwsA(_networkFailure(NetworkFailureType.network)),
      );
    });

    test('reports a response that is not JSON', () async {
      final service = _serviceWith((_) async => http.Response('not json', 200));

      await expectLater(
        _fetch(service),
        throwsA(_networkFailure(NetworkFailureType.invalidResponse)),
      );
    });

    test('reports a response that is not an object', () async {
      final service = _serviceWith((_) async => http.Response('[1,2]', 200));

      await expectLater(
        _fetch(service),
        throwsA(_networkFailure(NetworkFailureType.invalidResponse)),
      );
    });

    test('reports a response with an invalid field', () async {
      final service = _serviceWith(
        (_) async => http.Response('{"broker":"broker.local"}', 200),
      );

      await expectLater(
        _fetch(service),
        throwsA(_networkFailure(NetworkFailureType.invalidResponse)),
      );
    });
  });

  group('updateConfig', () {
    test('sends the update to the MQTT configuration', () async {
      late http.Request captured;
      final service = _serviceWith((request) async {
        captured = request;
        return http.Response(_updatedBody, 200);
      });

      await service.updateConfig(
        host: '192.168.0.100',
        port: 10000,
        update: const MqttConfigUpdate(port: 8883),
      );

      expect(captured.method, 'PUT');
      expect(
        captured.url.toString(),
        'http://192.168.0.100:10000/api/v1/mqtt/config',
      );
      expect(captured.headers['content-type'], startsWith('application/json'));
      expect(jsonDecode(captured.body), {'port': 8883});
    });

    test('sends a typed password', () async {
      late http.Request captured;
      final service = _serviceWith((request) async {
        captured = request;
        return http.Response(_updatedBody, 200);
      });

      await service.updateConfig(
        host: '192.168.0.100',
        port: 10000,
        update: const MqttConfigUpdate(broker: 'new.local', password: 'secret'),
      );

      expect(jsonDecode(captured.body), {
        'broker': 'new.local',
        'password': 'secret',
      });
    });

    test('sends null to clear the password', () async {
      late http.Request captured;
      final service = _serviceWith((request) async {
        captured = request;
        return http.Response(_updatedBody, 200);
      });

      await service.updateConfig(
        host: '192.168.0.100',
        port: 10000,
        update: const MqttConfigUpdate(clearPassword: true),
      );

      expect(jsonDecode(captured.body), {'password': null});
    });

    test('returns the resulting configuration', () async {
      final service = _serviceWith(
        (_) async => http.Response(_updatedBody, 200),
      );

      final config = await service.updateConfig(
        host: '192.168.0.100',
        port: 10000,
        update: const MqttConfigUpdate(broker: 'new.local'),
      );

      expect(config.broker, 'new.local');
      expect(config.port, 8883);
      expect(config.passwordSet, isTrue);
      expect(config.tls.enabled, isTrue);
      expect(config.sideEffects, ['client reconnected']);
    });

    test('reports a rejected value as a bad status', () async {
      final service = _serviceWith(
        (_) async => http.Response(
          '{"error":"invalid broker configuration: broker is required"}',
          400,
        ),
      );

      await expectLater(
        _update(service),
        throwsA(_networkFailure(NetworkFailureType.badStatus, statusCode: 400)),
      );
    });

    test('reports a timeout', () async {
      final service = _serviceWith((_) async => throw TimeoutException('slow'));

      await expectLater(
        _update(service),
        throwsA(_networkFailure(NetworkFailureType.timeout)),
      );
    });

    test('reports a network error', () async {
      final service = _serviceWith(
        (_) async => throw const SocketException('unreachable'),
      );

      await expectLater(
        _update(service),
        throwsA(_networkFailure(NetworkFailureType.network)),
      );
    });

    test('reports a response that is not a configuration', () async {
      final service = _serviceWith((_) async => http.Response('[1,2]', 200));

      await expectLater(
        _update(service),
        throwsA(_networkFailure(NetworkFailureType.invalidResponse)),
      );
    });
  });
  group('fetchStatus', () {
    test('requests the MQTT status', () async {
      late http.Request captured;
      final service = _serviceWith((request) async {
        captured = request;
        return http.Response('{"connected":true,"reconnectCount":0}', 200);
      });

      await _fetchStatus(service);

      expect(captured.method, 'GET');
      expect(
        captured.url.toString(),
        'http://192.168.0.100:10000/api/v1/mqtt/status',
      );
    });

    test('returns a connected status', () async {
      final service = _serviceWith(
        (_) async =>
            http.Response('{"connected":true,"reconnectCount":2}', 200),
      );

      final status = await _fetchStatus(service);

      expect(status.connected, isTrue);
    });

    test('returns a disconnected status', () async {
      final service = _serviceWith(
        (_) async => http.Response(
          '{"connected":false,"reconnectCount":0,"lastError":"refused"}',
          200,
        ),
      );

      final status = await _fetchStatus(service);

      expect(status.connected, isFalse);
    });

    test('reports a server error as a bad status', () async {
      final service = _serviceWith(
        (_) async => http.Response('{"error":"internal failure"}', 500),
      );

      await expectLater(
        _fetchStatus(service),
        throwsA(_networkFailure(NetworkFailureType.badStatus, statusCode: 500)),
      );
    });

    test('reports a timeout', () async {
      final service = _serviceWith((_) async => throw TimeoutException('slow'));

      await expectLater(
        _fetchStatus(service),
        throwsA(_networkFailure(NetworkFailureType.timeout)),
      );
    });

    test('reports a network error', () async {
      final service = _serviceWith(
        (_) async => throw const SocketException('unreachable'),
      );

      await expectLater(
        _fetchStatus(service),
        throwsA(_networkFailure(NetworkFailureType.network)),
      );
    });

    test('reports a response that is not an object', () async {
      final service = _serviceWith((_) async => http.Response('[1,2]', 200));

      await expectLater(
        _fetchStatus(service),
        throwsA(_networkFailure(NetworkFailureType.invalidResponse)),
      );
    });

    test('reports a response without the connected field', () async {
      final service = _serviceWith((_) async => http.Response('{}', 200));

      await expectLater(
        _fetchStatus(service),
        throwsA(_networkFailure(NetworkFailureType.invalidResponse)),
      );
    });
  });
}
