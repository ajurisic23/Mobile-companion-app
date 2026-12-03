import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/favorite_signal_key.dart';
import '../services/favorites_storage_service.dart';

class FavoritesInitializer {
  const FavoritesInitializer._();

  static Future<
    ({FavoritesStorageService? storage, Set<FavoriteSignalKey> favorites})
  >
  initialize({FavoritesStorageService? storageService}) async {
    try {
      final storage =
          storageService ??
          FavoritesStorageService(preferences: SharedPreferencesAsync());

      final favorites = await storage.loadFavorites();

      return (storage: storage, favorites: favorites);
    } catch (error) {
      debugPrint('Failed to load favorite signals: $error');

      return (storage: null, favorites: <FavoriteSignalKey>{});
    }
  }
}
