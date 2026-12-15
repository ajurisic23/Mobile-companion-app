import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/dashboard/initialization/favorites_initializer.dart';
import 'package:mobile_companion_app/features/dashboard/models/favorite_signal_key.dart';
import 'package:mobile_companion_app/features/dashboard/services/favorites_storage_service.dart';

import '../../../mocks/fake_shared_preferences_async.dart';

void main() {
  late FakeSharedPreferencesAsync preferences;
  late FavoritesStorageService storageService;

  const favorite = FavoriteSignalKey(
    gatewayHost: '192.168.0.100',
    gatewayPort: 10000,
    canPort: 'can0',
    signalTag: 'engine_speed',
  );

  setUp(() {
    preferences = FakeSharedPreferencesAsync();

    storageService = FavoritesStorageService(preferences: preferences);
  });

  group('FavoritesInitializer', () {
    test('loads previously stored favorites', () async {
      await storageService.saveFavorites({favorite});

      final result = await FavoritesInitializer.initialize(
        storageService: storageService,
      );

      expect(result.storage, same(storageService));
      expect(result.favorites, equals({favorite}));
    });

    test('disables persistence when loading fails', () async {
      await storageService.saveFavorites({favorite});

      preferences.failOnRead = true;

      final result = await FavoritesInitializer.initialize(
        storageService: storageService,
      );

      expect(result.storage, isNull);
      expect(result.favorites, isEmpty);

      preferences.failOnRead = false;

      expect(await storageService.loadFavorites(), equals({favorite}));
      expect(preferences.writeCount, 1);
    });
  });
}
