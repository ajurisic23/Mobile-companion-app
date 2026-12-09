import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_config.dart';

Map<String, dynamic> _fullJson() => {
  'broker': 'localhost',
  'port': 1883,
  'clientId': 'canapp-tdcx-0042',
  'username': 'user',
  'passwordSet': true,
  'tls': {'enabled': true, 'insecureSkipVerify': false, 'caCert': 'cert'},
  'keepAliveSeconds': 30,
  'qos': 1,
  'retain': true,
  'cleanSession': false,
  'lastWill': {
    'topic': 'canapp/status',
    'payload': 'offline',
    'qos': 1,
    'retain': true,
  },
  'sideEffects': ['client reconnected'],
};

Map<String, dynamic> _minimalJson() => {
  'broker': 'localhost',
  'port': 1883,
  'clientId': 'canapp',
  'passwordSet': false,
  'keepAliveSeconds': 30,
  'qos': 0,
  'retain': false,
  'cleanSession': true,
};

void main() {
  group('MqttConfig.fromJson', () {
    test('parses a full response', () {
      final config = MqttConfig.fromJson(_fullJson());

      expect(config.broker, 'localhost');
      expect(config.port, 1883);
      expect(config.clientId, 'canapp-tdcx-0042');
      expect(config.username, 'user');
      expect(config.passwordSet, isTrue);
      expect(config.tls.enabled, isTrue);
      expect(config.tls.insecureSkipVerify, isFalse);
      expect(config.tls.caCert, 'cert');
      expect(config.keepAliveSeconds, 30);
      expect(config.qos, 1);
      expect(config.retain, isTrue);
      expect(config.cleanSession, isFalse);
      expect(config.lastWill?.topic, 'canapp/status');
      expect(config.lastWill?.payload, 'offline');
      expect(config.lastWill?.qos, 1);
      expect(config.lastWill?.retain, isTrue);
      expect(config.sideEffects, ['client reconnected']);
    });

    test('uses defaults when optional parts are missing', () {
      final config = MqttConfig.fromJson(_minimalJson());

      expect(config.username, isNull);
      expect(config.tls.enabled, isFalse);
      expect(config.tls.insecureSkipVerify, isFalse);
      expect(config.tls.caCert, isNull);
      expect(config.lastWill, isNull);
      expect(config.sideEffects, isEmpty);
    });

    test('accepts null for optional values', () {
      final json = _minimalJson()
        ..['username'] = null
        ..['tls'] = null
        ..['lastWill'] = null
        ..['sideEffects'] = null;

      final config = MqttConfig.fromJson(json);

      expect(config.username, isNull);
      expect(config.lastWill, isNull);
      expect(config.sideEffects, isEmpty);
    });

    test('ignores side effects that are not strings', () {
      final json = _minimalJson()..['sideEffects'] = ['a', 1, null, 'b'];

      expect(MqttConfig.fromJson(json).sideEffects, ['a', 'b']);
    });

    test('throws when a required field is missing', () {
      final json = _minimalJson()..remove('broker');

      expect(() => MqttConfig.fromJson(json), throwsFormatException);
    });

    test('throws when passwordSet is missing', () {
      final json = _minimalJson()..remove('passwordSet');

      expect(() => MqttConfig.fromJson(json), throwsFormatException);
    });

    test('throws when the port is not an integer', () {
      final json = _minimalJson()..['port'] = '1883';

      expect(() => MqttConfig.fromJson(json), throwsFormatException);
    });

    test('throws when tls has an invalid type', () {
      final json = _minimalJson()..['tls'] = 'yes';

      expect(() => MqttConfig.fromJson(json), throwsFormatException);
    });

    test('throws when tls is missing a required field', () {
      final json = _minimalJson()..['tls'] = {'enabled': true};

      expect(() => MqttConfig.fromJson(json), throwsFormatException);
    });

    test('throws when lastWill has an invalid type', () {
      final json = _minimalJson()..['lastWill'] = 5;

      expect(() => MqttConfig.fromJson(json), throwsFormatException);
    });

    test('throws when lastWill is missing a required field', () {
      final json = _minimalJson()..['lastWill'] = {'topic': 't'};

      expect(() => MqttConfig.fromJson(json), throwsFormatException);
    });

    test('throws when sideEffects has an invalid type', () {
      final json = _minimalJson()..['sideEffects'] = 'restarted';

      expect(() => MqttConfig.fromJson(json), throwsFormatException);
    });
  });

  group('toJson', () {
    test('MqttTlsConfig writes the certificate when present', () {
      const tls = MqttTlsConfig(
        enabled: true,
        insecureSkipVerify: true,
        caCert: 'cert',
      );

      expect(tls.toJson(), {
        'enabled': true,
        'insecureSkipVerify': true,
        'caCert': 'cert',
      });
    });

    test('MqttTlsConfig omits a missing certificate', () {
      const tls = MqttTlsConfig(enabled: false, insecureSkipVerify: false);

      expect(tls.toJson(), {'enabled': false, 'insecureSkipVerify': false});
    });

    test('MqttLastWill writes all fields', () {
      const lastWill = MqttLastWill(
        topic: 'canapp/status',
        payload: 'offline',
        qos: 1,
        retain: true,
      );

      expect(lastWill.toJson(), {
        'topic': 'canapp/status',
        'payload': 'offline',
        'qos': 1,
        'retain': true,
      });
    });
  });
}
