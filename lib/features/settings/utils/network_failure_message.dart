import 'package:mobile_companion_app/core/network/network_exception.dart';

String networkFailureMessage(Object error) {
  if (error is! NetworkException) {
    return 'Something went wrong. Please try again.';
  }

  return switch (error.type) {
    NetworkFailureType.timeout =>
    'The gateway did not respond in time. Please try again.',
    NetworkFailureType.network =>
    'Could not reach the gateway. Check your connection and try again.',
    NetworkFailureType.badStatus => error.statusCode == null
        ? 'The gateway returned an error.'
        : 'The gateway returned an error (status ${error.statusCode}).',
    NetworkFailureType.invalidResponse =>
    'The gateway sent an unexpected response.',
  };
}