import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile_companion_app/core/network/api_client.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';

Future<http.Response> _request(String body, int status) {
  final client = ApiClient(
    client: MockClient((_) async => http.Response(body, status)),
  );

  return client.get(Uri.parse('http://192.168.0.100:10000/test'));
}

Matcher _badStatus(int statusCode, Object? message) {
  return isA<NetworkException>()
      .having((error) => error.type, 'type', NetworkFailureType.badStatus)
      .having((error) => error.statusCode, 'statusCode', statusCode)
      .having((error) => error.message, 'message', message);
}

void main() {
  group('ApiClient error message', () {
    test('carries the error message sent by the server', () async {
      await expectLater(
        _request('{"error":"port 0 is out of range"}', 400),
        throwsA(_badStatus(400, 'port 0 is out of range')),
      );
    });

    test('trims the error message', () async {
      await expectLater(
        _request('{"error":"  broker is required  "}', 400),
        throwsA(_badStatus(400, 'broker is required')),
      );
    });

    test('has no message when the body is not JSON', () async {
      await expectLater(
        _request('oops', 500),
        throwsA(_badStatus(500, isNull)),
      );
    });

    test('has no message when the body is not an object', () async {
      await expectLater(
        _request('[1,2]', 500),
        throwsA(_badStatus(500, isNull)),
      );
    });

    test('has no message when the error is not a string', () async {
      await expectLater(
        _request('{"error":5}', 400),
        throwsA(_badStatus(400, isNull)),
      );
    });

    test('has no message when the error is blank', () async {
      await expectLater(
        _request('{"error":"   "}', 400),
        throwsA(_badStatus(400, isNull)),
      );
    });

    test('has no message when the body is empty', () async {
      await expectLater(_request('', 404), throwsA(_badStatus(404, isNull)));
    });
  });

  test('NetworkException has no message by default', () {
    const error = NetworkException(NetworkFailureType.timeout);

    expect(error.message, isNull);
  });
}
