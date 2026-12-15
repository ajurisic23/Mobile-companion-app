import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/dashboard/models/favorite_signal_key.dart';
import 'package:mobile_companion_app/features/dashboard/state/favorites_controller.dart';
import 'package:mobile_companion_app/features/dashboard/services/favorites_storage_service.dart';

import '../../../mocks/fake_shared_preferences_async.dart';

void main() {
  late FavoritesController controller;

  const key = FavoriteSignalKey(
    gatewayHost: '192.168.0.100',
    gatewayPort: 10000,
    canPort: 'can0',
    signalTag: 'engine_speed',
  );

  const otherKey = FavoriteSignalKey(
    gatewayHost: '192.168.0.100',
    gatewayPort: 10000,
    canPort: 'can0',
    signalTag: 'coolant_temperature',
  );

  const differentSourceKey = FavoriteSignalKey(
    gatewayHost: '192.168.0.100',
    gatewayPort: 10000,
    canPort: 'can1',
    signalTag: 'engine_speed',
  );

  setUp(() {
    controller = FavoritesController();
  });

  tearDown(() {
    controller.dispose();
  });

  group('FavoritesController', () {
    test('initially contains no favorites', () {
      expect(controller.favorites, isEmpty);
      expect(controller.isFavorite(key), isFalse);
    });

    test('adds multiple favorites without duplicates', () {
      controller.addFavorite(key);
      controller.addFavorite(key);

      expect(controller.favorites, equals({key}));

      controller.addFavorite(otherKey);

      expect(controller.favorites, equals({key, otherKey}));
      expect(controller.isFavorite(key), isTrue);
      expect(controller.isFavorite(otherKey), isTrue);
    });

    test('removes favorites without affecting other signals', () {
      controller.addFavorite(key);

      controller.removeFavorite(otherKey);
      expect(controller.favorites, equals({key}));

      controller.addFavorite(otherKey);
      controller.removeFavorite(key);

      expect(controller.isFavorite(key), isFalse);
      expect(controller.isFavorite(otherKey), isTrue);

      controller.removeFavorite(otherKey);
      expect(controller.favorites, isEmpty);
    });

    test('toggles favorites and notifies once per change', () {
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.toggleFavorite(key);

      expect(controller.isFavorite(key), isTrue);
      expect(notifications, 1);

      controller.toggleFavorite(key);

      expect(controller.isFavorite(key), isFalse);
      expect(notifications, 2);

      controller.toggleFavorite(key);

      expect(controller.favorites, equals({key}));
      expect(notifications, 3);
    });

    test('keeps favorites from different sources independent', () {
      controller.addFavorite(key);

      expect(controller.isFavorite(differentSourceKey), isFalse);

      controller.addFavorite(differentSourceKey);
      controller.removeFavorite(key);

      expect(controller.isFavorite(key), isFalse);
      expect(controller.isFavorite(differentSourceKey), isTrue);
    });

    test('recognizes and removes equivalent key instances', () {
      final equivalentKey = FavoriteSignalKey(
        gatewayHost: '192.168.0.100',
        gatewayPort: 10000,
        canPort: 'can0',
        signalTag: 'engine_speed',
      );

      controller.addFavorite(key);

      expect(controller.isFavorite(equivalentKey), isTrue);

      controller.removeFavorite(equivalentKey);

      expect(controller.favorites, isEmpty);
    });

    test('notifies listeners only when favorites change', () {
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.addFavorite(key);
      expect(notifications, 1);

      controller.addFavorite(key);
      expect(notifications, 1);

      controller.removeFavorite(otherKey);
      expect(notifications, 1);

      controller.removeFavorite(key);
      expect(notifications, 2);

      controller.removeFavorite(key);
      expect(notifications, 2);
    });

    test('exposes immutable and independent favorites snapshots', () {
      controller.addFavorite(key);

      final snapshot = controller.favorites;

      expect(() => snapshot.add(otherKey), throwsUnsupportedError);
      expect(() => snapshot.remove(key), throwsUnsupportedError);
      expect(() => snapshot.clear(), throwsUnsupportedError);

      expect(controller.favorites, equals({key}));

      controller.addFavorite(otherKey);

      expect(snapshot, equals({key}));
      expect(controller.favorites, equals({key, otherKey}));
    });
  });

  group('FavoritesController persistence', () {
    late FakeSharedPreferencesAsync preferences;
    late FavoritesStorageService storageService;
    late FavoritesController controller;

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

      storageService = FavoritesStorageService(preferences: preferences);

      controller = FavoritesController(storageService: storageService);
    });

    tearDown(() async {
      await controller.waitForPendingSaves();
      controller.dispose();
    });

    test('automatically saves an added favorite', () async {
      controller.addFavorite(engineSpeed);

      await controller.waitForPendingSaves();

      expect(await storageService.loadFavorites(), equals({engineSpeed}));
    });

    test('updates storage when a favorite is removed', () async {
      controller.addFavorite(engineSpeed);
      controller.addFavorite(fuelLevel);
      controller.removeFavorite(engineSpeed);

      await controller.waitForPendingSaves();

      expect(await storageService.loadFavorites(), equals({fuelLevel}));
    });

    test('preserves final state after rapid favorite changes', () async {
      controller.addFavorite(engineSpeed);
      controller.addFavorite(fuelLevel);
      controller.removeFavorite(engineSpeed);
      controller.toggleFavorite(fuelLevel);
      controller.toggleFavorite(engineSpeed);

      await controller.waitForPendingSaves();

      expect(controller.favorites, equals({engineSpeed}));
      expect(
        await storageService.loadFavorites(),
        equals(controller.favorites),
      );
    });

    test('continues saving after a previous write failure', () async {
      preferences.failOnWrite = true;

      controller.addFavorite(engineSpeed);

      await controller.waitForPendingSaves();

      expect(controller.isFavorite(engineSpeed), isTrue);
      expect(await storageService.loadFavorites(), isEmpty);

      preferences.failOnWrite = false;

      controller.addFavorite(fuelLevel);

      await controller.waitForPendingSaves();

      expect(
        await storageService.loadFavorites(),
        equals({engineSpeed, fuelLevel}),
      );
    });
  });
}
