import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/settings/utils/can_config_validation.dart';

void main() {
  group('validateBaudRate', () {
    test('accepts a value inside the range', () {
      expect(validateBaudRate('250000'), isNull);
      expect(validateBaudRate('500000'), isNull);
    });

    test('accepts the boundaries of the range', () {
      expect(validateBaudRate('$minBaudRate'), isNull);
      expect(validateBaudRate('$maxBaudRate'), isNull);
    });

    test('ignores surrounding whitespace', () {
      expect(validateBaudRate('  250000  '), isNull);
    });

    test('rejects a missing value', () {
      expect(validateBaudRate(null), 'Enter a baud rate.');
      expect(validateBaudRate(''), 'Enter a baud rate.');
      expect(validateBaudRate('   '), 'Enter a baud rate.');
    });

    test('rejects values that are not whole numbers', () {
      const message = 'Baud rate must be a whole number.';

      expect(validateBaudRate('abc'), message);
      expect(validateBaudRate('250.5'), message);
      expect(validateBaudRate('-250000'), message);
      expect(validateBaudRate('+250000'), message);
      expect(validateBaudRate('0x10'), message);
      expect(validateBaudRate('250 000'), message);
    });

    test('rejects values below the range', () {
      expect(
        validateBaudRate('${minBaudRate - 1}'),
        'Baud rate must be between $minBaudRate and $maxBaudRate bit/s.',
      );
      expect(validateBaudRate('0'), isNotNull);
    });

    test('rejects values above the range', () {
      expect(
        validateBaudRate('${maxBaudRate + 1}'),
        'Baud rate must be between $minBaudRate and $maxBaudRate bit/s.',
      );
    });

    test('rejects numbers too large to parse', () {
      expect(
        validateBaudRate('99999999999999999999999999'),
        'Baud rate must be between $minBaudRate and $maxBaudRate bit/s.',
      );
    });
  });

  group('parseBaudRate', () {
    test('parses a whole number', () {
      expect(parseBaudRate('250000'), 250000);
      expect(parseBaudRate('  500000 '), 500000);
    });

    test('returns null for input that is not a whole number', () {
      expect(parseBaudRate(null), isNull);
      expect(parseBaudRate(''), isNull);
      expect(parseBaudRate('abc'), isNull);
      expect(parseBaudRate('0x10'), isNull);
      expect(parseBaudRate('-5'), isNull);
    });
  });
}