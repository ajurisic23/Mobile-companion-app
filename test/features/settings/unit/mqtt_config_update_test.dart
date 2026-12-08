import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_config.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_config_update.dart';

MqttConfigUpdate _conflicting(String password) {
  return MqttConfigUpdate(password: password, clearPassword: true);
}

void main() {
  group('MqttConfigUpdate.isEmpty', () {
    test('is true when nothing is set', () {
      expect(const MqttConfigUpdate().isEmpty, isTrue);
    });

    final cases = <String, MqttConfigUpdate>{
      'broker': const MqttConfigUpdate(broker: 'host'),
      'port': const MqttConfigUpdate(port: 1883),
      'clientId': const MqttConfigUpdate(clientId: 'id'),
      'username': const MqttConfigUpdate(username: 'user'),
      'password': const MqttConfigUpdate(password: 'secret'),
      'clearPassword': const MqttConfigUpdate(clearPassword: true),
      'tls': const MqttConfigUpdate(
        tls: MqttTlsConfig(enabled: true, insecureSkipVerify: false),
      ),
      'keepAliveSeconds': const MqttConfigUpdate(keepAliveSeconds: 30),
      'qos': const MqttConfigUpdate(qos: 0),
      'retain': const MqttConfigUpdate(retain: false),
      'cleanSession': const MqttConfigUpdate(cleanSession: false),
      'lastWill': const MqttConfigUpdate(
        lastWill: MqttLastWill(topic: 't', payload: 'p', qos: 0, retain: false),
      ),
    };

    for (final entry in cases.entries) {
      test('is false when ${entry.key} is set', () {
        expect(entry.value.isEmpty, isFalse);
      });
    }
  });

  group('MqttConfigUpdate.toJson', () {
    test('is empty when nothing is set', () {
      expect(const MqttConfigUpdate().toJson(), isEmpty);
    });

    test('contains only the fields that are set', () {
      const update = MqttConfigUpdate(broker: 'host', port: 8883);

      expect(update.toJson(), {'broker': 'host', 'port': 8883});
    });

    test('keeps false and zero values', () {
      const update = MqttConfigUpdate(
        keepAliveSeconds: 0,
        qos: 0,
        retain: false,
        cleanSession: false,
      );

      expect(update.toJson(), {
        'keepAliveSeconds': 0,
        'qos': 0,
        'retain': false,
        'cleanSession': false,
      });
    });

    test('sends the password when it is set', () {
      expect(const MqttConfigUpdate(password: 'secret').toJson(), {
        'password': 'secret',
      });
    });

    test('sends null to clear the password', () {
      final json = const MqttConfigUpdate(clearPassword: true).toJson();

      expect(json.containsKey('password'), isTrue);
      expect(json['password'], isNull);
    });

    test('does not send the password by default', () {
      final json = const MqttConfigUpdate(broker: 'host').toJson();

      expect(json.containsKey('password'), isFalse);
    });

    test('serializes tls without a missing certificate', () {
      const update = MqttConfigUpdate(
        tls: MqttTlsConfig(enabled: true, insecureSkipVerify: false),
      );

      expect(update.toJson(), {
        'tls': {'enabled': true, 'insecureSkipVerify': false},
      });
    });

    test('serializes tls with a certificate', () {
      const update = MqttConfigUpdate(
        tls: MqttTlsConfig(
          enabled: true,
          insecureSkipVerify: true,
          caCert: 'cert',
        ),
      );

      expect(update.toJson(), {
        'tls': {'enabled': true, 'insecureSkipVerify': true, 'caCert': 'cert'},
      });
    });

    test('serializes the last will', () {
      const update = MqttConfigUpdate(
        lastWill: MqttLastWill(
          topic: 'canapp/status',
          payload: 'offline',
          qos: 1,
          retain: true,
        ),
      );

      expect(update.toJson(), {
        'lastWill': {
          'topic': 'canapp/status',
          'payload': 'offline',
          'qos': 1,
          'retain': true,
        },
      });
    });

    test('rejects a password together with clearPassword', () {
      expect(() => _conflicting('secret'), throwsA(isA<AssertionError>()));
    });
  });
}
