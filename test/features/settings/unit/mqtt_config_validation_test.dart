import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/settings/utils/mqtt_config_validation.dart';

void main() {
  group('validateMqttBroker', () {
    test('rejects null', () {
      expect(validateMqttBroker(null), 'Enter a broker address.');
    });

    test('rejects an empty value', () {
      expect(validateMqttBroker(''), 'Enter a broker address.');
    });

    test('rejects whitespace only', () {
      expect(validateMqttBroker('   '), 'Enter a broker address.');
    });

    test('accepts a host name', () {
      expect(validateMqttBroker('broker.local'), isNull);
    });

    test('accepts an IP address', () {
      expect(validateMqttBroker('192.168.0.5'), isNull);
    });

    test('rejects spaces inside the address', () {
      expect(
        validateMqttBroker('my broker'),
        'Broker address must not contain spaces.',
      );
    });

    test('ignores surrounding whitespace', () {
      expect(validateMqttBroker('  broker.local  '), isNull);
    });
  });

  group('validateMqttPort', () {
    test('rejects null', () {
      expect(validateMqttPort(null), 'Enter a port.');
    });

    test('rejects an empty value', () {
      expect(validateMqttPort(''), 'Enter a port.');
    });

    test('rejects text', () {
      expect(validateMqttPort('abc'), 'Port must be a whole number.');
    });

    test('rejects decimals', () {
      expect(validateMqttPort('1.5'), 'Port must be a whole number.');
    });

    test('rejects zero', () {
      expect(validateMqttPort('0'), 'Port must be between 1 and 65535.');
    });

    test('rejects a value above the maximum', () {
      expect(validateMqttPort('65536'), 'Port must be between 1 and 65535.');
    });

    test('rejects negative values', () {
      expect(validateMqttPort('-1'), 'Port must be between 1 and 65535.');
    });

    test('accepts the lower bound', () {
      expect(validateMqttPort('1'), isNull);
    });

    test('accepts the upper bound', () {
      expect(validateMqttPort('65535'), isNull);
    });

    test('accepts a typical value with surrounding whitespace', () {
      expect(validateMqttPort(' 1883 '), isNull);
    });
  });

  group('validateMqttClientId', () {
    test('rejects null', () {
      expect(validateMqttClientId(null), 'Enter a client ID.');
    });

    test('rejects whitespace only', () {
      expect(validateMqttClientId('   '), 'Enter a client ID.');
    });

    test('accepts a client ID', () {
      expect(validateMqttClientId('canapp'), isNull);
    });
  });

  group('validateMqttKeepAlive', () {
    test('rejects null', () {
      expect(validateMqttKeepAlive(null), 'Enter keep alive in seconds.');
    });

    test('rejects an empty value', () {
      expect(validateMqttKeepAlive(''), 'Enter keep alive in seconds.');
    });

    test('rejects text', () {
      expect(
        validateMqttKeepAlive('abc'),
        'Keep alive must be a whole number.',
      );
    });

    test('rejects negative values', () {
      expect(validateMqttKeepAlive('-1'), 'Keep alive cannot be negative.');
    });

    test('accepts zero', () {
      expect(validateMqttKeepAlive('0'), isNull);
    });

    test('accepts a positive value', () {
      expect(validateMqttKeepAlive('30'), isNull);
    });
  });

  group('validateMqttCaCert', () {
    const validCert =
        '-----BEGIN CERTIFICATE-----\nabc\n-----END CERTIFICATE-----';

    test('accepts null', () {
      expect(validateMqttCaCert(null), isNull);
    });

    test('accepts an empty value', () {
      expect(validateMqttCaCert(''), isNull);
    });

    test('accepts whitespace only', () {
      expect(validateMqttCaCert('   '), isNull);
    });

    test('rejects text without PEM markers', () {
      expect(validateMqttCaCert('abc'), 'Enter a valid PEM certificate.');
    });

    test('rejects a certificate without the end marker', () {
      expect(
        validateMqttCaCert('-----BEGIN CERTIFICATE-----\nabc'),
        'Enter a valid PEM certificate.',
      );
    });

    test('accepts a complete PEM certificate', () {
      expect(validateMqttCaCert(validCert), isNull);
    });
  });

  group('parse helpers', () {
    test('parseMqttPort reads a trimmed number', () {
      expect(parseMqttPort(' 1883 '), 1883);
    });

    test('parseMqttPort returns null for text', () {
      expect(parseMqttPort('abc'), isNull);
    });

    test('parseMqttKeepAlive reads a number', () {
      expect(parseMqttKeepAlive('30'), 30);
    });

    test('parseMqttKeepAlive returns null for text', () {
      expect(parseMqttKeepAlive('x'), isNull);
    });
  });
}
