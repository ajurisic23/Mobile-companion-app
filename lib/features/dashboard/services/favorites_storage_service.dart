import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/favorite_signal_key.dart';

class FavoritesStorageService {
  FavoritesStorageService({required this._preferences});

  static const String storageKey = 'dashboard_favorite_signals';

  final SharedPreferencesAsync _preferences;

  Future<Set<FavoriteSignalKey>> loadFavorites() async {
    final storedFavorites = await _preferences.getStringList(storageKey);

    final favorites = <FavoriteSignalKey>{};

    for (final item in storedFavorites ?? <String>[]) {
      try {
        final decoded = jsonDecode(item);

        if (decoded is Map<String, dynamic>) {
          favorites.add(FavoriteSignalKey.fromJson(decoded));
        }
      } on FormatException {
        // Ignore invalid stored entries.
      }
    }

    return favorites;
  }

  Future<void> saveFavorites(Set<FavoriteSignalKey> favorites) async {
    final encodedFavorites = favorites
        .map((favorite) => jsonEncode(favorite.toJson()))
        .toList();

    await _preferences.setStringList(storageKey, encodedFavorites);
  }
}
