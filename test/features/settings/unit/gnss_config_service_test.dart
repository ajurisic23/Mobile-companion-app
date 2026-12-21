import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile_companion_app/core/network/api_client.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
import 'package:mobile_companion_app/features/settings/models/gnss_status.dart';
import 'package:mobile_companion_app/features/settings/services/gnss_config_service.dart';

GnssConfigService _serviceWith(
  Future<http.Response> Function(http.Request request) handler,
) {
  return GnssConfigService(apiClient: ApiClient(client: MockClient(handler)));
}

Matcher _networkFailure(NetworkFailureType type, {int? statusCode}) {
  return isA<NetworkException>()
      .having((error) => error.type, 'type', type)
      .having((error) => error.statusCode, 'statusCode', statusCode);
}

const _fixBody =
    '{"enabled":true,"available":true,"valid":true,'
    '"latitude":46.3,"longitude":16.3,"altitude":170.5,'
    '"updatedAt":1791622364123}';

const _noFixBody = '{"enabled":true,"available":true,"valid":false}';

Future<GnssStatus> _fetch(GnssConfigService service) {
  return service.fetchStatus(host: '192.168.0.100', port: 10000);
}

void main() {
  group('fetchStatus', () {
    test('requests the GNSS status and reads a fix', () async {
      late http.Request captured;
      final service = _serviceWith((request) async {
        captured = request;
        return http.Response(_fixBody, 200);
      });

      final status = await _fetch(service);

      expect(captured.method, 'GET');
      expect(
        captured.url.toString(),
        'http://192.168.0.100:10000/api/v1/gnss/status',
      );
      expect(status.hasFix, isTrue);
      expect(status.latitude, 46.3);
      expect(status.longitude, 16.3);
      expect(status.altitude, 170.5);
      expect(status.updatedAt, isNotNull);
    });

    test('reads a status without a fix', () async {
      final service = _serviceWith((_) async => http.Response(_noFixBody, 200));

      final status = await _fetch(service);

      expect(status.enabled, isTrue);
      expect(status.hasFix, isFalse);
      expect(status.latitude, isNull);
    });

    test('reports unavailable hardware as a bad status', () async {
      final service = _serviceWith(
        (_) async => http.Response('{"error":"gnss unavailable"}', 503),
      );

      await expectLater(
        _fetch(service),
        throwsA(_networkFailure(NetworkFailureType.badStatus, statusCode: 503)),
      );
    });

    test('reports a response with a missing field', () async {
      final service = _serviceWith((_) async => http.Response('{}', 200));

      await expectLater(
        _fetch(service),
        throwsA(_networkFailure(NetworkFailureType.invalidResponse)),
      );
    });
  });

  group('updateEnabled', () {
    test('sends only the enabled flag and returns the new status', () async {
      late http.Request captured;
      final service = _serviceWith((request) async {
        captured = request;
        return http.Response(_noFixBody, 200);
      });

      final status = await service.updateEnabled(
        host: '192.168.0.100',
        port: 10000,
        enabled: true,
      );

      expect(captured.method, 'PUT');
      expect(
        captured.url.toString(),
        'http://192.168.0.100:10000/api/v1/gnss/config',
      );
      expect(captured.headers['content-type'], startsWith('application/json'));
      expect(jsonDecode(captured.body), {'enabled': true});
      expect(status.enabled, isTrue);
    });
  });
}
