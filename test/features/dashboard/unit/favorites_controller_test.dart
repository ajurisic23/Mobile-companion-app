import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/dashboard/models/favorite_signal_key.dart';
import 'package:mobile_companion_app/features/dashboard/state/favorites_controller.dart';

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
}
