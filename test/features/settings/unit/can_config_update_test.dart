import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/settings/models/can_config_update.dart';

void main() {
  group('CanConfigUpdate.toJson', () {
    test('contains only the fields that were set', () {
      const update = CanConfigUpdate(baudRate: 500000, discoveryMode: false);

      expect(update.toJson(), {'baudRate': 500000, 'discoveryMode': false});
    });

    test('contains every field when all are set', () {
      const update = CanConfigUpdate(
        enabled: true,
        termination: false,
        baudRate: 250000,
        activeProfile: 'j1939-default',
        discoveryMode: true,
      );

      expect(update.toJson(), {
        'enabled': true,
        'termination': false,
        'baudRate': 250000,
        'activeProfile': 'j1939-default',
        'discoveryMode': true,
      });
    });

    test('keeps false values instead of dropping them', () {
      const update = CanConfigUpdate(enabled: false, termination: false);

      expect(update.toJson(), {'enabled': false, 'termination': false});
    });

    test('never contains the read-only transceiver power', () {
      const update = CanConfigUpdate(
        enabled: true,
        termination: true,
        baudRate: 250000,
        activeProfile: 'j1939-default',
        discoveryMode: true,
      );

      expect(update.toJson().containsKey('transceiverPower'), isFalse);
    });

    test('is empty when nothing was set', () {
      const update = CanConfigUpdate();

      expect(update.toJson(), isEmpty);
    });
  });

  group('CanConfigUpdate.isEmpty', () {
    test('is true when no field is set', () {
      expect(const CanConfigUpdate().isEmpty, isTrue);
    });

    test('is false when at least one field is set', () {
      expect(const CanConfigUpdate(enabled: false).isEmpty, isFalse);
      expect(const CanConfigUpdate(baudRate: 250000).isEmpty, isFalse);
      expect(const CanConfigUpdate(activeProfile: 'p').isEmpty, isFalse);
    });
  });
}