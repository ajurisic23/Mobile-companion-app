import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/favorite_signal_key.dart';
import '../services/favorites_storage_service.dart';

class FavoritesInitializer {
  const FavoritesInitializer._();

  static Future<
    ({FavoritesStorageService storage, Set<FavoriteSignalKey> favorites})
  >
  initialize() async {
    final storage = FavoritesStorageService(
      preferences: SharedPreferencesAsync(),
    );

    Set<FavoriteSignalKey> favorites = {};

    try {
      favorites = await storage.loadFavorites();
    } catch (error) {
      debugPrint('Failed to load favorite signals: $error');
      rethrow;
    }

    return (storage: storage, favorites: favorites);
  }
}
