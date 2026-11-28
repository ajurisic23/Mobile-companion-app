import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/core/network/network_exception.dart';
import 'package:mobile_companion_app/features/settings/utils/network_failure_message.dart';

void main() {
  test('explains a timeout', () {
    expect(
      networkFailureMessage(
        const NetworkException(NetworkFailureType.timeout),
      ),
      'The gateway did not respond in time. Please try again.',
    );
  });

  test('explains a network error', () {
    expect(
      networkFailureMessage(
        const NetworkException(NetworkFailureType.network),
      ),
      'Could not reach the gateway. Check your connection and try again.',
    );
  });

  test('includes the status code of a bad status', () {
    expect(
      networkFailureMessage(
        const NetworkException(NetworkFailureType.badStatus, statusCode: 500),
      ),
      contains('500'),
    );
    expect(
      networkFailureMessage(
        const NetworkException(NetworkFailureType.badStatus, statusCode: 404),
      ),
      contains('404'),
    );
  });

  test('handles a bad status without a code', () {
    expect(
      networkFailureMessage(
        const NetworkException(NetworkFailureType.badStatus),
      ),
      'The gateway returned an error.',
    );
  });

  test('explains an invalid response', () {
    expect(
      networkFailureMessage(
        const NetworkException(NetworkFailureType.invalidResponse),
      ),
      'The gateway sent an unexpected response.',
    );
  });

  test('uses a general message for any other error', () {
    expect(
      networkFailureMessage(Exception('boom')),
      'Something went wrong. Please try again.',
    );
  });
}