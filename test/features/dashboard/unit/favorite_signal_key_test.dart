import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/dashboard/models/favorite_signal_key.dart';

void main() {
  const key = FavoriteSignalKey(
    gatewayHost: '192.168.0.100',
    gatewayPort: 10000,
    canPort: 'can0',
    signalTag: 'engine_speed',
  );

  group('FavoriteSignalKey', () {
    test('stores all identity fields', () {
      expect(key.gatewayHost, '192.168.0.100');
      expect(key.gatewayPort, 10000);
      expect(key.canPort, 'can0');
      expect(key.signalTag, 'engine_speed');
    });

    test('equivalent keys have equal identity and hashCode', () {
      final other = FavoriteSignalKey(
        gatewayHost: '192.168.0.100',
        gatewayPort: 10000,
        canPort: 'can0',
        signalTag: 'engine_speed',
      );

      expect(key, equals(other));
      expect(key.hashCode, other.hashCode);
      expect(key, isNot(equals('engine_speed')));
    });

    test('each identity field distinguishes different keys', () {
      const differentKeys = [
        FavoriteSignalKey(
          gatewayHost: '192.168.0.101',
          gatewayPort: 10000,
          canPort: 'can0',
          signalTag: 'engine_speed',
        ),
        FavoriteSignalKey(
          gatewayHost: '192.168.0.100',
          gatewayPort: 10001,
          canPort: 'can0',
          signalTag: 'engine_speed',
        ),
        FavoriteSignalKey(
          gatewayHost: '192.168.0.100',
          gatewayPort: 10000,
          canPort: 'can1',
          signalTag: 'engine_speed',
        ),
        FavoriteSignalKey(
          gatewayHost: '192.168.0.100',
          gatewayPort: 10000,
          canPort: 'can0',
          signalTag: 'coolant_temperature',
        ),
      ];

      for (final other in differentKeys) {
        expect(key, isNot(equals(other)));
      }
    });

    test('set prevents duplicates and supports equivalent key removal', () {
      final other = FavoriteSignalKey(
        gatewayHost: '192.168.0.100',
        gatewayPort: 10000,
        canPort: 'can0',
        signalTag: 'engine_speed',
      );

      final favorites = <FavoriteSignalKey>{key, other};

      expect(favorites.length, 1);
      expect(favorites.remove(other), isTrue);
      expect(favorites, isEmpty);
    });

    test('set preserves the same signal from different sources', () {
      const other = FavoriteSignalKey(
        gatewayHost: '192.168.0.100',
        gatewayPort: 10000,
        canPort: 'can1',
        signalTag: 'engine_speed',
      );

      final favorites = <FavoriteSignalKey>{key, other};

      expect(favorites.length, 2);
    });
  });
}
