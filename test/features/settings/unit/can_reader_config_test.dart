import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/settings/models/can_reader_config.dart';

void main() {
  group('CanReaderConfig.fromJson', () {
    test('reads all fields of a full response', () {
      final config = CanReaderConfig.fromJson({
        'enabled': true,
        'termination': false,
        'transceiverPower': true,
        'baudRate': 250000,
        'activeProfile': 'j1939-default',
        'discoveryMode': true,
        'sideEffects': ['reader restarted: baud rate changed'],
      });

      expect(config.enabled, isTrue);
      expect(config.termination, isFalse);
      expect(config.transceiverPower, isTrue);
      expect(config.baudRate, 250000);
      expect(config.activeProfile, 'j1939-default');
      expect(config.discoveryMode, isTrue);
      expect(config.sideEffects, ['reader restarted: baud rate changed']);
    });

    test('leaves missing fields empty', () {
      final config = CanReaderConfig.fromJson(<String, dynamic>{});

      expect(config.enabled, isNull);
      expect(config.termination, isNull);
      expect(config.transceiverPower, isNull);
      expect(config.baudRate, isNull);
      expect(config.activeProfile, isNull);
      expect(config.discoveryMode, isNull);
      expect(config.sideEffects, isEmpty);
    });

    test('ignores fields with an unexpected type', () {
      final config = CanReaderConfig.fromJson({
        'enabled': 'yes',
        'baudRate': 'fast',
        'activeProfile': 'j1939-default',
        'sideEffects': 'not a list',
      });

      expect(config.enabled, isNull);
      expect(config.baudRate, isNull);
      expect(config.activeProfile, 'j1939-default');
      expect(config.sideEffects, isEmpty);
    });

    test('keeps only text entries in side effects', () {
      final config = CanReaderConfig.fromJson({
        'sideEffects': ['first', 2, null, 'second'],
      });

      expect(config.sideEffects, ['first', 'second']);
    });

    test('throws when the response is not an object', () {
      expect(
            () => CanReaderConfig.fromJson([1, 2]),
        throwsA(isA<FormatException>()),
      );
      expect(
            () => CanReaderConfig.fromJson(null),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('CanReaderConfig.baudRateLabel', () {
    test('formats whole kilobits', () {
      expect(const CanReaderConfig(baudRate: 250000).baudRateLabel,
          '250 kbit/s');
      expect(const CanReaderConfig(baudRate: 500000).baudRateLabel,
          '500 kbit/s');
    });

    test('falls back to bits for other values', () {
      expect(const CanReaderConfig(baudRate: 83333).baudRateLabel,
          '83333 bit/s');
    });

    test('is empty when the baud rate is missing', () {
      expect(const CanReaderConfig().baudRateLabel, isNull);
    });
  });
}