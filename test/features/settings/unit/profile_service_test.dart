import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile_companion_app/core/network/api_client.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
import 'package:mobile_companion_app/features/settings/services/profile_service.dart';

ProfileService _serviceWith(
    Future<http.Response> Function(http.Request request) handler,
    ) {
  return ProfileService(apiClient: ApiClient(client: MockClient(handler)));
}

Matcher _networkFailure(NetworkFailureType type, {int? statusCode}) {
  return isA<NetworkException>()
      .having((error) => error.type, 'type', type)
      .having((error) => error.statusCode, 'statusCode', statusCode);
}

const _body = '{"profiles":['
    '{"name":"j1939-can0.json","kind":"template","readOnly":true,'
    '"messageCount":12,"inUseBy":["can0"]},'
    '{"name":"custom.json","kind":"user","readOnly":false,'
    '"derivedFrom":"j1939-can0.json","messageCount":14,"inUseBy":[]}'
    ']}';

Future<void> _fetch(ProfileService service) {
  return service.fetchProfiles(host: '192.168.0.100', port: 10000);
}

void main() {
  test('requests the list of profiles', () async {
    late http.Request captured;
    final service = _serviceWith((request) async {
      captured = request;
      return http.Response(_body, 200);
    });

    await _fetch(service);

    expect(captured.method, 'GET');
    expect(
      captured.url.toString(),
      'http://192.168.0.100:10000/api/v1/profiles',
    );
  });

  test('returns the profiles from a successful response', () async {
    final service = _serviceWith((_) async => http.Response(_body, 200));

    final profiles = await service.fetchProfiles(
      host: '192.168.0.100',
      port: 10000,
    );

    expect(profiles.map((profile) => profile.name), [
      'j1939-can0.json',
      'custom.json',
    ]);
    expect(profiles.first.readOnly, isTrue);
    expect(profiles.first.inUseBy, ['can0']);
    expect(profiles.last.derivedFrom, 'j1939-can0.json');
  });

  test('returns an empty list when there are no profiles', () async {
    final service =
    _serviceWith((_) async => http.Response('{"profiles":[]}', 200));

    final profiles = await service.fetchProfiles(
      host: '192.168.0.100',
      port: 10000,
    );

    expect(profiles, isEmpty);
  });

  test('reports a gateway error as a bad status', () async {
    final service = _serviceWith(
          (_) async => http.Response('{"error":"internal"}', 500),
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

  test('reports a response without a profile list', () async {
    final service = _serviceWith((_) async => http.Response('{}', 200));

    await expectLater(
      _fetch(service),
      throwsA(_networkFailure(NetworkFailureType.invalidResponse)),
    );
  });
}