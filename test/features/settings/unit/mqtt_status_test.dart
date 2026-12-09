import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_status.dart';

void main() {
  group('MqttStatus.fromJson', () {
    test('parses a connected gateway', () {
      final status = MqttStatus.fromJson({'connected': true});

      expect(status.connected, isTrue);
    });

    test('parses a disconnected gateway', () {
      final status = MqttStatus.fromJson({'connected': false});

      expect(status.connected, isFalse);
    });

    test('ignores the other fields of the response', () {
      final status = MqttStatus.fromJson({
        'connected': true,
        'reconnectCount': 3,
        'connectedSince': '2026-12-08T10:15:00Z',
        'lastError': 'connection refused',
      });

      expect(status.connected, isTrue);
    });

    test('rejects a response without connected', () {
      expect(
        () => MqttStatus.fromJson({'reconnectCount': 0}),
        throwsFormatException,
      );
    });

    test('rejects a response with a wrong type', () {
      expect(
        () => MqttStatus.fromJson({'connected': 'yes'}),
        throwsFormatException,
      );
    });
  });
}
