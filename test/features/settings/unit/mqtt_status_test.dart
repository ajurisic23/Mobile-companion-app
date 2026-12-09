import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/settings/models/mqtt_status.dart';

void main() {
  group('MqttStatus.fromJson', () {
    test('parses the minimal response', () {
      final status = MqttStatus.fromJson({'connected': false});

      expect(status.connected, isFalse);
      expect(status.connectedSince, isNull);
      expect(status.lastError, isNull);
    });

    test('reads connectedSince given in milliseconds', () {
      final status = MqttStatus.fromJson({
        'connected': true,
        'connectedSince': 1796811702777,
      });

      expect(
        status.connectedSince,
        DateTime.fromMillisecondsSinceEpoch(1796811702777, isUtc: true),
      );
    });

    test('reads connectedSince given as text', () {
      final status = MqttStatus.fromJson({
        'connected': true,
        'connectedSince': '2026-12-09T10:21:42Z',
      });

      expect(status.connectedSince, DateTime.utc(2026, 12, 9, 10, 21, 42));
    });

    test('ignores an unreadable connectedSince', () {
      final status = MqttStatus.fromJson({
        'connected': true,
        'connectedSince': 'not a date',
      });

      expect(status.connectedSince, isNull);
    });

    test('keeps the last error and ignores an empty one', () {
      final withError = MqttStatus.fromJson({
        'connected': true,
        'lastError': 'EOF',
      });
      final withEmpty = MqttStatus.fromJson({
        'connected': true,
        'lastError': '',
      });

      expect(withError.lastError, 'EOF');
      expect(withEmpty.lastError, isNull);
    });

    test('is established only when connected with a connection time', () {
      expect(
        MqttStatus.fromJson({
          'connected': true,
          'connectedSince': 1796811702777,
        }).isEstablished,
        isTrue,
      );
      expect(
        MqttStatus.fromJson({'connected': true, 'lastError': 'EOF'})
            .isEstablished,
        isFalse,
      );
      expect(MqttStatus.fromJson({'connected': false}).isEstablished, isFalse);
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
