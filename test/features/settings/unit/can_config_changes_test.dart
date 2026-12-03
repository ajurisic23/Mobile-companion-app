import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/settings/models/can_reader_config.dart';
import 'package:mobile_companion_app/features/settings/utils/can_config_changes.dart';

const _current = CanReaderConfig(
  enabled: true,
  termination: true,
  transceiverPower: true,
  baudRate: 250000,
  activeProfile: 'j1939-default',
  discoveryMode: false,
);

void main() {
  test('is empty when nothing was changed', () {
    final update = buildCanConfigUpdate(
      current: _current,
      enabled: true,
      termination: true,
      discoveryMode: false,
      baudRate: 250000,
    );

    expect(update.isEmpty, isTrue);
  });

  test('contains only the switch that was changed', () {
    final update = buildCanConfigUpdate(
      current: _current,
      enabled: true,
      termination: true,
      discoveryMode: true,
      baudRate: 250000,
    );

    expect(update.toJson(), {'discoveryMode': true});
  });

  test('contains a changed baud rate', () {
    final update = buildCanConfigUpdate(
      current: _current,
      enabled: true,
      termination: true,
      discoveryMode: false,
      baudRate: 500000,
    );

    expect(update.toJson(), {'baudRate': 500000});
  });

  test('contains every field when all of them were changed', () {
    final update = buildCanConfigUpdate(
      current: _current,
      enabled: false,
      termination: false,
      discoveryMode: true,
      baudRate: 500000,
    );

    expect(update.toJson(), {
      'enabled': false,
      'termination': false,
      'discoveryMode': true,
      'baudRate': 500000,
    });
  });

  test('ignores a baud rate that could not be read', () {
    final update = buildCanConfigUpdate(
      current: _current,
      enabled: true,
      termination: true,
      discoveryMode: false,
      baudRate: null,
    );

    expect(update.isEmpty, isTrue);
  });

  test('treats values missing in the configuration as off', () {
    const current = CanReaderConfig();

    final unchanged = buildCanConfigUpdate(
      current: current,
      enabled: false,
      termination: false,
      discoveryMode: false,
      baudRate: null,
    );
    final changed = buildCanConfigUpdate(
      current: current,
      enabled: true,
      termination: false,
      discoveryMode: false,
      baudRate: null,
    );

    expect(unchanged.isEmpty, isTrue);
    expect(changed.toJson(), {'enabled': true});
  });

  test('never contains the read-only transceiver power', () {
    final update = buildCanConfigUpdate(
      current: _current,
      enabled: false,
      termination: false,
      discoveryMode: true,
      baudRate: 500000,
    );

    expect(update.toJson().containsKey('transceiverPower'), isFalse);
  });

  group('active profile', () {
    test('contains a profile that differs from the current one', () {
      final update = buildCanConfigUpdate(
        current: _current,
        enabled: true,
        termination: true,
        discoveryMode: false,
        baudRate: 250000,
        activeProfile: 'custom.json',
      );

      expect(update.toJson(), {'activeProfile': 'custom.json'});
    });

    test('ignores the profile that is already active', () {
      final update = buildCanConfigUpdate(
        current: _current,
        enabled: true,
        termination: true,
        discoveryMode: false,
        baudRate: 250000,
        activeProfile: 'j1939-default',
      );

      expect(update.isEmpty, isTrue);
    });

    test('ignores a profile that was not selected', () {
      final update = buildCanConfigUpdate(
        current: _current,
        enabled: true,
        termination: true,
        discoveryMode: false,
        baudRate: 250000,
        activeProfile: null,
      );

      expect(update.isEmpty, isTrue);
    });

    test('contains the profile together with other changes', () {
      final update = buildCanConfigUpdate(
        current: _current,
        enabled: true,
        termination: true,
        discoveryMode: true,
        baudRate: 250000,
        activeProfile: 'custom.json',
      );

      expect(update.toJson(), {
        'discoveryMode': true,
        'activeProfile': 'custom.json',
      });
    });

    test('contains a profile when the configuration has none', () {
      final update = buildCanConfigUpdate(
        current: const CanReaderConfig(),
        enabled: false,
        termination: false,
        discoveryMode: false,
        baudRate: null,
        activeProfile: 'custom.json',
      );

      expect(update.toJson(), {'activeProfile': 'custom.json'});
    });
  });
}