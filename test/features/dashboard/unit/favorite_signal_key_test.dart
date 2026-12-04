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

  group('FavoriteSignalKey serialization', () {
    const favorite = FavoriteSignalKey(
      gatewayHost: '192.168.0.100',
      gatewayPort: 10000,
      canPort: 'can0',
      signalTag: 'engine_speed',
    );

    final validJson = <String, dynamic>{
      'gatewayHost': '192.168.0.100',
      'gatewayPort': 10000,
      'canPort': 'can0',
      'signalTag': 'engine_speed',
    };

    test('toJson serializes all identity fields', () {
      expect(favorite.toJson(), validJson);
    });

    test('fromJson restores all identity fields', () {
      final restored = FavoriteSignalKey.fromJson(validJson);

      expect(restored, favorite);
      expect(restored.hashCode, favorite.hashCode);
    });

    test('serialization round trip preserves favorite identity', () {
      final restored = FavoriteSignalKey.fromJson(favorite.toJson());

      expect(restored, favorite);
      expect({favorite, restored}, hasLength(1));
    });

    for (final field in validJson.keys) {
      test('fromJson rejects missing $field', () {
        final invalidJson = Map<String, dynamic>.of(validJson)..remove(field);

        expect(
          () => FavoriteSignalKey.fromJson(invalidJson),
          throwsFormatException,
        );
      });

      test('fromJson rejects null $field', () {
        final invalidJson = {...validJson, field: null};

        expect(
          () => FavoriteSignalKey.fromJson(invalidJson),
          throwsFormatException,
        );
      });
    }

    for (final field in ['gatewayHost', 'canPort', 'signalTag']) {
      for (final value in ['', '   ', 123]) {
        test('fromJson rejects invalid $field: "$value"', () {
          final invalidJson = {...validJson, field: value};

          expect(
            () => FavoriteSignalKey.fromJson(invalidJson),
            throwsFormatException,
          );
        });
      }
    }

    for (final port in [0, -1, 65536, '10000', 10000.5]) {
      test('fromJson rejects invalid gateway port: $port', () {
        final invalidJson = {...validJson, 'gatewayPort': port};

        expect(
          () => FavoriteSignalKey.fromJson(invalidJson),
          throwsFormatException,
        );
      });
    }

    for (final port in [1, 65535]) {
      test('fromJson accepts valid boundary port: $port', () {
        final restored = FavoriteSignalKey.fromJson({
          ...validJson,
          'gatewayPort': port,
        });

        expect(restored.gatewayPort, port);
      });
    }
  });
}
