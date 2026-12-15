
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/dashboard/models/favorite_signal_key.dart';
import 'package:mobile_companion_app/features/dashboard/services/favorites_storage_service.dart';

import '../../../mocks/fake_shared_preferences_async.dart';

void main() {
  late FakeSharedPreferencesAsync preferences;
  late FavoritesStorageService service;

  const storageKey = FavoritesStorageService.storageKey;

  const engineSpeed = FavoriteSignalKey(
    gatewayHost: '192.168.0.100',
    gatewayPort: 10000,
    canPort: 'can0',
    signalTag: 'engine_speed',
  );

  const fuelLevel = FavoriteSignalKey(
    gatewayHost: '192.168.0.100',
    gatewayPort: 10000,
    canPort: 'can0',
    signalTag: 'fuel_level',
  );

  setUp(() {
    preferences = FakeSharedPreferencesAsync();

    service = FavoritesStorageService(
      preferences: preferences,
    );
  });

  group('FavoritesStorageService', () {
    test('returns empty set when no favorites are stored', () async {
      final favorites = await service.loadFavorites();

      expect(favorites, isEmpty);
      expect(preferences.readCount, 1);
    });

    test('saves a single favorite', () async {
      await service.saveFavorites({engineSpeed});

      final stored = await preferences.getStringList(storageKey);

      expect(stored, hasLength(1));
      expect(jsonDecode(stored!.single), engineSpeed.toJson());
      expect(preferences.writeCount, 1);
    });

    test('saves multiple favorites', () async {
      await service.saveFavorites({engineSpeed, fuelLevel});

      final stored = await preferences.getStringList(storageKey);

      expect(stored, hasLength(2));
      expect(
        stored!.map((item) => jsonDecode(item)),
        unorderedEquals([
          engineSpeed.toJson(),
          fuelLevel.toJson(),
        ]),
      );
    });

    test('loads favorites through a new service instance', () async {
      await service.saveFavorites({engineSpeed, fuelLevel});

      final newService = FavoritesStorageService(
        preferences: preferences,
      );

      final restored = await newService.loadFavorites();

      expect(restored, equals({engineSpeed, fuelLevel}));
    });

    test('preserves all favorite identity fields', () async {
      await service.saveFavorites({engineSpeed});

      final restored = (await service.loadFavorites()).single;

      expect(restored.gatewayHost, engineSpeed.gatewayHost);
      expect(restored.gatewayPort, engineSpeed.gatewayPort);
      expect(restored.canPort, engineSpeed.canPort);
      expect(restored.signalTag, engineSpeed.signalTag);
    });

    test('preserves favorites from different sources', () async {
      const otherGateway = FavoriteSignalKey(
        gatewayHost: '192.168.0.101',
        gatewayPort: 10000,
        canPort: 'can0',
        signalTag: 'engine_speed',
      );

      const otherGatewayPort = FavoriteSignalKey(
        gatewayHost: '192.168.0.100',
        gatewayPort: 10001,
        canPort: 'can0',
        signalTag: 'engine_speed',
      );

      const otherCanPort = FavoriteSignalKey(
        gatewayHost: '192.168.0.100',
        gatewayPort: 10000,
        canPort: 'can1',
        signalTag: 'engine_speed',
      );

      final favorites = {
        engineSpeed,
        otherGateway,
        otherGatewayPort,
        otherCanPort,
      };

      await service.saveFavorites(favorites);

      final restored = await service.loadFavorites();

      expect(restored, hasLength(4));
      expect(restored, equals(favorites));
    });

    test('updates storage when a favorite is removed', () async {
      await service.saveFavorites({engineSpeed, fuelLevel});
      await service.saveFavorites({fuelLevel});

      final restored = await service.loadFavorites();

      expect(restored, equals({fuelLevel}));
      expect(restored, isNot(contains(engineSpeed)));
    });

    test('clears stored favorites when saving an empty set', () async {
      await service.saveFavorites({engineSpeed});
      await service.saveFavorites({});

      final restored = await service.loadFavorites();
      final stored = await preferences.getStringList(storageKey);

      expect(restored, isEmpty);
      expect(stored, isEmpty);
    });

    test('removes duplicate stored favorites', () async {
      final encoded = jsonEncode(engineSpeed.toJson());

      await preferences.setStringList(storageKey, [
        encoded,
        encoded,
      ]);

      final restored = await service.loadFavorites();

      expect(restored, hasLength(1));
      expect(restored, contains(engineSpeed));
    });

    test('ignores malformed JSON entries', () async {
      await preferences.setStringList(storageKey, [
        'invalid json',
        '{"gatewayHost":',
      ]);

      final restored = await service.loadFavorites();

      expect(restored, isEmpty);
    });

    test('ignores entries with invalid identity fields', () async {
      await preferences.setStringList(storageKey, [
        jsonEncode({
          ...engineSpeed.toJson(),
          'gatewayPort': -1,
        }),
        jsonEncode({
          ...engineSpeed.toJson(),
          'signalTag': '',
        }),
        jsonEncode({
          'gatewayHost': '192.168.0.100',
        }),
      ]);

      final restored = await service.loadFavorites();

      expect(restored, isEmpty);
    });

    test('preserves valid favorites among invalid entries', () async {
      await preferences.setStringList(storageKey, [
        'invalid json',
        jsonEncode(engineSpeed.toJson()),
        jsonEncode(null),
        jsonEncode([1, 2, 3]),
        jsonEncode('invalid favorite'),
        jsonEncode({
          ...engineSpeed.toJson(),
          'canPort': '',
        }),
        jsonEncode(fuelLevel.toJson()),
      ]);

      final restored = await service.loadFavorites();

      expect(restored, equals({engineSpeed, fuelLevel}));
    });

    test('propagates storage read failures', () async {
      preferences.failOnRead = true;

      await expectLater(
        service.loadFavorites(),
        throwsStateError,
      );

      expect(preferences.readCount, 1);
    });

    test('propagates storage write failures', () async {
      await service.saveFavorites({engineSpeed});

      preferences.failOnWrite = true;

      await expectLater(
        service.saveFavorites({fuelLevel}),
        throwsStateError,
      );

      preferences.failOnWrite = false;

      final restored = await service.loadFavorites();

      expect(restored, equals({engineSpeed}));
      expect(preferences.writeCount, 2);
    });
  });
}
