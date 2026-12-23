import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile_companion_app/core/network/api_client.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
import 'package:mobile_companion_app/features/simulator/models/simulator_status.dart';
import 'package:mobile_companion_app/features/simulator/services/simulator_service.dart';

const _runningBody =
    '{"enabled":true,"port":"can0","scenario":"truck","running":true,'
    '"framesSent":938,"sendErrors":0,"health":"ok"}';

const _stoppedBody =
    '{"enabled":false,"port":"can0","scenario":"truck","running":false,'
    '"framesSent":2642,"sendErrors":0,"health":"off"}';

SimulatorService _serviceWith(
    Future<http.Response> Function(http.Request request) handler,
    ) {
  return SimulatorService(apiClient: ApiClient(client: MockClient(handler)));
}

Future<SimulatorStatus> _fetch(SimulatorService service) {
  return service.fetchStatus(host: '192.168.0.100', port: 10000);
}

Matcher _networkFailure(NetworkFailureType type, {int? statusCode}) {
  return isA<NetworkException>()
      .having((error) => error.type, 'type', type)
      .having((error) => error.statusCode, 'statusCode', statusCode);
}

void main() {
  group('SimulatorService.fetchStatus', () {
    test('reads a running simulator', () async {
      late http.Request captured;
      final service = _serviceWith((request) async {
        captured = request;
        return http.Response(_runningBody, 200);
      });

      final status = await _fetch(service);

      expect(captured.method, 'GET');
      expect(
        captured.url.toString(),
        'http://192.168.0.100:10000/api/v1/simulator/status',
      );
      expect(status.enabled, isTrue);
      expect(status.running, isTrue);
      expect(status.scenario, 'truck');
      expect(status.port, 'can0');
    });

    test('reads a stopped simulator', () async {
      final service = _serviceWith(
            (_) async => http.Response(_stoppedBody, 200),
      );

      final status = await _fetch(service);

      expect(status.enabled, isFalse);
      expect(status.running, isFalse);
    });

    test('reports a gateway without simulator support', () async {
      final service = _serviceWith((_) async => http.Response('', 404));

      await expectLater(
        _fetch(service),
        throwsA(_networkFailure(NetworkFailureType.badStatus, statusCode: 404)),
      );
    });

    test('reports a response with missing fields', () async {
      final service = _serviceWith((_) async => http.Response('{}', 200));

      await expectLater(
        _fetch(service),
        throwsA(_networkFailure(NetworkFailureType.invalidResponse)),
      );
    });
  });

  group('SimulatorService.updateEnabled', () {
    for (final enabled in [true, false]) {
      test('sends enabled: $enabled', () async {
        late http.Request captured;
        final service = _serviceWith((request) async {
          captured = request;
          return http.Response(
            '{"enabled":$enabled,"port":"can0","scenario":"truck"}',
            200,
          );
        });

        await service.updateEnabled(
          host: '192.168.0.100',
          port: 10000,
          enabled: enabled,
        );

        expect(captured.method, 'PUT');
        expect(
          captured.url.toString(),
          'http://192.168.0.100:10000/api/v1/simulator/config',
        );
        expect(jsonDecode(captured.body), {'enabled': enabled});
      });
    }

    test('reports a failed start', () async {
      final service = _serviceWith(
            (_) async => http.Response('{"error":"simulator unavailable"}', 503),
      );

      await expectLater(
        service.updateEnabled(
          host: '192.168.0.100',
          port: 10000,
          enabled: true,
        ),
        throwsA(_networkFailure(NetworkFailureType.badStatus, statusCode: 503)),
      );
    });
  });
}